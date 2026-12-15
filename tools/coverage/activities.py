"""Link companion prompts, exercise generators and manual marks separately.

These are journal destinations. They must not earn new content coverage.
"""
import re
from .registry import load,project
from .curriculum import MAP


def activities(bank,base=None):
    from .report import FORMATS
    from tools.readiness.marks import TOPICS
    base=base or project()
    topics=load(base/'stoff.json')
    index={}

    def add(key,group,topic,area,fmt,source,difficulty,cat=None):
        if key in index or key in bank:
            raise ValueError('duplicate companion entry '+key)
        index[key]=dict(id=key,group=group,subject=area,topic=topic,format=fmt,
                        difficulty=difficulty,catalogue=cat,primary=MAP[cat] if cat is not None else '',
                        source=source)

    for k,item in bank.items():
        if not k.startswith('mission/') or not k.endswith('/review'):
            continue
        for part in ('rationale','own'):
            add(k.rsplit('/',1)[0]+'/'+part,'self-explanation' if part=='rationale' else 'personal example',
                item['topic'],item['subject'],'writing','play.gd','application',item['catalogue'])
    for i,op in enumerate(('addition','subtraction','multiplication','division')):
        add(f'arithmetic/{i}_*_*','arithmetic',op,'arithmetic','generated number','learning/retention.gd','fluency')
    for i,fact in enumerate(('meeting place','time','parcels','locker','code')):
        add(f'dispatch/{i}/*','memory',fact,'memory','generated recall','learning/dispatch.gd','adaptive')
    for i,task in enumerate(('plan','replan','calculate')):
        add(f'route/{i}/*','route',task,'judgement','generated problem','learning/route.gd','application')
    for phase in ('warm','trial'):
        for i,letter in enumerate('DFJK'):
            add(f'signal/{phase}/{i}','reaction',phase+' '+letter,'reaction','key press','learning/signals.gd','timed')
    for code,subject,label in (('M','ma','A and P'),('D','de','text pair'),('DM','de','presentation and defence'),
                               ('E','en','talk and dialogue'),('BP','bw','presentation'),('BM','bw','discussion')):
        add('mock/'+code,'session',label,subject,'external or rehearsal','exam.gd','exam session')
    # B is already represented by the single authored project assignment.
    layout=load(base/'learning/math_marks.json')
    for date,entries in TOPICS.items():
        if date not in layout:continue  # archived version of the game
        for i,(labels,group) in enumerate(zip(layout[date],entries,strict=True),1):
            for name,token in zip(labels.split(),group.split(),strict=True):
                cat=int(token[:-1])
                add(f'paper-mark/{date}/{i}'+name.rstrip('*'),'manual mark',topics[cat]['topic'],'ma',
                    FORMATS[token[-1]],'learning/math_marks.json','external paper',cat)
    return index


def companion(item_id,index):
    # Match only known, generated IDs. Unknown input never enters report text.
    if re.fullmatch(r'arithmetic/[0-3]_[0-9]{1,3}_[0-9]{1,3}',item_id):
        item_id=item_id.split('_')[0]+'_*_*'
    elif re.fullmatch(r'(?:dispatch|route)/[0-4]/[0-9a-f]{16}',item_id):
        item_id=item_id.rsplit('/',1)[0]+'/*'
    return index.get(item_id)
