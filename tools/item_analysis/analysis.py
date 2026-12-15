"""Within-person daily item/rest association. Never classify from one attempt."""
from collections import Counter, defaultdict
from statistics import correlation, median, StatisticsError
from tools.readiness.mocks import rate

MIN_DAYS = 12
MIN_OTHER = 4


def summarise(trials):
    counts, dates = defaultdict(Counter), defaultdict(dict)
    meta,first={},{}
    for r in trials:
        if r["kind"] in {"exposure","open","abort"}:
            continue
        key = r.get("canonical_bank_id",r["bank_id"])
        counts[key]["submitted"]+=1
        if r["hints_used"]:
            counts[key]["aided"]+=1
        if r["kind"]=="reveal":
            counts[key]["revealed"]+=1
        if r["kind"] in ("timeout","skip"):
            counts[key]["no_response"]+=1
        meta[key]=(r["subject"],r["topic"],r["family"])
        if r["excluded"]:
            counts[key]["excluded"]+=1
            continue
        when=(r["local_date"],r["subject"],r["language"])
        # A burst of generator draws in one game is a single sampling day.
        if (key,when[0]) in first:
            continue
        first[key,when[0]]=r
        dates[when][key]=r
    obs=defaultdict(list)
    for group in dates.values():
        for key,row in group.items():
            rest=[int(r["correct"]) for r in group.values()
                  if r["family"]!=row["family"] and r["canonical"]!=row["canonical"]]
            obs[key].append((int(row["correct"]),row["ms"],
                             sum(rest)/len(rest) if len(rest)>=MIN_OTHER else None))
    result={}
    for key in sorted(meta):
        subject,topic,_=meta[key]
        entries=obs[key]
        score=rate(sum(s[0] for s in entries),len(entries))
        pairs=[(hit,rest) for hit,_,rest in entries if rest is not None]
        times=[s[1] for s in entries if s[1] is not None and s[0]]
        association=None
        flags=[]
        if score["n"]<MIN_DAYS:
            flags.append("too little evidence")
        elif score["pct"]<=20:
            flags.append("too hard for current practice")
        elif score["pct"]>=90:
            flags.append("too easy for current practice")
        if len(pairs)>=MIN_DAYS and min(Counter(x for x,y in pairs).get(v,0) for v in (0,1))>=3:
            try:
                association=round(correlation([x for x,y in pairs],[y for x,y in pairs]),3)
            except StatisticsError:
                pass
        if association is not None and association<-.20:
            flags.append("review key or wording, inverse item-rest pattern")
        if score["n"]>=MIN_DAYS and score["right"]==0:
            flags.append("review key or missing prerequisite")
        c=counts[key]
        if c["submitted"]>=MIN_DAYS and c["revealed"]*2>=c["submitted"]:
            flags.append("check hints or instructions, frequent reveals")
        result[key]=dict(subject=subject,topic=topic,counts=dict(c),daily=score,
                         difficulty_pct=round(100-score["pct"],1) if score["n"] else None,
                         paired_days=len(pairs),item_rest_r=association,flags=flags,
                         median_correct_ms=median(times) if times else None)
    return result
