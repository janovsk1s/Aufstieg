"""One weekly selection for the report, print sheets and the offline Exam Hall.

The published subject scores do not use priorities, historical errors or calendars.
No grade, user text, paper name from a save or timing data goes to the snapshot.
"""
from collections import defaultdict
from datetime import date
from pathlib import Path
import json
import os
import tempfile

from tools.coverage.registry import project, load
from tools.coverage.curriculum import MAP
from .marks import gaps

DATA=load(project()/"learning/weeks.json")
AREAS=("ma","de","en","bw")
NAMES=("Mathematik","Deutsch","Englisch","BWRW")
TITLES=("Maths","German","English","BWRW")
MONDAY=date.fromisoformat(DATA["calendar"][0]["monday"])
BASIS={
    "lost":("Punkteverlust","lost marks"),
    "grid":("Raster","rubric"),
    "review":("Rückmeldung","review"),
    "probe":("Abruffehler","missed probe"),
    "first":("Erstfehler","first miss"),
    "old":("Altfall prüfen","old lead"),
    "test":("Testen","diagnostic"),
    "revisit":("Wiederholen","revisit")
}


def practice_signals(trials,old,bank):
    # Recent distinct attempts with the primary descriptor. Request a retest
    # rather than treating a raw miss or long history as estimated proficiency.
    groups=defaultdict(list)
    for row in trials:
        cat=row["catalogue"]
        if (cat is None or row["excluded"] or not row["fresh"] or not row["direct"]
                or MAP[cat] not in row["skills"]):
            continue
        groups[cat].append(row)
    data=[]
    for cat,rows in groups.items():
        window=rows[-6:]
        misses=[r for r in window if not r["correct"]]
        if not misses or (len(window)>=2 and all(r["correct"] for r in window[-2:])):
            continue
        strong=[r for r in misses if r["delay"] or r["transfer"]]
        data.append((-len(strong),-len(misses),-int((misses[-1]["confidence"] or 0)>=75),cat))
    leads=[[cat,"probe" if s else "first"] for s,_,_,cat in sorted(data)]
    tested={MAP[x] for x in groups}
    historic=[]
    for key,(day,miss) in sorted(old.items(),key=lambda x:-x[1][0]):
        cat=bank[key]["catalogue"]
        if miss and cat is not None and MAP[cat] not in tested and cat not in historic:
            historic.append(cat)
    return dict(leads=leads,old=historic,tested=sorted(groups))


def latest(proof,key):
    rows=proof["components"][key]["rows"]
    return rows[-1] if rows else {}


def paper_signals(proof):
    # In a later aggregate-only paper no fabricated breakdown replaces the
    # last detailed one. Ties follow printed order.
    result={"ma":[[x["catalogue"],"lost"] for x in gaps(proof["components"]["M"]["rows"])],
            "de":[], "en":[], "bw":[]}
    rubric=latest(proof,"D").get("rubric")
    if rubric:
        low=[min(pair) for pair in zip(*rubric,strict=True)]
        result["de"].extend([DATA["rubric"][i],"grid"] for i in sorted(range(4),key=low.__getitem__) if low[i]<2)
    for key,cats in DATA["flags"].items():
        flags=latest(proof,key).get("checks",[])
        area={"DM":"de","E":"en"}.get(key,"bw")
        result[area].extend([cat,"review"] for cat,flag in zip(cats,flags) if not flag)
    return result


def week_index(today):
    return min(max(0,(today-MONDAY).days//7),len(DATA["calendar"])-1)


def area_of(cat):
    return AREAS[sum(cat>=stop for stop in (51,67,79))]


def picks(index,practice,exam):
    item=DATA["calendar"][index]
    out={}
    for area in AREAS:
        seen=set()
        targets=[]
        # The first priority has a larger practical time allocation. Historical
        # misses are a poor substitute for a baseline, so use at most one.
        suggestions=[*exam[area],*practice["leads"]]
        for c in (practice["old"] if index<3 else []):
            if area_of(c)==area and MAP[c] not in {MAP[i] for i,_ in suggestions}:
                suggestions.append([c,"old"])
                break
        tested={MAP[i] for i in practice["tested"]}
        fallback=item["picks"][area]
        for c in fallback:
            suggestions.append([c,"revisit" if MAP[c] in tested else ("old" if c in practice["old"] else "test")])
        for cat,basis in suggestions:
            if area_of(cat)!=area or MAP[cat] in seen:
                continue
            seen.add(MAP[cat])
            targets.append([cat,basis])
            if len(targets)==3:break
        if len(targets)!=3:
            raise ValueError(f"Three distinct priorities required for {item['monday']} {area}")
        out[area]=targets
    return out


def plan(today,proof,trials,old,bank):
    index=week_index(today)
    practice=practice_signals(trials,old,bank)
    exam=paper_signals(proof)
    return dict(v=1,as_of=today.isoformat(),index=index,practice=practice,papers=exam,
                selected=picks(index,practice,exam))


def lines(plan):
    i=plan["index"]
    entry=DATA["calendar"][i]
    text=["## Week of "+entry["monday"]+" · provisional",entry["event"][1],entry["action"][1],
          "At most one full mock per free day. Move missed slots, never double up.",
          "Top item first. Old leads and diagnostics are questions to check, never measured weaknesses."]
    if i>=21:text.append("Maths only for compensation if needed. Prioritise the remaining oral parts.")
    for area,name in zip(AREAS,TITLES):
        blocks=[]
        for cat,why in plan["selected"][area]:
            blocks.append(f'{MAP[cat]} {DATA["topics"][cat]["label"][1]} ({BASIS[why][1]})')
        text.append(f'- {name} · '+" / ".join(blocks))
    return text+[""]


def write_snapshot(report,dest):
    """Replace only the designated derivative file after a complete write."""
    path=Path(dest)
    path.mkdir(parents=True,exist_ok=True)
    data=json.dumps(report["weekly"],ensure_ascii=False,allow_nan=False,indent=2)+"\n"
    with tempfile.NamedTemporaryFile("w",encoding="utf-8",dir=path,delete=False) as f:
        f.write(data)
        temp=Path(f.name)
    try:
        os.replace(temp,path/"focus-v1.json")
    finally:
        temp.unlink(missing_ok=True)
