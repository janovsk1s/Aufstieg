"""An evidence threshold only. No scheduling, fitting or writes."""
from collections import Counter
from datetime import datetime

# Local decision thresholds. These are not inferred parameters or a package minimum.
LIMITS={
    "transitions":1000, "items":200, "span_days":90,
    "under_30d":100,"at_least_30d":100,
    "earlier":800, "earlier_hits":80, "earlier_misses":80,
    "later":200, "later_hits":20, "later_misses":20
}
ELIGIBLE=frozenset(("ac","check","practice","math","mission","sheet","paper-drill","edit"))


def observations(trials):
    """Eligible transitions between consecutive, comparable attempts.

    Treat even an ungraded intervening encounter as a break. Never use an
    alias as a fresh card, or merge changed test items into the same series.
    """
    prior={}
    accepted=[]
    for r in trials:
        key=r["canonical"]
        last=prior.pop(key,None)
        if (r["excluded"] or r["kind"]!="answer" or not r["direct"]
                or r["bank_id"].partition("/")[0] not in ELIGIBLE
                or r["hints_used"] is not False or r.get("automatic") or r.get("instant_mode")
                or r.get("game") or r.get("pressure") or r.get("interrupted")
                or r.get("ms") is None or r["ms"]<=0 or type(r["correct"]) is not bool):
            continue
        stamp=datetime.fromisoformat(r["timestamp"].replace("Z","+00:00"))
        identity=(r["bank_id"],r["language"])
        prior[key]=stamp,r["local_date"],identity
        if not last or last[2]!=identity or (stamp-last[0]).total_seconds()<43200:
            continue
        days=(datetime.fromisoformat(r["local_date"])-datetime.fromisoformat(last[1])).days
        if days<1:continue
        accepted.append((r["local_date"],key,days,r["correct"]))
    return accepted


def gate(trials):
    reviews=observations(trials)
    totals=Counter(x[0] for x in reviews)
    dates=sorted(totals)
    newer=0
    boundary=""
    # Keep whole study dates together. Never choose the cutoff based on accuracy.
    for d in reversed(dates):
        newer+=totals[d]
        boundary=d
        if newer>=LIMITS["later"]:break
    hits=sum(x[3] for x in reviews)
    later_hits=sum(x[3] for x in reviews if x[0]>=boundary)
    span=(datetime.fromisoformat(dates[-1])-datetime.fromisoformat(dates[0])).days if dates else 0
    short=sum(x[2]<30 for x in reviews)
    values=dict(transitions=len(reviews),items=len({x[1] for x in reviews}),span_days=span,
                under_30d=short,at_least_30d=len(reviews)-short,
                earlier=len(reviews)-newer,earlier_hits=hits-later_hits,
                earlier_misses=len(reviews)-newer-(hits-later_hits),later=newer,
                later_hits=later_hits,later_misses=newer-later_hits)
    gaps={k:n-values[k] for k,n in LIMITS.items() if values[k]<n}
    return dict(status="collect" if gaps else "eligible for offline comparison",counts=values,
                minimum=LIMITS.copy(),missing=gaps,holdout_from=boundary or None,
                scheduler_changed=False)


def describe(record):
    c=record["counts"]
    lines=["## FSRS · "+record["status"],"",
           f"Same-item reviews {c['transitions']}/1000 · items {c['items']}/200 · span {c['span_days']}/90 days.",
           f"Gaps under 30 days {c['under_30d']}/100 · longer {c['at_least_30d']}/100.",
           f"Earlier {c['earlier']}/800 ({c['earlier_hits']}/80 hits, {c['earlier_misses']}/80 misses). "
           f"Later {c['later']}/200 ({c['later_hits']}/20 hits, {c['later_misses']}/20 misses)."]
    if record["missing"]:
        lines.append("Use normal study. Do not drill repeats or manufacture mistakes to meet the thresholds.")
    else:
        lines.append("Consider a time-ordered offline forecast comparison. A change still needs your decision.")
    return lines+["The 7/30/90-day schedule stays in place. These repeats never count as transfer.",""]
