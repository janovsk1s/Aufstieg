import unittest

from .report import listener_checks
from .test_measures import TODAY
from tools.coverage.registry import inventory


class Listener(unittest.TestCase):
    def test_scoped_reports(self):
        row=dict(result='talk',language='en',id='talk-1',partner=True,listener_check=0,
                 date=20000,reply_s=12,target_s=240,talk_s=212)
        changes=[{},dict(id='talk-2',listener_check=1),dict(listener_check=1),dict(id='talk-3',partner=False),
                 dict(id='talk-4',target_s=120),dict(id='talk-5',reply_s=9),dict(id='talk-6',talk_s=0),
                 dict(id='talk-7',listener_check=True),dict(id='talk-8',date=99999),dict(id='CASE')]
        entries=[{**row,**c} for c in changes]
        result=listener_checks(dict(studio=dict(history=entries)),TODAY)
        self.assertEqual(result,dict(observed=2,met=1,excluded=8,retry=['Tourism']))
        self.assertFalse(listener_checks({},TODAY)['observed'])

    def test_no_answer_keys(self):
        rows=[r for k,r in inventory().items() if k.startswith("challenge/")]
        self.assertEqual({r["catalogue"] for r in rows},set(range(67,77)))
        self.assertEqual(len({r['prompt'] for r in rows}),10)
        self.assertTrue(all(r['role']=='open' and r['key'] is None for r in rows))
