import tempfile,unittest,csv
from pathlib import Path
from tools.coverage.registry import inventory,project,load
from tools.coverage.curriculum import SKILLS,MAP
from tools.coverage.report import opportunities,generate,scores

class CoverageTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows=inventory()
        cls.units=opportunities(cls.rows)

    def test_inventory(self):
        for role in ('lesson','example','guided','solo','7d','30d','90d'):
            self.assertEqual(147,sum(r['role']==role for r in self.rows.values()))
        self.assertEqual(set(range(93)),{r['catalogue'] for r in self.rows.values() if r['role']=='lesson' and r['catalogue'] is not None})
        self.assertTrue(set(MAP)<=SKILLS.keys())
        self.assertEqual(148,len(SKILLS))
        self.assertFalse(any(r['competences'] for r in self.rows.values() if r['subject'] in ('lv','judgement')))
        self.assertEqual(self.rows['gate/ma5.5']['equivalent'],'mission/ma5/transfer')

    def test_weights(self):
        self.assertEqual(129,len(self.units))
        for term in ('2026-05','2026-09'):
            for component,count in [('A',24),('P',18)]:
                self.assertEqual(count,sum(u['component']==component and u['unit'].startswith(term)for u in self.units))
        for area in ('ma','en','de','bw'):
            self.assertAlmostEqual(1,sum(r['weight']for r in self.units if r['subject']==area))
        self.assertEqual(scores(opportunities({})),dict(ma=0,de=0,en=0,bw=0))

    def test_disabled_and_repeats(self):
        base={k:v for k,v in self.rows.items() if not k.startswith(('paper-drill/','sheet/','presentation/','project/full/'))}
        self.assertEqual(scores(opportunities(base)),dict(ma=14.29,de=75,en=100,bw=80))
        other=base|{'math/copy':dict(base['math/open-2'],id='math/copy')}
        self.assertEqual(scores(opportunities(base)),scores(opportunities(other)))
        other['math/copy']['status']='disabled'
        other.pop('math/open-2')
        self.assertLess(scores(opportunities(other))['ma'],14.29)
        self.assertLess(scores(opportunities({k:v for k,v in base.items() if not k.startswith('follow/')}))['en'],100)

    def test_public_export(self):
        with tempfile.TemporaryDirectory() as td:
            out=Path(td)
            generate(out)
            with (out/'inventory.csv').open(encoding='utf-8-sig',newline='') as f:
                records=list(csv.DictReader(f))
            self.assertEqual(len(self.rows),len(records))
            self.assertFalse({'key','prompt','options'}&records[0].keys())
            self.assertEqual({r['id'] for r in records},self.rows.keys())

    def test_new_source_and_responses(self):
        starts=[r for r in self.rows if r.startswith("presentation/de/") and r.count("/")==2]
        self.assertEqual(len(starts),4)
        self.assertEqual(scores(self.units)["de"],100)
        less={k:v for k,v in self.rows.items() if k!=starts[0]+"/1"}
        self.assertEqual(scores(opportunities(less))["de"],75)

    def test_full_project(self):
        self.assertEqual(scores(self.units)["bw"],100)
        self.assertEqual(self.rows["project/full/decision-01"]["role"],"open")

    def test_separate_january_check(self):
        from tools.coverage.holdout import holdout
        units=holdout(self.rows)
        self.assertEqual(len(units),42)
        self.assertEqual(sum(r['component']=='A' for r in units),24)
        self.assertEqual(sum(r['before'] for r in units),5)
        self.assertEqual(sum(r['frozen'] for r in units),12)
        self.assertFalse(any(r['frozen'] for r in units if r['catalogue']==13))

    def test_real_operation(self):
        from tools.coverage.demands import review,REVIEW
        # Retain all comparisons on the original release, including removals.
        rows={k:v for k,v in self.rows.items() if not k.startswith('sheet/')}
        self.assertEqual(scores(opportunities(rows))['ma'],53.57)
        reviewed=review(opportunities(rows))
        self.assertEqual(len(reviewed),84)
        self.assertEqual(set(REVIEW),{r['unit'] for r in reviewed if r['topic_format']})
        self.assertFalse(any(r['narrow'] and not r['topic_format'] for r in reviewed))
        self.assertEqual(sum(r['narrow'] for r in reviewed),11)
        numeric=opportunities({k:v for k,v in rows.items() if not k.startswith('paper-drill/model-')})
        self.assertEqual(sum(r['narrow'] for r in review(numeric)),8)
        self.assertEqual(sum(r['narrow'] for r in review(opportunities({k:v for k,v in rows.items() if not k.startswith('paper-drill/')}))),1)
        lookup={r['unit']:r for r in reviewed}
        self.assertFalse(lookup['2026-09/7/1']['narrow'])
        self.assertTrue(lookup['2026-09/7/2']['narrow'])
        self.assertFalse(lookup['2026-09/7/3']['narrow'])
        self.assertFalse(lookup['2026-09/8/4']['narrow'])
        subset=opportunities({k:v for k,v in rows.items() if not k.startswith('paper-drill/paper-42-1-')})
        self.assertEqual(sum(r['narrow'] for r in review(subset)),10)

    def test_companions_are_not_questions(self):
        from tools.coverage.activities import activities,companion
        from tools.readiness.learning import classify,evidence
        from tools.readiness.test_measures import response
        from collections import Counter
        ix=activities(self.rows)
        self.assertEqual(len(ix),516)
        self.assertFalse(set(ix)&set(self.rows))
        self.assertEqual(sum(r['group']=='manual mark' for r in ix.values()),8*42)
        self.assertEqual(sum(r['group']=='self-explanation' for r in ix.values()),77)
        events=[response(k) for k in ('mission/ma0/rationale','mission/de4/own','mock/M',
                'paper-mark/2025-05/2b1','paper-mark/2026-01/1a1','arithmetic/1_56_23','dispatch/1/0123456789abcdef',
                'route/2/0123456789abcdef','signal/warm/3','signal/trial/0')]
        counts=Counter()
        rows,issues=classify(events,self.rows,activity_counts=counts)
        self.assertEqual(len(events),sum(counts.values()))
        self.assertEqual(evidence(rows)['first_seen']['n'],0)
        self.assertFalse(issues)
        for key in ('route/4/0123456789abcdef','mock/X','arithmetic/5_56_23','dispatch/1/xyz'):
            self.assertIsNone(companion(key,ix))
            self.assertEqual(classify([response(key)],self.rows)[1],{'unmapped_activity':1})
