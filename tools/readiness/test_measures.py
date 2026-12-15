from pathlib import Path
from datetime import date, timedelta
import json
import tempfile
import unittest

from tools.coverage.registry import inventory
from tools.readiness.learning import classify, competences, evidence
from tools.readiness.mocks import LIMITS, rate, summarise
from tools.readiness.report import build, describe
from tools.readiness.test_reader import event, lines

TODAY=date(2026,12,14)


def response(k,delta=0,ok=True,**kw):
    d=date(2026,1,1)+timedelta(days=delta)
    return event(**{**dict(id=k,timestamp=d.isoformat()+"T09:00:00Z",local_date=d.isoformat(),
                            correct=ok, confidence=None),**kw})


def pair(index,stage,lag=0,ok=True,why=True,**kw):
    key=f"ma_rate_{index:02}"
    offset=(0,0,7,30,90)[stage]
    return [response("check/"+key,lag,ok,stage=stage,offset=offset,lag_days=lag,**kw),
            response("reason/"+key,lag,why,stage=stage,offset=offset)]


def proof(k="M",title="2026-05",**kw):
    row=dict(key=k, title=title, done=True, fair=True, valid=True,time_ok=True,
             durations=LIMITS[k], flags=[True,True,True], grade=1, score="20,0", passed=True,
             day="2026-10-12", rubric=[[2]*4,[1]*4], action="PRIVATE", evidence="PRIVATE")
    row.update(kw)
    return row


