import json
from datetime import date
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from tools.calibration.bench import verify, reference
from tools.readiness.agreement import checks, compare, grade
from tools.readiness.mocks import summarise
from tools.readiness.report import build, describe
from tools.readiness.test_measures import proof

TODAY=date(2026,12,14)


def hand(values, agree, **changes):
    ref=dict(v=1,values=values,day="2026-12-01",independent=True,agree=agree)
    ref.update(changes)
    return ref


class Calibration(unittest.TestCase):
    def test_external_keys(self):
        result=verify()
        self.assertEqual((result["papers"],result["instructions"],result["authorised_halves"]),(3,126,15))
        self.assertEqual(len(reference("2026-05")),42)
        self.assertEqual(result["external_vbs_performances"],0)

    def test_cuts(self):
        self.assertEqual([grade(i*.5) for i in range(85)], [5]*40+[4]*10+[3]*12+[2]*12+[1]*11)
        for invalid in [True,None,-.5,20.4,42.5,float("nan")]:
            self.assertIsNone(grade(invalid))

    def test_mismatch_and_old_checks(self):
        r=proof(score='42')
        a=hand([24,17.5],False)
        b=hand([24,18],True)
        self.assertEqual(compare(r,a)['delta'],-.5)
        for seq,expected in [([], 'missing'),([a],'disagree'),([a,b],'agree'),([a,{**b,'independent':False}],'disagree'),
                             ([b,a],'disagree'),([{**b,'agree':False}],'invalid'),
                             ([{**b,'day':'2026-10-10'}],'invalid'),([dict(b,day="2026-12-19")],'invalid')]:
            self.assertEqual(checks({**r,"score_checks":seq},TODAY)['state'],expected)
        for invalid in [[25,17],[24.25,17.75],[None,1],[True,1],[1],[],["20",4]]:
            self.assertIsNone(compare(r,hand(invalid,True)))

    def test_different_subtotals(self):
        row=proof(math_marks=['01111','1111','1111','111','1111','1111','1111111','1111','1111111'],score="41")
        self.assertFalse(compare(row,hand([24,17],False))['agree'])
        self.assertTrue(compare(row,hand([23,18],True))['agree'])

    def test_blind_second_sitting_cannot_replace_baseline(self):
        first=proof()
        later=proof(title="2026-09",score_checks=[hand([10,10],True)])
        for rows,expected in [([first,later],"unvalidated"),([later],"hand comparison agrees"),
                              ([first,dict(later,title=first['title'])],"unvalidated")]:
            subject=summarise(dict(proof=rows),TODAY)["subjects"]["ma"]
            self.assertEqual(subject["validation"],expected)
        row=proof("D",score_checks=[hand([1,1,1],True,decision=True)])
        self.assertIsNone(compare(row,hand([1,1,0],False,decision=True)))
        self.assertEqual(summarise(dict(proof=[row]),TODAY)["subjects"]["de"]["validation"],"unvalidated")
        partner=proof('DM',score_checks=[hand([1,1,1],True,decision=True)])
        self.assertEqual(summarise(dict(proof=[row,partner]),TODAY)["subjects"]["de"]["validation"],"hand comparison agrees")

    def test_original_grade_and_private_data(self):
        r=proof("E",score_checks=[hand([1,1,1],False,decision=False,extra="PRIVATE")])
        with TemporaryDirectory() as temp:
            path=Path(temp)
            saved=path/'stand.json'
            saved.write_text(json.dumps(dict(version=1,marks={},proof=[r])),'utf-8')
            before=saved.read_bytes()
            report=build(path,TODAY)
            self.assertEqual(saved.read_bytes(),before)
            self.assertIn("unvalidated",describe(report))
            self.assertIn("disagree",describe(report))
            self.assertEqual(report["mocks"]["components"]["E"]["right"],1)
            self.assertNotIn("PRIVATE",json.dumps(report))
