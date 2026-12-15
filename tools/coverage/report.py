"""Generate catalogue, curriculum and sampled exam-opportunity views offline."""
import argparse
from collections import Counter, defaultdict
from pathlib import Path
import csv
import json
from tools.coverage.registry import inventory, project, load
from tools.coverage.curriculum import SKILLS, MAP

# Hand-coded from prompt and marking guide in order. One token per instruction.
# Integer = stoff index, suffix = format. See sources.md for attribution.
PAPERS={
 '2026-05':[
    '22d 15o 32m 22o 22o','40o 40o 39s 39m','35s 21s 31o 4o',
    '17o 3p 19d','37o 37p 13o 37g','19p 35o 19s 10o',
    '46o 46o 46o 42s 42d 41o 41o','47o 4o 2o 42m','17o 43s 43p 44s 44o 49s 14o'],
 '2026-09':[
    '13o 21o 21s 35p','35o 29d 41s 41o','1s 4o 22p 22g',
    '38o 40o 29p 29o 19o','21s 32p 13o','17o 17o 37m 37s',
    '43d 43o 43o 43s','39s 50s 50o 42s 42o 42m 49s 49g','2o 46o 46o 46m 17o 17d']}
FORMATS=dict(o='open',s='short',d='plot',p='pick',m='pair',g='gaps',t='two')
GENRES={'2026-05':[62,58,61,59,57,59],'2026-09':[62,63,61,59,57,63]}

def opportunities(rows,base=None):
    """No credit for mere log capacity. Eligible material must support a live drill."""
    base=base or project()
    live=[v for v in rows.values() if v['status']=='live']
    exam=(base/'exam.gd').read_text('utf8')
    oral=(base/'learning/oral.gd').read_text('utf8')
    quality={r['id']:len(r['article'].split())>=100 and len(r['values'])>=2 and len(r['questions'])>=3 for r in load(base/'learning/speaking.json')}
    talks=[r for r in live if r['id'].startswith('talk/') and quality[r['id'].split('/')[1]]]
    written={f"write/{p['id']}/{i}" for p in load(base/'learning/writing.json') for i,t in enumerate(p['tasks'])
             if t['words']>=270 and t['body'].strip() and t['instructions'] and sum(x['words'] for x in p['tasks'])==900}
    def subset(prefix,cat=None,fmt=None):
        return [r['id'] for r in live if r['id'].startswith(prefix) and (cat is None or cat==r['catalogue']) and (fmt is None or fmt==r['format'])]
    out=[]
    def expect(area,component,unit,weight,cat,fmt,matches):
        out.append(dict(subject=area,component=component,unit=unit,weight=weight,catalogue=cat,format=fmt,
                        covered=bool(matches),item_ids=' '.join(matches)))
    for date,groups in PAPERS.items():
        for i,group in enumerate(groups,1):
            for k,token in enumerate(group.split(),1):
                cat,fmt=int(token[:-1]),FORMATS[token[-1]]
                matches=subset(('math/','paper-drill/','sheet/'),cat,fmt)
                expect('ma','A' if i<=6 else 'P',f'{date}/{i}/{k}',.5/42,cat,fmt,matches)
    for date,types in GENRES.items():
        for k,cat in enumerate(types,1):
            matches=[i for i in subset('write/',cat) if i in written]
            expect('de','written',date+'/'+str(k),.5/12,cat,'writing',matches)
    # Discussion uses real written work. A presentation needs an actual new source
    # brief. The 2.7 timer tells the partner to bring one, without supplying it.
    partner='hall_input(r,"evidence"' in exam and 'H_CHECK' in exam
    packages={p['id']:p['title'] for p in load(base/'learning/writing.json')}
    supplied=[]
    for r in load(base/'learning/german_presentations.json'):
        stem='presentation/de/'+r['id']
        if (packages.get(r['id'])==r['topic'] and len(r['body'].split())>=140
                and len(set(r['prompts']))==len(set(r['questions']))==3
                and stem in subset('presentation/de/') and len(subset(stem+'/'))==3):
            supplied.append(stem)
    oral_ready=partner and 'GermanOral.prepare' in exam and len(set(supplied))==len(packages)
    expect('de','oral','new presentation',.25,66,'speaking',supplied if oral_ready else [])
    expect('de','oral','defend own writing',.25,66,'speaking',subset('hall/DM/') if partner else [])
    for i in range(10):
        cat=i+67
        matches=[r['id'] for r in talks if r['catalogue']==cat]
        follow=subset('follow/',cat)
        can_log='toggle_partner' in oral and 'select_focus' in oral
        expect('en','monologue',str(i+1),.05,cat,'speaking',matches)
        expect('en','interaction',str(i+1),.05,cat,'speaking',follow if len(follow)>=3 and matches and can_log else [])
    project_task=load(base/'learning/project_task.json')
    project_review=(base/'learning/project_review.gd').read_text('utf8')
    available=(len(project_task['brief'])==6 and len(project_task['checks'])==3
               and all(len(step)==2 and len(step[1])>=60 for step in project_task['brief']+project_task['checks'])
               and 'ProjectCheck.brief.bind' in exam and 'ProjectCheck.open.bind' in exam
               and 'Project.supports(r)' in (base/'learning/mock_evidence.gd').read_text('utf8')
               and 'project/full/'+project_task['id'] in project_review)
    expect('bw','written','real company project',.2,80,'project',subset('project/full/') if available else [])
    expect('bw','presentation','present own work',.2,82,'speaking',subset('hall/BP/') if partner and '360' in exam else [])
    for cat in range(84,93):
        pairs=subset('case/',cat)
        matches=[a for a in pairs if a.endswith('/0') and a[:-1]+'1' in pairs]
        expect('bw','oral',str(cat-83),.6/9,cat,'speaking',matches)
    return out

