"""One command. No automatic files or network requests."""
import argparse
import json
from pathlib import Path
import sys
from .reader import default_profile
from .report import build, describe


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile",type=Path,help="Folder containing stand.json and brp-evidence-v1")
    group=parser.add_mutually_exclusive_group()
    group.add_argument("--full",action="store_true",help="Include every competence")
    group.add_argument("--json",action="store_true",help="Machine-readable aggregate measures")
    parser.add_argument("--weeks",type=Path,help="Refresh the separate FLUX focus snapshot in this directory")
    args=parser.parse_args()
    try:
        folder=args.profile or default_profile()
    except ValueError as exc:
        parser.error(str(exc))
    if not folder.is_dir():
        parser.error("Cannot find the profile directory. Check --profile before using this result.")
    report=build(folder)
    if args.weeks:
        from .weekly import write_snapshot
        from .print_weeks import refresh
        try:
            write_snapshot(report,args.weeks)
            printed=refresh(report["weekly"],args.weeks)
        except (OSError,ValueError,ImportError):
            parser.error("Cannot refresh sheets. Close open PDFs and check the folder. Progress was not modified.")
        if not printed:
            print("Updated in-game priorities. PDF generation unavailable. Check the printed date before use.",file=sys.stderr)
    if hasattr(sys.stdout,"reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    print(json.dumps(report,indent=2,ensure_ascii=False,allow_nan=False) if args.json else describe(report,args.full))


if __name__=="__main__":
    main()
