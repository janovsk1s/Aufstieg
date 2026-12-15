import argparse
import json
from pathlib import Path
import sys
from .analysis import summarise
from tools.readiness.reader import default_profile
from tools.readiness.report import dataset


def main():
    parser=argparse.ArgumentParser(description="Personal item diagnostics from local evidence.")
    parser.add_argument("--profile",type=Path)
    parser.add_argument("--json",action="store_true")
    parser.add_argument("--all",action="store_true",help="Include sparse or unflagged items")
    args=parser.parse_args()
    try:
        folder=args.profile or default_profile()
    except ValueError as exc:
        parser.error(str(exc))
    if not folder.is_dir():
        parser.error("Cannot find profile directory.")
    _,_,trials,_,issues=dataset(folder)
    report=summarise(trials)
    if hasattr(sys.stdout,"reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    if args.json:
        print(json.dumps({"items":report,"diagnostics":issues},ensure_ascii=False,indent=2,allow_nan=False))
        return
    print(f"FLUX | {len(report)} logged BRP items · one learner · exploratory only")
    count=0
    for key,r in report.items():
        flags=r["flags"]
        if not args.all and (not flags or flags==["too little evidence"]):
            continue
        count+=1
        n=r["daily"]["n"]
        p=r["difficulty_pct"]
        difficulty=f"{p}% missed" if n else "—"
        assoc=r["item_rest_r"] if r["item_rest_r"] is not None else "—"
        print(f"{key} · {r['topic']} · {difficulty} on {n} days · item/rest {assoc} · "+", ".join(flags))
    if not count:
        print("No actionable item flags. Insufficient data cannot clear a question.")
    if issues:
        print("Log notes", dict(issues))


if __name__=="__main__":
    main()
