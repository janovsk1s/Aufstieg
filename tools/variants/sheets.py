"""Versioned paper exercises for the maths desk. No runtime network, scoring or save dependency."""
from math import isclose, isfinite
import random
import re
from tools.coverage.report import FORMATS
from tools.coverage.curriculum import MAP

# These independent labels are compared against the external sample. A change
# to the sample cannot silently relabel an exercise or change a learner's ID.
BLUEPRINT = """
22d 15o 32m 22o 22o 40o 40o 39s 39m 35s 21s 31o 4o 17o 3p 19d
37o 37p 13o 37g 19p 35o 19s 10o 46o 46o 46o 42s 42d 41o 41o
47o 4o 2o 42m 17o 43s 43p 44s 44o 49s 14o
13o 21o 21s 35p 35o 29d 41s 41o 1s 4o 22p 22g 38o 40o 29p 29o
19o 21s 32p 13o 17o 17o 37m 37s 43d 43o 43o 43s 39s 50s 50o 42s 42o 42m
49s 49g 2o 46o 46o 46m 17o 17d
""".split()
EXTRA = """0t 5s 6s 7s 8s 9o 11o 12o 16o 18o 20d 23o 24o 25o 26o 27o 28o
30s 33s 34o 36o 45o 48o 11s 17s 31g 31s 39o 41m 43g 49o
40t 37t 19t 46t 49o 38o 12d 26o 44o 43o 47d 32d 40o 41o 50o""".split()
# Course-only supplements have no artificial weight on an A/P paper.
SUPPLEMENTS = {131: ('M.3.1.5', 'plot'), 132: ('M.3.5.5', 'open'),
               133: ('M.3.2.5', 'open'), 134: ('M.3.2.2', 'open')}
DRAWS = 4


def descriptor(n):
    if n in SUPPLEMENTS:
        code, kind = SUPPLEMENTS[n]
        return None, kind, code
    token = (BLUEPRINT + EXTRA)[n-1]
    cat = int(token[:-1])
    return cat, FORMATS[token[-1]], MAP[cat]


def local(value, lang):
    # A single mathematical expression may be identical in both languages.
    parts = str(value).split('~')
    if len(parts) > 2:
        raise ValueError(value)
    s = parts[-1 if lang == 'en' else 0]
    return re.sub(r'(?<=\d)\.(?=\d)', ',', s) if lang == 'de' else s


def num(x, places=4):
    return f'{x:.{places}f}'.rstrip('0').rstrip('.') if places else str(round(x))


def series(values, places=4):
    return '  /  '.join(num(v, places) for v in values)


def grid(x1, x2, y1, y2, *curves, solution=(), labels=(), axes=('x', 'y'), style='grid',
         ticks=(1, 1), names=()):
    def clean(curve):
        return [[round(x, 6), round(y, 6)] for x, y in curve]
    return dict(style=style, bounds=[x1, x2, y1, y2], paths=[clean(p) for p in curves],
                solution=[clean(p) for p in solution], labels=list(labels), axes=list(axes),
                ticks=list(ticks), names=list(names))


def curve(start, end, fn, steps=60):
    return [(x, fn(x)) for x in (start + (end-start)*i/steps for i in range(steps+1))]


def venn(shade=(), solution=(), names=()):
    return dict(style='venn', shade=list(shade), reveal=list(solution), names=list(names))


def tree(tags, fill):
    return dict(style='tree', tags=tags, reveal=fill)


def expect(test, detail):
    if not test:
        raise ValueError(f'paper exercise {detail}')


class Pages:
    def __init__(self, draw):
        self.draw = draw
        self.rows = {}

    def add(self, n, title, prompt, solution, point, answer=None, *, places=3, view=None, options=(),
            actions='B', unit='', extra=()):
        """Only numbers and structured choice sets have machine keys. Always give a rubric."""
        cat, kind, code = descriptor(n)
        expect(n not in self.rows and 1 <= n <= 134, n)
        lang = {k: [local(t, k) for t in (title, prompt, solution, point, unit)] for k in ('de', 'en')}
        if options:
            size, count = {'pick': (5, 1), 'two': (5, 2), 'pair': (4, 2), 'gaps': (3, 2)}[kind]
            groups = options if kind == 'gaps' else [options]
            order = []
            for slot, opts in enumerate(groups):
                expect(len(opts) == size, (n, 'options'))
                permutation = list(range(size))
                random.Random(n*100 + 11*self.draw + slot).shuffle(permutation)
                order.append(permutation)
                for k, words in lang.items():
                    choices = [local(opts[i], k) for i in permutation]
                    expect(len(set(choices)) == size, (n, k, choices))
                    words.append(choices)
            answer = [order[i if kind == 'gaps' else 0].index(v) for i, v in enumerate(answer)]
            expect(len(answer) == count, (n, 'answer length'))
            if kind == 'two':
                answer.sort()
        elif answer is not None:
            answer = answer if isinstance(answer, list) else [answer]
            expect(all(isfinite(v) and type(v) in (float, int) for v in answer), (n, 'number'))
            answer = [round(v, places) for v in answer]
        record = dict(id=f'w{n:03}-{self.draw}', exercise=n, draw=self.draw, catalogue=cat,
                      kind=kind, skills=[code] + ['M.'+s for s in actions] + list(extra),
                      key=answer, places=places, view=view or {}, **lang)
        self.rows[n] = record


def generate():
    from .chance import probability
    from .geometry import geometry
    from .paper_models import functions
    from .foundation import curriculum
    pages = []
    for draw in range(DRAWS):
        book = Pages(draw)
        for group in (probability, geometry, functions, curriculum):
            group(book, draw)
        expect(set(book.rows) == set(range(1, 135)), sorted(set(range(1, 135))-book.rows.keys()))
        pages.extend(book.rows.values())
    # Statistics first. Keep draws grouped without making them separate competencies.
    topics = (40, 50, 41, 39, 37, 49, 38, 36)
    return sorted(pages, key=lambda x: (x['catalogue'] is None,
                  topics.index(x['catalogue']) if x['catalogue'] in topics else len(topics),
                  x['exercise'] > 84, x['exercise'], x['draw']))
