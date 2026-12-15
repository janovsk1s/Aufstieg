"""Compile or verify the local crosswalk. Does not read answer data."""
import argparse
import json
from .groups import verify, manifest, audit
from tools.coverage.registry import inventory, project


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write',action='store_true',help='Compile only the bundled crosswalk')
    args=parser.parse_args()
    base=project()
    bank=inventory(base)
    if args.write:
        verify(bank)
        target=base/'learning/canonical.json'
        target.write_text(json.dumps(manifest(bank),ensure_ascii=False,indent=2)+'\n','utf8',newline='\n')
    print(json.dumps(audit(bank,base)))


if __name__=='__main__':
    main()
