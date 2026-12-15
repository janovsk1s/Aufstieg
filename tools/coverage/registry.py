"""Normalise the live banks without loading any player file or using the network."""
import hashlib
import json
import re
import unicodedata
from pathlib import Path
from tools.duplicates.groups import EQUIVALENTS, resolve
from tools.coverage.curriculum import SKILLS, MISSION, GRAMMAR, competence, target

def project():
    return Path(__file__).resolve().parents[2] / 'Aufstieg-Spielprojekt'

def load(p):
    def pairs(xs):
        d = dict(xs)
        if len(d) != len(xs):
            raise ValueError(f'{p} has duplicate JSON object keys')
        return d
    return json.loads(p.read_text(encoding='utf-8-sig'),object_pairs_hook=pairs)

def norm(s):
    return ' '.join(unicodedata.normalize('NFKC',str(s)).lower().replace('−','-').split()).strip(' .?!')

def string(x):
    return x[0] if isinstance(x,list) else x

def digest(s):
    return hashlib.sha256(s.encode('utf8')).hexdigest()

def inventory(base=None):
    base = base or project()
    read = lambda k: load(base/(k+'.json'))
    topics=read('stoff')
    if len(topics)!=93:raise ValueError('review the catalogue crosswalk')
    rows={}
    def add(id,src,cat,fmt,prompt,key=None,*,area='',label='',role='item',level='routine',options=None,
            skills=None,family='',status='live',alias='',lesson='',note='',structure='',transfer=False):
        if id in rows:raise ValueError('duplicate ID '+id)
        if not prompt or not isinstance(prompt,str):raise ValueError('empty prompt '+id)
        if cat is not None and (not isinstance(cat,int) or cat<0 or cat>=len(topics)):raise ValueError('catalogue ID '+id)
        domain=area or topics[cat]['f']
        if cat is not None and domain!=topics[cat]['f']:raise ValueError('wrong subject '+id)
        if skills is None:skills=competence(cat,lesson,fmt,domain)
        if any(c not in SKILLS for c in skills):raise ValueError('unknown skill '+id)
        if options and (key is None or not isinstance(key,int) or not 0<=key<len(options)):raise ValueError('choice index '+id)
        if isinstance(key,list) and not key:raise ValueError('missing alternatives '+id)
        if isinstance(key,str) and not key.strip():raise ValueError('empty key '+id)
        raw=json.dumps([prompt,key,options],ensure_ascii=False,sort_keys=True)
        rows[id]=dict(id=id,source=src if src.endswith(".gd") else src+".json",subject=domain,topic=label or topics[cat]['topic'],
            catalogue=cat,competences=skills,difficulty=level,format=fmt,role=role,
            family=family or id,status=status,alias=alias,prompt=prompt,key=key,options=options,
            fingerprint=digest(raw),surface=digest(norm(prompt)),note=note,structure=structure,transfer=transfer)
    def mc(id,src,cat,p,options,key=0,**kw):
        if not isinstance(options,list) or len(options)<2:raise ValueError('options '+id)
        add(id,src,cat,'MC',p,key,options=options,**kw)

    practice=read('academy/practice')
    lessonids=set()
    for src in ('academy/math','academy/text'):
        for entry in read(src):
            lid=entry['id']
            if lid in lessonids:raise ValueError('duplicate lesson '+lid)
            lessonids.add(lid)
            title,question,*theory=entry.get('lesson',entry.get('de'))
            if not all(p in lessonids and p!=lid for p in entry['prev']):raise ValueError('lesson dependencies '+lid)
            cat=target(lid)
            kw=dict(area='lv' if cat is None else '',label=title,lesson=lid)
            lvl='foundation' if lid[0] in 'mdebv' else 'routine'
            add('lesson/'+lid,src,cat,'lesson',question,role='lesson',level=lvl,**kw)
            example=entry.get('ex',entry.get('ex_de'))
            add('example/'+lid,src,cat,'worked',example[0],role='example',level=lvl,**kw)
            spoken = lid in ('52','66','82','83','e1','e2') or (lid.isdigit() and 67<=int(lid)<=78)
            add('apply/'+lid,src,cat,'speaking' if spoken else 'writing',example[4],role='open',level='application',**kw)
            questions=practice[lid].get('native',practice[lid].get('de'))
            if len(questions)!=5:raise ValueError('expected 5 slots '+lid)
            for i,(prompt,key,reason) in enumerate(questions):
                if not reason.strip():raise ValueError('missing solution '+lid)
                fmt='number' if re.fullmatch(r'[-−+]?\d+([.,]\d+)?',key) else 'free'
                extra={}
                if lid.startswith('g'):extra['skills']=['D.'+GRAMMAR[int(lid[1:])]]
                if cat is not None and 67<=cat<=78 and fmt=='free':
                    extra['skills']=['E.2.9']
                if cat in (52,66) and fmt=='free': extra['skills']=['D.6.1']
                add(f'ac/{lid}/{i}','academy/practice',cat,fmt,prompt,key.split('~'),
                    role=['guided','solo','7d','30d','90d'][i],level='guided' if i==0 else lvl,
                    family='ac/'+lid,**kw,**extra)
    if set(practice)!=lessonids:raise ValueError('orphan lesson')
    # A translated rendering is the same exposure. Keep variant IDs distinct.
    for area,links in MISSION.items():
        main,extra=read(area),read('more_'+area)
        if not len(main)==len(extra)==len(links):raise ValueError('mission count '+area)
        for i,(m,e,cat) in enumerate(zip(main,extra,links)):
            stem='mission/'+area+str(i)
            for name,r,source,k,o in [('intro',m,area,'right','choices'),('guide',m,area,'correct','opts'),
                                      ('review',m,area,'key','answers'),('alt',e,'more_'+area,'key','answers')]:
                mc(stem+'/'+name,source,cat,r['review' if name=='alt' else name],r[o],r[k],
                   level='guided' if name=='guide' else 'routine',family=stem,label=m['skill'])
            add(stem+'/transfer',area,cat,'number' if 'value' in m else 'speaking' if area in ('en','bw') or area=='de' and i in (6,8,11) else 'writing',
                m['transfer'],m.get('value'),level='application',role='item' if 'value' in m else 'open',family=stem)
            for z,f in enumerate(m['follow']):
                add(stem+'/follow'+str(z),area,cat,'speaking',f,role='open',family=stem,level='application')

    sprint=read('sprint/fragen')
    practical=read('praxis')
    reverse={r['id']+'.'+str(r['variant']):int(code.split('-')[1]) for code,r in practical.items()}
    for key,bank in sprint.items():
        for i,item in enumerate(bank):
            node=key+'.'+str(i)
            cat=reverse.get(node,MISSION[key[:2]][int(key[2:])])
            if len(item)==6:
                add('gate/'+node,'sprint/fragen',cat,'number',item[0],item[5],note='also offers three options')
            elif len(item)==5:mc('gate/'+node,'sprint/fragen',cat,item[0],item[1:4])
            else:raise ValueError('bad sprint item '+node)
    for code,r in practical.items():
        cat=int(code.split('-')[1])
        ref=r['id']+'.'+str(r['variant'])
        item=sprint[r['id']][r['variant']]
        role='item' if len(item)==6 else 'open'
        add('practice/'+code+'/0','praxis',cat,'number' if role=='item' else 'writing',
            item[0],item[5] if role=='item' else None,role=role,alias='gate/'+ref,family='practice/'+code)
        add('practice/'+code+'/1','praxis',cat,'number' if 'number' in r else 'speaking' if code.startswith('en') or cat in (51,52,60,66,82,83) else 'writing',
            r['change'],r.get('number'),role='item' if 'number' in r else 'open',level='application',family='practice/'+code)
    for r in read('learning/math'):
        add('math/'+r['id'],'learning/math',r['catalogue'],r['kind'],r['de'][1],r['key'],level='exam-style')
    for r in read('learning/gate_practice'):
        for z in range(2):
            add('variant/'+r['id']+'/'+str(z),'learning/gate_practice',r['catalogue'],'number',r['de'][2+z],
                role='template',family='variant/'+r['id'])
    for i,r in enumerate(read('learning/mixed')):
        for z in range(2):
            add(f'mixed/{i}/{z}','learning/mixed',[6,6,4,0,9,6,29][i],'number',r['de'][z][0],role='template')
    revision_tasks=read('learning/source_revision')
    revision={v['id']:v for v in revision_tasks}
    if len(revision)!=len(revision_tasks):raise ValueError('repeated revision task')
    for r in read('learning/writing'):
        for i,t in enumerate(r['tasks']):
            cat=next(i for i,s in enumerate(topics) if t['genre']==s['topic'])
            add('write/'+r['id']+'/'+str(i),'learning/writing',cat,'writing',t['headline']+' '+str(t['instructions']),
                role='open',level='exam-style',skills=list(dict.fromkeys(competence(cat)+['D.10.1','D.10.2','D.6.1','D.14.1'])))
            rid=r['id']+'/'+str(i)
            v=revision.pop(rid)
            if not all(v.get(k,'').strip() for k in ('excerpt','weak','task','model','why','apply')) or v['excerpt'] not in t['body']:
                raise ValueError('unverified source excerpt '+rid)
            add('revision/'+rid,'learning/source_revision',cat,'writing',v['weak']+' '+v['task'],
                role='open',level='application',skills=['D.11.1',v['skill']])
    if revision:raise ValueError('unlinked revision')
    for i,r in enumerate(read('learning/speaking')):
        add('talk/'+r['id'],'learning/speaking',67+i,'speaking',r['task'],role='open',level='exam-style',
            skills=['E.4.1','E.4.4','E.2.9'])
        for z,p in enumerate(r['questions']):
            add('follow/'+r['id']+'/'+str(z),'learning/speaking',67+i,'speaking',p,role='open',
                skills=['E.3.2'],level='application')
    for r in read('learning/cases'):
        for z,k in enumerate(['brief','change']):
            cat=84+r['chapter']
            add(f"case/{r['id']}/{z}",'learning/cases',cat,'speaking',r[k],level='application',role='open',
                family="case/"+r['id'],skills=competence(cat)+['B.C' if z==0 else 'B.D'])
    for file in ('check_bank','judgement'):
        for r in read('learning/'+file):
            area=r['domain']
            cat=int(r['target'].split('-')[1]) if '-' in r['target'] else None
            for v in r['variants']:
                kw=dict(area=area,label=string(r['title']),family='check/'+r['id'],level='application')
                add('check/'+v['id'],'learning/'+file,cat,v['kind'],string(v['prompt']),v['answers'],**kw)
                mc('reason/'+v['id'],'learning/'+file,cat,string(v['prompt'])+' '+string(v['ask']),
                    list(map(string,v['options'])),**kw)
    for file,start in [('de_precision',0),('de_style',8),('latvian',0)]:
        for i,r in enumerate(read('learning/'+file)):
            lv=file=='latvian'
            for z,v in enumerate(r['cases']):
                add(f"edit/{r['id']}/{z}",'learning/'+file,None if lv else 55,'free',
                    v['task'] if lv else v['cue']+' '+v['source'],[v['answer']] if lv else v['answers'],
                    area='lv' if lv else 'de',label=r['name'] if lv else r['title'],level='application',
                    family="edit/"+r['id'],skills=[] if lv else ['D.'+GRAMMAR[start+i]])
    for file in ('latvian_writing','de_writing'):
        for r in read('learning/'+file):
            lv=file.startswith('lv') or file.startswith('lat')
            for k in (['task'] if lv else ['brief','change']):
                add('essay/'+r['id']+'/'+k,'learning/'+file,None if lv else 54,'writing',str(r[k]),
                    area='lv' if lv else 'de',label=r['title'],role='open',level='application')
    for i,r in enumerate(read('arcade/meldungen')):
        for z,choices in enumerate(r[3]):
            mc(f'press/{i}/{z}','arcade/meldungen',53,r[1]+' '+r[2]+' #'+str(z),choices[:3],skills=['D.6.1','D.11.1'])
    for i,r in enumerate(read('arcade/dialoge')):
        for z in range(2):
            mc(f'call/{i}/{z}','arcade/dialoge',78,r[4][0][z*2],
               [r[4][0][z*2+1],r[4][1][z*2],r[4][2][z*2]],skills=['E.3.6'])
        add(f'call/{i}/2','arcade/dialoge',78,'tiles',r[4][0][4],[' '.join(r[5])],skills=['E.3.6'])
    domains={}
    for file in ('comms','contacts','return_german','return_hunt','return_radio'):
        for r in read('aurora/'+file):
            area=r.get('domain',domains.get(r['id']))
            domains[r['id']]=area
            cat={'lv':None,'en':78,'de':55}[area]
            if file=='contacts':
                for z,v in enumerate(r['reports']):
                    add(f"report/{r['id']}/{z}",'aurora/contacts',{'lv':None,'en':78,'de':53}[area],
                        'match',v['line']+' '+v['question'],v['item'],label=r['title'],area=area)
            add(file+'/'+r['id'],'aurora/'+file,cat,r.get('kind','free'),r['prompt']+' '+r['ask'],r['answers'],
                area=area,label=r['title'],skills=[] if area=='lv' else ['E.2.9'] if area=='en' else ['D.14.2'])
    for r in read('learning/decisions'):
        for i,a in enumerate(r['cases']):
            stem=f"decision/{r['id']}/{i}"
            prompt=string(a['brief'])+' '+string(a['ask'])
            add(stem,'learning/decisions',None,'arithmetic',prompt,a['calc'],label=string(r['title']),area='judgement')
            mc(stem+'/choice','learning/decisions',None,prompt+' / decide',list(map(string,a['options'])),label=string(r['title']),area='judgement')
    for r in read('learning/fieldwork'):
        add("field/"+r['id']+"/lines",'learning/fieldwork',None,'two',string(r['brief']),[0,1],label=string(r['title']),area='judgement')
        mc("field/"+r['id'],'learning/fieldwork',None,string(r['brief'])+' '+string(r['prompt']),
            list(map(string,r['options'])),label=string(r['title']),area='judgement')
    def constants(path,name,brace=']'):
        s=(base/path).read_text('utf8').split('const '+name+'=')[1]
        return json.loads(s.split('\n'+brace)[0]+brace)
    for i,r in enumerate(constants('post.gd','post_letters')):
        for k,options in enumerate(r['parts']):
            mc(f'post/{i}/{k}','post.gd',54 if r['f']=='de' else 78,r['task']+' #'+str(k),options[:3],
               skills=['D.10.2'] if r['f']=='de' else ['E.5.4'])
    for k,blocks in constants('exam.gd','H_ASK','}').items():
        for i,group in enumerate(blocks):
            for z,p in enumerate(group):
                cat={'DM':66,'BP':82,'E':78,'BM':[[84,85,86,87],[88,89,90,91],[92,92,86,92]][i][z]}[k]
                add(f'hall/{k}/{i}/{z}','exam.gd',cat,'speaking',p,role='open',level='exam-style')
    for i,(name,seconds,p,example) in enumerate(constants('exam.gd','H_DRILLS')):
        add(f'drill/{i}','exam.gd',[65,64,6,60,9,78][i],'writing' if i in (0,2,4) else 'speaking',p,role='open',label=name)
    for id,r in read('sprint/archiv232').items():
        a=r['item']
        cat=MISSION[id[:2]][int(id.split('.')[0][2:])]
        if len(a)==6:add('legacy/'+id,'sprint/archiv232',cat,'number',a[0],a[5],status='legacy')
        else:mc('legacy/'+id,'sprint/archiv232',cat,a[0],a[1:4],status='legacy')
    for mode,cats,src in [
        ('blitz',[9,6,4,19,3,30,86,84],'blitz.gd'),
        ('ring',[6,6,4,0,9,6,29],'arcade/rechnen.gd'),
        ('daily',[6,6,4,0,9,6,29],'arcade/alltag.gd'),
        ('relay',[6,6,6,6],'arcade/relay.gd'),
        ('stock',[86]*3,'laden.gd'),
        ('beacon',[6,6,2,6,4,4,4,6,29,37],'aurora/readings.gd'),
        ('beacon_return',[6,6,2,6,4,4,4,6,29,37],'aurora/return_beacon.gd')]:
        for i,cat in enumerate(cats):
            add(f'generator/{mode}/{i}',src,cat,'generated',mode+' '+str(i),role='template')
    names=re.findall(r'_card\("([^"]+)',(base/'aurora/numbers.gd').read_text('utf8'))
    if len(names)!=24:raise ValueError('review Aurora families')
    for tag,cat in zip(names,[6,6,11,29,10,19,4,37,22,39,31,35,84,84,90,90,84,86,86,92,86,92,86,92]):
        for src in ['numbers','return_numbers']:
            aid='aur_'+topics[cat]['f']+'_'+tag
            add(f'generator/{src}/{aid}','aurora/'+src+'.gd',cat,'generated',src+' '+tag,role='template')
    for i,r in enumerate(read('learning/english_changes')):
        if r['id']!=f'talk-{i+1}':raise ValueError('English prompt order changed')
        add('challenge/'+r['id'],'learning/english_changes',67+i,'speaking',r['prompt'],role='open',
            skills=['E.3.1',r['skill']],family='talk/'+r['id'],level='exam-style',note='Optional listener observation. No B2 judgement.')
    for r in read('learning/german_presentations'):
        stem='presentation/de/'+r['id']
        add(stem,'learning/german_presentations',66,'speaking',r['body']+' '+' '.join(r['prompts']),
            role='open',level='exam-style',skills=['D.4.3','D.6.2','D.2.3'],note='Bring both original texts. Needs a partner.')
        for i,prompt in enumerate(r['questions'],1):
            add(stem+'/'+str(i),'learning/german_presentations',66,'speaking',prompt,
                role='open',level='exam-style',skills=['D.3.1','D.3.2'],family=stem)
    project_brief=read('learning/project_task')
    add('project/full/'+project_brief['id'],'learning/project_task',80,'project',
        ' '.join(x[1] for x in project_brief['brief']),level='exam-style',role='open',
        skills=competence(80)+['B.D','B.E'],note='External work. Three reader checks.')
    for r in read('learning/paper_cases'):
        family='paper-drill/'+str(r.get('track',r['catalogue']))
        add('paper-drill/'+r['id'],'learning/paper_cases',r['catalogue'],r['kind'],r['de'][1],r['key'],
            family=family,level='exam-style',structure=family+'/'+str(r['form']),transfer=bool(r['form']),
            note='Three direct linear constraints checked.' if r.get('track')=='model' else 'Exact diagram regions scored.' if r.get('diagram') else 'Number scored. Reasoning needs a reader.')
    for r in read('learning/paper_work'):
        # The chart, table or shuffled answer set can be part of the task.
        shown = {k:v for k,v in r['view'].items() if k not in ('solution','reveal')}
        prompt = r['de'][1] + ' ' + json.dumps([shown, r['de'][5:]], ensure_ascii=False, sort_keys=True)
        family = f"sheet/w{r['exercise']:03}"
        add('sheet/'+r['id'],'learning/paper_work',r['catalogue'],r['kind'],prompt,r['key'],
            area='ma',label=r['de'][0],role='open' if r['key'] is None else 'item',level='exam-style',
            family=family,structure=family,skills=r['skills'],note='Paper rubric. Self-check and partial result never mark an exam.')
    return refine(rows)

