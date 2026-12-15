"""An untouched third paper, evaluated with the 411f4b9 topic choices only."""
from tools.coverage.report import FORMATS, csv_write

# January 2026 BRP. Hand-coded in task order using the A and P compilations.
# As in the primary sample, the dominant topic and required response decide.
JANUARY=[
    "19s 14o 31s 37s",
    "10o 35s 39o 39o",
    "36o 13o 40o",
    "35p 10o 17o",
    "41s 41o 41m 15o",
    "11o 11s 4o 19o 4o 31g",
    "46o 46o 46m 46o 42d 42s 42s",
    "44o 17d 48o 17s 44s 49o 19o",
    "44o 43p 43d 43g",
]
# A quality check identified that the original systems family had only two
# unknowns. No retrospective credit, even when a later repair is available.
FROZEN={(cat,'open') for cat in (4,17,21,22,35,40,41,43,46,50)} | {(21,'short')}


def holdout(rows):
    by_type={}
    added=set()
    for r in rows.values():
        key=(r['catalogue'],r['format'])
        if r['status']!='live':
            continue
        if r['id'].startswith('math/'):
            by_type.setdefault(key,[]).append(r['id'])
        if r['id'].startswith('paper-drill/') and key in FROZEN:
            added.add(key)
    out=[]
    for i,group in enumerate(JANUARY,1):
        for j,token in enumerate(group.split(),1):
            cat,fmt=int(token[:-1]),FORMATS[token[-1]]
            key=cat,fmt
            before=bool(by_type.get(key))
            out.append(dict(unit=f'2026-01/{i}/{j}',component='A' if i<=6 else 'P',
                            catalogue=cat,format=fmt,before=before,
                            frozen=before or key in added))
    return out


def write(out,rows):
    data=holdout(rows)
    csv_write(out/'holdout.csv',data)
    return {field:sum(item[field] for item in data) for field in ('before','frozen')}
