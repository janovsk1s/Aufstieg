"""Conservative descriptions of rehearsal results. No model of real exam grades."""
from __future__ import annotations

from collections import Counter, defaultdict
from datetime import date
from math import sqrt
import json
from tools.coverage.registry import project
import re
from statistics import NormalDist

from .reader import number, records
from .marks import reconcile
from . import agreement

PARTS = {"ma": ("M",), "de": ("D", "DM"), "en": ("E",), "bw": ("B", "BP", "BM")}
PART_NAMES = {"M":"Maths A + P", "D":"German written", "DM":"German oral",
              "E":"English oral", "B":"BWRW project", "BP":"BWRW presentation",
              "BM":"BWRW discussion"}
# Per-phase limits come from exam.gd. Oral practice timers are local choices.
def load_protocol(name):
    source=(project()/"learning/mock_evidence.gd").read_text("utf8")
    return json.loads(source.split("const "+name+"=",1)[1].split("\n}",1)[0]+"}")


LIMITS=load_protocol("LIMITS")
MINIMUM=load_protocol("MINIMUM")


def rate(hits, n, alpha=.05):
    """Wilson interval, percentage units. Absence of observations has full range."""
    if not 0 <= hits <= n:
        raise ValueError("Invalid trial counts")
    if n == 0:
        return dict(n=0, right=0, pct=None, low=0., high=100.)
    z = NormalDist().inv_cdf(1-alpha/2)
    p = hits / n
    center = (hits + z*z/2) / (n + z*z)
    half = z*sqrt(n*p*(1-p)+z*z/4) / (n+z*z)
    return dict(n=n, right=hits, pct=round(100*p,1),
                low=round(max(0,center-half)*100,1), high=round(min(1,center+half)*100,1))


def grid_ok(r):
    grid = r.get("rubric")
    if not isinstance(grid,list) or len(grid)!=2:
        return False
    if not all(isinstance(part,list) and len(part)==4 and all(number(v,0,4) for v in part)
               for part in grid):
        return False
    if r["grade"] == 0:
        return True
    content = all(min(part[:2])>0 for part in grid)
    language = sum(min(part[2:])>0 for part in grid)
    return content and (language==2 or language==1 and r.get("compensation") is True)


def project_confirmed(row):
    """Require the structured check, including negative reviews, without exporting notes."""
    marks=row.get('project_review')
    if (row.get('reader_checked') is not True or not isinstance(marks,list) or len(marks)!=3
            or not all(isinstance(cell,list) and len(cell)==2 and number(cell[0],1,9999)
                       and number(cell[1],0,1) for cell in marks)):
        return False
    if not all(isinstance(row.get(k),str) and len(row[k].strip())>=3 for k in ('weak','action','evidence')):
        return False
    flags=row.get('flags')
    return row['grade']==0 or (all(c[1]==1 for c in marks) and isinstance(flags,list)
                               and len(flags)==3 and all(f is True for f in flags))