def scores(units):
    out={}
    for area in ('ma','de','en','bw'):
        scope=[v for v in units if v['subject']==area]
        if abs(sum(v['weight'] for v in scope)-1)>1e-8:raise ValueError('bad weights '+area)
        out[area]=round(100*sum(v['weight'] for v in scope if v['covered']),2)
    return out

def csv_write(path,rows):
    rows=list(rows)
    with path.open('w',encoding='utf-8-sig',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)

def generate(directory,base=None):
    base=base or project()
    rows=inventory(base)
    units=opportunities(rows,base)
    directory.mkdir(exist_ok=True,parents=True)
    public=[]
    for r in rows.values():
        out={k:v for k,v in r.items() if k not in ('key','prompt','options','surface')}
        out['competences']=' '.join(out['competences'])
        out['checkable']=r['key'] is not None
        public.append(out)
    csv_write(directory/'inventory.csv',public)
    from tools.duplicates.groups import groups
    index_by_root=groups(rows)
    def unique(keys):
        return list(dict.fromkeys(rows[k]['equivalent'] for k in keys))
    csv_write(directory/'canonical.csv',[
        dict(id=key,subject=rows[key]['subject'],status=rows[key]['status'],
             variant_count=len(ids),variants=' '.join(ids),
             formats=' '.join(sorted({rows[k]['format'] for k in ids})),
             competences=' '.join(sorted({c for k in ids for c in rows[k]['competences']})),
             any_key=any(rows[k]['key'] is not None for k in ids))
        for key,ids in index_by_root.items()])
    from tools.coverage.activities import activities
    csv_write(directory/'activities.csv',activities(rows,base).values())
    for u in units:
        u['target']=MAP[u['catalogue']]
        u['weight_pct']=round(u['weight']*100,4)
        u['gap']='' if u['covered'] else 'missing '+u['format']
    csv_write(directory/'exam.csv',units)
    csv_write(directory/'overlap.csv',[dict(item=k,same_problem=r['equivalent'],relationship='opening replay' if r['alias'] else 'same calculation')
             for k,r in rows.items() if r['equivalent']!=k])
    index=[]
    for code,title in SKILLS.items():
        items=[r for r in rows.values() if code in r['competences'] and r['status']=='live']
        lessons=[r['id'] for r in items if r['role']=='lesson']
        tasks=[r['id'] for r in items if r['role'] not in ('lesson','example','template') and not r['alias']]
        direct=[k for k in tasks if rows[k]['alignment'] in ('target','ungraded')]
        checkable=[k for k in direct if rows[k]['key'] is not None]
        tasks,direct,checkable=map(unique,(tasks,direct,checkable))
        status='mapped practice' if direct else 'precursor only' if tasks else 'reference only' if items else 'gap'
        index.append(dict(code=code,skill=title,status=status,lessons=' '.join(lessons),items=' '.join(tasks),
                          direct_items=' '.join(direct),n=len(tasks),direct=len(direct),direct_keyed=len(checkable)))
    csv_write(directory/'competences.csv',index)
    itemmap=[]
    for cat,t in enumerate(load(base/'stoff.json')):
        part=[v for v in units if v['catalogue']==cat]
        itemmap.append(dict(catalogue=cat,subject=t['f'],topic=t['topic'],reference=t['source'],
             exam_units=len(part),covered=sum(v['covered'] for v in part),weight_pct=round(100*sum(v['weight'] for v in part),4),
             uncovered_formats=' '.join(sorted(set(v['format'] for v in part if not v['covered']))),
             active_items=' '.join(unique(v['id'] for v in rows.values() if v['catalogue']==cat and v['status']=='live'))))
    csv_write(directory/'topics.csv',itemmap)
    summary={'coverage':scores(units),'canonical_items':len(index_by_root),
             'canonical_live':sum(rows[k]['status']=='live' for k in index_by_root),
             'presentation_ids':len(rows),'roles':dict(Counter(r['role'] for r in rows.values())),
             'curriculum':{a:dict(Counter(i['status'] for i in index if i['code'].startswith(a+'.'))) for a in 'MDEB'},
             'exam_components':{}}
    for v in units:
        c=summary['exam_components'].setdefault(v['subject']+'.'+v['component'],[0,0])
        c[0]+=int(v['covered'])
        c[1]+=1
    from tools.coverage.holdout import write
    summary['math_holdout_out_of_42']=write(directory,rows)
    from tools.coverage.demands import write as demand_check
    summary['math_operation_review']=demand_check(directory,units,rows)
    (directory/'summary.json').write_text(json.dumps(summary,indent=2)+'\n','utf8')
    return summary

if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--out',type=Path,required=True)
    print(json.dumps(generate(cli.parse_args().out),ensure_ascii=False,indent=2))
