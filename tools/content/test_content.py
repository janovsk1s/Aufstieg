import unittest,copy
from tools.coverage.registry import project,load,inventory
from tools.content.solutions import fixed_checks,business_models
from tools.content.validate import verify_shape,validate

class ContentTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows=inventory()

    def test_all_keys(self):
        methods,errors=fixed_checks(self.rows)
        self.assertEqual([],errors)
        self.assertEqual(2509+112,sum(not k.startswith('sheet/') for k in methods))
        self.assertEqual(416,sum(k.startswith('sheet/') for k in methods))
        self.assertEqual(93,sum(bool(v['alias']) for v in self.rows.values()))
        self.assertEqual([],verify_shape(self.rows))
        self.assertEqual(validate()['errors'],[])

    def test_retired_versions(self):
        from tools.content.validate import HERE,frozen_audit,retired_issues
        import tempfile,json
        from pathlib import Path
        self.assertEqual(len(frozen_audit()['issues']),9)
        old=load(HERE/'retired.json')
        current=load(project()/'academy/practice.json')
        for id,info in old.items():
            _,lid,n=id.split('/')
            self.assertTrue(info["disabled"])
            for lang,v in info["previous"].items():
                self.assertEqual(current[lid][lang][int(n)][1],v[1])
        self.assertIn('[0, 5]',current['16']['en'][0][2])
        self.assertIn('[−5, 0]',current['24']['en'][4][2])
        self.assertIn('C(5, 2)',current['40']['en'][3][2])
        self.assertNotIn('season',current['67']['native'][3][0].lower())
        with tempfile.TemporaryDirectory() as test:
            dst=Path(test)/'academy'
            dst.mkdir()
            current['55']['native'][0]=old['ac/55/0']['previous']['native']
            (dst/'practice.json').write_text(json.dumps(current),'utf8')
            self.assertEqual(list(retired_issues(Path(test))),['ac/55/0'])

    def test_shared_lessons(self):
        import json
        module=project().parent/'FLUX-Mobile/www/lessons.js'
        phone=json.loads(module.read_text("utf8").strip().removeprefix('window.FLUX_DATA=').removesuffix(';'))
        self.assertEqual(load(project()/'academy/practice.json'),phone['quiz'])

    def test_damaged_keys(self):
        rows=self.rows.copy()
        for k,key in [('ac/0/0',['5']),('ac/55/0',['wrong']),('gate/bw8.0',599),('math/open-2',.6),('paper-drill/paper-04-0-0',10)]:
            rows[k]=dict(rows[k],key=key)
        failures={k for k,*_ in fixed_checks(rows)[1]}
        self.assertTrue({'ac/0/0','ac/55/0','gate/bw8.0','math/open-2','paper-drill/paper-04-0-0'}<=failures)

    def test_context_answers_are_reproducible_without_relying_on_hash(self):
        from tools.content.ordered import solutions
        keys=solutions(project())
        self.assertEqual(len(keys),271)
        rows=self.rows.copy()
        for k in keys:
            rows[k]=dict(rows[k],key=["wrong"])
        methods,errors=fixed_checks(rows)
        self.assertEqual({k for k,m in methods.items() if m=="independent contextual completion"},set(keys))
        self.assertTrue(set(keys)<={k for k,*_ in errors})

    def test_revealed_words_must_contain_the_same_unique_value(self):
        from tools.content.validate import numeric_options,printed_value
        gates=load(project()/"sprint/fragen.json")
        en=load(project()/"i18n/gates.en.json")
        errors,ranks=numeric_options(gates,en)
        self.assertFalse(errors)
        self.assertEqual((sum(ranks["de"]),sum(ranks["en"])),(166,123))
        self.assertEqual(printed_value("−2 500,5 €","de"),-2500.5)
        with self.assertRaises(ValueError):
            printed_value("from 1 to 3","en")
        gates["ma0"][0][2]="14,0 €"
        en["ma0.0"][1]="€41"
        errors,_=numeric_options(gates,en)
        self.assertEqual(set(errors),{"printed options de ma0.0","printed options en ma0.0"})

    def test_duplicates(self):
        rows=self.rows.copy()
        rows['fake']=dict(rows['ac/0/0'],id='fake')
        self.assertIn('fake duplicates ac/0/0',verify_shape(rows))
        rows['fake']=dict(rows['fake'],options=['a','a'],key=1)
        self.assertTrue(any('repeated' in s for s in verify_shape(rows)))

    def test_models(self):
        cases=load(project()/'learning/cases.json')
        self.assertEqual([],list(business_models(cases)))
        cases[0]['reason']='there is no reduction'
        self.assertTrue(list(business_models(cases)))
