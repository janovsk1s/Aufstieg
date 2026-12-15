import json
from pathlib import Path
import tempfile
import unittest

from tools.content.solutions import fixed_checks
from tools.coverage.registry import inventory
from tools.readiness.gameplay import GAMES
from tools.readiness.learning import classify, evidence
from tools.readiness.reader import normalise
from tools.readiness.report import build
from tools.readiness.test_measures import response
from tools.readiness.test_reader import lines

from .contract import audit, replay


class GamePool(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank = inventory()
        cls.methods, errors = fixed_checks(cls.bank)
        assert not errors

    def test_published_pool_and_timings(self):
        result = audit(self.bank,self.methods)
        self.assertEqual(sum(result["budgets"].values()), 324)
        self.assertEqual(set(result["resources"]), GAMES - {"shop"})
        self.assertGreater(result["resources"]["aurora"],300)
        self.assertGreater(result["budgets"]["x"],0)
        self.assertGreater(result["budgets"]["m"],50)

    def test_broken_target_fails(self):
        item="gate/ma5.5"
        target=self.bank[item]["equivalent"]
        changed={**self.bank, target:dict(self.bank[target],status="retired")}
        with self.assertRaisesRegex(ValueError, "canonical pool"):
            audit(changed,self.methods)
        methods=self.methods.copy()
        del methods["press/0/0"]
        with self.assertRaisesRegex(ValueError, "key verification"):
            audit(self.bank, methods)

    def test_timers_exclude_even_cold_success_but_still_consume_novelty(self):
        hot = response("practice/ma-1/0",game="sprint",pressure=True,confidence=95)
        other = response("practice/ma-1/1",1,game="sprint",pressure=True)
        for start in [hot,response("gate/ma1.3")]:
            trials,issues=classify([start,response("practice/ma-1/0",2),response("practice/ma-1/1",3)],self.bank)
            self.assertFalse(issues)
            self.assertEqual(trials[0]["excluded"],"game practice")
            self.assertFalse(trials[1]["fresh"])
            self.assertEqual(evidence(trials)["transfer"]["n"],0)
        trials,_=classify([response("practice/ma-1/0"),other],self.bank)
        self.assertTrue(trials[1]["fresh"])
        self.assertFalse(trials[1]["transfer"])
        grammar=response("edit/dp_report/0",game="grammar",pressure=False)
        self.assertEqual(classify([grammar],self.bank)[0][0]["excluded"],"")
        self.assertEqual(classify([dict(grammar,pressure=True)],self.bank)[0][0]["excluded"],"game practice")

    def test_flow_rejects_normal_profile_bad_clocks_and_extra_fields(self):
        with self.assertRaisesRegex(ValueError,"disposable"):
            replay("brp-evidence-v1/answers-player-0.jsonl")
        with tempfile.TemporaryDirectory() as td:
            folder=Path(td)/"probe-checks-layout-1-flow-brp-evidence-v1"
            folder.mkdir()
            path=folder/("answers-"+"a"*24+"-0.jsonl")
            a=dict(response("gate/ma5.5"),game="dispatch",pressure=True,
                   canonical=self.bank["gate/ma5.5"]["equivalent"])
            path.write_bytes(lines(dict(a,raw_input="test")))
            with self.assertRaisesRegex(ValueError,"unknown field"):
                replay(path)
            path.write_bytes(lines(dict(a,ms=1),dict(a,ms=4)))
            with self.assertRaisesRegex(ValueError,"different times"):
                replay(path)
            path.write_bytes(lines(dict(a,ms=1)))
            with self.assertRaisesRegex(ValueError,"missing or unreadable"):
                replay(path)

    def test_stream_and_context_whitelist(self):
        base=response("gate/ma5.5",game="sprint",pressure=False)
        self.assertNotIn("note",normalise(dict(base,note="private")))
        for bad in [dict(game="free text"),dict(game=[]),dict(pressure=1),dict(game=None)]:
            self.assertIsNone(normalise({**base,**bad}))
        with tempfile.TemporaryDirectory() as td:
            p=Path(td)
            folder=p/"brp-evidence-v1"
            folder.mkdir()
            rows=[dict(base,event="a"*24+"-"+str(i+1),pressure=bool(i%2),note="private")
                  for i in range(10)]
            (folder/"answers-simulation-0.jsonl").write_bytes(lines(*rows))
            report=build(p)
            self.assertEqual(report["games"]["sprint"],{"timed":5,"untimed":5})
            self.assertEqual(report["learning"]["first_seen"]["n"],0)
            self.assertEqual(report["learning"]["calibration"]["n"],0)
            self.assertNotIn("private",json.dumps(report))
            self.assertTrue(all(v["pct"] is None for v in report["mocks"]["subjects"].values()))