class Reporting(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank=inventory()

    def test_calendar_and_unseen_only(self):
        rows=[response("ac/1/1"),response("ac/1/2",7,True,offset=7,lag_days=7),
              response("ac/1/2",14,False,offset=7),response("ac/1/3",30,False,offset=30),
              response("ac/1/4",90,True,offset=90,hints_used=True)]
        decisions,issues=classify(rows,self.bank)
        scores=evidence(decisions)
        self.assertEqual(scores["delayed"]["7"],dict(rate(1,1),median_days=7,considered=2))
        self.assertEqual(scores["delayed"]["30"]["right"],0)
        self.assertEqual(scores["delayed"]["30"]["n"],1)
        self.assertEqual(scores["delayed"]["90"]["n"],0)
        self.assertEqual(scores["repeat"]["7"]["n"],1)
        self.assertEqual(scores["repeat"]["7"]["right"],0)
        self.assertEqual(scores["transfer"]["n"],0)
        self.assertEqual(issues["outside_window_or_no_anchor"],1)

    def test_late_and_interrupted(self):
        for lag,mods in [(6,{}),(11,{}),(7,{"resumed":True}),(7,{"lag_days":999}),(7,{"interrupted":True})]:
            r=[response("ac/1/1"),response("ac/1/2",lag,offset=7,**mods)]
            self.assertEqual(evidence(classify(r,self.bank)[0])["delayed"]["7"]["n"],0)
        warmup=[response("ac/1/1"),response("ac/1/0",7),response("ac/1/2",7,offset=7)]
        self.assertEqual(evidence(classify(warmup,self.bank)[0])["delayed"]["7"]["n"],0)

    def test_fast_checking_excludes_both_sides_and_cannot_unlock_transfer(self):
        hit=response("practice/ma-1/0",confidence=95,instant_mode=True,automatic=True)
        miss=response("practice/ma-2/0",confidence=95,instant_mode=True,ok=False)
        cases,issues=classify([hit,miss],self.bank)
        self.assertFalse(issues)
        result=evidence(cases)
        self.assertEqual(result["first_seen"]["n"],0)
        self.assertEqual(result["instant_practice"],rate(1,2))
        self.assertEqual(result["calibration"]["n"],0)
        self.assertEqual({r["excluded"] for r in cases},{"instant check practice"})
        first=dict(hit,automatic=False,instant_mode=False)
        second=response("practice/ma-1/1",1)
        self.assertEqual(evidence(classify([hit,second],self.bank)[0])["transfer"]["n"],0)
        self.assertEqual(evidence(classify([first,second],self.bank)[0])["transfer"]["n"],1)
        assisted=dict(second,instant_mode=True,hints_used=True)
        self.assertEqual(evidence(classify([first,assisted],self.bank)[0])["instant_practice"]["n"],0)

    def test_checks_reason_calibrates_answer_only(self):
        r=pair(1,0,confidence=75)+pair(2,1,1,why=False,confidence=25)+pair(3,2,7)
        scored,issues=classify(r,self.bank)
        self.assertFalse(issues)
        v=evidence(scored)
        self.assertEqual(v["transfer"],rate(0,1))
        self.assertEqual(v["delayed"]["7"]["n"],1)
        self.assertEqual(v["calibration"]["gap_pp"],-50)
        self.assertEqual(v["calibration"]["brier"],.3125)
        self.assertEqual(v["first_seen"],rate(2,3))
        self.assertEqual(competences(scored)["M.3.4.3"]["challenge"],rate(1,2))
        scored,issues=classify(r[:-1],self.bank)
        self.assertEqual(issues["missing_reason"],1)
        self.assertEqual(evidence(scored)["delayed"]["7"]["n"],0)

    def test_no_transfer_from_reuse_or_aids(self):
        for other in (pair(1,1,1),pair(2,1,1,split=True),pair(3,1,1,hints_used=True),
                      pair(1,1,1,automatic=True),pair(2,1,1,first=False)):
            self.assertEqual(evidence(classify(pair(1,0)+other,self.bank)[0])["transfer"]["n"],0)
        self.assertEqual(evidence(classify(pair(2,1,1),self.bank)[0])["transfer"]["n"],0)
        practice=[response("practice/ma-1/0"),response("practice/ma-1/1",1)]
        self.assertEqual(evidence(classify(practice,self.bank)[0])["transfer"]["n"],1)
        seen=classify(practice,self.bank,{"practice/ma-1/1": (0,True)})[0]
        self.assertEqual(evidence(seen)["transfer"]["n"],0)
        cross=classify([response("gate/ma1.3"),*practice],self.bank)[0]
        self.assertFalse(cross[1]["fresh"])

    def test_badges_and_repeats_cannot_pass(self):
        docs={"version":1,"marks":{},"xp":99999,"goal":1,"streak":365,
              "billing":"PRIVATE","proof":[proof("M",valid=False)]}
        events=[event(i+1,source="PRIVATE",draft="PRIVATE") for i in range(100)]
        with tempfile.TemporaryDirectory() as td:
            p=Path(td)
            (p/"stand.json").write_text(json.dumps(docs))
            journal=p/"brp-evidence-v1"
            journal.mkdir()
            (journal/"answers-test.jsonl").write_bytes(lines(*events))
            report=build(p,TODAY)
            self.assertEqual(report["learning"]["first_seen"],rate(1,1))
            self.assertEqual(report["learning"]["transfer"],rate(0,0))
            self.assertEqual(report["historical_exposures"],0)
            for x in report["mocks"]["subjects"].values():
                self.assertIsNone(x["pct"])
            self.assertNotIn("PRIVATE",json.dumps(report)+describe(report,True))

    def test_a_typed_number_cannot_assess_the_method(self):
        rows=[response("math/open-2",work=True),response("math/open-3",work=True)]
        skills=competences(classify(rows,self.bank)[0])
        self.assertEqual(skills["M.B"]["independent"],rate(2,2))
        self.assertEqual(skills["M.B"]["evidence"],"initial only")
        for code in ("M.A","M.C"):
            self.assertEqual(skills[code]["independent"],rate(0,0))
            self.assertEqual(skills[code]["evidence"],"needs a reader")
            self.assertEqual(skills[code]["open"],2)

    def test_probe_evidence_separates_delayed_and_changed(self):
        def observe(seq):
            return competences(classify(seq,self.bank)[0])["M.3.4.3"]
        a=pair(1,0)+pair(2,1,1)
        self.assertEqual(observe(a)["evidence"],"changed hits only")
        good=observe(a+pair(3,2,7))
        self.assertEqual(good["changed"],rate(1,1))
        self.assertEqual(good["delayed"],rate(1,1))
        self.assertEqual(good["challenge"],rate(2,2))
        self.assertEqual(good["evidence"],"delayed and changed hits")
        self.assertEqual(observe(a+pair(3,2,7,why=False))["evidence"],"check a missed probe")

    def test_target_language_and_open_work(self):
        rows=[response("ac/1/1",language="en"),response("write/de-paket-1/0",ok=None,kind="open"),
              response("math/open-1",work=False),response("ac/3/1",ok=False,confidence=95)]
        scores=classify(rows,self.bank)[0]
        self.assertFalse(scores[0]["direct"])
        self.assertEqual(scores[2]["excluded"],"missing method")
        self.assertEqual(evidence(scores)["calibration"]["brier"],.9025)
        self.assertEqual(competences(scores)["M.3.1.2"]["independent"],rate(0,1))


class MockScores(unittest.TestCase):
    def group(self,rows):
        return summarise({"proof":rows},TODAY)

    def test_own_german_presentation_excluded_even_if_passed(self):
        r=self.group([proof("DM",title="paper-01",stimulus="de-paket-1"),
                      proof("DM",title="FLUX DM / de-paket-2 / 1"),proof("DM",title="other article")])
        self.assertEqual(r["components"]["DM"]["n"],1)
        self.assertEqual(r["components"]["DM"]["excluded"]["internal German rehearsal"],2)

    def test_real_project(self):
        item=proof("B",reader_checked=True,project_review=[[2,1],[10,1],[20,1]],weak="PRIVATE")
        self.assertEqual(self.group([item])["components"]["B"]["right"],1)
        for changes in (dict(reader_checked=False),dict(project_review=[]),dict(weak="  "),
                        dict(project_review=[[0,1],[1,1],[2,1]]),dict(flags=[True,True,False]),
                        dict(project_review=[[1,1],[2,1],[3,0]])):
            self.assertEqual(self.group([{**item,**changes}])["components"]["B"]["n"],0)
        failed=dict(item,project_review=[[2,1],[10,0],[20,0]],passed=False,grade=0)
        self.assertEqual(self.group([failed])["components"]["B"]["pct"],0)
        self.assertNotIn("PRIVATE",json.dumps(self.group([failed])))
        self.assertEqual(self.group([proof("B")])["components"]["B"]["n"],0)

    def test_threshold_and_uncertainty(self):
        r=self.group([proof(),proof(title="2024-05",score="19,5",passed=False)])
        self.assertEqual(r["subjects"]["ma"]["pct"],50.)
        self.assertAlmostEqual(r["subjects"]["ma"]["low"],9.5,places=1)
        self.assertAlmostEqual(r["subjects"]["ma"]["high"],90.5,places=1)
        self.assertEqual(rate(0,0)["high"],100.)
        self.assertEqual(rate(1,1)["low"],20.7)
        self.assertEqual(rate(0,1)["high"],79.3)

    def test_duplicate_and_aborted_material(self):
        result=self.group([proof(valid=False),proof(),proof(title="2024-04")])
        self.assertIsNone(result["subjects"]["ma"]["pct"])
        self.assertEqual(sum(result["components"]["M"]["excluded"].values()),3)

    def test_reject_incomplete_or_contradictory_evidence(self):
        for options in [dict(durations=[0]),dict(durations=[40]),dict(durations=[16201]),
                        dict(done=False),dict(fair=False),dict(grade=1,score="17"),
                        dict(score="20.1"),dict(score="42.5"),dict(title="bad"),
                        dict(flags=[False]),dict(time_ok=False),dict(day="2027-01-01")]:
            self.assertIsNone(self.group([proof(**options)])["subjects"]["ma"]["pct"])
        for k,r in [("E",[1800,170,120,120,120]),("BM",[900,180,180]),("BP",[297,10,10,10])]:
            self.assertEqual(self.group([proof(k,durations=r)])["components"][k]["n"],0)

    def test_german_rubric_and_required_components(self):
        bad=[[2,0,2,3],[2,2,3,2]]
        self.assertEqual(self.group([proof("D",rubric=bad)])["components"]["D"]["n"],0)
        weak=[[1,1,0,1],[1,1,3,3]]
        rows=[proof("D",rubric=weak,compensation=True)]
        self.assertEqual(self.group(rows)["subjects"]["de"]["missing"],["DM"])
        rows.append(proof("DM",grade=0,passed=False))
        self.assertEqual(self.group(rows)["subjects"]["de"]["pct"],0)
        self.assertEqual(self.group([proof("D",rubric=weak)])["components"]["D"]["n"],0)
        self.assertEqual(self.group([proof("D",rubric=weak,grade=0,passed=False)])["components"]["D"]["n"],1)
        self.assertEqual(self.group([proof("B",reader_checked=True,weak="review",project_review=[[4,1],[9,1],[22,1]]),proof("BP")])["subjects"]["bw"]["missing"],["BM"])