def assess(row, today):
    k = row["key"]
    if k=="DM" and ("stimulus" in row or " ".join(row["title"].lower().split()).startswith("flux dm /")):
        return None, "internal German rehearsal"
    if not all(row.get(field) is True for field in ("valid", "done", "fair", "time_ok")):
        return None, "unfinished, training or timing flag"
    try:
        when = date.fromisoformat(row["day"])
    except (KeyError,TypeError,ValueError):
        return None, "missing date"
    if when > today:
        return None, "future date"
    term = row["title"].strip()
    if k in ("M","D"):
        if (not re.fullmatch(r"[0-9]{4}-(0[1-9]|1[0-2])", term) or term>when.isoformat()[:7]
                or term < ("2024-05" if k=="M" else "2017-01")):
            return None, "incompatible paper"
    elapsed = row.get("durations")
    if (k in ("M","D") and isinstance(elapsed,list) and len(elapsed)==1
            and number(elapsed[0]) and elapsed[0]<MINIMUM[k][0]):
        return None, "unusually short paper, verify manually"
    if (not isinstance(elapsed,list) or len(elapsed)!=len(LIMITS[k])
            or not all(number(s,lo,hi) for s,lo,hi in zip(elapsed,MINIMUM[k],LIMITS[k]))):
        return None, "unverified timing"
    # Assessments are entered by the learner. The app cannot authenticate the assessor.
    review = "partner attested" if k in ("DM","BP","BM","E") else "self or unknown"
    if row.get("reader_checked") is True:
        review = "second reader attested"
    record = dict(day=when.isoformat(), part=k, seconds=int(sum(elapsed)) if elapsed else None, review=review)
    if k=="M":
        score = str(row.get("score","")).strip().replace(",",".")
        flags = row.get("flags")
        if (not re.fullmatch(r"[0-9]{1,2}(?:\.[05]0*)?",score) or float(score)>42
                or not isinstance(flags,list) or not flags or flags[0] is not True):
            return None,"unconfirmed official score"
        record.update(score=float(score), passed=float(score)>=20, term=term)
        if "math_marks" in row:
            verified=reconcile(term,row['math_marks'],float(score))
            if verified is None:
                return None, "incorrect or inconsistent 42-entry grid"
            record['breakdown']=verified
    else:
        if not number(row.get("grade"),0,1):
            return None, "missing evaluation"
        if k=="B" and not project_confirmed(row):
            return None,"unconfirmed project review"
        if k=="D" and not grid_ok(row):
            return None, "missing or inconsistent two-text rubric"
        record.update(passed=row["grade"]==1)
        flags=row.get("flags")
        if isinstance(flags,list) and len(flags)==3 and all(type(v) is bool for v in flags):
            record["checks"]=flags[:]
        if k=="D":
            record.update(term=term, rubric=[[int(v) for v in row] for row in row["rubric"]])
    if row.get("passed") is not record["passed"]:
        return None, "contradictory result"
    record["check"]=agreement.checks(row,today)
    if k=="M": record["key_grade"]=agreement.grade(record["score"])
    return record, None


def summarise(save, today=None):
    """An incomplete component blocks the combined descriptive estimate."""
    today=today or date.today()
    by_part=defaultdict(list)
    rejected=defaultdict(Counter)
    seen=set()
    for r in records(save.get("proof")):
        key, title=r.get("key"),r.get("title")
        if not isinstance(key,str) or key not in LIMITS:
            rejected["unknown"]["unknown component"]+=1
            continue
        if not isinstance(title,str) or len(title.strip())<3:
            rejected[key]["missing material ID"]+=1
            continue
        identity=(key," ".join(title.casefold().split()))
        if identity in seen:
            rejected[key]["material reused"]+=1
            continue
        seen.add(identity)  # Aborted and ungraded papers have also been seen.
        value,reason=assess(r,today)
        if reason:
            rejected[key][reason]+=1
        else:
            by_part[key].append(value)
    components={}
    for k in LIMITS:
        rows=sorted(by_part[k],key=lambda r:r["day"])
        summary=rate(sum(r["passed"] for r in rows),len(rows))
        summary.update(rows=rows, excluded=dict(rejected[k]), name=PART_NAMES[k],
                       readers=dict(Counter(r["review"] for r in rows)),
                       days_old=(today-date.fromisoformat(rows[-1]["day"])).days if rows else None)
        summary["agreement"]=agreement.component(by_part[k])
        components[k]=summary
    subjects={}
    for area,keys in PARTS.items():
        missing=[k for k in keys if not components[k]["n"]]
        measures=[components[k] for k in keys]
        if missing:
            subjects[area]=dict(parts=keys,missing=missing,pct=None,low=0.,high=100.)
        else:
            # This estimates only performance of the weakest observed component.
            # Bonferroni-adjusted intervals avoid assuming independent components.
            bands=[rate(c["right"],c["n"],.05/len(keys)) for c in measures]
            subjects[area]=dict(parts=keys,missing=[],pct=min(x["pct"] for x in bands),
                                low=min(x["low"] for x in bands),high=min(x["high"] for x in bands))
        subjects[area]["validation"]=agreement.validation(keys,components)
    return dict(components=components,subjects=subjects,unknown=dict(rejected.get("unknown",{})))
