from datetime import date,timedelta
from unittest import TestCase

from .fsrs_gate import gate,observations,describe
from .learning import classify,evidence
from .test_measures import response
from tools.coverage.registry import inventory


def synthetic(n=200):
    for offset in (0,7,28,58,88,128):
        d=(date(2026,1,1)+timedelta(days=offset)).isoformat()
        for i in range(n):
            key=f'math/{i}'
            yield dict(canonical=key,bank_id=key,language="de",direct=True,ms=20000,
                       kind="answer",excluded="",correct=i%10!=0,hints_used=False,
                       local_date=d,timestamp=d+'T09:00:00Z')


class FsrsGate(TestCase):
    def test_exact_crossing(self):
        full=gate(synthetic())
        self.assertEqual(full["missing"],{})
        self.assertEqual(full["counts"]["earlier"],800)
        self.assertEqual(full["counts"]["later_misses"],20)
        self.assertEqual(full["counts"]["at_least_30d"],600)
        self.assertEqual(full["holdout_from"],"2026-05-09")
        self.assertFalse(full["scheduler_changed"])
        self.assertIn("eligible for offline comparison"," ".join(describe(full)))
        self.assertIn('transitions',gate(synthetic(199))["missing"])
        self.assertEqual(gate([])["status"],"collect")
        self.assertIsNone(gate([])["holdout_from"])

    def test_outcome_and_time_support(self):
        for result in (True,False):
            r=gate(dict(t,correct=result) for t in synthetic(500))
            self.assertIn("later_misses" if result else "earlier_hits",r["missing"])
        # A burst of observations on one day cannot be split to fake a test set.
        r=gate(list(synthetic(1000))[:2000])
        self.assertEqual(r["counts"]["earlier"],0)
        self.assertIn("span_days",r["missing"])
        self.assertIn("at_least_30d",r["missing"])

    def test_no_aliases_or_dirty_chain(self):
        a,b,c=list(synthetic(1))[:3]
        for kwargs in (dict(bank_id="ac/someone"),dict(canonical="other"),dict(language="en"),
                       dict(hints_used=True),dict(hints_used=None),dict(kind="exposure"),
                       dict(ms=None),dict(ms=0),dict(excluded="retry"),dict(direct=False),
                       dict(game="sprint"),dict(pressure=True),dict(interrupted=True),
                       dict(instant_mode=True),dict(automatic=True),dict(kind="skip")):
            middle=dict(b,**kwargs)
            self.assertEqual(observations([a,middle]),[],kwargs)
            if 'canonical' not in kwargs:
                self.assertEqual(observations([a,middle,c]),[],kwargs)
        midnight=dict(b,timestamp="2026-01-02T00:02:00Z",local_date="2026-01-02")
        self.assertFalse(observations([dict(a,timestamp="2026-01-01T22:52:00Z"),midnight]))
        self.assertEqual(len(observations([a,b,c])),2)

    def test_real_classification_boundary(self):
        bank=inventory()
        rows,_=classify([response("math/open-2",d,ms=7000,work=True) for d in [0,7,37,127]],bank)
        self.assertEqual(gate(rows)["counts"]["transitions"],3)
        self.assertEqual(evidence(rows)["transfer"]["n"],0)
        self.assertEqual(evidence(rows)["first_seen"]["n"],1)
