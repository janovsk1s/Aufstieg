import unittest

from tools.coverage.registry import inventory
from tools.readiness.learning import classify, evidence
from tools.readiness.reader import normalise
from tools.readiness.test_reader import event


def show(n,id):
    return event(n,id=id,kind="exposure",correct=None,hints_used=None,confidence=None)


class FirstLook(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank=inventory()
        cls.first="practice/ma-1/0"
        cls.second="practice/ma-1/1"

    def test_submit_within_session(self):
        a,b=self.first,self.second
        stream=[show(1,a),event(2,id=a,display=1),show(3,b),event(4,id=b,display=3)]
        rows,notices=classify([normalise(r) for r in stream],self.bank)
        self.assertEqual(len(rows),2)
        self.assertEqual(notices,{})
        self.assertEqual(evidence(rows)["transfer"]["right"],1)
        self.assertEqual(evidence(rows)["unanswered"],0)
        self.assertEqual(evidence(rows)["presentations"],2)

    def test_peek_reopen_across_restart(self):
        a,b=self.first,self.second
        stream=[show(1,a),event(2,id=a,display=1),show(3,b)]
        for row in (show(1,b),event(2,id=b,display=1)):
            stream.append(dict(row,event=row["event"].replace("a","b")))
        rows,_=classify(stream,self.bank)
        self.assertEqual(evidence(rows)["unanswered"],1)
        self.assertEqual(evidence(rows)["first_seen"]["n"],1)
        self.assertEqual(evidence(rows)["transfer"]["n"],0)
        self.assertFalse(rows[-1]["fresh"])

    def test_cannot_join_alias_or_bad_serial(self):
        a,b=self.first,self.second
        rows,issues=classify([show(1,"gate/ma1.3"),event(2,id=a,display=1),
                              event(3,id=b,display=19)],self.bank)
        self.assertEqual(issues["presentation_mismatch"],2)
        self.assertFalse(rows[1]["fresh"])
        self.assertEqual(evidence(rows)["first_seen"]["n"],0)
        self.assertIsNone(normalise(event(display=0)))
