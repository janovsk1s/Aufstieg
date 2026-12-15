"""Release check. Every event is synthetic and confined to a temporary directory."""
from datetime import date
import json
from pathlib import Path
import tempfile
import unittest

from tools.variants.bank import generate
from .report import build
from .test_measures import proof, response
from .test_reader import lines


def simulate(strategy):
    if strategy not in ('copy','apply','peek','help'):
        raise ValueError('unknown scenario')
    attempts=[]

    def submit(key,day=0,right=True,peek=False,**meta):
        last=len(attempts)
        token='f'*24+'-'
        attempts.append(response(key,day,None,kind='exposure',hints_used=None,ms=0,event=token+str(last+1)))
        if not peek:
            attempts.append(response(key,day,right,confidence=75,ms=38000,display=last+1,
                                     event=token+str(last+2),**meta))
    # Preserve the presentation and submission contract observed in release test runs.
    # An Academy baseline followed by three parallel prompts. The last is helped.
    submit('ac/19/1',slot=1,offset=0,lag_days=0)
    for slot,days in enumerate([7,30,90],2):
        submit('ac/19/'+str(slot),days,days!=30,slot=slot,offset=days,lag_days=days,hints_used=days==90)
    bases={}
    for task in generate():
        if task['draw']!=0:
            continue
        group=(task.get('track','number'),task['catalogue'])
        key='paper-drill/'+task['id']
        opts=dict(stage=task['form'],work=task['kind']=='open')
        if not task['form']:
            bases[group]=task['key']
            submit(key,**opts)
        else:
            if strategy=='peek':
                submit(key,1,peek=True)
            correct=task['key']==bases[group] if strategy=='copy' else True
            submit(key,2,correct,hints_used=strategy=='help',**opts)
            submit(key,3,True,**opts)  # correction never overwrites the first observation
    # Deliberately keep mock performance identical in all four scenarios.
    attempts.sort(key=lambda t:t['timestamp'])
    papers=[proof(title='2025-05',score='17',passed=False,reader_checked=True,day='2025-12-30'),
            proof(title='2025-09',score='22',reader_checked=True,day='2026-04-04')]
    with tempfile.TemporaryDirectory() as d:
        folder=Path(d)
        (folder/'stand.json').write_text(json.dumps(dict(version=1,marks={},proof=papers,xp=999999)),'utf8')
        stream=folder/'brp-evidence-v1'
        stream.mkdir()
        (stream/'answers-test.jsonl').write_bytes(lines(*attempts))
        return build(folder,date(2026,4,8))


class ReleaseReplay(unittest.TestCase):
    def test_outcomes_are_separate(self):
        for strategy,n,hits in [('copy',14,0),('apply',14,14),('peek',0,0),('help',0,0)]:
            with self.subTest(strategy=strategy):
                result=simulate(strategy)
                self.assertFalse(result['data_checks'])
                scores=result['learning']
                self.assertEqual((scores['transfer']['n'],scores['transfer']['right']),(n,hits))
                self.assertEqual([(i['right'],i['n']) for i in scores['delayed'].values()],[(1,1),(0,1),(0,0)])
                self.assertEqual(scores['unanswered'],14 if strategy=='peek' else 0)
                self.assertEqual(scores['calibration']['n'],n+17)
                mocks=result['mocks']['subjects']
                self.assertEqual(mocks['ma']['pct'],50)
                self.assertLess(mocks['ma']['low'],10)
                self.assertGreater(mocks['ma']['high'],90)
                self.assertIsNone(mocks['de']['pct'])
                self.assertEqual(result['comparisons']['M']['points_change'],5)
