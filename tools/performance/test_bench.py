import tempfile
import unittest
from pathlib import Path
from tools.performance.bench import CASES, ENV, FIELDS, isolated, quantile, save_report, summarize


def run(frames, issues=()):
    return {"meta": {**dict.fromkeys(ENV, 1), "cap": 239, "name": CASES[0], "record": False},
            "cpu": [0.2], "submitted": [3.7], "frames": frames, "attempts": 1, "load_ms": 8,
            "problems": issues}


class BenchTests(unittest.TestCase):
    def test_pool_tail_and_budget(self):
        before = run([1] * 98 + [6, 9])
        after = run([2] * 99 + [10])
        after["load_ms"] = 20
        row = summarize("ring", [before, after])
        self.assertEqual(row["p99_ms"], 6)
        self.assertEqual(row["p95_ms"], 2)
        self.assertEqual(row["over_budget_pct"], 1.5)
        self.assertEqual(row["load_ms"], 14)
        self.assertEqual(quantile([9, 8, 7], .95), 9)
        self.assertIsNone(quantile([], .95))
        with tempfile.TemporaryDirectory() as td:
            out = Path(td)/"test.csv"
            save_report(out, [row])
            self.assertEqual(out.read_text().splitlines()[0], ",".join(FIELDS))

    def test_dead_inputs_and_crashes_survive(self):
        test = run([3], ["layout"])
        test["attempts"] += 1
        crash = {**run([4]), "crashed": True}
        row = summarize("ring", [test, None, crash, run([1])])
        self.assertEqual([row[k] for k in ("runs","crash_free","clean","inputs","received")],
                         [4, 2, 1, 3, 2])
        for issue in ("layout","missing trace","lost input","process failed"):
            self.assertIn(issue, row["issues"])

    def test_refuse_mixed_captures_or_tampered_samples(self):
        first = run([1])
        for patch in ({"record": True}, {"name": "aurora"}, {"height": 2}, {"cap": 120}, {"no_focus":True}, {"active_only":True}):
            other = run([1])
            other["meta"].update(patch)
            with self.assertRaises(ValueError):
                summarize("ring", [first, other])
        for patch in ({"frames":[-1]}, {"submitted":[]}, {"cpu":[float("nan")]}):
            with self.assertRaises(ValueError):
                summarize("ring", [{**first, **patch}])

    def test_refuse_player_paths(self):
        with tempfile.TemporaryDirectory() as td:
            game = Path(td)/"outputs"/"Aufstieg-Spielprojekt"
            (game/"tests").mkdir(parents=True)
            (game/"tests"/"bench_scene.gd").touch()
            file = game/"project.godot"
            file.write_text('config/custom_user_dir_name="AufstiegBRP"')
            with self.assertRaises(ValueError):
                isolated(game)
            file.write_text('config/custom_user_dir_name="FluxAudit_test"')
            self.assertEqual(isolated(game), game.resolve())

    def test_require_complete_capture(self):
        import json
        from tools.performance.clips import inputs
        with tempfile.TemporaryDirectory() as td:
            root=Path(td)
            folder=root/"ring-1"
            folder.mkdir()
            trace=run([1])
            trace.update(clip=2)
            log=folder/"trace.json"
            log.write_text(json.dumps(trace))
            with self.assertRaises(ValueError):
                inputs(root,"ring",1)
            trace["meta"]["record"]=True
            log.write_text(json.dumps(trace))
            with self.assertRaises(ValueError):
                inputs(root,"ring",1)
            for i in range(2):
                (folder/f"{i:04d}.jpg").touch()
            self.assertEqual(inputs(root,"ring",1),(folder,2))
