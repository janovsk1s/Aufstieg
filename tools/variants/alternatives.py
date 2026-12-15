"""Evaluate the options on each generated maths sheet, including the decoys.

An otherwise correct key can reject a second, mathematically equivalent
answer. Use the displayed values, without executing expressions as code.
"""
from fractions import Fraction
from math import comb, isclose, isqrt, sqrt
from statistics import NormalDist, mean, median, pvariance
import re


def station(expression):
    pattern = r"(1 − )?(0\.\d+) · (0\.\d+)"
    m = re.fullmatch(pattern, expression.replace(",", "."))
    if not m:
        raise ValueError(f"Unknown station probability {expression}")
    value = Fraction(m[2]) * Fraction(m[3])
    return 1 - value if m[1] else value


def check_options(row):
    """Check all printed options in their actual order. Return the number tested."""
    n, d = row["exercise"], row["draw"]
    kind = row["kind"]
    if kind not in {"pick", "pair", "two", "gaps"}:
        return 0
    count = 0

    def ensure(ok):
        if not ok:
            raise ValueError(f"Ambiguous or incorrect alternatives in {row['id']}")

    def options(mapping, column=0, de=None):
        nonlocal count
        labels = row["en"][5+column]
        german = row["de"][5+column]
        ensure(len(labels) == len(set(labels)) == len(mapping) == len(german))
        ensure(set(labels) == set(mapping))
        for text, translated in zip(labels, german):
            expected = de[text] if de else re.sub(r"(?<=\d)\.(?=\d)", ",", text)
            ensure(expected == translated)
        count += 2 * len(labels)
        return [mapping[text] for text in labels]

    def truth(mapping, de=None, *, target=True):
        tests = options(mapping, de=de)
        found = [i for i, t in enumerate(tests) if t == target]
        ensure(len(found) == (2 if kind == "two" else 1))
        ensure(found == row["key"])

    def match(values, goals):
        ensure(len(set(values)) == len(values))
        ensure(len(goals) == len(row["key"]))
        for goal, slot in zip(goals, row["key"]):
            ensure([i for i, v in enumerate(values) if v == goal] == [slot])

    def gaps(first, a, second, b, de1=None, de2=None):
        for i, (mapping, goal, de) in enumerate(((first,a,de1),(second,b,de2))):
            values = options(mapping, i, de)
            ensure([j for j,v in enumerate(values) if v == goal] == [row["key"][i]])

    def numbers(column=1):
        vals = row["en"][5+column]
        return {s: int(s) for s in vals}

    a, r, x = d+2, d+3, d+6
    view = row["view"]
    if n == 3:
        # Derivative as (slope, intercept). Fit three points from the graph.
        p, line = view["paths"]
        h = d+1
        left, mid, right = (p[i][1] for i in (0,30,60))
        m = (right + left - 2*mid) / 4
        b = (right - left) / 4 - m*h
        slope = (line[1][1]-line[0][1]) / (line[1][0]-line[0][0])
        match(options({f"2(x − {h})": (2,-2*h), f"−2(x − {h})": (-2,2*h),
                       "−1": (0,-1), "1": (0,1)}), [(m,b), (0,slope)])
    elif n == 9:
        p, q = Fraction(a,10), Fraction(7,10)
        for lang in ("de", "en"):
            printed = row[lang][5]
            ensure(len(printed) == 4)
            match([station(v) for v in printed], [p*(1-q), p+q-p*q])
            count += len(printed)
    elif n == 15:
        unit = {"m³":1, "l":.001, "cm³":.000001}
        vol = (4.9+d)*3.9*2.6
        errors = {s:abs(int(s.split()[0])*unit[s.split()[1]]-vol) for s in row["en"][5]}
        truth({s:v == min(errors.values()) for s,v in errors.items()})
    elif n == 18:
        old = [x,x+1,x+2,x+4,x+8]
        new = old[:-1]+[x+13]
        span = max(new)-min(new)-max(old)+min(old)
        shift = mean(new)-mean(old)
        truth({"Mean rises by 1.":shift==1, "Mean rises by 5.":shift==5,
               "Median rises by 1.":median(new)-median(old)==1,
               "Range falls by 5.":span==-5, "Range is unchanged.":span==0},
              {"Mean rises by 1.":"Mittelwert steigt um 1.", "Mean rises by 5.":"Mittelwert steigt um 5.",
               "Median rises by 1.":"Median steigt um 1.", "Range falls by 5.":"Spannweite sinkt um 5.",
               "Range is unchanged.":"Spannweite bleibt gleich."})
    elif n == 20:
        u,v = view["sets"]
        gaps({"less than":-1, "equal to":0, "greater than":1},
             int(u[2]>v[2])-int(u[2]<v[2]), numbers(), u[3]-u[1],
             {"less than":"kleiner als", "equal to":"genauso groß wie", "greater than":"größer als"})
    elif n == 21:
        s = dict(view["paths"][0])
        v = 1+d
        truth({f"s(2) = {2*v} m":s[2]==2*v, f"s(6) = {4*v} m":s[6]==4*v,
               "s(2) = s(4)":s[2]==s[4], f"v(3) = {v} m/s":(s[4]-s[2])/2==v,
               f"v(1) = {v} m/s":(s[2]-s[0])/2==v}, target=False)
    elif n in (35,76):
        i,j,k = ["ABC","BCA","ACB","CBA"][d]
        u,v,w = ({t for t in range(8) if t & (1 << "ABC".index(c))} for c in (i,j,k))
        if n == 35:
            values = {f"{i} ∖ ({j} ∪ {k})":u-(v|w), f"({j} ∩ {k}) ∖ {i}":(v&w)-u,
                      f"{i} ∩ {j}":u&v, f"{j} ∪ {k}":v|w}
            goals = [{view["names"].index(s)} for s in ("1","2")]
        else:
            values = {f"{i} ∖ ({j} ∪ {k})":u-(v|w), f"({i} ∩ {j}) ∖ {k}":(u&v)-w,
                      f"{k} ∩ {i}":w&u, f"{j} ∖ {i}":v-u}
            goals = [u-v-w, (u&v)-w]
        match([frozenset(s) for s in options(values)], goals)
    elif n == 38:
        u,v = complex(r,2),complex(-2,r)
        z = complex(r-2,2+r)
        truth({f"2u = ({2*r} | 4)":2*u==complex(2*r,4), "u · v = 0":(u*v.conjugate()).real==0,
               "|u| = |v|":abs(u)==abs(v), f"u + v = ({r-2} | {r+2})":u+v==z,
               f"u − v = ({r-2} | {r+2})":u-v==z}, target=False)
    elif n == 46:
        left, right = -a*a/2, a*a/2
        area = abs(left)+abs(right)
        truth({f"∫[0, {2*a}] f(x) dx":left+right==area, f"{a}²":a*a==area,
               f"∫[0, {2*a}] |f(x)| dx":right-left==area, f"−2 · ∫[0, {a}] f(x) dx":-2*left==area,
               f"2 · ∫[{a}, {2*a}] f(x) dx":2*right==area}, target=False)
    elif n == 53:
        base = 4+d
        truth({f"lim f(t) = {base}":0 < .5 < 1, "lim f(t) = 0":base==0,
               f"f(0) = {base}":base+20==base, "f(1) > f(0)":base+10>base+20,
               f"f(1) = {(base+20)/2}":base+10==(base+20)/2})
    elif n == 54:
        ratio = (4*a)/a
        gaps({"twice":2, "four times":4, "eight times":8}, ratio,
             {s:2**v for s,v in numbers().items()}, ratio,
             {"twice":"doppelt","four times":"viermal","eight times":"achtmal"})
    elif n == 57:
        p = dict(view["paths"][0])
        truth({"N(1) > N(2)":p[1]>p[2], "N(0) = 0":p[0]==0,
               "N(2) − N(1) > N(1) − N(0)":p[2]-p[1]>p[1]-p[0],
               "N(2) = N(0) + 2":p[2]==p[0]+2, "N(3) − N(2) = 1":p[3]-p[2]==1})
    elif n == 61:
        p = view["paths"][0]
        def direction(t):
            k = min(range(1,len(p)-1), key=lambda i:abs(p[i][0]-t))
            return p[k+1][1]-p[k-1][1]
        l, mid, h = [direction(t) for t in (a-1,a,a+1)]
        truth({f"f′({a-1}) < 0 < f′({a+1})":l < 0 < h, f"f′({a}) < 0":mid<0,
               f"f′({a+1}) < 0":h<0, f"f′({a+1}) = 0":h==0, f"f′({a-1}) > 0":l>0})
    elif n == 65:
        prices = [x,x+1,x+2,x+4,x+8]
        match(options({str(x-2):x-2, f"{sum(prices)} / 5":sum(prices)/5,
                       f"({x} + {x+8}) / 2":(x+x+8)/2, f"{x+8} − {x}":x+8-x}),
              [mean(prices), max(prices)-min(prices)])
    elif n == 78:
        step = -(7+d)
        gaps({"rises":1, "falls":-1, "oscillates":None}, step/abs(step),
             {f"{7+d} kWh/d":7+d, f"{7+d} %":None, f"{300+10*d} kWh/d":300+10*d}, abs(step),
             {"rises":"steigt","falls":"sinkt","oscillates":"schwankt"})
    elif n == 82:
        # Positive ratios are uniquely determined by the two-step change.
        start = 9+d
        match(options({f"{start} · 2^(n/2)":2, f"{start} · 2^(−n/2)":.5,
                       f"{start} · 2^n":4, f"{start} · 2^(−n)":.25}), [2,.5**2])
    elif n == 85:
        radicand = a*a+1
        z = -sqrt(radicand)
        rational = isqrt(radicand)**2 == radicand
        truth({"x ∈ ℚ":rational, "x ∈ ℝ ∖ ℚ":not rational, "x ∈ ℤ":z.is_integer(),
               f"x < −{a+1}":z < -a-1, f"−{a+1} < x < −{a}":-a-1 < z < -a})
    elif n == 110:
        slope, curvature = 3*a*a-int(row["en"][1].split("− ")[1].split("x.")[0]), 6*a
        gaps({"positive":1,"negative":-1,"zero":0}, int(slope>0)-int(slope<0),
             {"an inflection":0,"a local minimum":1,"a local maximum":-1}, int(curvature>0)-int(curvature<0),
             {"positive":"positiv","negative":"negativ","zero":"null"},
             {"an inflection":"einen Wendepunkt","a local minimum":"ein lokales Minimum",
              "a local maximum":"ein lokales Maximum"})
    elif n == 113:
        mu = 54+2*d
        low, high = mu-r, mu+r
        f = NormalDist(mu,r).cdf
        match(options({f"1 − F({high})":1-f(high), f"F({high}) − F({low})":f(high)-f(low),
                       f"F({high})":f(high), f"F({low}) + F({high})":f(low)+f(high)}),
              [1-f(high),f(high)-f(low)])
    elif n == 114:
        u = complex(r,1)
        v = u*1j
        gaps({f"(1 | {r})":complex(1,r), f"(−1 | {r})":complex(-1,r),
              f"(1 | −{r})":complex(1,-r)}, v,
             {s:int(s.replace("−","-")) for s in row["en"][6]}, (u*v.conjugate()).real)
    elif n == 116:
        trials, p, k = 20+4*d, (9+d)/100, d+4
        mass = [comb(trials,i)*p**i*(1-p)**(trials-i) for i in range(trials+1)]
        mu = trials*p
        tail = sum(mass[k:])
        truth({f"E(X) = {mu:g}":isclose(sum(i*v for i,v in enumerate(mass)),mu),
               f"Var(X) = {mu:g}":isclose(sum((i-mu)**2*v for i,v in enumerate(mass)),mu),
               f"P(X = 0) = {p}^{trials}":isclose(mass[0],p**trials),
               f"P(X ≥ {k}) = 1 − P(X ≤ {k})":isclose(tail,1-sum(mass[:k+1])),
               f"P(X ≥ {k}) = 1 − P(X ≤ {k-1})":isclose(tail,1-sum(mass[:k]))})
    elif n == 117:
        old = list(range(12+d))
        new = [t+x for t in old]
        truth({"Variance is unchanged.":pvariance(old)==pvariance(new),
               "Mean is unchanged.":mean(old)==mean(new),
               f"Median rises by {x} mm.":median(new)-median(old)==x,
               f"Range rises by {x} mm.":max(new)-min(new)-max(old)+min(old)==x,
               "Standard deviation increases.":pvariance(new)>pvariance(old)},
              {"Variance is unchanged.":"Die Varianz bleibt gleich.",
               "Mean is unchanged.":"Das Mittel bleibt gleich.",
               f"Median rises by {x} mm.":f"Median steigt um {x} mm.",
               f"Range rises by {x} mm.":f"Die Spannweite steigt um {x} mm.",
               "Standard deviation increases.":"Die Standardabweichung steigt."})
    elif n == 118:
        cost = [a*t+r for t in range(3)]
        truth({f"K(0) = {a}":cost[0]==a, f"K(0) = {r}":cost[0]==r,
               f"K(2) = {2*a+r+1}":cost[2]==2*a+r+1, "K(1) = K(2)":cost[1]==cost[2],
               f"K(t+1) − K(t) = {a}":cost[1]-cost[0]==a})
    elif n == 119:
        coeff, ratio = 9+d, (75+5*d)/100
        truth({f"a(0) = {coeff}":coeff*ratio**0==coeff, "a(1) > a(0)":coeff*ratio>coeff,
               "a(2) < 0":coeff*ratio**2<0,"a(0) = 0":coeff==0,"lim a(n) = 0":abs(ratio)<1})
    else:
        raise ValueError(f"No independent choice check for {row['id']}")
    return count
