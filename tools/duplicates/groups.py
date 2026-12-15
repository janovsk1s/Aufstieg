"""Resolve, check and group historical surface IDs without rewriting a save."""
from collections import defaultdict
from fractions import Fraction
import math
import re

# First ID is canonical. These pairs differ in language, story, units, response
# type or option order. Preserve the actual presentation for scoring and audit.
REVIEW = [
    ('ac/7/1','gate/ma29.1',2**-3,'negative exponent, decimal or fraction'),
    ('ac/29/0','mission/ma10/guide',(3**2-1**2)/2,'average speed between the same endpoints'),
    ('ac/44/2','mission/ma19/review',5/.5,'sine rule, opposite a right angle'),
    ('ac/44/4','mission/ma19/alt',round(math.sqrt(108),2),'cosine rule, same lengths in different units'),
    ('ac/65/0','gate/de10.0',270-248,'minimum word count deficit'),
    ('mission/bw8/intro','gate/bw8.0',2400/4,'annual linear depreciation'),
    ('mission/ma5/transfer','gate/ma5.5',(3+math.sqrt(25))/2,'positive zero of the same quadratic'),
    ('mission/ma18/intro','gate/ma18.0',math.hypot(3,4),'perpendicular trip legs'),
    ('mission/ma22/intro','gate/ma22.4',10*math.log10(100),'log ratio in decibels'),
    ('mission/ma29/guide','gate/ma29.3',27**(-2/3),'negative rational exponent'),
]
EQUIVALENTS=[(a,b) for a,b,_,_ in REVIEW]


def merged(rows, links):
    """Directed links preserve released IDs. Never choose by a wording hash."""
    parent={}
    for canonical, variant in links:
        if variant not in rows or canonical not in rows:
            raise ValueError(f'unknown item reference {variant}')
        if rows[canonical]['subject']!=rows[variant]['subject']:
            raise ValueError('cross-subject merge '+variant)
        if variant in parent and parent[variant]!=canonical:
            raise ValueError('conflicting canonical ID '+variant)
        parent[variant]=canonical
    roots={}
    for key in rows:
        path=set()
        root=key
        while root in parent:
            if root in path:
                raise ValueError('cycle in canonical IDs '+root)
            path.add(root)
            root=parent[root]
        roots[key]=root
    return roots


def resolve(rows):
    links=[(r['alias'],k)for k,r in rows.items() if r['alias']]
    roots=merged(rows,links+EQUIVALENTS)
    for k,r in rows.items():
        r['equivalent']=roots[k]
    return rows


def groups(rows):
    """Dictionary keyed by canonical ID, including any singleton."""
    index=defaultdict(list)
    for k,r in rows.items():
        index[r['equivalent']].append(k)
    return {root:[root]+sorted(v for v in group if v!=root)
            for root,group in sorted(index.items())}


def manifest(rows):
    return {root:ids for root,ids in groups(rows).items() if len(ids)>1}


def projected(prior, bank):
    """Convert v1 historical exposure hints to one conservative row per item.

    Do this after unambiguous same-source mirrors of the journal are removed.
    It is a read projection only. Unknown dates remain evidence of familiarity.
    """
    out={}
    for key, (stamp,miss) in prior.items():
        root=bank[key]['equivalent']
        if root not in out or stamp>out[root][0]:
            out[root]=stamp,miss
        elif stamp==out[root][0]:
            last=out[root][1]
            out[root]=(stamp,True if True in (last,miss) else False if False in (last,miss) else None)
    return out


def answer(row):
    key=row['key']
    if row['options']:
        key=row['options'][key]
    if isinstance(key,list):
        key=key[0]
    value=str(key).replace(',','.').replace('−','-')
    number=re.fullmatch(r'(?:Etwa )?(-?\d+(?:[./]\d+)?)(?: (?:km/h|m|km|€|dB))?',value)
    if not number:
        raise ValueError('inspect numerical equivalence '+row['id'])
    return float(Fraction(number[1]))


def verify(rows):
    """Regenerate exact matches, then validate the reviewed semantic links."""
    signatures=defaultdict(list)
    issues=[]
    for k,v in rows.items():
        if v['status']!='live' or v['role'] in ('lesson','example','template'):
            continue
        signatures[v['surface']].append(k)
        if v['alias']:
            other=rows[v['alias']]
            if v['surface']!=other['surface'] or (v['key'] is not None and v['key']!=other['key']):
                issues.append('source or answer mismatch '+k)
        root=rows.get(v['equivalent'])
        if not root or root['id']!=root['equivalent'] or root['status']!='live':
            issues.append('missing live root '+k)
    for ids in signatures.values():
        if len({rows[k]['equivalent'] for k in ids})>1:
            issues.append('unresolved identical prompt '+' '.join(ids))
    for root,variant,expected,why in REVIEW:
        for id in (root,variant):
            if (rows[id]['equivalent']!=root or not math.isclose(answer(rows[id]),expected,abs_tol=1e-8)):
                issues.append(f'inconsistent {why} in {id}')
    if issues:
        raise ValueError(' | '.join(issues))
    return dict(records=len(rows),items=len(groups(rows)),shared=len(manifest(rows)),
                links=sum(len(v)-1 for v in manifest(rows).values()),
                exact=sum(len(v)-1 for v in signatures.values()),reviewed=len(REVIEW),unresolved=0)


def audit(rows, base):
    from tools.coverage.registry import load
    counts=verify(rows)
    if load(base/'learning/canonical.json')!=manifest(rows):
        raise ValueError('game canonical index out of sync')
    return counts
