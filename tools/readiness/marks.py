"""Transcriptions, not automatic marking of external papers."""
from collections import Counter
from tools.coverage.report import PAPERS, FORMATS
from tools.coverage.holdout import JANUARY
from tools.coverage.curriculum import MAP
from tools.coverage.registry import project, load

# Additional marking grids for mocks only. These primary-topic judgements
# do not change the frozen exam sample or supply new practice material.
BASELINE={
    "2024-05": ['13o 13o 39s 39o', '17o 17o 4p 41d 41d', '29o 1o 41s 40o 11p', '37o 10d', '12o 22s 15o 22p', '26o 29o 29g 21m', '4o 42s 42s 46o 46o 46o', '42s 42d 49o 49o 44o 44m 44d', '43s 43d 43o 43d 43p'],
    "2024-09": ['12o 12o 13o 21m', '17o 10o 11s 4o', '37p 40m 40o 39s 39o', '29p 2s 4o 19o 19o', '31o 29p 32s', '22o 15o 41p', '42s 38o 42d 39m 50s 50o', '44d 44o 43d 43o 43o 43p', '49o 49o 46s 46o 46s 11p'],
    "2025-01": ['37s 36d 41o 41o', '21p 13o 35o 31o 24o', '17o 10o 40m', '4o 29p 17o 17o', '2o 19o 9o 35o 37m', '22o 15o 1s', '42s 42s 42o 46o 46o 46o 38o 50o', '44m 44o 44o 49o 49d 49o', '43d 43o 43s 43p'],
    "2025-05": ['41s 41o 41o', '12o 39s 39o 17p 17o', '19o 19p 30o 31o 35o', '37d 31p 22o 15o', '22o 23o 22o 2o', '10o 17o 11m', '42d 42s 42s 49o 4o 39o 50o', '43o 43p 43o 43m 44o 44o', '46o 46o 46s 42o 44o'],
    "2025-09": ['39s 39o 40o 40g', '21s 35o 4s', '19g 7s 29o 31s', '13o 27d 17p 2o', '19o 19o 4o 1s 22o', '37d 22o 29p 16o', '46o 46o 46o 50s 50o', '49o 49o 42s 42s 42s 36o 4o', '44o 44d 44o 43s 43d 43o'],
}
TOPICS={**BASELINE,**PAPERS,"2026-01":JANUARY}
LAYOUT=load(project()/"learning/math_marks.json")


def reconcile(term,rows,total):
    if (term not in LAYOUT or not isinstance(rows,list) or len(rows)!=9
            or not all(isinstance(s,str) for s in rows)):
        return None
    marks=[]
    for i,(group,labels,values) in enumerate(zip(TOPICS[term],LAYOUT[term],rows,strict=True),1):
        if len(values)!=len(labels.split()):
            return None
        for tag,code,value in zip(group.split(),labels.split(),values,strict=True):
            if value not in ('0','1','H','D') or (value=='H' and not code.endswith('*')):
                return None
            cat=int(tag[:-1])
            credit=1 if value=='1' else .5 if value=='H' else 0
            marks.append(dict(component='A' if i<=6 else 'P',id=str(i)+code.rstrip('*'),
                              catalogue=cat,competence=MAP[cat],form=FORMATS[tag[-1]],credit=credit,
                              documentation=value=='D'))
    earned=sum(m['credit'] for m in marks)
    if len(marks)!=42 or total!=earned:
        return None
    a=sum(m['credit'] for m in marks[:24])
    return dict(a=a,p=earned-a,documentation=sum(m['documentation'] for m in marks),items=marks)


def gaps(records):
    """Prioritise lost points on latest complete paper without imputing other scores."""
    last=next((x for x in reversed(records) if 'breakdown' in x),None)
    if not last:
        return []
    misses=Counter()
    for m in last['breakdown']['items']:
        if m['credit']<1:
            misses[m['catalogue']]+=1-m['credit']
    return [dict(catalogue=k,points=count,term=last['term']) for k,count in misses.most_common()]


def competence_marks(records):
    """Each reconciled point belongs to one primary maths descriptor."""
    result={}
    for record in records:
        if 'breakdown' not in record:
            continue
        reviewed=record["review"]=="second reader attested"
        for item in record["breakdown"]["items"]:
            totals=result.setdefault(item["competence"],dict(credit=0,possible=0,checked_credit=0,checked_possible=0))
            totals["credit"]+=item["credit"]
            totals["possible"]+=1
            if reviewed:
                totals["checked_credit"]+=item["credit"]
                totals["checked_possible"]+=1
    return result
