"""Recompute hand-check agreement from de-identified numeric entries.

Accept only observations attached to a valid, distinct attempt. Never infer
agreement from the grade alone or from two sessions on different material.
"""
from datetime import date
from .reader import number
from .marks import reconcile


def grade(points):
    if not isinstance(points, (int,float)) or isinstance(points, bool) or not 0<=points<=42 or points*2!=int(points*2):
        return None
    return next(i for i,cut in enumerate([37,31,25,20,0],1) if points>=cut)


def criteria(row):
    if row["key"]=="M":
        total=float(str(row["score"]).replace(",","."))
        if "math_marks" in row:
            parts=reconcile(row["title"],row["math_marks"],total)
            if not parts:
                return []
            return [parts["a"],parts["p"]]
        return [total]
    if row["key"]=="D":
        a,b=row["rubric"]
        content=[int(min(x[:2])>0) for x in (a,b)]
        positive=sum(min(x[2:])>0 for x in (a,b))
        return content+[int(positive==2 or positive==1 and row.get("compensation") is True)]
    flags=row.get("flags")
    return [int(x) for x in flags] if isinstance(flags,list) and len(flags)==3 and all(type(x) is bool for x in flags) else []


def compare(r, ref):
    if not isinstance(ref,dict) or not number(ref.get("v"),1,1) or type(ref.get("independent")) is not bool:
        return None
    hand=ref.get("values")
    if not isinstance(hand,list):
        return None
    actual=criteria(r)
    if not actual:
        return None
    if r["key"]=="M":
        if len(hand)!=2 or not all(grade(x) and x<=maximum for x,maximum in zip(hand,(24,18))):
            return None
        total=sum(hand)
        delta=total-sum(actual)
        return dict(agree=delta==0 and (len(actual)==1 or actual==hand), delta=delta,
                    grade=grade(total), decision=total>=20)
    if len(hand)!=3 or not all(number(v,0,1) for v in hand) or type(ref.get("decision")) is not bool:
        return None
    passed=ref["decision"]
    if r["key"] in ("D","B") and passed and min(hand)==0:
        return None
    return dict(agree=actual==hand and r["passed"]==passed, decision=passed)


def checks(row,today):
    history=row.get("score_checks",[])
    invalid=dict(state="invalid",n=0,independent=0,matches=0)
    if not isinstance(history,list):
        return invalid
    n=hits=0
    status="missing"
    for hand in history:
        result=compare(row,hand)
        if not result or result["agree"] is not hand.get("agree"):
            return invalid
        try:
            when=date.fromisoformat(hand["day"])
        except (ValueError,TypeError,KeyError):
            return invalid
        if not row["day"]<=when.isoformat()<=today.isoformat() or when.isoformat()!=hand["day"]:
            return invalid
        if hand["independent"]:
            n+=1
            hits+=int(result["agree"])
            status="agree" if result["agree"] else "disagree"
        elif status=="missing":
            status="self"
    return dict(state=status,n=len(history),independent=n,matches=hits)


def component(rows):
    # Input is in archive order. Never substitute a later high score for a baseline.
    first=rows[0]["check"]["state"] if rows else "missing"
    for r in reversed(rows):
        if r["check"]["state"] in ("invalid","disagree"):
            first=r["check"]["state"]
            break
    return dict(state=first,independent=sum(r["check"]["independent"] for r in rows),
                matches=sum(r["check"]["matches"] for r in rows),
                total=sum(r["check"]["n"] for r in rows))


def validation(subject,parts):
    return "hand comparison agrees" if all(parts[k]["agreement"]["state"]=="agree" for k in subject) else "unvalidated"
