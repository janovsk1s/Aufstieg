"""One local report. Project private data into counts and safe catalogue references."""
from collections import Counter
from datetime import date

from tools.coverage.registry import inventory, load, project
from . import mocks, weekly, fsrs_gate
from .marks import gaps, competence_marks
from .outcomes import comparisons, describe_comparison
from .notebook import notebook, describe_notebook
from .learning import classify, competences, day, evidence, PREFIX
from .reader import mapping, number, records, prior_exposures, read_save, stream

NAMES={"ma":"Maths","de":"German","en":"English (oral)","bw":"BWRW (project)"}
ACTIONS={
    "M":"Take an unseen official BRP A + Cluster P paper under the 270-minute limit. Document each method, then mark the paper out of 42.",
    "D":"Choose one of three packages from an unseen official paper. Write both texts in 300 minutes and have a reader use all eight rubric fields.",
    "DM":"Present a new related source in about five minutes. Have another person challenge your reading and one passage of your written exam.",
    "E":"Draw two fresh topics and choose one. Prepare for 30 minutes, speak for four and take unrehearsed questions from a partner.",
    "B":"Check the complete project and its original evidence with a second reader using the VBS checklist.",
    "BP":"Present your own project in five to six minutes with a partner. Respond to a challenge to one result.",
    "BM":"Ask a partner for an unseen company case. Explain the decision and recalculate after one assumption changes."
}


def next_steps(area,skills,proof,old,bank,trials,topics):
    # Rank recorded misses before empty rows. No data never appears as zero ability.
    weak=[]
    for code,summary in skills.items():
        score=summary["independent"]
        if not code.startswith(PREFIX[area]) or score["n"]==score["right"]:
            continue
        challenge=summary["challenge"]
        weak.append((challenge["n"]-challenge["right"],score["n"]-score["right"],code))
    weak.sort(key=lambda t:(-t[0],-t[1],t[2]))
    failures=[r for r in trials if r["subject"]==area and not r["excluded"] and r["fresh"] and not r["correct"]]
    uncertain=[r for r in failures if (r["confidence"] or 0)>=75]
    work=[r["catalogue"] for r in reversed(uncertain or failures)
          if r["catalogue"] is not None]
    origin="confident miss" if uncertain else "first response missed"
    if not work:
        origin="older attempt, verify without help"
        work=[bank[id]["catalogue"] for id,(d,miss) in sorted(old.items(),key=lambda x:-x[1][0])
              if miss and bank[id]["subject"]==area and bank[id]["catalogue"] is not None
              and not any(t["catalogue"]==bank[id]["catalogue"] and t["fresh"] and not t["excluded"]
                          for t in trials)]
    lost=gaps(proof["components"]["M"]["rows"]) if area=="ma" else []
    diagnostic={v["catalogue"]:f'{v["points"]:g} points lost on {v["term"]}' for v in lost}
    targets=[]
    for cat in list(dict.fromkeys(list(diagnostic)+work))[:3]:
        targets.append(dict(catalogue=cat,topic=topics[cat]["topic"],action=topics[cat]["gap"],
                            why=diagnostic.get(cat,origin)))
    section=proof["subjects"][area]
    components=proof["components"]
    parts=section["parts"]
    part=next(iter(section["missing"]),None)
    if not part:
        part=min(parts,key=lambda k:(components[k]["pct"],components[k]["n"]))
    return dict(weak=[c for _,_,c in weak[:3]], targets=targets, exam=part, next=ACTIONS[part])


def dataset(profile,today=None,activity_counts=None,game_counts=None):
    today=today or date.today()
    bank=inventory()
    saved,issues=read_save(profile)
    events,counts=stream(profile/"brp-evidence-v1")
    issues.update(counts)
    valid=[]
    for event in events:
        if date.fromisoformat(event["local_date"])<=today:
            valid.append(event)
            if game_counts is not None and "game" in event and event["kind"] not in ("exposure","abort"):
                game_counts[event["game"]]["timed" if event["pressure"] else "untimed"] += 1
        else:
            issues["future_event"]+=1
    old=prior_exposures(saved,bank,min((day(r) for r in valid),default=100000))
    trials,counts=classify(valid,bank,old,activity_counts)
    issues.update(counts)
    from tools.duplicates.groups import projected
    old=projected({k:v for k,v in old.items() if not any(t["bank_id"]==k and day(t)<=v[0] for t in trials)},bank)
    return saved,bank,trials,old,issues


