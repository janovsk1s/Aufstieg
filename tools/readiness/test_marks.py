import json
import tempfile
from pathlib import Path
import unittest

from .marks import reconcile, gaps, LAYOUT, TOPICS
from .mocks import summarise
from .report import build, describe
from .test_measures import proof, TODAY

# Task numbers and instruction IDs transcribed from ministry A+P marking guides.
HALVES={
    "2024-05":{"1a1","5a1","6a2","6b1"},
    "2024-09":{"1b1","3b1","5a1","5b1"},
    "2025-01":{"2a2","3b1","5d1","8a1"},
    "2025-05":{"2a1","2b1","6c1","8b2"},
    "2025-09":{"3c1","3c2","4a1","8b1"},
    "2026-01":{"1b2","3b1","5a1","5a3","8b1"},
    "2026-05":{"1c1","3a2","4b1","5b1","8c1"},
    "2026-09":{"1a1","3b2","6b1","8d1","9b3"},
}


def make(term,char='1'):
    return [char*len(g.split()) for g in LAYOUT[term]]


class Marks(unittest.TestCase):
    def test_document_index(self):
        from tools.coverage.registry import project, load
        index=load(project()/'learning/mock_papers.json')
        self.assertEqual(set(index),{f"{term}-{part}" for term in LAYOUT
                                     for part in ("A","P","D","Key-A","Key-P","Key-D")}
                         | {"B","Check","E","DM","Grid","Rubric","Marks"})
        for key,row in index.items():
            self.assertRegex(row["sha"], r"^[0-9a-f]{64}$")
            self.assertTrue(row["url"].startswith(("https://www.matura.gv.at/", "https://externisten.vbs.ac.at/")))
        for pid,ranges in {"A":["51–59","40–50"],"P":["32–39","25–31"],
                           "Key-A":["27–32","20–26"],"Key-P":["20–25","16–19"]}.items():
            for term,expected in zip(("2025-05","2025-09"),ranges):
                row=index[term+"-"+pid]
                self.assertEqual(row["pages"],expected)
                self.assertTrue(row["url"].endswith("#page="+expected.split("–")[0]))

    def test_allowed_halves(self):
        self.assertEqual(LAYOUT.keys(),HALVES.keys())
        for term,groups in LAYOUT.items():
            self.assertEqual([len(s.split()) for s in groups],[len(s.split()) for s in TOPICS[term]])
            self.assertEqual(sum(len(s.split()) for s in groups[:6]),24)
            self.assertEqual(sum(len(s.split()) for s in groups[6:]),18)
            actual=set()
            for i,group in enumerate(groups):
                for j,label in enumerate(group.split()):
                    rows=make(term)
                    rows[i]=rows[i][:j]+'H'+rows[i][j+1:]
                    if reconcile(term,rows,41.5):
                        actual.add(str(i+1)+label.rstrip('*'))
            self.assertEqual(actual,HALVES[term])

    def test_totals_and_corruptions(self):
        for term in LAYOUT:
            rows=make(term)
            checked=reconcile(term,rows,42)
            self.assertEqual((checked['a'],checked['p']),(24,18))
            self.assertEqual(len({m['id'] for m in checked['items']}),42)
            self.assertIsNone(reconcile(term,rows,41))
            for bad in (rows[:8],rows+[''],[None]*9,[],make(term,'?'),make(term,'00')):
                self.assertIsNone(reconcile(term,bad,42))
        self.assertIsNone(reconcile("2024-01",rows,42))
        self.assertIsNone(reconcile("2024-06",rows,42))
        self.assertFalse(gaps([dict(score=42)]))

    def test_no_extra_credit_for_a_second_reader(self):
        from .marks import competence_marks
        from .report import paper_credit
        a=proof(title="2026-01",math_marks=make("2026-01"),score="42")
        b=proof(title="2026-05",math_marks=make("2026-05","0"),score="0",passed=False,reader_checked=True)
        proof_rows=summarise({"proof":[a,b,b]},TODAY)["components"]["M"]["rows"]
        results=competence_marks(proof_rows)
        totals={k:sum(r[k] for r in results.values()) for k in next(iter(results.values()))}
        self.assertEqual(totals,dict(credit=42,possible=84,checked_credit=0,checked_possible=42))
        for code,r in results.items():
            self.assertIn("checked",paper_credit(dict(paper=r)))

    def test_detailed_paper(self):
        term='2026-05'
        rows=make(term)
        rows[0]='D1H11'
        rows[-1]='1101111'
        r=proof(title=term,score='39,5',math_marks=rows,reader_checked=True)
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)
            (path/'stand.json').write_text(json.dumps(dict(version=1,marks={},proof=[r])),'utf-8')
            report=build(path,TODAY)
        values=report['mocks']['components']['M']
        summary=values['rows'][0]['breakdown']
        self.assertEqual((summary['a'],summary['p'],summary['documentation']),(22.5,17,1))
        self.assertEqual(report['subjects']['ma']['guidance']['targets'][0]['catalogue'],22)
        self.assertIn("lost for missing documentation",describe(report))
        self.assertIn("1a1 (",describe(report,True))
        self.assertEqual(report['learning']['first_seen']['n'],0)
        self.assertNotIn("PRIVATE",json.dumps(report))
        for bad in [dict(r,score="40"),dict(r,math_marks=[]),dict(r,math_marks=None)]:
            self.assertEqual(summarise({"proof":[bad]},TODAY)["components"]["M"]["n"],0)
