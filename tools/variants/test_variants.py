import copy
import unittest

from tools.coverage.registry import inventory, project
from tools.readiness.learning import classify, evidence
from tools.readiness.test_measures import response
from .bank import CATALOGUES, generate
from .verify import verified
from .__main__ import audit


def answer(cat, form, draw, **kw):
    event = dict(work=True,stage=form,confidence=75)
    event.update(kw)
    return response(f'paper-drill/paper-{cat:02}-{form}-{draw}', **event)


class Variants(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank=inventory()
        cls.items=generate()

    def test_roundtrip(self):
        keys=audit(project())
        self.assertEqual(len(keys),112)
        self.assertEqual(len(CATALOGUES),13)
        for k in keys:
            self.assertEqual(self.bank[k]['key'],keys[k])
        for cat in CATALOGUES:
            items=[r for r in self.items if r['catalogue']==cat and not r.get('track')]
            self.assertEqual(len({str(r['key']) for r in items}),8)
            self.assertEqual(len({(r['form'],r['draw']) for r in items}),8)

    def test_sets_and_lexical_repeats(self):
        items=[r for r in self.items if r.get("diagram")]
        self.assertEqual(len(items),8)
        self.assertEqual(set.union(*(set(r["key"]) for r in items if not r["form"])),set(range(1,9)))
        for r in items:
            self.assertGreaterEqual(len(set(r["key"])),2)
            if r["form"]:
                self.assertIn(r["params"][0],r["en"][1])
            else:
                for n,term in enumerate(r["params"]):
                    for lang in ("en","de"):
                        self.assertTrue(r[lang][1].splitlines()[n+1].startswith("PQRS"[n]+"    "))
                        if term:self.assertIn(" + ".join(term),r[lang][1].splitlines()[n+1])
        trials=[answer(42,0,0,work=False),answer(42,1,1,work=False,ok=False),
                answer(42,1,2,work=False)]
        self.assertEqual(self.measure(trials)["transfer"]["n"],1)
        self.assertEqual(self.measure(trials)["transfer"]["right"],0)

    def test_model_constraints(self):
        cases=[r for r in self.items if r.get("track")=="model"]
        self.assertEqual(len(cases),8)
        self.assertEqual(len({str(r["key"]) for r in cases}),8)
        for r in cases:
            for i in range(3):
                bad=copy.deepcopy(r)
                bad["key"][i][-1]+=1
                with self.assertRaises(ValueError):
                    verified([bad])
        def model(form,draw,**kw):
            return response(f'paper-drill/model-13-{form}-{draw}',work=True,stage=form,**kw)
        origin=model(0,0)
        changed=model(1,2)
        self.assertEqual(self.measure([answer(13,0,0),changed])['transfer']['n'],0)
        self.assertEqual(self.measure([origin,model(1,2,ok=False),model(1,3)])['transfer']['right'],0)
        self.assertEqual(self.measure([origin,model(1,2,kind="reveal"),model(1,1)])['transfer']['n'],0)
        self.assertEqual(self.measure([origin,changed,model(1,3)])['transfer']['right'],1)

    def test_three_constraints(self):
        for r in self.items:
            if r["catalogue"]!=13 or r.get("track"):
                continue
            self.assertIn("x+y+z=",r['de'][2])
            self.assertIn("am Gerät",r['de'][1])
            invalid=dict(r,params=[r["params"][0],-1,2])
            with self.assertRaises(ValueError):
                verified([invalid])

    def test_discard_ambiguous_feedback(self):
        omitted=[r['id'] for r in self.items if not r.get("track") and not r.get("diagram") and not r['diagnostic']]
        self.assertEqual(omitted,['paper-21-1-2'])
        for r in copy.deepcopy(self.items):
            r['diagnostic']['value']=r['key']
            with self.assertRaises(ValueError):
                verified([r])

    def test_tampering(self):
        for i in range(len(self.items)):
            item=copy.deepcopy(self.items[i])
            if item.get("track")=="model":
                item["key"][0][0]+=1
            elif item.get("diagram"):
                item["key"][0]=8 if item["key"][0]!=8 else 1
            else:
                item['key']+=1
            with self.assertRaises(ValueError):
                verified([item])
        for language in ('de','en'):
            item=copy.deepcopy(self.items[0])
            item[language][2]='wrong'
            with self.assertRaises(ValueError):
                verified([item])

    def measure(self,events):
        return evidence(classify(events,self.bank)[0])

    def test_transfer_requires_new_structure_and_independent_attempt(self):
        a=answer(4,0,0)
        b=answer(4,1,0)
        for bad in [dict(hints_used=True), dict(bridge=True), dict(work=False),
                    dict(kind='reveal'), dict(interrupted=True), dict(kind='exposure',correct=None)]:
            exposed={**b,**bad}
            self.assertEqual(self.measure([a,exposed,answer(4,1,1)])['transfer']['n'],0)
        self.assertEqual(self.measure([b,a,answer(4,1,1)])['transfer']['n'],0)
        self.assertEqual(self.measure([{**a,'kind':'reveal'},b])['transfer']['n'],0)
        self.assertEqual(self.measure([a,answer(12,1,0)])['transfer']['n'],0)
        self.assertEqual(self.measure([a,b,answer(4,1,1)])['transfer']['n'],1)

    def test_answer_memory_simulation(self):
        events=[]
        for cat in CATALOGUES:
            first=answer(cat,0,0)
            events.append(first)
            for draw in range(4):
                later=answer(cat,1,draw)
                later['correct']=self.bank[first['id']]['key']==self.bank[later['id']]['key']
                events.append(later)
        stats=self.measure(events)
        self.assertEqual((stats['transfer']['n'],stats['transfer']['right']),(13,0))
        self.assertEqual(stats['first_seen']['n'],26)
        self.assertEqual(stats['calibration']['n'],26)
        self.assertEqual(stats['delayed']['7']['n'],0)
        self.assertEqual(self.measure([dict(r,correct=True) for r in events])['transfer']['right'],13)
