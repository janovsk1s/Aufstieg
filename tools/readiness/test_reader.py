import json
import hashlib
from pathlib import Path
import tempfile
import unittest

from tools.readiness.reader import normalise, prior_exposures, read_save, stream


def event(serial=1, **overrides):
    v = dict(v=1, id="ac/1/1", event="a"*24 + "-" + str(serial),
             timestamp="2026-01-03T11:22:30Z", local_date="2026-01-03",
             kind="answer", language="de", ms=1430, correct=True,
             confidence=75, hints_used=False, interrupted=False)
    return {**v, **overrides}


def lines(*rows):
    return "".join(json.dumps(r)+"\n" for r in rows).encode()


class Journal(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)

    def test_strict_no_text(self):
        self.assertEqual(normalise(event(draft="private", secret="test", grade="cool")), event())
        for data in (dict(id="ac/1/.."), dict(id="ac/private note"), dict(ms=True),
                     dict(v=2), dict(kind="timeout"), dict(correct="false"), dict(confidence=52),
                     dict(hints_used=0), dict(local_date="2025-01-02"), dict(kind=[]),
                     dict(automatic="true"), dict(interrupted=None), dict(ms=float("nan"))):
            self.assertIsNone(normalise(event(**data)))

    def test_order_and_truncation(self):
        p = self.folder/"answers-1.jsonl"
        p.write_bytes(lines(event(10), event(2), event(1), event(1)) + b"\xff\n" + b'{"missing":')
        rows, issues = stream(self.folder)
        self.assertEqual([r["event"] for r in rows], [event(i)["event"] for i in [1,2,10]])
        self.assertEqual(issues, {"incomplete_line":1,"invalid_line":1,"duplicate":1})

    def test_retractions_cannot_remove_other_results(self):
        hit = event(1, automatic=True)
        void = event(2, kind="void", confidence=None, correct=None, voids=hit["event"])
        miss = event(3, correct=False)
        abuse = dict(void, event=event(4)["event"], voids=miss["event"])
        for bad in (dict(void, id="ac/2/1"), dict(void, event="f"*24+"-2")):
            (self.folder/"answers-a.jsonl").write_bytes(lines(hit,bad))
            self.assertEqual(stream(self.folder), ([hit],{"invalid_retraction":1}))
        (self.folder/"answers-a.jsonl").write_bytes(lines(hit,void,miss,abuse))
        (self.folder/"answers-b.jsonl").write_bytes(lines(event(5),event(5,correct=False)))
        rows, issues = stream(self.folder)
        self.assertEqual(rows,[miss])
        self.assertEqual(issues,{"conflict":1,"cancelled_hit":1,"invalid_retraction":1})

    def test_old_saves_are_read_only(self):
        example = {"version":1.0, "marks":{}, "xp":999, "streak":999, "notes":"private",
                   "studio":{"history":[dict(id="open-1", result="miss", date=20000, text="private")]},
                   "sprint":{"history":[dict(id="ma1",variant=0,correct=True,date=20100)]}}
        (self.folder/"stand.bak").write_bytes(lines(example))
        (self.folder/"stand.json").write_bytes(b"partial")
        def digests():
            return {p.name:hashlib.sha256(p.read_bytes()).digest() for p in self.folder.iterdir()}
        before = digests()
        for _ in range(2):
            save, issues = read_save(self.folder)
            self.assertEqual(issues, {"invalid_save":1, "using_backup":1})
            self.assertEqual(prior_exposures(save, {"math/open-1":{}, "gate/ma1.0":{}}, 20099),
                             {"math/open-1":(20000,True)})
            self.assertEqual(stream(self.folder), ([], {}))
        self.assertEqual(digests(),before)

    def test_no_guessing_from_legacy_rows(self):
        invalid={"academy":{"items":{"1":{"guided": True, "baseline": None, "checks":101}}},
                 "checks": {"ma":{"sessions":[{"rows":[{"id":"a","hit":True}]}]}}}
        self.assertEqual(prior_exposures(invalid,{"check/a", "ac/1/0"},100),
                         {"check/a":(-1,False), "ac/1/0":(-1,None)})
        self.assertEqual(read_save(self.folder), ({},{"no_compatible_save":1}))

    def test_praxis_history_prevents_transfer_on_an_old_changed_problem(self):
        from tools.coverage.registry import inventory
        from tools.readiness.learning import classify, day
        from tools.readiness.test_measures import response
        bank=inventory()
        trials=[response("practice/ma-1/0",work=True),response("practice/ma-1/1",1,work=True)]
        cutoff=day(trials[0])
        events=[dict(id="ma-1",second=True,date=20000,result="miss"),
                dict(id="ma-1",second=True,date=cutoff,result="number")]
        save={"practice_review":{"events":events,"items":{"ma-1":{"first":cutoff,"changed":cutoff}}}}
        old=prior_exposures(save,bank,cutoff)
        self.assertEqual(old["practice/ma-1/1"],(20000,True))
        self.assertTrue(classify(trials,bank)[0][-1]["transfer"])
        observed=classify(trials,bank,old)[0]
        self.assertTrue(observed[0]["fresh"])
        self.assertFalse(observed[-1]["fresh"])
        self.assertFalse(observed[-1]["transfer"])

    def test_text_free_story_grammar_and_pending_history(self):
        phases=["Vermutung","Übung","Transfer","Abruf","Abruf"]
        save={"log":[dict(id="ma0",datum="2023-01-01",phase=p,antwort="PRIVATE")for p in phases],
              "grammar":{"items":{"dp_report":{"last_practice":20001,"seen":[0,1,2.0],
              "checks":[dict(which=2,day=20001,hit=False)]}},
              "pending":{"results":[dict(id="dp_report",which=3,day=20002,hit=True)]}},
              "checks":{"ma":{"pending":{"started":20004,"locked":{"id":"a"},"rows":[{"id":"b"}]}}}}
        keys={"mission/ma0/"+k for k in ("intro","guide","transfer","review","alt")}
        keys.update("edit/dp_report/"+str(i) for i in range(4))
        keys.update(["check/a","check/b"])
        old=prior_exposures(save,keys,20200)
        self.assertEqual(set(old),keys)
        self.assertEqual(old["edit/dp_report/0"],(-1,None))
        self.assertEqual(old["edit/dp_report/2"],(20001,True))
        self.assertNotIn("PRIVATE",str(old))
        self.assertEqual(len([v for v in old if v.startswith("mission/") and old[v][1] is None]),5)
