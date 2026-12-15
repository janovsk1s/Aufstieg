"""Audit the local release. Does not read the user's progress."""
import argparse
import collections
import json
import re
from decimal import Decimal
from pathlib import Path
from tools.content.solutions import fixed_checks, business_models
from tools.coverage.registry import project,load,inventory,norm,digest,EQUIVALENTS
from tools.coverage.report import generate,csv_write

HERE=Path(__file__).parent
# Version 2.7.0. Issues are attached to a specific evaluated version, not all
# future questions at the same slot. Do not waive new findings via --write.
ISSUES={
    'ac/16/0':'EN solution turned the interval from 0 to 5 into [0.5].',
    'ac/24/4':'EN solution turned the interval from −5 to 0 into [−5.0].',
    'ac/40/3':'EN solution turned the binomial coefficient into C(5.2).',
    'ac/0/0':'German question needs consecutive integers to make the lower bound unique.',
    'ac/m9/3':'German question omits a vertical mast and an anchor level with its foot.',
    'ac/55/0':'Empfangen also begins with E and fits.',
    'ac/67/3':'Off-peak can also describe quiet periods.',
    'ac/73/3':'For me is a possible reading. Specify the requested form.',
    'ac/78/1':'Perspective also starts with p and is plausible.'}

def entries(base):
    # Captures DE/EN/other prompts, diagrams, options, explanations and hints.
    sources={str(p.relative_to(base).as_posix()):digest(json.dumps(load(p),sort_keys=True,ensure_ascii=False))
             for p in base.rglob('*.json') if not any(x.startswith('.') for x in p.relative_to(base).parts)
             and p.relative_to(base).parts[0] in ('academy','learning','aurora','sprint','arcade','i18n')}
    for name in ('ma','en','de','bw','more_ma','more_en','more_de','more_bw','praxis','stoff'):
        sources[name+'.json']=digest(json.dumps(load(base/(name+'.json')),sort_keys=True,ensure_ascii=False))
    return sources

def verify_shape(rows):
    errors=[]
    seen={}
    required=('source','subject','topic','format','role','difficulty','prompt','family','alignment')
    for k,r in rows.items():
        if k!=r['id'] or any(not r.get(field) for field in required):errors.append(k+' missing fields')
        if r['options'] is not None:
            clean=[' '.join(o.split()) for o in r['options']]
            if len(set(clean))!=len(clean) or '' in clean:errors.append(k+' repeated or empty option')
            if type(r['key']) is not int or not 0<=r['key']<len(clean):errors.append(k+' invalid choice')
        if r['alias'] and rows[r['alias']]['surface']!=r['surface']:errors.append(k+' alias mismatch')
        if r['role'] in ('example','lesson','template','open') or r['status']!='live' or r['alias']:continue
        if r['key'] is None:errors.append(k+' missing key')
        token=r['surface']
        if token in seen:errors.append(k+' duplicates '+seen[token])
        seen[token]=k
    return errors

def printed_value(label,language):
    # The current numeric labels use spaces for thousands, commas or points
    # for the decimal mark. Do not silently drop a second candidate value.
    text=label.replace("−","-").replace("€","")
    text=re.sub(r"(?<=[0-9])\s+(?=[0-9]{3}(?:[^0-9]|$))","",text)
    if language=="de":
        text=text.replace(",",".")
    elif "," in text:
        raise ValueError("ambiguous separator")
    values=re.findall(r"[-+]?[0-9]+(?:\.[0-9]+)?",text)
    if len(values)!=1:
        raise ValueError("expected one displayed value")
    return Decimal(values[0])


def numeric_options(gates,translations):
    issues=[]
    ranks={k:[0,0,0] for k in ("de","en")}
    for label,bank in gates.items():
        for i,row in enumerate(bank):
            if len(row)!=6:
                continue
            key=f"{label}.{i}"
            for lang in (("de","en") if label.startswith("ma") else ("de",)):
                current=row if lang=="de" else translations.get(key,[])
                try:
                    values=[printed_value(word,lang) for word in current[1:4]]
                    if len(set(values))!=3 or values[0]!=Decimal(str(row[5])):
                        raise ValueError("numeric key mismatch")
                    ranks[lang][sorted(values).index(values[0])]+=1
                except (ValueError,TypeError,AttributeError):
                    issues.append("printed options "+lang+" "+key)
    return issues,ranks


