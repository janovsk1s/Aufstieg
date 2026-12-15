"""V1 answer stream. No network, save writes, raw answer strings or exception contents."""
from __future__ import annotations

import json
import re
import os
from collections import Counter
from datetime import date, datetime
from pathlib import Path
from .gameplay import GAMES

KIND = frozenset("answer correction reveal timeout skip open abort exposure void".split())
META = "work split correction review resumed bridge automatic pilot first documented partner assessed pattern instant_mode".split()
INTS = "lag_days offset slot catalogue part choice step stage".split()
EVENT = re.compile(r"[a-f0-9]{24}-[1-9][0-9]{0,14}")
PATH = re.compile(r"[A-Za-z0-9_@.-]+(?:/[A-Za-z0-9_@.-]+)+")
LANG = ("en", "de", "lv", "und")


def default_profile():
    """Use a named save folder only. Never default to the working tree."""
    home = os.environ.get("APPDATA")
    if not home:
        raise ValueError("Provide --profile pointing at the copied AufstiegBRP folder.")
    return Path(home) / "AufstiegBRP"


def number(value, low=0, high=10**12):
    return type(value) in (float, int) and low <= value <= high and value == int(value)


def normalise(raw):
    """Return a projection, never untrusted metadata or free text."""
    if not isinstance(raw, dict) or type(raw.get("v")) is not int or raw["v"] != 1:
        return None
    item, event = raw.get("id"), raw.get("event")
    if not isinstance(item, str) or len(item) > 130 or not PATH.fullmatch(item):
        return None
    if ".." in item or "/sk-" in ("/" + item.lower()) or "github_pat" in item.lower():
        return None
    if not isinstance(event, str) or not EVENT.fullmatch(event):
        return None
    stamp = raw.get("timestamp")
    if not isinstance(stamp, str) or not re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", stamp):
        return None
    try:
        dt = datetime.fromisoformat(stamp)
        day = date.fromisoformat(raw["local_date"])
        if abs((day - dt.date()).days) > 1:
            return None
    except (ValueError, KeyError, TypeError):
        return None
    kind = raw.get("kind")
    if not isinstance(kind, str) or kind not in KIND or raw.get("language") not in LANG:
        return None
    for key in ("correct", "hints_used", "interrupted"):
        if key not in raw or (raw[key] is not None and type(raw[key]) is not bool):
            return None
    if type(raw["interrupted"]) is not bool:
        return None
    if kind in ("answer", "timeout", "correction") and raw["correct"] is None:
        return None
    if (kind in ("skip", "timeout", "reveal") and raw["correct"] is True
            or kind in ("void", "exposure", "abort", "open") and raw["correct"] is not None):
        return None
    if "ms" not in raw or (raw["ms"] is not None and not number(raw["ms"])):
        return None
    if "confidence" not in raw or raw["confidence"] not in (None, 25, 50, 75, 95):
        return None
    if raw["confidence"] is not None and kind != "answer":
        return None
    safe = {k: raw[k] for k in ("v", "id", "event", "timestamp", "local_date", "kind", "language",
                                "hints_used", "correct", "ms", "confidence", "interrupted")}
    if "game" in raw or "pressure" in raw:
        if (not isinstance(raw.get("game"), str) or raw["game"] not in GAMES
                or type(raw.get("pressure")) is not bool):
            return None
        safe.update(game=raw["game"], pressure=raw["pressure"])
    for k in META:
        if k in raw:
            if type(raw[k]) is not bool:
                return None
            safe[k] = raw[k]
    for k in INTS:
        if k in raw:
            if not number(raw[k], -100000, 100000):
                return None
            safe[k] = int(raw[k])
    if "display" in raw:
        if not number(raw["display"],1,10**15):
            return None
        safe["display"]=int(raw["display"])
    if kind == "void":
        if not isinstance(raw.get("voids"), str) or not EVENT.fullmatch(raw["voids"]):
            return None
        safe["voids"] = raw["voids"]
    return safe


def stream(folder):
    """Replay closed lines only, deduplicate retries, quarantine conflicts and apply retractions."""
    issues, events, blocked = Counter(), {}, set()
    for file in sorted(Path(folder).glob("answers-*.jsonl")):
        try:
            with file.open("rb") as f:
                for line in f:
                    if not line.endswith(b"\n"):
                        issues["incomplete_line"] += 1
                        continue
                    try:
                        row = normalise(json.loads(line))
                    except (ValueError, TypeError, RecursionError, OverflowError):
                        row = None
                    if row is None:
                        issues["invalid_line"] += 1
                        continue
                    key = row["event"]
                    if key in events:
                        if events[key] == row:
                            issues["duplicate"] += 1
                        else:
                            blocked.add(key)
                            issues["conflict"] += 1
                    else:
                        events[key] = row
        except OSError:
            issues["unreadable_segment"] += 1
    for key, row in events.items():
        if row["kind"] != "void" or key in blocked:
            continue
        target = row["voids"]
        other = events.get(target, {})
        prefix, serial = key.split("-")
        if (other.get("id") != row["id"] or other.get("correct") is not True
                or not other.get("automatic") or other.get("kind") != "answer"
                or target != f"{prefix}-{int(serial)-1}" or target in blocked):
            issues["invalid_retraction"] += 1
        else:
            issues["cancelled_hit"] += 1
            blocked.add(target)
    result = [r for key, r in events.items() if key not in blocked and r["kind"] != "void"]
    result.sort(key=lambda r: (r["timestamp"], r["event"].split("-")[0], int(r["event"].split("-")[1])))
    return result, issues


