"""One-person checks. No XP input. Unseen means unseen in available local history."""
from __future__ import annotations

from collections import Counter, defaultdict
from datetime import date
import re
from statistics import median

from tools.coverage.curriculum import SKILLS
from .mocks import PARTS, rate

DELAYS={7:2,30:3,90:7}
PREFIX={"ma":"M.","bw":"B.","en":"E.","de":"D."}
EPOCH=date(1970,1,1)
GENERATED=re.compile(r"(.+)/[0-9a-f]{16}$")


def day(row):
    return (date.fromisoformat(row["local_date"])-EPOCH).days


def resolve(id,bank):
    if id in bank:
        return bank[id]
    match=GENERATED.fullmatch(id)
    if match and match[1] in bank and bank[match[1]]["role"]=="template":
        return bank[match[1]]
    return None


def displays(events,issues):
    """Collapse a single uninterrupted presentation with its submission.

    Keep orphan displays in chronological order. They consume novelty even when
    no answer was submitted, without counting as a wrong answer.
    """
    shown={}
    consumed=set()
    for r in events:
        if r["kind"]=="exposure":
            shown[r["event"]]=r
    joined=[]
    for r in events:
        if "display" in r and r["kind"]!="exposure":
            session,seq=r["event"].split("-")
            ref=session+"-"+str(r["display"])
            item=shown.get(ref,{})
            if (ref in consumed or int(seq)<=r["display"] or not item or r["id"]!=item["id"]
                    or item["timestamp"]>r["timestamp"] or item["local_date"]!=r["local_date"]):
                r=dict(r,interrupted=True)
                issues["presentation_mismatch"]+=1
            else:
                r=dict(r,presented=True)
                consumed.add(ref)
        joined.append(r)
    return [dict(r,unanswered=True) if r["kind"]=="exposure" else r
            for r in joined if r["event"] not in consumed or r["kind"]!="exposure"]


def pair_checks(events,issues):
    """Match the two submitted steps, including a reason completed after a restart."""
    pending={}
    answers=[]
    for row in events:
        k=row["id"]
        if k.startswith("reason/"):
            prompt=pending.pop(k.split("/",1)[1],None)
            if not prompt or prompt.get("stage")!=row.get("stage") or row["kind"]!="answer":
                issues["unmatched_reason"]+=1
                continue
            prompt["why"]=row["correct"]
            prompt["correct"]=prompt["correct"] and row["correct"]
            prompt["split"]=bool(prompt.get("split") or row.get("split") or row["local_date"]!=prompt["local_date"])
            prompt["interrupted"] |= row["interrupted"]
            if row["hints_used"] is not False:
                prompt["hints_used"]=True
            if prompt["ms"] is not None and row["ms"] is not None:
                prompt["ms"]+=row["ms"]
            else:
                prompt["ms"]=None
            continue
        r=dict(row,initial=row["correct"])
        answers.append(r)
        if k.startswith("check/") and row["kind"]=="answer":
            pending[k.split("/",1)[1]]=r
    for r in answers:
        if r["id"].startswith("check/") and r["kind"]=="answer" and "why" not in r:
            r["incomplete"]=True
            issues["missing_reason"]+=1
    return answers


def blocked(r):
    from .gameplay import practice_only
    if r["kind"] not in ("answer","skip","timeout"):
        return r["kind"]
    if r["hints_used"] is not False or r.get("bridge"):
        return "help or unknown"
    if r.get("correction") or r.get("first") is False:
        return "retry"
    if r.get("interrupted") or r.get("resumed") or r.get("split") or r.get("incomplete"):
        return "split or incomplete"
    if practice_only(r) and not r.get("instant_mode"):
        return "game practice"
    if r.get("automatic") and not r.get("instant_mode"):
        return "automatic"
    if r.get("correct") is None:
        return "ungraded"
    return ""