def verify_translations(base):
    errors=[]
    def read(name):return load(base/(name+'.json'))
    for lid,item in read('academy/practice').items():
        if 'de' not in item:continue
        if set(item)!=set(('de','en')):errors.append('missing language '+lid)
        for i,(de,en) in enumerate(zip(item['de'],item['en'],strict=True)):
            if de[1].replace(',','.')!=en[1].replace(',','.'):errors.append('translated key '+lid+'/'+str(i))
            if not all(s.strip() for s in en):errors.append('empty translation '+lid)
            if re.search(r'(?:\[[−+-]?\d+\.\d+\]|C\(\d+\.\d+\))',en[2]):errors.append('damaged notation ac/'+lid+'/'+str(i))
    gates=read('sprint/fragen')
    hints=read('sprint/irrwege')
    en=read('i18n/gates.en')
    for code,bank in gates.items():
        for i,item in enumerate(bank):
            k=f'{code}.{i}'
            if len(hints[k])!=2:errors.append('hints '+k)
            if len(set(item[1:4]))<3:errors.append('duplicate options '+k)
            if code.startswith('ma'):
                if len(en[k])<5 or len(set(en[k][1:4]))<3:errors.append('EN options '+k)
    for it in read('learning/math'):
        k=it['kind']
        for lang in ('de','en'):
            txt=it[lang]
            if any(not s.strip() for s in txt[:3]):errors.append('empty stem '+it['id'])
            if k in ('pick','two','pair'):
                n=4 if k=='pair' else 5
                if len(set(txt[3]))!=n or len(set(it['key']))!=(1 if k=='pick' else 2) or not all(0<=x<n for x in it['key']):
                    errors.append('desk options '+it['id'])
            elif k=='gaps':
                if any(len(set(opts))!=3 or not 0<=idx<3 for opts,idx in zip(txt[3],it['key'],strict=True)):
                    errors.append('desk gaps '+it['id'])
    if len(read('i18n/missions.en'))!=len(read('ma')) or set(read('i18n/practice.en'))!={k for k in read('praxis') if k.startswith('ma-')}:
        errors.append('missing translations')
    return errors

def retired_issues(base):
    now=load(base/'academy/practice.json')
    retired=load(HERE/'retired.json')
    if set(retired)!=set(ISSUES):return {'archive':'missing original notes'}
    bad={}
    for id,row in retired.items():
        _,lid,slot=id.split('/')
        current={lang:questions[int(slot)]for lang,questions in now[lid].items()}
        if row.get('disabled') is not True or row['previous']==current:
            bad[id]=ISSUES[id]
        elif any(q[1]!=current[lang][1] for lang,q in row['previous'].items()):
            bad[id]='key changed while repairing a wording issue'
    return bad


def frozen_audit():
    import csv
    path=HERE.parents[1]/'reports/brp/before/validation.csv'
    with path.open(encoding='utf-8-sig',newline='') as f:
        rows=list(csv.DictReader(f))
    issues={r['id']:r['finding'] for r in rows if r['finding']}
    if issues!=ISSUES or len(rows)!=3589:
        raise ValueError('baseline review changed')
    return dict(rows=len(rows),issues=issues,errors=['damaged notation '+k for k in issues
                if k in ('ac/16/0','ac/24/4','ac/40/3')])


def validate(base=None,out=None):
    base=base or project()
    rows=inventory(base)
    from tools.variants.__main__ import audit
    method,wrong=fixed_checks(rows,base)
    errors=verify_shape(rows)+verify_translations(base)
    from tools.duplicates.groups import audit as check_groups
    duplicates=check_groups(rows,base)
    from tools.open_items.audit import audit as check_open
    unkeyed = check_open(rows,base,out)
    from tools.calibration.bench import verify as check_scoring
    scoring=check_scoring()
    from tools.performance.contract import audit as check_games
    games=check_games(rows,method,base)
    printed,ranks=numeric_options(load(base/"sprint/fragen.json"),load(base/"i18n/gates.en.json"))
    errors+=printed
    try:
        audit(base)
    except ValueError as exc:
        errors.append(str(exc))
    errors += ['solution '+str(w) for w in wrong]
    errors += ['business model '+str(w) for w in business_models(load(base/'learning/cases.json'))]
    ledger=load(HERE/'reviewed.json')
    sources=entries(base)
    for f in sources.keys()|ledger.keys():
        if sources.get(f)!=ledger.get(f):errors.append('review changed content '+f)
    for k,r in rows.items():
        if (r['key'] is not None)!=(k in method):errors.append('unclassified key '+k)
    issues=retired_issues(base)
    errors+=['retired version or changed key '+k for k in issues]
    if out:
        generate(out,base)
        csv_write(out/'validation.csv',[
            dict(id=k,subject=r['subject'],method=method.get(k,'ungraded or procedural'),
                 duplicate_of=r['equivalent'] if r['equivalent']!=k else '',finding=issues.get(k,''))
            for k,r in rows.items()])
    return dict(rows=len(rows),scoring=scoring,games=games,non_keyed=unkeyed,canonical=duplicates,fixed=len(method),numeric_key_ranks=ranks,aliases=sum(bool(r['alias'])for r in rows.values()),
                rephrasings=len(EQUIVALENTS),methods=dict(collections.Counter(v.split(' as ')[0] for v in method.values())),
                issues=issues,errors=errors)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path)
    parser.add_argument('--audit-baseline',action='store_true',help='check for exactly the three known 2.7.0 notation errors')
    args=parser.parse_args()
    result=frozen_audit() if args.audit_baseline else validate(out=args.out)
    print(json.dumps(result,ensure_ascii=False,indent=2))
    expected=['damaged notation ac/'+x for x in ('16/0','24/4','40/3')] if args.audit_baseline else []
    if sorted(result['errors'])!=sorted(expected):raise SystemExit(1)

if __name__=='__main__':main()
