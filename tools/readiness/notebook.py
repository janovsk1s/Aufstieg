"""Derived entirely from the projected journal. Never examine or copy essay text."""
from tools.coverage.registry import project, load
from .learning import day, DELAYS


def notebook(trials,bank):
    """Group independent mistakes. An observed wrong number suggests a check, never a diagnosis."""
    patterns={'paper-drill/'+r['id']:r['diagnostic'] for r in load(project()/'learning/paper_cases.json')}
    groups={}
    for t in trials:
        if t['excluded'] or t['kind'] not in ('answer','timeout','skip'):
            continue
        row=bank[t['bank_id']]
        form=row.get('structure')
        key=form or row['equivalent']
        when=day(t)
        if key in groups and form and t['instance_new'] and t['kind']=='answer':
            entry=groups[key]
            gap=when-entry['_since']
            for at,width in DELAYS.items():
                if at<=gap<=at+width and str(at) not in entry['followup'] and t['language']==entry['_language']:
                    result='correct' if t['correct'] else 'miss'
                    if not t['correct'] and entry['_initial_match'] and t.get('pattern'):
                        result='same alternative'
                    entry['followup'][str(at)]=dict(days=gap,result=result)
        if t['correct'] is True:
            if key in groups and when>groups[key]['_last']:
                groups[key]['later_hit']=True
            continue
        note=groups.setdefault(key,dict(id=key,subject=t['subject'],topic=t['topic'],misses=0,
            _since=when,_last=when,_initial_match=t.get("pattern",False),_language=t["language"],
            confident=0,matched=0,prompt=None,followup={},later_hit=False))
        note['misses']+=1
        note['_last']=when
        note['later_hit']=False
        note['confident']+=int((t['confidence'] or 0)>=75)
        pattern=patterns.get(row['id'])
        if pattern and t.get('pattern') and t['kind']=='answer':
            note['prompt']=pattern['en']
            note['matched']+=1
    ordered=sorted(groups.values(),key=lambda g:(g['later_hit'],-g['confident'],-g['misses'],-g['_last'],g['id']))
    return [{k:v for k,v in entry.items() if not k.startswith('_')} for entry in ordered]


def describe_notebook(entries,full):
    out=["", "## Mistake notebook","",
         "Independent misses only. A matching number suggests a question to check. A later hit can be a repeat."]
    if not entries:
        return out+["No eligible mistakes recorded yet."]
    if not full and len(entries)>5:
        out.append(f"First five of {len(entries)} entries. Use --full for the rest.")
    for row in entries if full else entries[:5]:
        text=f"- {row['topic']} · {row['id']} · {row['misses']} missed, {row['confident']} with high confidence"
        text+=" · later correct" if row['later_hit'] else " · check again"
        out.append(text)
        if row['prompt']:
            out.append(f"  - {row['prompt']} ({row['matched']} matched)")
        for result in row['followup'].values():
            out.append(f"  - Different numbers at +{result['days']} days · {result['result']}")
    return out
