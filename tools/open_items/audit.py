"""Check reviewed instructions, response form, marking supports and source context.

This is a release gate for an editorial assessment, never an evaluator of learner text.
"""
from collections import Counter
import json
from pathlib import Path
import re
from tools.coverage.registry import digest, inventory, load, project
from tools.coverage.report import csv_write

HERE = Path(__file__).parent
FORMATS = {
    'case': 'Oral BWRW case. Explain reasoning and consequences, then revisit the changed assumption.',
    'apply': 'Independent application with notes. Show the method, assumptions or textual evidence.',
    'practice': 'Short constructed response. Check reasoning in the paired context.',
    'mission': 'Short response. Compare the claim with evidence and address a follow-up.',
    'essay': 'Rewrite, compare wording and justify the change. Language support only.',
    'write': 'One text of a paired German assignment. Apply content, structure, style and norms with a reader.',
    'revision': 'Source-based repair of a passage. Cite a textual detail, revise and justify.',
    'talk': 'B2-target monologue. Compare values, explain a limitation, support a position. Requires a listener.',
    'follow': 'Unscripted reply to an objection. Respond specifically and sustain interaction.',
    'challenge': 'Listener looks for a clarification and a response to changed information.',
    'sheet': 'One A or P operation. Check method and response against point guidance on paper.',
    'hall': 'Oral prompt in a longer mock. Partner checks the actual reply.',
    'presentation': 'German oral rehearsal with slides and discussion of both own texts. Partner required.',
    'project': 'External project. Review real sources, method, result, changed assumption and hand-in criteria.',
    'drill': 'Exam technique under a short practice timer. Check against the example.',
}
BANDS = {'foundation', 'routine', 'application', 'exam-style', 'guided'}
GUARD = re.compile(r'\b(?:TODO|TBD|FIXME|LOREM IPSUM)\b|\{\{', re.I)


def need(ok, item, why):
    if not ok:
        raise ValueError(f'{item} — {why}')


def prose(s):
    return isinstance(s, str) and len(s.strip()) >= 8 and not GUARD.search(s)


def validate_writing(packages):
    genres = set()
    for package in packages:
        tasks = package['tasks']
        need(len(tasks) == 2 and sum(t['words'] for t in tasks) == 900, package['id'], 'German pair total')
        for n, t in enumerate(tasks):
            k = f"write/{package['id']}/{n}"
            need(t['words'] in (300, 450, 600), k, 'word target')
            need(len(t['body'].split()) >= 100 and t['instructions'].count('•') >= 3, k, 'source and operators')
            need(t['genre'] in t['instructions'] and prose(t['look']), k, 'genre or marking cues')
            genres.add(t['genre'])
    need(genres == {'Kommentar', 'Textanalyse', 'Textinterpretation', 'Meinungsrede', 'Zusammenfassung',
                    'Leserbrief', 'Erörterung'}, 'German', 'genre coverage')


def validate_speaking(cards):
    need(len({c['topic'] for c in cards}) == len(cards) == 10, 'English', 'ten VBS subject areas')
    for card in cards:
        k = 'talk/' + card['id']
        need(prose(card['task']) and len(card['article'].split()) >= 90, k, 'speaking stimulus')
        need(len(card['labels']) == len(card['values']) == 3 and prose(card['chart']), k, 'chart needs units and values')
        need(len(set(card['questions'])) == 3 and all(prose(x) for x in card['questions']), k, 'three distinct replies')


