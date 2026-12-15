"""One pre-specified, descriptive comparison among independently reviewed tasks."""
from datetime import date, timedelta

from .learning import evidence
from .mocks import PARTS

WAIT_DAYS = 7
DIMENSIONS = ("content", "structure", "expression", "accuracy")


def observed(record):
    """Report each weaker dimension across the two texts without inferring a grade."""
    result = {k: record[k] for k in ("day", "passed", "seconds", "score", "term") if k in record}
    if "rubric" in record:
        result["weaker_text"] = dict(zip(DIMENSIONS, map(min, zip(*record["rubric"]))))
    if "breakdown" in record:
        result["documentation"] = record["breakdown"]["documentation"]
    return result


def compare(rows, trials):
    # Input has already passed the age, uniqueness, clock, completion and marking checks.
    reviewed = [r for r in rows if r["review"] in ("second reader attested", "partner attested")]
    result = dict(reviewed=len(reviewed), baseline=None, follow_up=None, earliest=None)
    if not reviewed:
        return result
    first = reviewed[0]
    earliest = date.fromisoformat(first["day"]) + timedelta(days=WAIT_DAYS)
    result.update(baseline=observed(first), earliest=earliest.isoformat())
    second = next((r for r in reviewed[1:] if r["day"] >= result["earliest"]), None)
    if second is None:
        return result
    result.update(follow_up=observed(second),
                  days=(date.fromisoformat(second["day"]) - date.fromisoformat(first["day"])).days)
    if first["part"] == "M":
        result["points_change"] = second["score"] - first["score"]
    between = [r for r in trials if first["day"] < r["local_date"] < second["day"]]
    data = evidence([r for r in between if r["direct"]])
    result["between"] = dict(recorded_days=len({r["local_date"] for r in between}),
                             first=data["first_seen"], changed=data["transfer"],
                             delayed=data["delayed"])
    return result


def comparisons(proof, trials):
    result = {}
    for subject, parts in PARTS.items():
        study = [r for r in trials if r["subject"] == subject]
        for k in parts:
            result[k] = compare(proof["components"][k]["rows"], study)
    return result


def describe_comparison(pair):
    first, second = pair["baseline"], pair["follow_up"]
    if first is None:
        return ["  - No reviewed baseline yet. Use a fresh task and record the result even if it is negative."]
    if second is None:
        return [f"  - Reviewed baseline {first['day']}. Next comparison needs another reviewed task on or after {pair['earliest']}."]
    def grade(t):
        return "positive" if t["passed"] else "negative"
    change = f"{grade(first)} → {grade(second)}"
    if "points_change" in pair:
        change = f"{first['score']:g} → {second['score']:g} of 42 ({pair['points_change']:+g} points)"
    lines = [f"  - First reviewed comparison {first['day']} → {second['day']} · {change}"]
    if "weaker_text" in first:
        labels = [f"{k} {first['weaker_text'][k]} → {second['weaker_text'][k]}" for k in DIMENSIONS]
        lines.append("    - Lower level across the two texts · " + " · ".join(labels))
    if "documentation" in first and "documentation" in second:
        lines.append(f"    - Lost for missing documentation {first['documentation']} → {second['documentation']}")
    obs = pair["between"]
    if not obs["recorded_days"]:
        lines.append("    - No subject practice records between these dates. Actual study is unknown.")
    else:
        def hits(v):
            return f"{v['right']}/{v['n']}" if v["n"] else "—"
        delays = " · ".join(hits(r) for r in obs["delayed"].values())
        lines.append(f"    - Subject records on {obs['recorded_days']} intervening days. Direct first attempts {hits(obs['first'])} · changed {hits(obs['changed'])} · delayed 7/30/90 days {delays}")
    lines.append("    - Different tasks, markers and outside study can change this result. No causal inference.")
    return lines