def classify(events,bank,prior=None,activity_counts=None):
    """Prior is a conservative exposure list, never a source of correct trials."""
    issues=Counter()
    records=pair_checks(displays(events,issues),issues)
    companions=None
    lookup={r["id"] for r in records}
    cutoff=min((day(r) for r in records),default=100000)
    seen, attempts, anchors = {},set(),{}
    family_seen={}
    structures=set()
    for k,(stamp,_) in (prior or {}).items():
        if k not in bank or (stamp==cutoff and k in lookup):
            continue  # Old arrays also contain today's journalled submissions.
        item=bank[k]
        ident=item["equivalent"]
        seen[ident]=max(seen.get(ident,-1),stamp)
        if item.get("structure"):
            structures.add(item["structure"])
    trials=[]
    for r in records:
        k=r["id"]
        v=resolve(k,bank)
        if v is None:
            from tools.coverage.activities import activities,companion
            if companions is None:
                companions=activities(bank)
            group=companion(k,companions)
            if group is None:
                issues["unmapped_activity"]+=1
            elif activity_counts is not None:
                activity_counts[group["group"]]+=1
            continue
        if v["subject"] not in PARTS or v["status"]!="live":
            if activity_counts is not None:
                activity_counts["other subject or archived"]+=1
            continue
        ident=k if v["role"]=="template" else v["equivalent"]
        subject=v["subject"]
        family=v["family"]
        d=day(r)
        previous=seen.get(ident)
        structure=v.get("structure")
        fresh=ident not in seen and (not structure or structure not in structures)
        if structure:
            structures.add(structure)
        last_family=family_seen.get(family)
        baseline=anchors.get(family)
        reason=blocked(r)
        if v["role"] in ("guided","open","lesson","example") or v["difficulty"]=="guided":
            reason=reason or "guided or open"
        if v["format"]=="open" and not r.get("work"):
            reason=reason or "missing method"
        if v["role"]=="template" and k==v["id"]:
            reason=reason or "missing instance"
        if d < (previous if previous is not None else -1):
            reason="clock reversed"
            issues["clock_reversed"]+=1
        if not reason and (ident,d) in attempts:
            reason="repeat on same day"
        # Auto-accept is outcome dependent. Separating just the hits would
        # put all failed attempts into the independent sample on their own.
        if not reason and r.get("instant_mode"):
            reason="instant check practice"
        if r["kind"]!="exposure":
            attempts.add((ident,d))
        # For a cold follow-up, require a prior encounter with its paired base
        # and a distinct, unseen question. Merely changing numeric values never qualifies.
        is_base=(k.startswith("check/") and r.get("stage")==0
                 or k.startswith("practice/") and k.endswith("/0")
                 or k.startswith("ac/") and v["role"]=="solo" and r["correct"] is True
                 or k.startswith("edit/") and r.get("offset")==0
                 or k.startswith("paper-drill/") and r.get("stage")==0 and v.get("transfer") is False)
        changed=(k.startswith("check/") and r.get("stage")==1
                 or k.startswith("practice/") and k.endswith("/1")
                 or k.startswith("paper-drill/") and r.get("stage")==1 and v.get("transfer") is True)
        transfer=bool(not reason and changed and fresh and baseline and baseline[1]!=ident and d>=baseline[0])
        offset=r.get("offset",0)
        delay=None
        actual=d-baseline[0] if baseline else None
        if offset in DELAYS:
            if not fresh or not baseline or actual < offset or actual > offset+DELAYS[offset]:
                issues["outside_window_or_no_anchor"]+=1
            elif "lag_days" in r and r["lag_days"]!=actual:
                issues["lag_conflict"]+=1
            elif last_family==d:
                issues["same_day_rehearsal"]+=1
            else:
                delay=offset
        gap=d-previous if previous is not None and previous>=0 else None
        repeat=next((x for x,w in DELAYS.items() if gap is not None and x<=gap<=x+w),None)
        # A rehearsal under another name cannot supply a fresh baseline.
        if not reason and fresh and is_base and not baseline:
            anchors[family]=(d,ident)
        seen[ident]=d
        family_seen[family]=d
        lang_ok=(subject not in ("ma","de","bw") or r["language"]=="de")
        direct=v["alignment"] in ("target","template target") and lang_ok
        trial=dict(r,subject=subject,bank_id=v["id"],canonical=ident,canonical_bank_id=v["equivalent"],family=family,
                   topic=v["topic"],catalogue=v["catalogue"],skills=v["competences"],direct=direct,
                   instance_new=previous is None,fresh=fresh,excluded=reason,transfer=transfer,change_candidate=changed,
                   days=actual,delay=delay,gap=gap,repeat=repeat,format=v["format"])
        trials.append(trial)
    return trials,issues