def listener_checks(save,today):
    """One optional listener observation per topic in the retained practice log."""
    topics={r["id"]:r["topic"] for r in load(project()/"learning/speaking.json")}
    cutoff=(today-date(1970,1,1)).days
    observations={}
    excluded=0
    for attempt in records(mapping(save.get("studio")).get("history")):
        if 'listener_check' not in attempt:
            continue
        key=attempt.get('id')
        if (not isinstance(key,str) or key not in topics or key in observations or attempt.get('partner') is not True
                or attempt.get('result')!='talk' or attempt.get('language')!='en'
                or not number(attempt.get('listener_check'),0,1) or not number(attempt.get('reply_s'),10)
                or attempt.get('target_s')!=240 or not number(attempt.get('talk_s'),180)
                or not number(attempt.get('date'),0,cutoff)):
            excluded+=1
            continue
        observations[key]=int(attempt['listener_check'])
    return dict(observed=len(observations),met=sum(observations.values()),excluded=excluded,
                retry=[topics[k] for k,v in observations.items() if not v])


def build(profile,today=None):
    today=today or date.today()
    from collections import defaultdict
    activity_counts=Counter()
    game_counts=defaultdict(Counter)
    saved,bank,trials,old,issues=dataset(profile,today,activity_counts,game_counts)
    proof=mocks.summarise(saved,today)
    skills=competences(trials)
    for code,points in competence_marks(proof["components"]["M"]["rows"]).items():
        skills[code]["paper"]=points
    topics=load(project()/"stoff.json")
    subjects={}
    for area in NAMES:
        study=[r for r in trials if r["subject"]==area]
        subjects[area]=dict(evidence=evidence(study),
                            direct_first=sum(r["fresh"] and r["direct"] and not r["excluded"] for r in study),
                            logged=len(study),excluded=dict(Counter(r["excluded"] for r in study if r["excluded"])),
                            guidance=next_steps(area,skills,proof,old,bank,trials,topics))
    return dict(as_of=today.isoformat(),fsrs=fsrs_gate.gate(trials),weekly=weekly.plan(today,proof,trials,old,bank),route="VBS, A + P, oral English and BWRW project (confirm)",
                scope="Observed practice only. No validated pass prediction or causal effect.",
                games=dict(game_counts),historical_exposures=len(old),data_checks=dict(issues),other_activity=dict(activity_counts),subjects=subjects,
                mocks=proof,comparisons=comparisons(proof,trials),competences=skills,learning=evidence(trials),mistakes=notebook(trials,bank),
                listener=listener_checks(saved,today))


def display(rate):
    if not rate["n"]:
        return "—"
    return f"{rate['right']}/{rate['n']} ({rate['pct']:g}%)"


def probe_range(probe):
    if not probe["n"]:
        return "unknown"
    return f"{probe['right']}/{probe['n']} · {probe['low']:g}–{probe['high']:g}%"


def paper_credit(s):
    p=s.get("paper")
    if not p:
        return "—"
    checked=f"{p['checked_credit']:g}/{p['checked_possible']}" if p["checked_possible"] else "—"
    return f"{p['credit']:g}/{p['possible']} · {checked} checked"