def refine(rows):
    for k,r in rows.items():
        area,cat,fmt=r['subject'],r['catalogue'],r['format']
        r['alignment']='target' if r['competences'] else ('auxiliary' if area in ('lv','judgement') else 'logistics or numeracy')
        if r['role'] in ('lesson','example'):continue
        if area=='ma' and not k.startswith('sheet/'):
            extra=[]
            if k.startswith('paper-drill/paper-42-'):extra.append('M.C')
            elif fmt in ('number','generated','open','short'):extra.append('M.B')
            if fmt in ('plot','pair','open') or k.startswith('reason/'):extra.append('M.C')
            if k.startswith(('practice/','apply/')) or fmt=='open':extra.append('M.A')
            if fmt in ('writing','speaking'):extra.append('M.D')
            r['competences']=list(dict.fromkeys(r['competences']+extra))
        if area=='bw' and r['competences']:
            action='B.A' if fmt=='free' else 'B.B' if fmt=='MC' else 'B.C'
            if k.startswith('case/'):action='B.C' if k.endswith('/0') else 'B.D'
            if k.startswith(('case/case-6-2','case/case-6-4','case/case-8-2')):action='B.E'
            r['competences']=list(dict.fromkeys(r['competences']+[action]))
        # Recognition, vocabulary prompts and written fragments are precursors.
        if area=='en' and fmt not in ('speaking','writing') and r['competences']:
            r['alignment']='precursor'
        if area=='de' and cat in (51,52,66) and fmt not in ('speaking','listening'):
            r['alignment']='precursor'
        if k.startswith('edit/') or fmt in ('MC','number','tiles','match','free','arithmetic'):
            if area in ('de','en') and any(c.startswith(('D.10.','D.4.','E.3.','E.4.','E.5.')) for c in r['competences']):
                r['alignment']='precursor'
        if r['role']=='template':r['alignment']='template target'
        if r['alignment']=='target' and r['role']=='open':r['alignment']='ungraded'
    return resolve(rows)
