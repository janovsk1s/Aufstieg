"""Falsification cases for the pre-specified comparison. Synthetic data only."""
import unittest
from tools.coverage.registry import inventory

from .learning import classify
from .mocks import summarise
from .outcomes import comparisons, describe_comparison
from .test_measures import proof, response, TODAY


def results(key, *attempts, trials=()):
    return comparisons(summarise({"proof": list(attempts)}, TODAY), trials)[key]


class OutcomesTest(unittest.TestCase):
    def test_self_mark_repeat_early_or_missing_cannot_count(self):
        row = proof(reader_checked=True)
        for unavailable in ([], [proof()], [dict(row, valid=False),row]):
            self.assertIsNone(results("M", *unavailable)["baseline"])
        pair = results("M", proof(title="2026-01"), row, dict(row,day="2026-11-02"),
                       dict(row, title="2026-09",day="2026-10-18"))
        self.assertIsNone(pair["follow_up"])
        self.assertEqual(pair["earliest"],"2026-10-19")
        self.assertEqual(pair["reviewed"],2)

    def test_first_later_failure_beats_a_better_score(self):
        row = proof(reader_checked=True, day="2026-01-01",title="2025-01")
        later = dict(row, day="2026-01-08", title="2025-09", score="17,5", passed=False)
        best = dict(row, day="2026-01-20", title="2025-05", score="40")
        pair = results("M", row, best, later)
        self.assertEqual(pair["points_change"], -2.5)
        self.assertEqual(pair["days"], 7)
        self.assertIn("unknown",str(describe_comparison(pair)))
        self.assertNotIn("PRIVATE",str(pair))

    def test_german_rubric_is_not_averaged(self):
        row = proof("D",reader_checked=True)
        later = dict(row, day="2026-11-01",title="2026-09",rubric=[[4]*4,[0,3,2,1]],
                     grade=0,passed=False)
        pair = results("D",row,later)
        self.assertEqual(pair["follow_up"]["weaker_text"],
                         dict(content=0,structure=3,expression=2,accuracy=1))
        self.assertIn("positive → negative",str(describe_comparison(pair)))

    def test_intervening_practice_is_descriptive_and_strictly_between(self):
        row = proof(reader_checked=True, day="2026-01-01",title="2025-01")
        later = dict(row,day="2026-01-31",title="2025-09")
        trials,issues = classify([response("ac/1/1",0),response("ac/1/2",7,offset=7),
                                  response("ac/64/1",8),response("ac/2/1",15,language="en"),
                                  response("ac/3/1",30)],inventory())
        self.assertFalse(issues)
        obs = results("M",row,later,trials=trials)["between"]
        self.assertEqual(obs["recorded_days"],2)
        self.assertEqual(obs["first"]["n"],1)
        self.assertEqual(obs["delayed"]["7"]["n"],1)
        self.assertEqual(obs["changed"]["n"],0)

    def test_partner_needed_and_private_titles_dropped(self):
        for k in ("DM","E","BP","BM"):
            row = proof(k,title="private route")
            later = dict(row,day="2026-11-04",title="private second")
            self.assertIsNone(results(k,dict(row,fair=False),later)["follow_up"])
            self.assertIsNone(results(k,row,dict(later,title="  Private  ROUTE "))["follow_up"])
            pair = results(k,row,later)
            self.assertTrue(pair["follow_up"]["passed"])
            self.assertNotIn("private",str(pair))
