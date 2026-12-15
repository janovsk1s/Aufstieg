import json
import unittest
from .notebook import notebook, describe_notebook
from .learning import classify, evidence
from .reader import normalise
from .test_measures import response
from tools.coverage.registry import inventory


class Errors(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank=inventory()

    def attempts(self,events):
        return classify(events,self.bank)[0]

    def test_return_is_not_a_transfer_measure(self):
        def attempt(draw,days,ok=False,**kw):
            return response(f'paper-drill/paper-40-0-{draw}',days,ok,
                            **{**dict(stage=0,work=True,pattern=not ok,confidence=95),**kw})
        events=[attempt(0,0),attempt(0,7,True),attempt(1,8),attempt(1,8,True),attempt(2,32,True),
                attempt(3,91,True,hints_used=True)]
        trials=self.attempts(events)
        entries=notebook(trials,self.bank)
        self.assertEqual(len(entries),1)
        row=entries[0]
        self.assertIn('Exactly one',row['prompt'])
        self.assertTrue(row['later_hit'])
        self.assertEqual((row['misses'],row['confident'],row['matched']),(2,2,2))
        self.assertEqual(row['followup'],{'7':dict(days=8,result='same alternative'),
                                          '30':dict(days=32,result='correct')})
        self.assertEqual(evidence(trials)['transfer']['n'],0)
        self.assertEqual(evidence(trials)['delayed']['7']['n'],0)

    def test_no_invented_reason(self):
        entry=response('paper-drill/paper-12-0-0',work=True,ok=False,pattern=False,secret="PRIVATE")
        self.assertNotIn('secret',normalise(entry))
        self.assertIsNone(normalise(dict(entry,pattern="PRIVATE")))
        rows=notebook(self.attempts([entry,response('ac/1/1',ok=False,pattern=True)]),self.bank)
        self.assertEqual(len(rows),2)
        self.assertTrue(all(not r['prompt'] for r in rows))
        self.assertNotIn("PRIVATE",json.dumps(rows)+' '.join(describe_notebook(rows,True)))
        self.assertFalse(notebook(self.attempts([dict(entry,hints_used=True)]),self.bank))
