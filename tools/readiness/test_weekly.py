from datetime import date,timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
import json
import unittest

from . import weekly as w, mocks, marks
from .test_measures import proof
from .report import build

NOW=date(2026,12,15)

def replay():
    items=['1'*len(s.split()) for s in marks.LAYOUT["2025-05"]]
    items[0]='000'
    items[1]='H'+items[1][1:]
    items[8]='0'+items[8][1:]
    rows=[proof(title="2025-05",score="37.5",math_marks=items),
          proof(title="2025-05",score="42"),
          proof("D",rubric=[[3,1,1,0],[4,2,3,2]],compensation=True),
          proof("DM",flags=[False,True,False]),proof("E",flags=[True,False,True]),
          proof("BM",flags=[True,True,False])]
    practice=dict(leads=[[40,"probe"],[17,"first"],[57,"first"],[86,"probe"]],
                  old=[39,85,72],tested=[40,17,57,86,76])
    simulated=w.paper_signals(mocks.summarise(dict(proof=rows),NOW))
    return dict(rows=rows,practice=practice,papers=simulated,
                calendar=[w.picks(i,practice,simulated) for i in range(25)])


class WeeklyTests(unittest.TestCase):
    def test_week_labels_match_the_game(self):
        source = (w.project() / "learning/week_focus.gd").read_text("utf8")
        labels = source.split("const BASIS=", 1)[1].split("}", 1)[0] + "}"
        self.assertEqual(json.loads(labels), {k: list(v) for k, v in w.BASIS.items()})

    def test_calendar(self):
        self.assertEqual(len(w.DATA['calendar']),25)
        self.assertEqual(w.DATA['links'],{k:[int(x[:-1])for s in v for x in s.split()]for k,v in marks.TOPICS.items()})
        self.assertEqual([x['skill'] for x in w.DATA['topics']],w.MAP)
        for i,week in enumerate(w.DATA['calendar']):
            self.assertEqual(week['monday'],(w.MONDAY+timedelta(days=i*7)).isoformat())
            self.assertTrue(all(week["event"]+week["action"]))
            for area,values in week["picks"].items():
                self.assertEqual(len({w.MAP[x] for x in values}),3)
                for x in values:self.assertEqual(w.area_of(x),area)
        self.assertEqual(w.week_index(date(2027,5,31)),24)
        self.assertEqual(w.week_index(date(2027,6,9)),24)
        self.assertEqual(w.week_index(date(2026,1,3)),0)
        self.assertEqual(w.week_index(date(2026,12,21)),1)

    def test_live_mocks(self):
        f=replay()
        self.assertEqual(f["papers"]["ma"],[[41,"lost"],[46,"lost"],[12,"lost"]])
        self.assertEqual(f["papers"]["de"][:3],[[55,"grid"],[65,"grid"],[54,"grid"]])
        self.assertEqual(f["papers"]["en"],[[78,"review"]])
        self.assertEqual(f["papers"]["bw"],[[83,"review"]])
        for pick in f['calendar']:
            for targets in pick.values():
                self.assertEqual(len({w.MAP[c] for c,_ in targets}),3)
        fixture=json.loads((w.project()/'tests/week_fixture.json').read_text('utf8'))
        self.assertEqual(f,fixture)

    def test_evidence_rank(self):
        row=dict(catalogue=40,excluded="",fresh=True,direct=True,skills=[w.MAP[40]],
                 correct=False,confidence=95,delay=7,transfer=False)
        old={"a":(20000,True),"b":(20001,True)}
        bank={"a":{"catalogue":50},"b":{"catalogue":39}}
        clean=w.practice_signals([row],old,bank)
        self.assertEqual(clean,dict(leads=[[40,"probe"]],old=[39],tested=[40]))
        for cfg in [dict(excluded="game"),dict(direct=False),dict(fresh=False),dict(skills=[])]:
            self.assertFalse(w.practice_signals([dict(row,**cfg)],old,bank)['leads'])
        self.assertEqual(w.practice_signals([row,dict(row,correct=True),dict(row,correct=True)],old,bank)['leads'],[])

    def test_nothing_to_infer(self):
        with TemporaryDirectory() as t:
            path=Path(t)
            raw=json.dumps(dict(marks={},version=1,notes="PRIVATE",proof=[]))
            (path/'stand.json').write_text(raw,"utf8")
            report=build(path,NOW)
            self.assertEqual(set(r for rows in report["weekly"]["selected"].values() for _,r in rows),{"test"})
            for _ in range(2):w.write_snapshot(report,path/'out')
            value=(path/'out/focus-v1.json').read_text("utf8")
            self.assertNotIn("PRIVATE",value)
            self.assertEqual(json.loads(value),report["weekly"])
            self.assertEqual((path/'stand.json').read_text("utf8"),raw)
