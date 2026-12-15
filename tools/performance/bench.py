"""Measure submitted frames and dispatched events. See README for limits."""
import argparse
import csv
import json
import math
import os
from pathlib import Path
import re
import statistics
import subprocess
import sys
import time

CASES = ("ring relay blitz sprint sprint_gate aurora aurora_input press radio grammar "
         "latvian post market shop dispatch signals route decisions flux endless daily long_run aurora_hunt").split()
FIELDS = ["case", "runs", "crash_free", "clean", "frames", "p50_ms", "p95_ms", "p99_ms",
          "over_budget_pct", "inputs", "received", "cpu_p50_ms", "cpu_p95_ms",
          "dispatch_p50_ms", "dispatch_p95_ms", "dispatch_p99_ms", "load_ms", "issues"]
ENV = ("width", "height", "msaa", "scale", "gpu", "cap", "vsync", "engine", "hz")


def quantile(values, p):
    if not values:
        return None
    samples = sorted(values)
    return round(samples[max(0, math.ceil(len(samples) * p) - 1)], 3)


def summarize(name, traces):
    if not traces:
        raise ValueError("need at least one requested run")
    profiles = set()
    faults, good = [], []
    for row in traces:
        if not row:
            faults.append("missing trace")
            continue
        meta = row["meta"]
        if meta["name"] != name or meta["record"]:
            raise ValueError("capture, or mixed games")
        profiles.add((*[meta[k] for k in ENV], meta.get("no_focus", False),
                      meta.get("active_only", False)))
        for field in ("cpu", "submitted", "frames"):
            if not all(math.isfinite(x) and x >= 0 for x in row[field]):
                raise ValueError("invalid duration")
        if len(row["cpu"]) != len(row["submitted"]) or len(row["cpu"]) > row["attempts"]:
            raise ValueError("unmatched inputs")
        faults.extend(row["problems"])
        if row.get("crashed"):
            faults.append("process failed")
            continue
        if not row["frames"]:
            faults.append("no frames")
        if not row["attempts"] or row["attempts"] != len(row["cpu"]):
            faults.append("absent or lost input")
        good.append(row)
    if len(profiles) > 1:
        raise ValueError("mixed rendering configurations")
    frames = [n for row in good for n in row["frames"]]
    submit = [n for row in good for n in row["submitted"]]
    cpu = [n for row in good for n in row["cpu"]]
    cap = good[0]["meta"]["cap"] if good else 0
    clean = sum(bool(t["frames"] and t["attempts"] and t["attempts"] == len(t["cpu"])
                     and not t["problems"]) for t in good)
    result = [name, len(traces), len(good), clean, len(frames),
              *[quantile(frames, p) for p in (.5, .95, .99)],
              round(100 * sum(x > 1000 / cap for x in frames) / len(frames), 2)
              if frames and cap else None,
              sum(row["attempts"] for row in good), len(submit),
              quantile(cpu, .5), quantile(cpu, .95),
              *[quantile(submit, p) for p in (.5, .95, .99)],
              round(statistics.median(r["load_ms"] for r in good), 3) if good else None,
              " | ".join(sorted(set(faults)))]
    return dict(zip(FIELDS, result, strict=True))


def isolated(project):
    project = Path(project).resolve()
    cfg = (project / "project.godot").read_text(encoding="utf-8-sig")
    if not (project.name == "Aufstieg-Spielprojekt" and project.parent.name == "outputs"
            and re.search(r'^config/custom_user_dir_name="FluxAudit_\w+"$', cfg, re.M)):
        raise ValueError("refusing non-isolated project")
    if not (project / "tests" / "bench_scene.gd").is_file():
        raise ValueError("missing Godot harness in isolated project")
    return project


