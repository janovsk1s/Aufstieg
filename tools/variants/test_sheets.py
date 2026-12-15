import unittest
from pathlib import Path
from .alternatives import check_options
from copy import deepcopy
from tools.coverage.registry import project, load, inventory
from tools.coverage.demands import review
from tools.coverage.report import opportunities, scores
from tools.coverage.holdout import JANUARY
from .proofs import audit_pages, check
from .sheets import descriptor, FORMATS


class PaperDeskTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.pages=load(project()/'learning/paper_work.json')
        cls.rows=inventory()

    def test_draws(self):
        self.assertEqual(len(audit_pages(self.pages)),416)
        for n in range(1,135):
            group=[p for p in self.pages if p['exercise']==n]
            for lang in ('de','en'):
                self.assertEqual(4,len({(p[lang][1],str(p[lang][5:]),str(p['view']))for p in group}),n)
            rows=[self.rows['sheet/'+p['id']]for p in group]
            self.assertEqual(1,len({r['structure'] for r in rows}))
            self.assertFalse(any(r['transfer'] for r in rows))

    def test_all_printed_options(self):
        choice = [x for x in self.pages if x['kind'] in {'gaps','two','pair','pick'}]
        self.assertEqual(len(choice),100)
        self.assertEqual(sum(map(check_options, choice)),984)
        for row in choice:
            for lang in ('de','en'):
                # Keep the original key intact. Only damage an unkeyed option.
                bad=deepcopy(row)
                opts=bad[lang][5]
                i=next(p for p in range(len(opts)) if p not in row['key'])
                opts[i]=opts[row['key'][0]]
                with self.assertRaises(ValueError, msg=(lang,row['id'])):
                    check_options(bad)

    def test_equivalent_probabilities_rejected(self):
        drafts=load(Path(__file__).with_name('retired.json'))
        old=drafts['w009-1']
        self.assertTrue(old['disabled'])
        previous=old['previous']
        current=next(p for p in self.pages if p['id']==previous['id'])
        self.assertEqual(previous['key'],current['key'])
        for lang in ('de','en'):
            bad=deepcopy(current)
            bad[lang][5]=previous[lang][5]
            self.assertEqual(len(set(bad[lang][5])),4)
            with self.assertRaisesRegex(ValueError, "w009-1"):
                check(bad)

    def test_mutated_answers(self):
        for row in self.pages:
            bad=deepcopy(row)
            if bad['key'] is not None:
                bad['key'][0]+=1
                with self.assertRaises((ValueError, AssertionError),msg=row['id']):
                    check(bad)
        bad=deepcopy(self.pages)
        bad[0]['de'][3]=''
        with self.assertRaises(ValueError):
            audit_pages(bad)

    def test_curriculum_and_supplements(self):
        rows=[r for k,r in self.rows.items() if k.startswith('sheet/')]
        self.assertEqual(set(range(51))|{None},{r['catalogue'] for r in rows})
        self.assertEqual(set(FORMATS.values()),{r['format']for r in rows})
        from tools.coverage.curriculum import SKILLS
        self.assertEqual({k for k in SKILLS if k.startswith('M.')},
                         {code for r in rows for code in r['competences']})
        self.assertEqual({131,132,133,134},{p['exercise']for p in self.pages if p['catalogue'] is None})
        # The original frozen comparison must not be relabelled as a new holdout.
        present={(r['catalogue'],r['format'])for r in rows}
        self.assertTrue(all((int(t[:-1]),FORMATS[t[-1]]) in present for g in JANUARY for t in g.split()))

    def test_demand_match_requires_exact_operation(self):
        units=opportunities(self.rows)
        self.assertEqual(scores(units)['ma'],100.)
        self.assertEqual(sum(r['narrow'] for r in review(units)),84)
        # Another task on the same broad topic cannot cover the hidden operation.
        without=opportunities({k:v for k,v in self.rows.items() if not k.startswith('sheet/w031-')})
        self.assertEqual(scores(without)['ma'],100.)
        self.assertEqual(sum(r['narrow'] for r in review(without)),83)
        one=opportunities({k:v for k,v in self.rows.items() if k.startswith('sheet/') and k.endswith('-0')})
        self.assertEqual(sum(r['narrow'] for r in review(one)),84)