def supports(base):
    def get(name):
        return load(base/(name+'.json'))

    def exam(name, closing=']'):
        s = (base/'exam.gd').read_text('utf8').split('const '+name+'=')[1]
        return json.loads(s.split('\n'+closing)[0]+closing)

    notes = get('learning/answer_guides')
    guides = {}

    def add(k, path, *parts):
        need(k not in guides and parts and all(prose(t) for t in parts), k, 'missing, repeated or placeholder marking cue')
        guides[k] = (path, ' / '.join(parts))

    for k, cues in notes.items():
        tail = k.split('/')[-1]
        bilingual = k.startswith('apply/') and (tail.startswith('m') or (tail.isdecimal() and int(tail) < 51))
        need(isinstance(cues, list) and len(cues) == (2 if bilingual else 1), k, 'missing translation or unexpected cue')
        add(k, 'learning/answer_guides.json', *cues)
    for lang in ('de', 'en', 'bw'):
        for index, row in enumerate(get(lang)):
            k = f'mission/{lang}{index}/transfer'
            need(len(set(row['checks'])) == 3 and len(row['follow']) == 3, k, 'mission conditions')
            add(k, lang+'.json · model + checks', row['model'], *row['checks'])
    sprint = get('sprint/fragen')
    for code, row in get('praxis').items():
        source = sprint[row['id']][row['variant']]
        if len(source) == 5:
            add('practice/'+code+'/0', 'sprint/fragen.json · example + reason', source[1]+' · '+source[4])
        if 'number' not in row:
            add('practice/'+code+'/1', 'praxis.json · reason', row['reason'])
    cases = get('learning/cases')
    need(Counter(r['chapter'] for r in cases) == {i:5 for i in range(9)}, 'cases', 'nine chapters with five changed cases')
    for row in cases:
        for i, key in enumerate(('solution', 'reason')):
            add(f"case/{row['id']}/{i}", 'learning/cases.json · '+key, row[key])
    validate_speaking(get('learning/speaking'))
    for row in get('learning/english_changes'):
        add('challenge/'+row['id'], 'learning/english_changes.json · listener check', row['check'])
    writing = get('learning/writing')
    validate_writing(writing)
    for pack in writing:
        for i, row in enumerate(pack['tasks']):
            add(f"write/{pack['id']}/{i}", 'learning/writing.json · look + German grid', row['look'])
    for row in get('learning/source_revision'):
        add('revision/'+row['id'], 'learning/source_revision.json · model + why', row['model'], row['why'])
    for row in get('learning/de_writing'):
        add('essay/'+row['id']+'/brief', 'learning/de_writing.json · example + look', row['example'], row['look'])
    for row in get('learning/latvian_writing'):
        need(row['min'] in (150, 200) and prose(row['source']), row['id'], 'auxiliary task constraints')
        add('essay/'+row['id']+'/task', 'learning/latvian_writing.json · after + focus', row['after'], row['focus'])
    for i, row in enumerate(exam('H_DRILLS')):
        add(f'drill/{i}', 'exam.gd · H_DRILLS', row[3])
    for key, checks in exam('H_CHECK', '}').items():
        need(all(prose(s) for s in checks), key, 'missing evaluation criteria')
    for row in get('learning/paper_work'):
        if row['key'] is None:
            add('sheet/'+row['id'], 'learning/paper_work.json · working + marking', *row['de'][2:4], *row['en'][2:4])
    proj = get('learning/project_task')
    need(len(proj['brief']) == 6 and len(proj['checks']) == 3, 'project', 'incomplete project brief')
    add('project/full/'+proj['id'], 'learning/project_task.json · second reader', *(v[1] for v in proj['checks']))
    return guides

def level_for(k, row):
    """Describe actual demand. Micro-prompts never constitute a full exam."""
    f = k.split('/')[0]
    if row['subject']=='lv':
        return 'auxiliary Latvian language'
    if not row['competences']:
        return 'planning and documentation'
    if f == 'apply' and not k.split('/')[-1].isdigit():
        return 'supported skill, outside full format'
    if f == 'write':
        return 'full genre and length, shortened sources'
    if f == 'project':
        return 'external project with reader'
    if f in ('presentation','challenge','talk','follow','case','sheet','hall'):
        return 'part of exam task'
    return 'component practice'


def check(rows, guides, repairs):
    required = {k for k, r in rows.items() if r['role']=='open' and r['status']=='live'}
    diff = required ^ set(guides)
    need(not diff, 'guide list', f'unmapped or orphan {sorted(diff)[:5]}')
    need(set(repairs)<=required, 'retired prompts', 'missing replacement')
    for k in required:
        row=rows[k]
        need(row['key'] is None and row['difficulty'] in BANDS, k, 'classification')
        need(prose(row['prompt']) and k.split('/')[0] in FORMATS, k, 'task instructions')
        need(prose(guides[k][1]), k, 'missing cue')
        if k in repairs:
            need(prose(repairs[k]['issue']) and repairs[k]['previous'] not in (row['prompt'],guides[k][1]), k, 'retired text still in use')
    return required


def audit(rows=None, base=None, out=None):
    base = base or project()
    rows = rows or inventory(base)
    repairs = load(HERE/'retired.json')
    guides = supports(base)
    required = check(rows, guides, repairs)
    reviewed=load(HERE/'reviewed.json')
    records=[]
    for k,r in rows.items():
        if r['key'] is not None:
            continue
        role=r['role']
        evaluated=k in required
        need(evaluated or role in ('lesson','example','template'), k, 'unclassified')
        if evaluated:
            path,guide=guides[k]
            need(reviewed.get(k)==digest(r['prompt']+'\n'+guide), k, 'wording or guide changed, re-review')
            alignment=level_for(k,r)
            expectation=FORMATS[k.split('/')[0]]
            status='repaired' if k in repairs else 'guide added' if 'answer_guides' in path else 'retained'
        else:
            need((base/r['source']).is_file(), k, 'missing source')
            path=guide=expectation=''
            status='procedural definition' if role=='template' else 'reference material'
            alignment='no free response'
        records.append(dict(id=k,subject=r['subject'],role=role,format=r['format'],difficulty=r['difficulty'],
                            demand=alignment,criteria=expectation,guide_source=path,guide=guide,
                            issue=repairs.get(k,{}).get('issue',''),status=status,
                            requires_manual_judgement='yes' if evaluated else ''))
    need(set(reviewed)==required, 'editorial review', 'stale item')
    if out:
        out.mkdir(parents=True,exist_ok=True)
        csv_write(out/'open-review.csv',records)
    return dict(records=len(records),open=len(required),supplemented=sum(path.endswith('answer_guides.json') for path,_ in guides.values()),
                status=dict(Counter(r['status'] for r in records)),repaired=len(repairs),disabled=[])


if __name__ == '__main__':
    print(json.dumps(audit(),ensure_ascii=False,indent=2))