def run_one(args, name, number, home):
    home.mkdir(parents=True, exist_ok=True)
    trace = home / "trace.json"
    if trace.exists():
        raise FileExistsError(f"Choose a fresh --index to keep earlier traces. {trace}")
    period = args.signal_period if name == "signals" and args.signal_period else args.period
    command = [str(args.godot), "--path", str(args.project), "--position", "-32000,-32000",
               "--resolution", args.size, "--borderless", "--audio-driver", "Dummy",
               "--disable-vsync", "--max-fps", str(args.cap),
               "--script", "res://tests/bench_scene.gd", "--", "--testlauf",
               "--aa=" + str(args.aa), "--rate=" + str(0 if args.stock else args.cap), "--size=" + args.size,
               "--scene=" + name, "--period=" + str(period), "--index=" + str(number)]
    if args.vsync:
        command.remove("--disable-vsync")
    if args.record:
        command.append("--record")
    if args.no_focus:
        command.append("--no-focus")
    kwargs = {}
    if os.name == "nt":
        si = subprocess.STARTUPINFO()
        si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        si.wShowWindow = 0
        kwargs.update(creationflags=subprocess.CREATE_NO_WINDOW, startupinfo=si)
    start = time.monotonic()
    try:
        comp = subprocess.run(command, timeout=period * 4 + 30,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **kwargs)
        code, output = comp.returncode, comp.stdout
    except subprocess.TimeoutExpired as e:
        code, output = -1, (e.stdout or b"") + b"\nTimeout"
    log = output.decode("utf8", "replace")
    (home / "run.log").write_text(log, encoding="utf8")
    row = json.loads(trace.read_text("utf8")) if trace.exists() else None
    if row:
        row["crashed"] = code != 0 and not (code == 1 and row["problems"])
        if "SCRIPT ERROR:" in log or "ERROR:" in log:
            row["problems"].append("engine error")
        if str(row["meta"]["width"]) + "x" + str(row["meta"]["height"]) != args.size:
            row["problems"].append("resolution")
        if not args.stock and row["meta"]["cap"] != args.cap:
            row["problems"].append("different cap")
        if row["meta"]["msaa"] != args.aa or bool(row["meta"]["vsync"]) != args.vsync:
            row["problems"].append("different MSAA or sync")
        if args.no_focus and row["meta"].get("no_focus") is not True:
            row["problems"].append("focus mode not honoured")
        if args.record and row["clip"] < 2:
            row["problems"].append("no clip")
        row["wall_seconds"] = round(time.monotonic() - start, 3)
        trace.write_text(json.dumps(row), "utf8")
        print(name, number, len(row["frames"]), "frames", len(row["cpu"]), "/",
              row["attempts"], "inputs", row["problems"], flush=True)
    else:
        print(name, number, "missing trace", code, log[-500:], flush=True)
    return row


def save_report(directory, rows):
    directory.parent.mkdir(parents=True, exist_ok=True)
    with directory.open("w", newline="", encoding="utf8") as out:
        writer = csv.DictWriter(out, fieldnames=FIELDS, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", required=True, type=isolated)
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--cases", nargs="+", choices=CASES, default=CASES)
    parser.add_argument("--index", type=int, default=1)
    parser.add_argument("--rounds", type=int, default=1)
    parser.add_argument("--period", type=float, default=5.0)
    parser.add_argument("--signal-period", type=float, help="longer reaction time sampling")
    parser.add_argument("--cap", type=int, default=239)
    parser.add_argument("--size", default="3840x2160")
    parser.add_argument("--stock", action="store_true", help="use built-in frame cap")
    parser.add_argument("--aa", type=int, choices=range(4), default=3, help="0 off, 1 2x, 2 4x, 3 8x")
    parser.add_argument("--vsync", action="store_true", help="keep project VSync setting")
    parser.add_argument("--record", action="store_true")
    parser.add_argument("--no-focus", action="store_true", help="request a background test window that cannot take focus")
    parser.add_argument("--read", action="store_true", help="summarize earlier timing runs")
    parser.add_argument("--csv", type=Path)
    args = parser.parse_args()
    if not args.read and not args.godot:
        parser.error("--godot required to run tests")
    if args.signal_period is not None and not .55 <= args.signal_period <= 45:
        parser.error("check signal period")
    if args.rounds < 1 or args.index < 0 or not .55 <= args.period <= 45 or args.cap <= 0:
        parser.error("check duration, start index, rounds and cap")
    base = args.project.parent.parent / "work" / "bench"
    failures = 0
    buckets = {case: [] for case in args.cases}
    for n in range(args.index, args.index + args.rounds):
        for name in buckets:
            home = base / f"{name}-{n}"
            if args.read:
                p = home / "trace.json"
                row = json.loads(p.read_text("utf8")) if p.exists() else None
            else:
                row = run_one(args, name, n, home)
            failures += int(not row or row.get("crashed") or bool(row["problems"]))
            buckets[name].append(row)
    if not args.record:
        rows = [summarize(name, traces) for name, traces in buckets.items()]
        save_report(args.csv or base / f"report-{args.index}.csv", rows)
        failures += int(any(r["clean"] < r["runs"] for r in rows))
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
