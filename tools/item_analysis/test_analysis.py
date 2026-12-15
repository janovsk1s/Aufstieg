import unittest

from tools.item_analysis.analysis import summarise


def series(n,mode="inverse"):
    trials=[]
    for day in range(n):
        for i in range(5):
            hit=(day%2==0)
            if i==0:
                hit={"inverse":not hit,"same":hit,"low":False,"high":True}[mode]
            key="math/"+str(i)
            row=dict(bank_id=key,canonical=key,family=key,local_date=str(day),correct=hit,
                     kind="answer",language="de",subject="ma",topic="test",ms=50,
                     hints_used=False,excluded="")
            trials.extend((row,dict(row,correct=not hit)))
    return trials


class Diagnostics(unittest.TestCase):
    def test_inverse(self):
        item=summarise(series(12))["math/0"]
        self.assertEqual(item["item_rest_r"],-1)
        self.assertEqual(item["difficulty_pct"],50)
        self.assertEqual(item["median_correct_ms"],50)
        self.assertEqual(item["daily"]["n"],12)
        self.assertIn("review key",item["flags"][0])
        self.assertEqual(summarise(series(12,"same"))["math/0"]["item_rest_r"],1)

    def test_sparse_and_constant(self):
        item=summarise(series(11))["math/0"]
        self.assertEqual(item["flags"],["too little evidence"])
        self.assertIsNone(item["item_rest_r"])
        for mode,word in (("low","hard"),("high","easy")):
            item=summarise(series(17,mode))["math/0"]
            self.assertIsNone(item["item_rest_r"])
            self.assertIn(word,item["flags"][0])

    def test_family_and_language_exclusions(self):
        for changes in (dict(family="math/0"),dict(canonical="math/0"),dict(language="en"),
                        dict(subject="bw"),dict(excluded="hint")):
            rows=series(20)
            for row in rows:
                if row["bank_id"]=="math/1":
                    row.update(changes)
            self.assertEqual(summarise(rows)["math/0"]["paired_days"],0)

    def test_no_assisted_success(self):
        trials=series(15)
        for row in trials:
            row.update(kind="reveal",correct=False,excluded="reveal",hints_used=True)
        item=summarise(trials)["math/0"]
        self.assertIsNone(item["difficulty_pct"])
        self.assertIn("frequent reveals"," ".join(item["flags"]))
        self.assertEqual(item["counts"]["aided"],30)
