"""Cross-check game routes, published timings, assessment IDs and their oracles."""
from collections import Counter
import json
import re
from .bench import CASES
from tools.readiness.gameplay import GAMES
from tools.coverage.registry import project, inventory, load
from tools.coverage.activities import activities

# Group each resource by controller, including the numeric template families.
# The two stock screens share one simulation. Run has no educational prompts.
FAMILIES = {
    "gate": "sprint", "call": "radio", "post": "post", "press": "press",
    "decision": "decisions", "stock": "market",
    **{x: x for x in ("ring", "relay", "daily", "blitz")},
    **{x: "aurora" for x in ("comms", "contacts", "report", "return_german", "return_radio",
                             "return_hunt", "numbers", "return_numbers", "beacon", "beacon_return")}
}
PROOFS = {
    "ring": "rechnen", "relay": "relay", "daily": "alltag", "stock": "shop", "blitz": "blitz",
    "numbers": "aurora_numbers", "return_numbers": "return_numbers",
    "beacon": "aurora_readings", "beacon_return": "return_beacon",
    "route": "lab", "signal": "signal", "dispatch": "lab",
}


def table(path, name):
    text = path.read_text("utf8")
    match = re.search(r"^const " + name + "=", text, re.M)
    if not match:
        raise ValueError(f"{name} missing from {path.name}")
    return json.JSONDecoder().raw_decode(text[match.end():])[0]


def audit(bank=None, methods=None, base=None):
    base = base or project()
    if bank is None:
        bank = inventory(base)
    if methods is None:
        from tools.content.solutions import fixed_checks
        methods, errors = fixed_checks(bank, base)
        if errors:
            raise ValueError("fixed-answer verification failed")
    if set(table(base/"learning/answer_journal.gd", "GAMES")) != GAMES:
        raise ValueError("unknown journal game tag")
    if table(base/"tests/bench_scene.gd", "CASES") != CASES:
        raise ValueError("missing performance route")
    timing = base/"sprint/response_budget.gd"
    work, seconds = table(timing, "WORK"), table(timing, "SECONDS")
    for group in ("ma", "bw", "language"):
        times = [seconds[group][k] for k in "rcmx"]
        if not (10 <= min(times) < max(times) <= 90 and times == sorted(set(times))):
            raise ValueError("invalid or reversed time targets")
    gates = load(base/"sprint/fragen.json")
    if set(work) - set(gates):
        raise ValueError("stale budget")
    levels = Counter()
    for key, items in gates.items():
        levels_for_key = work.get(key, "r"*len(items))
        for i, (row, code) in enumerate(zip(items, levels_for_key, strict=True)):
            if code not in "rcmx" or (len(row) == 6 and code == "r"):
                raise ValueError(f"unclassified calculation {key}.{i}")
            levels[code] += 1
    counts, ids, observed = Counter(), set(), set()
    for k, item in bank.items():
        key = k.removeprefix("generator/").partition("/")[0]
        game = FAMILIES.get(key)
        if key == "edit":
            game = "latvian" if item["subject"] == "lv" else "grammar"
        if game is None:
            continue
        observed.add(key)
        primary = item["equivalent"]
        if (game not in GAMES or item["status"] != "live" or primary not in bank
                or bank[primary]["equivalent"] != primary or bank[primary]["status"] != "live"):
            raise ValueError("game outside canonical pool " + k)
        if item["role"] == "template":
            if key not in PROOFS:
                raise ValueError("unverified generator " + k)
        elif item["key"] is None or k not in methods or primary not in methods:
            raise ValueError("game missing key verification " + k)
        counts[game] += 1
        ids.add(primary)
    if set(FAMILIES) - observed or set(counts) != GAMES - {"shop","dispatch","route","signals"}:
        raise ValueError("missing game resources")
    for k in activities(bank,base):
        key = k.partition("/")[0]
        if key in ("dispatch","route","signal"):
            counts["signals" if key=="signal" else key] += 1
    if [counts[k] for k in ("dispatch","route","signals")] != [5,3,8]:
        raise ValueError("missing companion task")
    for proof in set(PROOFS.values()):
        if not (base/"tests"/(proof+"_tests.gd")).is_file():
            raise ValueError("missing Godot generator test " + proof)
    return dict(resources=dict(counts), primary_pool=len(ids), budgets=dict(levels))


def replay(path):
    """Check a single, synthetic GameFlow journal through the real reader."""
    from pathlib import Path
    from tempfile import TemporaryDirectory
    from tools.readiness.reader import normalise
    from tools.readiness.report import build
    path = Path(path)
    if not (re.fullmatch(r"probe-checks-layout-\d+-flow-brp-evidence-v1", path.parent.name)
            and re.fullmatch(r"answers-[a-f0-9]{24}-0\.jsonl",path.name)):
        raise ValueError("use a disposable game_flow_tests journal")
    payload=path.read_bytes()
    if not payload.endswith(b"\n"):
        raise ValueError("incomplete test stream")
    bank=inventory()
    events=[json.loads(line) for line in payload.splitlines()]
    clocks=set()
    for raw in events:
        safe=normalise(raw)
        if not safe or safe.get("game") not in GAMES:
            raise ValueError("unrecognised event or game")
        key=safe["id"]
        primary=bank[key]["equivalent"] if key in bank else key
        if raw.get("canonical")!=primary or set(raw)-set(safe)-{"canonical"}:
            raise ValueError("unknown field or identity")
        if safe["kind"]!="exposure" and safe["ms"] is None:
            raise ValueError("missing elapsed time")
        if safe["game"]=="dispatch":
            clocks.add(safe["ms"])
    if len(clocks)!=1:
        raise ValueError("different times in one handover")
    with TemporaryDirectory() as td:
        folder=Path(td)
        (folder/"stand.json").write_text('{"version":1,"marks":{}}',encoding="utf8")
        logs=folder/"brp-evidence-v1"
        logs.mkdir()
        (logs/path.name).write_bytes(payload)
        r=build(folder)
    if r["data_checks"] or set(r["games"])!=GAMES:
        raise ValueError("missing or unreadable game events")
    if (r["learning"]["transfer"]["n"] or r["learning"]["calibration"]["n"] or
            any(s["pct"] is not None for s in r["mocks"]["subjects"].values())):
        raise ValueError("game fixture affected learning estimates")
    return dict(games=len(r["games"]),events=len(events),mock_estimates=0,transfer=0)


if __name__ == "__main__":
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--flow", help="replay an isolated game_flow_tests journal")
    args=parser.parse_args()
    print(json.dumps(replay(args.flow) if args.flow else audit(),sort_keys=True))
