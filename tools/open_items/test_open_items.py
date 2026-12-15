import unittest

from tools.open_items.audit import audit, check, supports, load, project, inventory, validate_speaking, validate_writing, HERE


class OpenTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.base = project()
        cls.rows = inventory(cls.base)
        cls.guides = supports(cls.base)
        cls.repairs = load(HERE/'retired.json')

    def test_denominators(self):
        counts = audit(self.rows, self.base)
        self.assertEqual((1235, 770, 388, 22), tuple(counts[k] for k in ('records', 'open', 'supplemented', 'repaired')))
        self.assertEqual(counts['disabled'], [])
        self.assertEqual(self.rows['apply/70']['format'], 'speaking')
        self.assertEqual(self.rows['drill/4']['format'], 'writing')
        self.assertEqual(len([k for k in self.guides if k.startswith('sheet/')]), 120)

    def test_missing_and_orphan(self):
        guides = dict(self.guides)
        for k in ['mission/bw5/follow1', 'case/case-1-2/1', 'essay/de_note/change', 'project/full/decision-01']:
            val = guides.pop(k)
            with self.assertRaisesRegex(ValueError, 'unmapped'):
                check(self.rows, guides, self.repairs)
            guides[k] = val
        with self.assertRaisesRegex(ValueError, 'orphan'):
            check(self.rows, dict(guides, phantom=('file','text')), self.repairs)

    def test_no_grade_and_no_placeholder(self):
        for k in self.guides:
            self.assertIsNone(self.rows[k]['key'])
        k = 'apply/39'
        with self.assertRaisesRegex(ValueError, 'missing cue'):
            check(self.rows, {**self.guides, k:('file','TODO replace this')}, self.repairs)
        with self.assertRaisesRegex(ValueError,'retired text'):
            check(self.rows, self.guides, {k:dict(previous=self.rows[k]['prompt'],issue='ambiguous quantity')})

    def test_written_pair(self):
        cards = load(self.base/'learning/writing.json')
        cards[0]['tasks'][0]['words'] = 450
        with self.assertRaisesRegex(ValueError,'pair total'):
            validate_writing(cards)

    def test_speaking(self):
        cards = load(self.base/'learning/speaking.json')
        cards[-1]['values'].pop()
        with self.assertRaisesRegex(ValueError,'chart'):
            validate_speaking(cards)