def describe(report,full=False):
    lines=["# FLUX | BRP rehearsal report", "",
           report["as_of"]+" · "+report["route"],"",
           report["scope"],"",
           "A dash means no eligible attempts. Ranges describe mock results under comparable conditions.",
           "The subject measure uses the weakest observed component. Missing components leave the full 0–100% range open.",
           ""]
    lines.extend(weekly.lines(report["weekly"]))
    proof=report["mocks"]
    for area,title in NAMES.items():
        item=proof["subjects"][area]
        summary=report["subjects"][area]
        guide=summary["guidance"]
        scores=summary["evidence"]
        result="insufficient evidence" if item["pct"] is None else f"{item['pct']:g}%"
        lines.extend([f"## {title} | {item['validation']} · {result} · range {item['low']:g}–{item['high']:g}%",""])
        for k in item["parts"]:
            part=proof["components"][k]
            excluded=sum(part["excluded"].values())
            count=part["n"]
            label=part["name"]+" · "+(display(part)+" positive" if count else "no qualifying results")
            if count:
                label+=f" · 95% range {part['low']:g}–{part['high']:g}%"
                label+=f" · last {part['rows'][-1]['day']}"
                if part["days_old"]>90:
                    label+=" (older than 90 days)"
                if count<5:
                    label+=" · sparse evidence"
            if excluded:
                label+=f" · {excluded} excluded"
            comparison=part["agreement"]
            label+=f" · baseline check {comparison['state']} · independent matches {comparison['matches']}/{comparison['independent']}"
            lines.append("- "+label)
            for record in part["rows"][-5:]:
                score=str(record["score"])+" / 42" if k=="M" else ("positive" if record["passed"] else "negative")
                time=f" · {record['seconds']/60:.1f} min" if record["seconds"] is not None else " · untimed"
                lines.append(f"  - {record['day']} · {score}{time} · {record['review']}")
                if "breakdown" in record:
                    v=record["breakdown"]
                    lines.append(f"    - {record['term']} · A {v['a']:g}/24 · P {v['p']:g}/18 · {v['documentation']} lost for missing documentation")
                    if v['documentation']:
                        lines.append("    - Pick one zero for missing work. Write the model, reproduce the tool input and state the result with units.")
                    if full:
                        lost=[f"{m['id']} ({m['competence']}, {m['credit']:g}/1)" for m in v['items'] if m['credit']<1]
                        if lost:
                            lines.append("    - Review "+", ".join(lost))
            for reason,n in part["excluded"].items():
                lines.append(f"  - {n} × {reason}")
            lines.extend(describe_comparison(report["comparisons"][k]))
        lines.extend(["","First independent attempts "+display(scores["first_seen"])+" · changed case "+
                      display(scores["transfer"])+f" · {summary['direct_first']} matching language and target","",
                      f"Protected displays without submission {scores['unanswered']} / {scores['presentations']}","",
                      "Scheduled parallel items, 7 / 30 / 90 days    "+" · ".join(display(x) for x in scores["delayed"].values()),
                      "","Exact repeats, 7 / 30 / 90 days    "+" · ".join(display(x) for x in scores["repeat"].values()),""])
        if scores["instant_practice"]["n"]:
            lines.append("Auto-check practice "+display(scores["instant_practice"])+" · excluded from independent results.")
        if area=="en" and report["listener"]["observed"]:
            check=report["listener"]
            lines.append(f"Listener noted the requested response in {check['met']}/{check['observed']} topics. Practice observations only, no B2 judgement.")
            for topic in check["retry"]:
                lines.append(f"- Ask a partner to change a condition in {topic} and give a new response.")
        if not guide["weak"]:
            lines.append("No measured weakness to rank yet.")
        for code in guide["weak"]:
            s=report["competences"][code]
            lines.append(f"- {code} · {s['label']} · {display(s['independent'])} independent · {probe_range(s['challenge'])} delayed or changed")
        for t in guide["targets"]:
            lines.append(f"- {t['topic']} ({t['why']}). {t['action']}")
        lines.extend(["","Next rehearsal — "+guide["next"],""])
    cal=report["learning"]["calibration"]
    lines.extend(["## Accuracy and confidence","",
                  f"Confidence recorded on {cal['n']} of {cal['eligible']} eligible first attempts."])
    if cal["n"]:
        lines.append(f"Mean confidence minus accuracy {cal['gap_pp']:+g} percentage points. Brier score {cal['brier']:.4f}, closer to zero is better.")
        for group in cal["bins"]:
            if group["n"]:
                lines.append(f"- {group['confidence']}% confidence · {display(group)} correct before a follow-up explanation")
    lines.extend(describe_notebook(report["mistakes"],full))
    lines.extend(["",*fsrs_gate.describe(report["fsrs"])])
    lines.extend(["", "## Limits", "",
                  "Only an unseen, timed, independently marked full task can test exam transfer. Old records are leads. Self-reported marks, optional confidence, reused material and sparse observations can bias results. A practice pass rate cannot predict the actual exam.",
                  "",f"Historical item clues {report['historical_exposures']}. Full data available with --json or --full."])
    for name,value in sorted(report["data_checks"].items()):
        lines.append(f"- {name.replace('_',' ')} · {value}")
    if full:
        if report.get("games"):
            lines.append("Game records · diagnostic only · timed / untimed")
            lines.extend(f"- {name} · {value.get('timed',0)} / {value.get('untimed',0)}"
                         for name,value in sorted(report["games"].items()))
        if report["other_activity"]:
            lines.extend(["", "## Outside the item statistics", "",
                          "These records do not create independent quiz marks. The exam record supplies full results."])
            lines.extend(f"- {name} · {value}" for name,value in sorted(report["other_activity"].items()))
        lines.extend(["","## Competence evidence","",
                      "The probe range is a nominal 95% Wilson interval on independent delayed or changed cases. A dash means no data.",
                      "Paper points are separate. A second reader is attested for the checked subset. A numerical hit never rates the written argument.","",
                      "| Code | Target | First | Delayed | Changed | Probe range | Days | Open work | Paper points | Evidence in FLUX |",
                      "|---|---|---|---|---|---|---|---|---|---|"])
        for k,s in report["competences"].items():
            lines.append(f"| {k} | {s['label']} | {display(s['independent'])} | {display(s['delayed'])} | {display(s['changed'])} | {probe_range(s['challenge'])} | {s['days']} | {s['open']} | {paper_credit(s)} | {s['evidence']} |")
    return "\n".join(lines)+"\n"
