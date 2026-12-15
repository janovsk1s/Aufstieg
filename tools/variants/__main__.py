"""Regenerate the deterministic teaching cases explicitly. Never touch study data."""
import argparse
import json
from .bank import generate
from .sheets import generate as generate_pages
from .proofs import audit_pages
from .verify import verified
from tools.coverage.registry import project, load


def audit(base):
    items=load(base/'learning/paper_cases.json')
    result=verified(items)
    if items!=generate():
        raise ValueError('case file differs from reviewed generator')
    return result


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write',action='store_true',help='Replace bundled case bank after verification')
    args=parser.parse_args()
    base=project()
    if args.write:
        pages=generate_pages()
        audit_pages(pages)
        (base/'learning/paper_work.json').write_text(
            '[\n'+',\n'.join(json.dumps(p,ensure_ascii=False,separators=(',',':')) for p in pages)+'\n]\n',
            encoding='utf8',newline='\n')
        items=generate()
        verified(items)
        (base/'learning/paper_cases.json').write_text(
            json.dumps(items,ensure_ascii=False,indent=2)+'\n',encoding='utf-8',newline='\n')
    print(len(audit(base)), 'maths cases independently recomputed')
    pages=load(base/'learning/paper_work.json')
    print(len(pages),'paper tasks,',len(audit_pages(pages)),'numerical or choice results checked')


if __name__=='__main__':
    main()