def read_save(profile):
    """Mirror the v1 game loader. The caller must project private data before output."""
    issues = Counter()
    for ext in ("json", "bak"):
        p = Path(profile) / ("stand." + ext)
        if not p.exists():
            continue
        try:
            data = json.loads(p.read_bytes())
            if (isinstance(data, dict) and number(data.get("version"), 1, 1)
                    and isinstance(data.get("marks"), dict)):
                if ext == "bak":
                    issues["using_backup"] += 1
                return data, issues
        except (OSError, ValueError, RecursionError, OverflowError):
            pass
        issues["invalid_save"] += 1
    issues["no_compatible_save"] += 1
    return {}, issues


def mapping(x):
    return x if isinstance(x, dict) else {}


def records(x):
    return (v for v in x if isinstance(v, dict)) if isinstance(x, list) else ()


def prior_exposures(save, bank, cut_day):
    """Legacy grades are leads only. Never impute hints, confidence, elapsed time or newness.

    Use the earliest journal day as a strict boundary. Missing times on the boundary
    are resolved by treating exposures absent from the log as potentially seen.
    Entries in historical save arrays remain intact, including personal notes.
    """
    prior = {}

    def add(key, day=None, miss=None):
        if key not in bank:
            return
        d = int(day) if number(day, 0, 100000) else -1
        if d > cut_day:
            return
        # A journalled entry on its first day is mirrored in history. Do not
        # let that mirror overwrite a definite, earlier encounter on this ID.
        if d == cut_day and key in prior and 0 <= prior[key][0] < cut_day:
            return
        if key in prior and d == prior[key][0] and miss is None:
            return
        if key not in prior or d >= prior[key][0]:
            prior[key] = (d, miss)
    # Story events have translated prose, but these phase IDs are stable.
    # Do not access the text a player entered, even to distinguish variants.
    reviews = Counter()
    for x in records(save.get("log")):
        try:
            d = (date.fromisoformat(x["datum"]) - date(1970,1,1)).days
        except (KeyError,ValueError,TypeError):
            continue
        if not isinstance(x.get("phase"),str):
            continue
        phase=x["phase"]
        stem="mission/"+str(x.get("id"))+"/"
        if phase=="Abruf":
            add(stem+("alt" if reviews[stem]%2 else "review"),d)
            reviews[stem]+=1
        else:
            part={"Vermutung":"intro","Übung":"guide","Transfer":"transfer"}.get(phase)
            if part:
                add(stem+part,d)
    practice=mapping(save.get("practice_review"))
    for x in records(practice.get("events")):
        if type(x.get("second")) is bool:
            add("practice/"+str(x.get("id"))+("/1" if x["second"] else "/0"),
                x.get("date"),x.get("result")=="miss")
    for topic,value in mapping(practice.get("items")).items():
        item=mapping(value)
        for part,field in enumerate(("first","changed")):
            if number(item.get(field)):
                add(f"practice/{topic}/{part}",item[field])
    grammar=mapping(save.get("grammar"))
    for skill,value in mapping(grammar.get("items")).items():
        item=mapping(value)
        last=item.get("last_practice")
        # A list of variants with no individual dates supports familiarity
        # only. Never assign them all to the final day for a recall test.
        if number(last) and last < cut_day and isinstance(item.get("seen"),list):
            for slot in item["seen"]:
                if number(slot):
                    add(f"edit/{skill}/{int(slot)}")
        for check in records(item.get("checks")):
            if number(check.get("which")):
                add(f"edit/{skill}/{int(check['which'])}", check.get("day"),check.get("hit") is False)
    for result in (*records(grammar.get("last")), *records(mapping(grammar.get("pending")).get("results"))):
        if number(result.get("which")):
            add(f"edit/{result.get('id')}/{int(result['which'])}",result.get("day"),result.get("hit") is False)
    for x in records(mapping(save.get("studio")).get("history")):
        if not x.get("follow"):
            name=str(x.get("id"))
            add(name if name.startswith('sheet/') else "math/"+name, x.get("date"), x.get("result") in ("miss", "shown"))
    for x in records(mapping(save.get("sprint")).get("history")):
        if number(x.get("variant")):
            key = "gate/" + str(x.get("id")) + "." + str(int(x["variant"]))
            add(key, x.get("date"), x.get("correct") is False or x.get("guess") is True)
    for lid, value in mapping(mapping(save.get("academy")).get("items")).items():
        item = mapping(value)
        for x in records([item.get("latest"), item.get("baseline"), *records(item.get("checks"))]):
            if number(x.get("slot"), 0, 4):
                add(f"ac/{lid}/{int(x['slot'])}", x.get("day"), x.get("hit") is False)
        if item.get("guided"):
            add(f"ac/{lid}/0")
        if "solo" in item:
            add(f"ac/{lid}/1", item.get("solo"))
    for series in mapping(save.get("checks")).values():
        for session in records(mapping(series).get("sessions")):
            for x in records(session.get("rows")):
                add("check/" + str(x.get("id")), session.get("day"), x.get("hit") is False)
        pending=mapping(mapping(series).get("pending"))
        for x in (*records(pending.get("rows")),mapping(pending.get("locked"))):
            if "id" in x:
                add("check/"+str(x["id"]),pending.get("started"))
    return prior