def fraction(rows):
    return rate(sum(r["correct"] is True for r in rows),len(rows))


def calibration(rows):
    # Confidence concerns the submitted answer, before any follow-up reasoning.
    eligible=[r for r in rows if not r["excluded"] and r["fresh"] and r["kind"]=="answer"]
    rated=[r for r in eligible if r["confidence"] is not None]
    n=len(rated)
    bins=[]
    for value in (25,50,75,95):
        group=[r for r in rated if r["confidence"]==value]
        bins.append(dict(confidence=value,**rate(sum(int(r["initial"]) for r in group),len(group))))
    diff=[r["confidence"]/100-int(r["initial"]) for r in rated]
    return dict(n=n, eligible=len(eligible), bins=bins,
                gap_pp=round(100*sum(diff)/n,1) if n else None,
                brier=round(sum(x*x for x in diff)/n,4) if n else None)


def evidence(rows):
    valid=[r for r in rows if not r["excluded"]]
    novel=[r for r in valid if r["fresh"]]
    changed=[r for r in novel if r["transfer"]]
    result={"presentations":sum(bool(r.get("presented") or r.get("unanswered")) for r in rows),
            "unanswered":sum(bool(r.get("unanswered")) for r in rows),
            "instant_practice":fraction([r for r in rows if r["excluded"]=="instant check practice"]),
            "first_seen":fraction(novel),"transfer":fraction(changed),
            "transfer_candidates":sum(r["change_candidate"] for r in rows),
            "calibration":calibration(rows)}
    result["delayed"]={}
    result["repeat"]={}
    for d in DELAYS:
        for mode,prop,lag in (("delayed","delay","days"),("repeat","repeat","gap")):
            group=[r for r in valid if r[prop]==d]
            result[mode][str(d)]={**fraction(group),
                "median_days":median(r[lag] for r in group) if group else None,
                "considered":sum((r.get("offset")==d if mode=="delayed" else r[prop]==d) for r in rows)}
    return result


def evidence_level(initial, delayed, transfer, written):
    if not initial:
        return "needs a reader" if written else "unmeasured"
    if not delayed and not transfer:
        return "initial only"
    if any(not t["correct"] for t in delayed + transfer):
        return "check a missed probe"
    if delayed and transfer:
        return "delayed and changed hits"
    return "delayed hits only" if delayed else "changed hits only"


def competences(rows):
    """Describe mastery evidence. A correct number cannot assess an unseen argument."""
    groups=defaultdict(list)
    for r in rows:
        for skill in set(r["skills"]):
            groups[skill].append(r)
    result={}
    for code,name in SKILLS.items():
        group=groups[code]
        clean=[r for r in group if not r["excluded"] and r["fresh"] and r["direct"]]
        ungraded=sum(r["kind"]=="open" for r in group)
        if code in ("M.A","M.C","M.D"):
            # Format tags refer to opportunities. Neither a coordinate nor a
            # non-empty text field checks the quality of the actual reasoning.
            clean=[]
            ungraded+=sum(r["kind"]=="answer" and bool(r.get("work")) for r in group)
        challenge=[r for r in clean if r["transfer"] or r["delay"]]
        delayed=[r for r in clean if r["delay"]]
        changed=[r for r in clean if r["transfer"]]
        score=fraction(clean)
        result[code]=dict(label=name,attempts=len(group),independent=score,challenge=fraction(challenge),
                          delayed=fraction(delayed),changed=fraction(changed),
                          evidence=evidence_level(clean,delayed,changed,ungraded),
                          days=len({r["local_date"] for r in clean}),open=ungraded)
    return result
