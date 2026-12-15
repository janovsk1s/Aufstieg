import csv
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from tools.coverage.registry import inventory, project
from tools.coverage.report import opportunities, scores
from tools.item_analysis.analysis import summarise as analysis
from tools.readiness.learning import classify, evidence
from tools.readiness.report import build
from tools.readiness.test_measures import response, TODAY
from tools.readiness.test_reader import lines
from .groups import audit, manifest, merged, projected, verify


class CanonicalTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank=inventory()
        cls.map=manifest(cls.bank)

    def test_exact_frozen_crosswalk_and_membership(self):
        with (project().parent/'reports/brp/after/overlap.csv').open(encoding='utf-8-sig',newline='') as f:
            frozen={r['item']:r['same_problem']for r in csv.DictReader(f)}
        mapping={id:root for root,ids in self.map.items() for id in ids[1:]}
        self.assertEqual(len(frozen),103)
        self.assertEqual(frozen,mapping)
        self.assertEqual(sum(len(ids)==3 for ids in self.map.values()),3)
        counts=audit(self.bank,project())
        self.assertEqual((counts['exact'],counts['reviewed'],counts['unresolved']),(93,10,0))
        keep={k:v for k,v in self.bank.items() if k==v['equivalent']}
        self.assertEqual(scores(opportunities(keep)),scores(opportunities(self.bank)))

    def test_all_variants_replayed_both_directions(self):
        for root,ids in self.map.items():
            for a in ids:
                for b in ids:
                    rows=[response(a),response(b,7,canonical='forged/identity')]
                    trials,_=classify(rows,self.bank)
                    self.assertEqual([r['id'] for r in trials],[a,b])
                    self.assertEqual([r['canonical']for r in trials],[root,root])
                    self.assertFalse(trials[1]['fresh'])
                    self.assertFalse(trials[1]['transfer'])
                    self.assertLessEqual(evidence(trials)['first_seen']['n'],1)
                    self.assertTrue(set(analysis(trials)).issubset({root}))

    def test_no_familiar_anchor_or_repeat_transfer(self):
        a,b,c='gate/ma1.3','practice/ma-1/0','practice/ma-1/1'
        rows=[response(a),response(b,7),response(c,9)]
        self.assertEqual(evidence(classify(rows,self.bank)[0])['transfer']['n'],0)
        rows=[response(b),response(c,3),response(c,10)]
        self.assertEqual(evidence(classify(rows,self.bank)[0])['transfer']['n'],1)
        prior={a:(1000,True),b:(990,False)}
        self.assertEqual(projected(prior,self.bank),{a:(1000,True)})
        self.assertFalse(classify(rows,self.bank,prior)[0][0]['fresh'])

    def test_migration_is_read_only_and_keeps_raw_events(self):
        root='mission/ma5/transfer'
        ids=self.map[root]
        with tempfile.TemporaryDirectory() as td:
            p=Path(td)
            folder=p/'brp-evidence-v1'
            folder.mkdir()
            events=[response(k,day,False,event='a'*24+'-'+str(day+1))for day,k in enumerate(ids)]
            (folder/'answers-legacy-0.jsonl').write_bytes(lines(*events))
            (p/'stand.json').write_text(json.dumps(dict(version=1,marks={},sprint={'history':[
                {'id':'ma5','variant':5,'date':20000,'correct':False}]})),'utf8')
            def snapshot():
                return {f:hashlib.sha256(f.read_bytes()).digest() for f in p.rglob('*') if f.is_file()}
            original=snapshot()
            for _ in range(2):
                r=build(p,TODAY)
                self.assertEqual(r['historical_exposures'],1)
                self.assertEqual(r['subjects']['ma']['logged'],3)
                self.assertEqual(r['learning']['first_seen']['n'],0)
                self.assertEqual(r['learning']['transfer']['n'],0)
                self.assertIsNone(r['mocks']['subjects']['ma']['pct'])
                self.assertEqual(snapshot(),original)

    def test_validation_fails_closed(self):
        a,b,c=self.map['mission/ma5/transfer']
        for links in [[(a,b),(b,a)],[(a,b),(c,b)],[(a,'missing/item')],[(a,'ac/65/0')]]:
            with self.assertRaises(ValueError):
                merged(self.bank,links)
        with self.assertRaisesRegex(ValueError,'unresolved identical'):
            verify(self.bank|{'fake/1':dict(self.bank[a],id='fake/1',equivalent='fake/1')})
        with self.assertRaisesRegex(ValueError,'mismatch|inconsistent'):
            verify(self.bank|{a:dict(self.bank[a],key=-45)})
