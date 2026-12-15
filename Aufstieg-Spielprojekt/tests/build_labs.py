"""Generate the shared, inert graph data for desktop and phone. No expression evaluator.

bounds are x_min, y_min, x_max, y_max. Marks use graph coordinates. Changing the
slider replaces a frame while keeping the scale and the fixed geometry stable.
Each frame gives the selected value, a readout, an interpretation and the marks.
"""
from pathlib import Path
from math import (atan, comb, cos, degrees, exp, erf, log, log10, pi, radians,
                  sin, sqrt, isfinite)
import json

root = Path(__file__).resolve().parents[1] / 'academy'
labs = {}
CYAN, LIME, INK, SOFT, RED, LILAC = range(6)


def num(n, precision=3):
    return str(round(n, precision)).removesuffix('.0').replace('-', '−')


def de(s):
    return s.replace('.', ',')


def line(color, *ps):
    return ['path', color, *ps]


def dash(color, *ps):
    return ['dash', color, *ps]


def fill(color, *ps):
    return ['fill', color, *ps]


def bar(c, x1, y1, x2, y2):
    return ['bar', c, x1, y1, x2, y2]


def point(c, x, y):
    return ['dot', c, x, y]


def tag(c, x, y, label):
    return ['tag', c, x, y, str(label)]


def arc(c, x, y, r, angle=360, start=0):
    return ['arc', c, x, y, r, angle, start]


def samples(fn, a, b, count=32):
    return [v for i in range(count + 1) for x in [a + (b-a)*i/count] for v in (x, fn(x))]


def curve(c, fn, a, b, count=32):
    return line(c, *samples(fn, a, b, count))


def guides(x, y, c=LIME):
    return [dash(c, x, 0, x, y, 0, y), point(c, x, y)]


def lab(k, name_de, name_en, bounds, xs=(), ys=(), base=(), start=0):
    global current
    assert str(k) not in labs
    current = labs[str(k)] = dict(label=[name_de, name_en], bounds=bounds,
                                  ticks=[list(xs), list(ys)], base=list(base),
                                  start=start, states=[])


def frame(v, read, meaning, meaning_en, shapes, read_en=None):
    if read_en is None:
        read_en = read
        read = de(read)
    current['states'].append([str(v), read, read_en, meaning, meaning_en, shapes])


def ruler(a, b, labels):
    return [line(SOFT, a, 0, b, 0)] + [
        m for x in labels for m in (line(SOFT, x, -.07, x, .07), tag(INK, x, -.27, num(x)))]


lab('m1', 'Hundertstel', 'Hundredths', [-.45, -.7, 10.45, 1.65], base=ruler(0, 10, range(11)), start=4)
for i in range(11):
    frame(i, f'2.30 + {i/100:.2f} = {2.30 + i/100:.2f}',
          'Zehn kleine Schritte ergeben ein Zehntel. Ganz rechts springt die Zehntelstelle auf vier.',
          'Ten small steps make one tenth. At the right edge the tenths digit changes to four.',
          [bar(CYAN, 0, .35, i, 1), *[line(SOFT, j, .35, j, 1) for j in range(11)],
           point(LIME, i, 0), tag(INK, 1, 1.38, '2.30'), tag(INK, 9, 1.38, '2.40')])

lab('m2', 'Änderung', 'Change', [-7.8, -.9, 4.8, 1.6], base=ruler(-7, 4, range(-7, 5)), start=3)
for i in range(-5, 7):
    end = -2 + i
    frame(num(i), f'−2 + ({num(i)}) = {num(end)}',
          'Starte bei −2. Eine positive Änderung führt nach rechts, eine negative nach links.',
          'Start at −2. A positive change moves right. A negative change moves left.',
          [line(CYAN, -2, 0, -2, .54), point(CYAN, -2, 0), line(LIME, -2, .54, end, .54),
           point(LIME, end, .54), tag(LIME, end, 1.04, num(end))])

lab('m3', 'Gruppen', 'Groups', [0, 0, 8, 5.3], start=2)
for i in range(1, 7):
    frame(i, f'2 + {i} × 4 = {2+4*i}',
          'Zwei helle Punkte bleiben liegen. Jede weitere Spalte bringt vier dazu. Zähle zuerst die Gruppen.',
          'Two bright dots stay fixed. Each column adds four. Count the groups first.',
          [point(LIME, .65, y) for y in (1, 2)] + [dash(SOFT, 1.2, .35, 1.2, 4.65)] +
          [point(CYAN, x+2, y+1) for x in range(i) for y in range(4)])

lab('m4', 'Achtel', 'Eighths', [-.35, -1.1, 8.35, 2.85], start=4)
for i in range(9):
    frame(i, f'{i}/8 = {num(i/8)} = {num(i*12.5)} %',
          'Oben siehst du Achtel, darunter eine feste Hälfte. Vier Achtel erreichen dieselbe Länge.',
          'Compare the eighths above to a fixed half below. Four eighths cover the same distance.',
          [bar(CYAN if j < i else SOFT, j+.035, 1, j+.965, 2.25) for j in range(8)] +
          [bar(LIME, 0, -.54, 4, .39), tag(INK, 2, -.08, '1/2'), dash(LIME, 4, .39, 4, 2.62)])

lab('m5', 'Stück', 'Items', [0, 0, 8, 20], range(0, 9, 2), range(0, 21, 5),
    [line(CYAN, 0, 0, 8, 20)], 2)
for i in range(1, 9):
    frame(i, f'{i} × 2.50 € = {i*2.5:.2f} €',
          'Die x-Achse zählt Stück, die y-Achse Euro. Die Kosten pro Stück bleiben hier gleich.',
          'Items are on x and euros on y. The price per item stays the same here.', guides(i, 2.5*i))

lab('m6', 'Eingabe x', 'Input x', [-4, -10, 4, 14], range(-4, 5, 2), [-10, -5, 0, 5, 10, 14],
    [line(CYAN, -4, -10, 4, 14), point(CYAN, 0, 2)], 5)
for i in range(-4, 5):
    frame(num(i), f'3 × ({num(i)}) + 2 = {num(3*i+2)}',
          'Das Dreifache von x verändert sich. Die feste 2 bleibt, auch wenn x null ist.',
          'Three times x changes. The fixed 2 remains even when x is zero.', guides(i, 3*i+2))

lab('m7', 'Minute', 'Minute', [0, 0, 6, 10], range(7), range(0, 11, 2))
temps = [3, 5, 6, 8, 8, 4, 2]
current['base'] = [line(CYAN, *[v for i, t in enumerate(temps) for v in (i, t)])]
for i, t in enumerate(temps):
    frame(i, f'({i} min, {t} °C)', 'Suche die Minute unten. Gehe senkrecht zur Linie und dann waagrecht zum Temperaturwert.',
          'Find the minute below. Go up to the line, then across to the temperature.', guides(i, t))

lab('m8', 'Seitenlänge', 'Side length', [-.35, -.35, 6.35, 6.35], start=2)
for i in range(1, 7):
    frame(i, f'{i}² = {i*i}    ·    √{i*i} = {i}', 'Jeder Punkt steht für ein Einheitsquadrat. Ziehe die Wurzel, um aus der Fläche die Kantenlänge zu erhalten.',
          'Each dot represents one unit square. Take the square root to recover the side from the area.',
          [bar(CYAN, 0, 0, i, i)] + [point(LIME, x+.5, y+.5) for x in range(i) for y in range(i)])

lab('m9', 'Breite a', 'Width a', [-1, -1.3, 9, 5.45], start=2)
for i in range(1, 9):
    frame(i, f'c = √({i}² + 4²) ≈ {num(sqrt(i*i+16), 2)}',
          'Der rechte Winkel bleibt. Die Verbindung der beiden freien Enden ist immer die längste Seite.',
          'The right angle stays fixed. The line joining the free ends is always the longest side.',
          [line(CYAN, 0, 4, 0, 0, i, 0), line(SOFT, 0, .44, .44, .44, .44, 0),
           line(LIME, 0, 4, i, 0), tag(CYAN, i/2, -.69, i), tag(CYAN, -.55, 2, 4)])

lab('m10', 'Treffer bei 20', 'Hits in 20', [-.8, -.8, 9.8, 2.15], start=4)
for i in range(0, 21, 2):
    frame(i, f'{i}/20 = {num(i/20)} = {5*i} %', 'Alle 20 Beobachtungen bleiben im Nenner. Die hellen Punkte zählen als Treffer.',
          'All 20 observations stay in the denominator. The bright dots count as hits.',
          [point(LIME if j < i else SOFT, j%10, 1-j//10) for j in range(20)])

lab(0, 'Radikand', 'Radicand', [-5.45, -.9, .45, 1.4], base=ruler(-5, 0, range(-5, 1)), start=3)
for i in [1, 2, 4, 7, 9, 12, 16, 20, 25]:
    frame(i, f'−√{i} ≈ {num(-sqrt(i))}',
          'Das Minus steht vor der Wurzel. Mit größerem Radikanden wandert der Punkt nach links. Quadratzahlen treffen ganze Zahlen.',
          'The minus sign is outside the root. A larger radicand moves the point left. Perfect squares land on integers.',
          [point(LIME, -sqrt(i), 0), line(CYAN, -sqrt(i), .35, 0, .35)])

lab(1, 'Exponent n', 'Exponent n', [-.5, -.8, 9.5, 1.6], start=3)
for n in range(-4, 5):
    s = f'{3.2*10**n:.5f}'.rstrip('0').rstrip('.')
    frame(num(n), f'3.2 × 10^({num(n)}) = {s}',
          'Der Punkt markiert den Exponenten. Ein Schritt nach rechts verzehnfacht den Wert.',
          'The point marks the exponent. Each step to the right multiplies the number by ten.',
          [tag(LIME if n == i else SOFT, i+4.5, .2, num(i)) for i in range(-4, 5)] +
          [line(CYAN, .5, .9, 8.5, .9), point(LIME, n+4.5, .9)])

lab(2, 'Seitenlänge in m', 'Side in m', [-.4, -.35, 5.4, 5.35], start=1)
for n in range(1, 6):
    frame(n, f'{n} m × {n} m = {n*n} m² = {10000*n*n} cm²',
          'Jede Kachel misst einen Quadratmeter. Beide Seiten enthalten je 100 Zentimeter, deshalb gilt pro Kachel 100 × 100.',
          'Each tile is one square metre. Both sides contain 100 centimetres, giving 100 × 100 per tile.',
          [bar(CYAN, x+.04, y+.04, x+.96, y+.96) for x in range(n) for y in range(n)])

lab(3, 'Fahrgäste', 'Passengers', [-1, -.6, 9.3, 3.5], start=2)
for n in range(12, 23):
    buses = (n+7)//8
    frame(n, f'{n} ÷ 8 = {de(num(n/8))}    →    {buses} Fahrzeuge',
          'Jede Reihe hat acht Plätze. Auch für eine einzige Person in der nächsten Reihe brauchst du ein weiteres Fahrzeug.',
          'Each row seats eight. Even one passenger in the next row requires another vehicle.',
          [point(LIME if j < n else SOFT, j%8+1, 2.5-j//8) for j in range(24)] +
          [tag(CYAN, 0, 2.5-j, j+1) for j in range(3)], f'{n} ÷ 8 = {num(n/8)}    →    {buses} vehicles')

lab(4, 'Rabatt in %', 'Discount %', [0, 0, 100, 4], start=2)
for i in range(0, 101, 10):
    frame(i, f'80 € × {num(1-i/100)} = {num(80-.8*i)} €',
          'Die volle Breite steht für den alten Preis. Der rote Abschnitt fällt weg, der helle Teil bleibt zu bezahlen.',
          'Full width represents the old price. Remove the red section and pay the bright part.',
          [bar(CYAN, 0, 2.35, 100, 3.65), bar(LIME, 0, .35, 100-i, 1.65), bar(RED, 100-i, .35, 100, 1.65),
           tag(INK, 50, 3, '80 €')])

lab(5, 'Messwert x', 'Reading x', [7.6, -.9, 12.4, 1.7], base=ruler(8, 12, range(8, 13)), start=5)
for i in range(16, 25):
    x = i/2
    ok = abs(x-10) <= 1
    frame(num(x), f'abs({num(x)} − 10) = {num(abs(x-10))} '+('≤' if ok else '>')+' 1',
          'Zulässig sind die Werte von 9 bis 11, einschließlich beider Grenzen. Der Abstand zählt auf beiden Seiten.',
          'Values from 9 to 11 are allowed, including both endpoints. Distance counts in both directions.',
          [bar(CYAN, 9, .25, 11, 1.1), line(LIME if ok else RED, 10, .7, x, .7), point(LIME if ok else RED, x, .7)])

lab(6, 'Eingabe x', 'Input x', [-4, -2, 7, 10], [-4, -2, 0, 2, 3, 5, 7], [-2, 0, 3, 6, 9],
    [line(CYAN, -4, -1, 2.87, 5.87), line(CYAN, 3.13, 6.13, 7, 10), ['ring', RED, 3, 6]], 5)
for x in range(-2, 7):
    special = x == 3
    frame(num(x), '0 / 0    ·    x ≠ 3' if special else f'({num(x*x-9)}) / ({num(x-3)}) = {num(x+3)}',
          'Die rote Lücke bleibt. Bei x = 3 ist der Nenner des ursprünglichen Bruchs null, obwohl x + 3 einen Wert hätte.',
          'The red hole remains. At x = 3 the original denominator is zero even though x + 3 has a value.',
          [dash(RED, x, 0, x, 5.5)] if special else guides(x, x+3))

lab(7, 'Exponent n', 'Exponent n', [-3, 0, 4, 16], range(-3, 5), [0, 4, 8, 12, 16],
    [curve(CYAN, lambda x: 2**x, -3, 4)], 2)
for i in range(-3, 5):
    frame(num(i), f'2^({num(i)}) = {num(2**i)}', 'Nach rechts verdoppelt sich die Höhe. Nach links halbiert sie sich. Negative Exponenten ergeben hier positive Brüche.',
          'Move right to double the height. Move left to halve it. Negative exponents here give positive fractions.', guides(i, 2**i))

lab(8, 'Zielwert', 'Target value', [-2, 0, 4, 16], range(-2, 5), [0, 4, 8, 12, 16],
    [curve(CYAN, lambda x: 2**x, -2, 4)], 5)
for i in range(-2, 5):
    frame(num(2**i), f'log₂({num(2**i)}) = {num(i)}    ↔    2^({num(i)}) = {num(2**i)}',
          'Starte bei der Höhe auf der y-Achse. Wo trifft sie die Kurve? Der x-Wert ist der gesuchte Exponent.',
          'Start with the height on y. Where does it meet the curve? The x-coordinate is the required exponent.', guides(i, 2**i))

lab(9, 'Unbekannte x', 'Unknown x', [0, 0, 9, 42], range(0, 10, 2), [0, 10, 20, 30, 40],
    [line(CYAN, 0, 6, 9, 42), dash(LIME, 0, 30, 9, 30)], 2)
for i in range(10):
    frame(i, f'6 + 4 × {i} = {6+4*i}    '+('= 30' if i == 6 else ('< 30' if i < 6 else '> 30')),
          'Finde die Stelle, an der der Preis von 6 + 4x genau 30 erreicht. Ziehe zuerst 6 ab, teile dann durch 4.',
          'Find the input where the price 6 + 4x reaches 30. Subtract 6 first, then divide by 4.',
          [line(RED, i, 30, i, 6+4*i), point(LIME if i == 6 else INK, i, 6+4*i)])

lab(10, 'Radius in cm', 'Radius in cm', [-5.9, -1.6, 5.9, 8.6], start=2)
for r in range(1, 6):
    frame(r, f'V = π × {r}² × 8 / 3 ≈ {num(pi*r*r*8/3, 2)} cm³',
          'Querschnitt eines Kegels durch seine Achse. Bei gleicher Höhe vervierfacht ein doppelter Radius das Volumen.',
          'Cross-section of a cone through its axis. At fixed height, doubling the radius quadruples volume.',
          [fill(CYAN, -r, 0, r, 0, 0, 8), line(CYAN, -r, 0, 0, 8, r, 0, -r, 0), dash(INK, 0, 0, 0, 8),
           line(LIME, 0, 0, r, 0), point(LIME, r, 0), tag(LIME, r/2, -.8, 'r'), tag(INK, -.6, 3.2, '8')])

lab(11, 'Radius r', 'Radius r', [-4.6, -1.6, 4.6, 9.1], start=1)
for r in (1, 1.25, 1.5, 2, 2.5, 3, 3.5, 4):
    h = 8/(r*r)
    frame(num(r), f'V = 8π    ·    h = 8 / {num(r)}² ≈ {num(h)}',
          'Axialschnitt eines Zylinders mit festem Inhalt. Vergrößere den Radius und beobachte, wie die nötige Höhe fällt.',
          'Axial section of a cylinder with fixed volume. Increase radius and watch the required height fall.',
          [bar(CYAN, -r, 0, r, h), line(INK, -r, 0, -r, h, r, h, r, 0, -r, 0),
           line(LIME, 0, 0, r, 0), tag(LIME, r/2, -.8, 'r'), point(INK, 0, h)])

lab(12, 'Teure Karten', 'Premium tickets', [0, 0, 10, 10], range(0, 11, 2), range(0, 11, 2),
    [line(CYAN, 0, 10, 10, 0), line(LILAC, 2.25, 10, 8.5, 0)], 4)
for x in range(11):
    n = 10-x
    frame(x, f'{x} × 8 + {n} × 5 = {x*8+n*5} €',
          'x zählt teure, y günstige Karten. Auf der blauen Geraden sind es zehn Karten, auf der violetten genau 68 €. Suche den Schnitt.',
          'x counts premium tickets and y cheaper ones. Blue means ten tickets, violet means €68. Find their intersection.',
          [point(LIME if x == 6 else INK, x, n)])

lab(13, 'Vermutung für x', 'Guess for x', [0, 0, 10, 21], [], [], start=3)
for x in range(1, 9):
    y, z = 9-x, 12-x
    frame(x, f'x = {x}, y = {y}, z = {z}    →    y + z = {y+z}',
          'Zwei Bedingungen liefern y = 9 − x und z = 12 − x. Die dritte verlangt y + z = 11. Triff die helle Linie.',
          'Two conditions give y = 9 − x and z = 12 − x. The third needs y + z = 11. Match the bright line.',
          [bar(CYAN, 1, 0, 3, y), bar(LILAC, 4, 0, 6, z), bar(CYAN, 7, 0, 9, y),
           bar(LILAC, 7, y, 9, y+z), dash(LIME, 0, 11, 10, 11), tag(INK, 2, y+1, 'y'), tag(INK, 5, z+1, 'z'),
           tag(LIME, 1, 12.4, '11')])


lab(14, 'Konstante c', 'Constant c', [-3, -6, 3, 13], range(-3, 4), [-5, 0, 5, 10], start=1)
for c in range(-5, 4):
    marks = [curve(CYAN, lambda x: x*x+c, -3, 3)]
    if c <= 0:
        marks.extend(point(LIME, x, 0) for x in sorted({sqrt(-c), -sqrt(-c)}))
    roots = str(2 if c < 0 else (1 if c == 0 else 0))
    frame(num(c), f'x² + ({num(c)}) = 0    ·    Lösungen   {roots}',
          'Die Kurve verschiebt sich nach oben oder unten. Zähle die verschiedenen Schnitt- oder Berührpunkte mit der x-Achse.',
          'The curve moves up or down. Count the distinct places where it crosses or touches the x-axis.',
          marks, f'x² + ({num(c)}) = 0    ·    Real roots   {roots}')

lab(15, 'Tage', 'Days', [0, 0, 8, 820], [0, 2, 4, 6, 8], [0, 200, 400, 600, 800],
    [curve(CYAN, lambda t: 800*.8**t, 0, 8), dash(LIME, 0, 400, 8, 400)], 3)
for i in [0, 1, 2, 3, log(.5)/log(.8), 4, 5, 6, 7, 8]:
    y = 800*.8**i
    frame(num(i, 3), f'800 × 0.8ᵗ ≈ {num(y, 1)}',
          'Die Hälfte ist nach ungefähr 3,106 Tagen erreicht. Bei einer Messung nur am Tagesende unterschreitest du sie erstmals an Tag vier.',
          'Half remains after about 3.106 days. If you only check at the end of each day, day four is the first reading below half.', guides(i, y))

lab(16, 'Rechte Grenze b', 'Right bound b', [-3, -16, 3, 16], range(-3, 4), [-15, 0, 15],
    [curve(CYAN, lambda x: x**3-4*x, -3, 3)], 3)
for b in range(-3, 4):
    roots = [x for x in (-2, 0, 2) if x <= b]
    frame(num(b), f'[−3, {num(b)}]    ·    x³ − 4x = 0    →    {len(roots)}',
          'Nur Nullstellen im markierten Intervall zählen. Die Endpunkte gehören hier dazu. Prüfe jede gefundene Lösung durch Einsetzen.',
          'Only roots inside the shaded interval count. Here the endpoints are included. Check each result by substitution.',
          [bar(CYAN, -3, -16, b, 16), dash(INK, b, -16, b, 16)] + [point(LIME, x, 0) for x in roots])

lab(17, 'Anstieg in m', 'Rise in metres', [-.55, -.95, 4.95, 5.7], start=1)
for h in [.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 5]:
    a = degrees(atan(h/4))
    frame(num(h), f'tan α = {num(h)}/4    →    α ≈ {num(a, 2)}°',
          'Der waagrechte Weg bleibt bei 4 m. Der Tangens vergleicht Anstieg und waagrechten Weg. Der Winkel ist kein Prozentwert.',
          'Horizontal run stays at 4 m. Tangent compares rise with run. Angle and percentage grade are different measures.',
          [fill(CYAN, 0, 0, 4, 0, 4, h), line(CYAN, 0, 0, 4, 0, 4, h), line(LIME, 0, 0, 4, h),
           arc(LIME, 0, 0, .9, a), tag(INK, 2, -.49, 4), tag(INK, 4.52, h/2, num(h))])

lab(18, 'Stunden', 'Hours', [0, 0, 6, 12], range(7), range(0, 13, 3),
    [line(CYAN, 0, 3, 2, 3, 6, 11), ['ring', CYAN, 0, 3]], 4)
for i in range(1, 13):
    x = i/2
    cost = 3 + 2*max(0, x-2)
    frame(num(x), f'f({num(x)}) = {num(cost)} €',
          'Für mehr als null und bis zu zwei Stunden bleibt es bei 3 €. Erst danach kostet jede weitere Stunde anteilig 2 €.',
          'For any positive time up to two hours you pay €3. Only extra time costs €2 per hour, pro rata.', guides(x, cost))

lab(19, 'Änderung Δy', 'Change Δy', [0, 35, 6, 49], [0, 1, 2, 3, 4, 5, 6], [36, 39, 42, 45, 48],
    [point(CYAN, 2, 42), dash(SOFT, 0, 42, 2, 42)], 3)
for i in range(-6, 7):
    y = 42+i
    direction = 0 if i < 0 else (1 if i == 0 else 2)
    s = ['Der Zeiger fällt. Pro Minute sinkt er um rund '+de(num(-i/3))+'°. Das Minus beschreibt die Richtung.',
         'Gleiche Höhe nach drei Minuten. Die waagrechte Gerade hat die Steigung null.',
         'Der Zeiger steigt. Die positive Änderung verteilt sich auf dieselben drei Minuten.'][direction]
    t = ['The dial falls by about '+num(-i/3)+'° per minute. The minus sign records the direction.',
         'Same height three minutes later. A horizontal line has slope zero.',
         'The dial rises. Spread the positive change across the same three minutes.'][direction]
    if i == -3:
        s = 'Drei Schritte nach rechts, drei nach unten. Bei jedem Schritt fällt die Höhe um eins. Darum ist die Steigung −1.'
        t = 'Three steps to the right, three down. Each step lowers the height by one. That gives a slope of −1.'
    frame(num(i), f'k = ({y} − 42) / (5 − 2) = {num(i)}/3 '+("= " if i % 3 == 0 else "≈ ")+num(i/3), s, t,
          [fill(CYAN, 2, 42, 5, 42, 5, y), line(CYAN, 2, 42, 5, 42),
           line(LIME, 5, 42, 5, y), line(INK, 2, 42, 5, y), point(CYAN, 2, 42), point(LIME, 5, y),
           tag(CYAN, 3.5, 43.36 if i <= 0 else 40.64, 'Δx = 3'),
           tag(LIME, 5.54, 42+i*.5, num(i)), dash(SOFT, 5, 35, 5, y)])

lab(20, 'Funktion', 'Function', [-3.1, -4, 3.1, 9], range(-3, 4), [-4, 0, 4, 8])
frame('x²', 'f(−2) = 4    ·    f(0) = 0    ·    f(2) = 4',
      'Gegensätzliche Eingaben geben dieselbe Höhe. Die Kurve ist symmetrisch zur y-Achse.',
      'Opposite inputs give the same height. The curve is symmetric about the y-axis.',
      [curve(CYAN, lambda x: x*x, -3, 3), point(LIME, -2, 4), point(LIME, 2, 4)])
frame('1/x', 'x ≠ 0    ·    f(2) = 0.5',
      'Die Null ist ausgeschlossen. Die beiden Äste sind nicht über die Lücke verbunden.',
      'Zero is excluded. The two branches do not connect across the gap.',
      [curve(CYAN, lambda x: 1/x, -3, -.25), curve(CYAN, lambda x: 1/x, 1/9, 3), point(LIME, 2, .5)])
frame('√x', 'x ≥ 0    ·    f(2) ≈ 1.414',
      'Bei reellen Werten beginnt diese Kurve erst bei null. Die Höhe wächst immer langsamer.',
      'For real numbers this curve only starts at zero. Its height grows more slowly as x increases.',
      [curve(CYAN, sqrt, 0, 3), point(LIME, 2, sqrt(2))])

lab(21, 'Scheitelstelle h', 'Vertex x-value h', [-5, -12, 5, 5], [-5,-3,0,3,5], [-12,-8,-4,0,4], start=4)
for h in range(-3, 4):
    frame(num(h), f'f(x) = −(x − ({num(h)}))² + 4',
          'Die Höhe des Scheitels bleibt vier. Die Nullstellen wandern mit. Ihr Abstand zum Scheitel in x-Richtung ist immer zwei.',
          'Vertex height stays at four. Both zeros move with it. Their horizontal distance from the vertex is always two.',
          [curve(CYAN, lambda x: 4-(x-h)**2, max(-5,h-4), min(5,h+4)), point(LIME, h, 4),
           point(INK, h-2, 0), point(INK, h+2, 0)])

lab(22, 'Minuten', 'Minutes', [0, 0, 50, 85], range(0, 51, 10), [0, 20, 40, 60, 80],
    [curve(CYAN, lambda t: 20+60*.5**(t/10), 0, 50), dash(LILAC, 0, 20, 50, 20)], 2)
for t in range(0, 51, 5):
    val = 20+60*.5**(t/10)
    frame(t, f'20 + 60 × 0.5^({t}/10) ≈ {num(val, 2)} °C',
          'Alle zehn Minuten halbiert sich der Abstand zur Raumtemperatur von 20 °C. Diese Untergrenze bleibt im Modell fest.',
          'Every ten minutes the gap to room temperature halves. The 20°C baseline stays fixed in this model.',
          [line(LIME, t, 20, t, val), point(LIME, t, val)])

lab(23, 'Monate', 'Months', [0, 0, 6, 310], range(7), [0, 100, 200, 300],
    [line(CYAN, 0, 100, 6, 220), curve(LILAC, lambda t: 100*1.2**t, 0, 6)], 3)
for t in range(7):
    f = 100+20*t
    g = 100*1.2**t
    frame(t, f'+20 → {f}    ·    ×1.2 → {num(g, 1)}',
          'Türkis addiert jeden Monat 20, Violett wächst jeweils um 20 %. Anfangs sind die Werte gleich. Später wird der Unterschied sichtbar.',
          'Cyan adds 20 every month. Violet grows by 20% each month. They start together, then separate.',
          [point(CYAN, t, f), point(LILAC, t, g)])

lab(24, 'Flugzeit in s', 'Flight time in s', [0, 0, 4, 21], [0, 1, 2, 3, 4], [0, 5, 10, 15, 20],
    [curve(CYAN, lambda t: -5*t*t+20*t, 0, 4)], 5)
for i in range(9):
    t = i/2
    h = -5*t*t+20*t
    frame(num(t), f'h({num(t)}) = {num(h)} m',
          'Beide Nullstellen bedeuten Bodenkontakt. Bei der Frage nach der Landung zählt die spätere Stelle.',
          'Both zeros mean ground level. If you want the landing, choose the later time.', guides(t, h))

lab(25, 'Stunden x', 'Hours x', [0, 0, 8, 32], range(0, 9, 2), range(0, 33, 8),
    [line(CYAN, 0, 4, 8, 28), line(LILAC, 0, 14, 8, 22)], 3)
for x in range(9):
    a, b = 4+3*x, 14+x
    frame(x, f'A = {a} €    ·    B = {b} €    ·    A − B = {num(a-b)} €',
          'Vergleiche bei derselben Stundenzahl. Die Differenz wechselt ihr Vorzeichen dort, wo beide Tarife gleich viel kosten.',
          'Compare at the same number of hours. The difference changes sign where both plans cost the same.',
          [line(INK, x, a, x, b), point(CYAN, x, a), point(LIME if a == b else LILAC, x, b)])

lab(26, 'Verkaufte Stück', 'Units sold', [0, 0, 60, 700], range(0, 61, 10), range(0, 701, 200),
    [line(CYAN, 0, 0, 60, 540), curve(LILAC, lambda x: 60+3*x+.002*x**3, 0, 60)], 4)
for i in range(0, 61, 5):
    a = 9*i
    b = 60+3*i+.002*i**3
    frame(i, f'G = {a} − {num(b)} = {num(a-b)} €',
          'Türkis zeigt Erlös, Violett die Kosten. Bei hoher Stückzahl steigen die Kosten in diesem Modell schneller. Prüfe beide Gewinnschwellen.',
          'Cyan is revenue, violet is cost. Costs grow faster at high volumes in this model. Look for both break-even points.',
          [line(LIME if a > b else RED, i, a, i, b), point(CYAN, i, a), point(LILAC, i, b)])

lab(27, 'Winkel', 'Angle', [-1.22, -1.22, 1.22, 1.22], [-1, 0, 1], [-1, 0, 1],
    [arc(SOFT, 0, 0, 1)], 5)
for a in range(0, 361, 30):
    x, y = cos(radians(a)), sin(radians(a))
    x, y = round(x, 6)+0., round(y, 6)+0.
    frame(f'{a}°', f'cos = {num(x)}    ·    sin = {num(y)}    ·    {num(a/180)}π rad',
          'Die x-Koordinate ist der Kosinus, die y-Koordinate der Sinus. Drehe den Zeiger über 90° hinaus und prüfe die Vorzeichen.',
          'The x-coordinate is cosine, the y-coordinate is sine. Turn the pointer beyond 90° and check the signs.',
          [arc(CYAN, 0, 0, .34, a), line(INK, 0, 0, x, y), line(CYAN, 0, 0, x, 0),
           line(LIME, x, 0, x, y), point(LIME, x, y)])

lab(28, 'Annäherung x', 'Approach x', [-.1, 0, 2.1, 3.2], [0, .5, 1, 1.5, 2], [0, 1, 2, 3],
    [line(CYAN, 0, 1, .95, 1.95), line(CYAN, 1.05, 2.05, 2, 3),
     ['ring', RED, 1, 2]], 2)
for x in [0, .5, .9, .99, .999, 1, 1.001, 1.01, 1.1, 1.5, 2]:
    frame(num(x), '0 / 0    ·    lim f(x) = 2' if x == 1 else f'f({num(x)}) = {num(x+1)}',
          'Beide Seiten führen zur Höhe 2. Genau bei x = 1 hat der ursprüngliche Bruch (x² − 1)/(x − 1) keinen Wert.',
          'Both sides approach height 2. At x = 1 itself the original fraction (x² − 1)/(x − 1) has no value.',
          [dash(RED, 1, 0, 1, 1.85)] if x == 1 else guides(x, x+1))

lab(29, 'Zeitabstand h', 'Time gap h', [0, 0, 4.1, 17], range(5), [0, 4, 8, 12, 16],
    [curve(CYAN, lambda t: t*t, 0, 4), point(CYAN, 2, 4)], 5)
for h in [-1, -.5, -.1, 0, .1, .5, 1, 1.5, 2]:
    k = 4+h
    frame(num(h), f'Δs/Δt = 4 + ({num(h)}) = {num(k)} m/s' if h else 'lim (4 + h) = 4 m/s    ·    h → 0',
          'Die helle Gerade verbindet zwei Punkte von s(t) = t². Bei h = 0 zeigen wir die Grenzgerade. Durch null teilen darfst du weiterhin nicht.',
          'The bright line passes through two points of s(t) = t². At h = 0 we show the limiting tangent. Division by zero stays undefined.',
          [line(LIME, 2-4/k, 0, 4, 4+2*k), point(LIME, 2+h, (2+h)**2)])

lab(30, 'Stelle x', 'Input x', [-1.3, -7, 1.3, 10], [-1, 0, 1], [-6, 0, 4, 8],
    [curve(CYAN, lambda x: (2*x+1)**2, -1.25, 1.05)], 4)
for x in [-1, -.75, -.5, -.25, 0, .25, .5, .75, 1]:
    y = (2*x+1)**2
    k = 4*(2*x+1)
    left, right = max(-1.3, x-.52), min(1.3, x+.52)
    if k > 0:
        right = min(right, x+(10-y)/k)
    frame(num(x), f'f′(x) = 2(2x + 1) × 2 = {num(k)}',
          'Bei f(x) = (2x + 1)² kommt der zweite Faktor 2 aus der inneren Ableitung. Die helle Tangente dreht sich mit ihrer Steigung.',
          'For f(x) = (2x + 1)² the second factor 2 comes from the inner derivative. The bright tangent turns with its slope.',
          [line(LIME, left, y+(left-x)*k, right, y+(right-x)*k), point(LIME, x, y)])

lab(31, 'Stelle x', 'Input x', [-2.15, -3.1, 2.15, 3.1], [-2, -1, 0, 1, 2], [-3, 0, 3],
    [curve(CYAN, lambda x: x**3-3*x, -2.1, 2.1), point(SOFT, -1, 2), point(SOFT, 1, -2), point(SOFT, 0, 0)], 2)
for i in range(-4, 5):
    x = i/2
    y, k = x**3-3*x, 3*x*x-3
    frame(num(x), f'f′ = {num(k)}    ·    f″ = {num(6*x)}',
          'Bei −1 und 1 wechselt die Steigung das Vorzeichen. Bei null wechselt die Krümmung, obwohl die Steigung dort negativ ist.',
          'Slope changes sign at −1 and 1. At zero the curve changes concavity while its slope is negative.',
          [line(LIME, max(-2.15, x-.4), max(-3.1, y+max(-.4, -2.15-x)*k), min(2.15, x+.4), min(3.1, y+min(.4, 2.15-x)*k)),
           point(LIME, x, y)])

lab(32, 'Stelle x', 'Input x', [-2.2, -4.4, 2.2, 4.5], range(-2,3), [-4, -2, 0, 2, 4],
    [curve(LILAC, lambda x: x*x, -2, 2), line(CYAN, -2, -4, 2, 4), dash(INK, -2, 2, 2, 2)], 3)
for i in range(-4, 5):
    x = i/2
    frame(num(x), f'F = {num(x*x)}    ·    f = {num(2*x)}    ·    f′ = 2',
          'Violett zeigt F = x², Türkis zeigt f = 2x. Ist die türkise Höhe negativ, fällt die violette Kurve. Die weiße Linie zeigt f′.',
          'Violet is F = x². Cyan is f = 2x. When cyan is below zero the violet curve falls. The white line is f′.',
          [point(LILAC, x, x*x), point(CYAN, x, 2*x), point(INK, x, 2)])

lab(33, 'Konstante C', 'Constant C', [-2.1, -5, 2.1, 8], range(-2, 3), [-4, 0, 4, 8],
    [line(CYAN, -2, -4, 2, 4), dash(SOFT, 0, -4, 0, 4)], 5)
for c in range(-4, 5):
    frame(num(c), f'F(x) = x² + ({num(c)})    ·    F′(x) = 2x',
          'Die Höhe bei null ist C. Jede helle Parabel hat dieselbe Ableitung. Erst ein gegebener Punkt legt C fest.',
          'Height at zero is C. Every bright parabola has the same derivative. A specified point fixes C.',
          [curve(LIME, lambda x: x*x+c, -2, 2), point(LIME, 0, c)])

lab(34, 'Rechtecke n', 'Rectangles n', [0, 0, 2, 4.3], [0, .5, 1, 1.5, 2], [0, 1, 2, 3, 4],
    [line(CYAN, 0, 0, 2, 4)], 1)
for n in (1, 2, 3, 4, 6, 8, 12, 16, 24, 32):
    h = 2/n
    approx = sum(2*i*h*h for i in range(n))
    frame(n, f'S ≈ {num(approx)}    ·    ∫ 2t dt = 4    [0, 2]',
          'Verwende den linken Rand jedes Streifens. Die Rate steigt. Die Rechtecke unterschätzen die Fläche und nähern sich ihr bei feinerer Teilung.',
          'Use each strip’s left edge. The rate rises, so the rectangles underestimate the area. Finer partitions bring the sum closer.',
          [bar(LIME, i*h, 0, (i+1)*h, 2*i*h) for i in range(1, n)] + [dash(SOFT, h, 0, h, 2*h)])

lab(35, 'Zeit bis t', 'End time t', [0, -2.2, 4.1, 2.2], range(5), [-2,-1,0,1,2],
    [line(INK, 0, -2, 4, 2)], 8)
for i in range(9):
    t = i/2
    backward = 2*min(t,2)-.5*min(t,2)**2
    forward = .5*max(0,t-2)**2
    shapes = [fill(RED, 0, 0, 0, -2, min(t, 2), min(t, 2)-2, min(t, 2), 0)]
    if t > 2:
        shapes.append(fill(CYAN, 2, 0, t, t-2, t, 0))
    frame(num(t), f'Δs = {de(num(forward-backward))} m    ·    Weg = {de(num(forward+backward))} m',
          'Die rote Fläche zählt für die Ortsänderung negativ. Für den Weg addierst du beide Flächen als positive Größen.',
          'Red area counts negatively for displacement. For total distance, add both areas as positive quantities.',
          shapes+[point(LIME, t, t-2)], f'Δs = {num(forward-backward)} m    ·    Distance = {num(forward+backward)} m')

lab(36, 'Von 40 Personen', 'Out of 40 people', [-1.12,-1.12,1.12,1.12], start=5)
for n in [0, 4, 8, 10, 14, 18, 20, 24, 28, 30, 36, 40]:
    theta = 360*n/40
    sector = [v for i in range(61) for v in (cos(radians(theta*i/60)), sin(radians(theta*i/60)))]
    frame(n, f'{n}/40 = {num(100*n/40)} %    →    {num(theta)}°',
          'Der ganze Kreis hat 360°. Der markierte Winkel entspricht dem Anteil der ausgewählten Personen.',
          'The full circle spans 360°. The highlighted angle matches the share of selected people.',
          [arc(SOFT, 0, 0, 1), fill(CYAN, 0, 0, *sector), arc(LIME, 0, 0, 1, theta),
           line(LIME, 1, 0, 0, 0, *sector[-2:])])

lab(37, 'Letzter Messwert', 'Last reading', [0, 0, 5, 22], [1,2,3,4], [0,5,10,15,20], start=1)
for n in range(6, 21, 2):
    series = [2, 4, 6, n]
    mean = sum(series)/4
    sd = sqrt(sum((x-mean)**2 for x in series)/4)
    frame(n, f'μ = {num(mean)}    ·    Median = 5    ·    σ ≈ {num(sd, 2)}',
          'Ändere nur den größten Wert. Der Mittelwert wandert mit, der Median bleibt. Die Streuung bezieht sich hier auf alle vier Werte.',
          'Change only the largest value. The mean moves while the median stays put. Spread is calculated over all four values.',
          [bar(CYAN if i < 3 else LILAC, i+.7, 0, i+1.3, x) for i,x in enumerate(series)] +
          [dash(INK, 0, 5, 5, 5), line(LIME, 0, mean, 5, mean)])

lab(38, 'Mindestens so viele Augen', 'Minimum die roll', [-.7, -.7, 5.7, 1.6], start=4)
for f in range(1, 8):
    frame(f, f'P(X ≥ {f}) = {7-f}/6 ≈ {num(100*(7-f)/6, 1)} %',
          'Bei einem fairen Würfel sind die sechs Ergebnisse gleich wahrscheinlich. Zähle alle hellen Felder, auch den Grenzwert selbst.',
          'The six outcomes of a fair die are equally likely. Count all bright squares, including the boundary value itself.',
          [bar(LIME if j+1 >= f else SOFT, j-.42, 0, j+.42, 1) for j in range(6)] +
          [tag(INK, j, .5, j+1) for j in range(6)])

lab(39, 'Rote von 6 Kugeln', 'Red balls out of 6', [-.8,-.25,9.5,4.25], start=2)
for r in range(1, 6):
    frame(r, f'P(R,R) = {r}/6 × {r-1}/5 ≈ {num(100*r*(r-1)/30,1)} %',
          'Ohne Zurücklegen. Nach der ersten roten Kugel bleibt eine rote weniger im Topf. Der zweite Nenner schrumpft für jeden Pfad auf fünf.',
          'No replacement. After the first red ball one fewer red remains. The second denominator falls to five on every path.',
          [line(RED, 0, 2, 3.6, 3, 7.4, 3.8), line(CYAN, 0, 2, 3.6, 1, 7.4, .2),
           line(CYAN, 3.6, 3, 7.4, 2.45), line(RED, 3.6, 1, 7.4, 1.55), point(INK, 0, 2),
           point(RED, 3.6, 3), point(CYAN, 3.6, 1), tag(INK, 2, 3.35, f'{r}/6'),
           tag(INK, 2, .65, f'{6-r}/6')] +
          [m for j, p, color in [(3.8, r-1, RED), (2.45, 6-r, CYAN), (1.55, r, RED), (.2, 5-r, CYAN)]
           for m in (point(color, 7.4, j), tag(color, 8.55, j, f'{p}/5'))])

lab(40, 'Trefferchance p', 'Success probability p', [-.6, 0, 5.6, 1], range(6), [0,.25,.5,.75,1], start=4)
for i in range(11):
    p = i/10
    masses = [comb(5, k)*p**k*(1-p)**(5-k) for k in range(6)]
    frame(num(p), f'n = 5    ·    P(2 ≤ X ≤ 3) ≈ {num(100*sum(masses[2:4]), 2)} %',
          'Jeder Balken steht für eine Trefferzahl bei fünf unabhängigen Versuchen. Addiere die beiden hellen Balken für zwei oder drei Treffer.',
          'Each bar shows a hit count in five independent trials. Add the two bright bars for two or three successes.',
          [bar(LIME if j in (2,3) else CYAN, j-.38, 0, j+.38, prob) for j,prob in enumerate(masses)])

lab(41, 'Grenze in σ', 'Limit in SDs', [-3.6, 0, 3.6, .43], range(-3,4), [0, .2, .4],
    [curve(CYAN, lambda z: exp(-z*z/2)/sqrt(2*pi), -3.6, 3.6, 68)], 2)
for k in (0, .5, 1, 1.5, 1.96, 2, 2.5, 3):
    density = lambda z: exp(-z*z/2)/sqrt(2*pi)
    frame(num(k), f'P(−{num(k)} ≤ Z ≤ {num(k)}) ≈ {num(100*erf(k/sqrt(2)), 2)} %',
          'Hier ist Z standardnormalverteilt. Die eingefärbte Fläche ist eine Wahrscheinlichkeit. Die Höhe der Kurve allein ist eine Dichte.',
          'Z follows a standard normal distribution. Shaded area is probability. The height of the curve alone is a density.',
          [fill(LIME, -k, 0, *samples(density, -k, k, 36), k, 0), dash(INK, k, 0, k, density(k)),
           dash(INK, -k, 0, -k, density(k))])

lab(42, 'Beide Gruppen', 'In both groups', [-1, -1.35, 31, 3.5], start=3)
for both in range(2, 15, 2):
    stop = 32-both
    frame(both, f'A ∪ B    ·    18 + 14 − {both} = {stop}    ·    30 − {stop} = {30-stop}',
          'Von 30 Personen zählen 18 zu A und 14 zu B. Den hellen Bereich hast du doppelt gezählt. Grau bleibt außerhalb beider Gruppen.',
          'Of 30 people, 18 are in A and 14 in B. You counted the bright overlap twice. Grey lies outside both groups.',
          [bar(CYAN, 0, 1.55, 18, 2.8), bar(LILAC, 18-both, 0, stop, 1.25), bar(LIME, 18-both, 0, 18, 2.8),
           bar(SOFT, stop, 0, 30, 2.8), tag(INK, 2, 2.2, 'A'), tag(INK, 19, .62, 'B') if both < 14 else tag(INK, 6, .62, 'B'),
           tag(INK, 18-.5*both, -0.75, both)])

lab(43, 'Zielhöhe y', 'Target height y', [-1, -4, 6, 6], range(0,7), [-4,-2,0,2,4,6], start=8)
for y in range(-3, 7):
    dy = y-1
    frame(num(y), f'u = (3, {num(dy)})    ·    ‖u‖ ≈ {num(sqrt(9+dy*dy), 2)}',
          'Der Startpunkt ist (1, 1). Subtrahiere die Startkoordinaten von den Zielkoordinaten. Die Länge bleibt auch bei negativer Höhe positiv.',
          'Start at (1, 1). Subtract start coordinates from end coordinates. Length stays positive even for negative heights.',
          [dash(SOFT, 1, 1, 4, 1, 4, y), line(LIME, 1, 1, 4, y), point(CYAN, 1, 1), point(LIME, 4, y),
           tag(INK, .38, 1.55, 'A'), tag(INK, 4.65, y, 'B')])

lab(44, 'Winkel γ', 'Angle γ', [-5.5, -.8, 8.7, 5.7], start=3)
for gamma in range(15, 180, 15):
    gx, gy = 5*cos(radians(gamma)), 5*sin(radians(gamma))
    c = sqrt(25+64-80*cos(radians(gamma)))
    frame(f'{gamma}°', f'c² = 5² + 8² − 80 cos γ    →    c ≈ {num(c, 2)}',
          'Zwei Wege bleiben 5 und 8 lang. Öffne den eingeschlossenen Winkel. Die helle Verbindung wächst, obwohl beide Wege gleich lang bleiben.',
          'The paths stay 5 and 8 units long. Open the included angle. Their bright connecting side grows although the paths stay fixed.',
          [arc(CYAN,0,0,1.3,gamma), line(CYAN,gx,gy,0,0,8,0), line(LIME,gx,gy,8,0),
           point(INK,0,0),point(INK,8,0),point(INK,gx,gy)])

lab(45, 'Höhenfaktor a', 'Scale a', [-2.2, -.5, 2.2, 8.5], [-2, -1, 0, 1, 2], [0,2,4,6,8],
    [dash(SOFT, -2, 4, 2, 4)], 3)
for i in range(1,9):
    a = i/16
    frame(num(a, 4), f'f(x) = {num(a, 4)}(x² − 4)²    ·    f(0) = {i}',
          'Die doppelten Nullstellen bleiben bei −2 und 2. Beide Enden bleiben flach. Passe die Höhe in der Mitte an die Vorgabe vier an.',
          'Double roots stay at −2 and 2. Both ends stay flat. Adjust the centre height to the target of four.',
          [curve(CYAN, lambda x: a*(x*x-4)**2, -2, 2, 48), point(LIME, 0, i), point(INK,-2,0), point(INK,2,0)])

lab(46, 'Folgenindex n', 'Term n', [.4, 0, 7.6, 480], range(1, 8), [0, 100, 200, 300, 400], start=3)
for n in range(1, 8):
    frame(n, f'40 + 20(n−1) = {40+20*(n-1)}    ·    40 × 1.5^(n−1) ≈ {num(40*1.5**(n-1), 2)}',
          'Türkis addiert ab dem ersten Glied jedes Mal 20. Violett multipliziert mit 1,5. Glied n benötigt n − 1 Übergänge.',
          'Starting from term one, cyan adds 20 each time. Violet multiplies by 1.5. Reaching term n takes n − 1 steps.',
          [m for j in range(1,n+1) for m in (point(CYAN,j,40+20*(j-1)), point(LILAC,j,40*1.5**(j-1)))])

lab(47, 'Messwert', 'Reading', [-.45,-1,5.45,3.8], base=[line(SOFT,0,0,5,0),line(SOFT,0,2.4,5,2.4)], start=3)
for x in [1, 10, 100, 1000, 10000, 100000]:
    frame(x, f'log₁₀({x}) = {num(log10(x))}',
          'Oben ist die Skala linear von 0 bis 100000. Unten liegt zwischen zwei Marken immer ein Faktor zehn. Achte auf die kleinen Werte.',
          'Top scale runs linearly from 0 to 100000. On the lower scale each mark multiplies by ten. Watch the small readings.',
          [point(CYAN,x/20000,2.4), point(LIME,log10(x),0), tag(INK,.1,3.12,'0'),tag(INK,4.65,3.12,'100000')] +
          [tag(INK, j, -.62,'10^'+str(j)) for j in range(6)])

lab(48, 'Koeffizient b', 'Coefficient b', [-2, -15, 2, 19], [-2, -1, 0, 1, 2], [-15,-10,0,10,15], start=3)
for b in range(-4, 5):
    frame(num(b), f'f = x³ + ({num(b)})x + 2    ·    f′(0) = {num(b)}',
          'Alle Kurven treffen (0, 2). Die zusätzliche Bedingung einer waagrechten Tangente dort legt b fest. Achte auf die helle Linie.',
          'Every curve meets (0, 2). A horizontal tangent there supplies a second condition fixing b. Watch the bright line.',
          [curve(CYAN, lambda x: x**3+b*x+2, -2, 2), line(LIME,-1.7,2-1.7*b,1.7,2+1.7*b), point(INK,0,2)])

lab(49, 'Letzter y-Wert', 'Last y-value', [0, 0, 5, 10], range(6), range(0, 11, 2), start=5)
for y in range(2, 11):
    series = [(1,2), (2,4), (3,3), (4,y)]
    avg = (9+y)/4
    cross = sum((x-2.5)*(v-avg) for x,v in series)
    k = cross/5
    d = avg-k*2.5
    r = cross/sqrt(5*sum((v-avg)**2 for x,v in series))
    frame(y, f'k = {num(k, 2)}    ·    d = {num(d, 2)}    ·    r ≈ {num(r)}',
          'Nur ein Messwert wandert. Die Ausgleichsgerade minimiert die Summe der quadrierten senkrechten Abstände. r misst linearen Zusammenhang.',
          'Move just one observation. The fitted line minimises the sum of squared vertical gaps. r measures linear association.',
          [line(CYAN, .65, .65*k+d, 4.35, 4.35*k+d)] +
          [m for x, v in series for m in (dash(SOFT, x, v, x, x*k+d), point(LIME if x == 4 else INK, x, v))])

lab(50, 'Chance auf 8 Punkte', 'Chance of 8 points', [-1, 0, 9, 1.05], [0,2,4,6,8], [0, .25, .5, .75, 1], start=4)
for i in range(9):
    p = i/8
    frame(f'{num(p*100)} %', f'μ = {num(8*p)}    ·    Var(X) = {num(64*p*(1-p))}',
          'Die beiden Balken geben die Wahrscheinlichkeiten für null und acht Punkte an. Die helle Linie ist der Mittelwert, auch wenn dieser nie selbst fällt.',
          'The bars show probabilities of zero and eight points. The bright line is the mean, even when that value cannot occur.',
          [bar(CYAN,-.65,0,.65,1-p),bar(LILAC,7.35,0,8.65,p),line(LIME,8*p,0,8*p,1),point(LIME,8*p,.55)])


def clean(obj):
    if isinstance(obj, dict):
        return {key: clean(value) for key, value in obj.items()}
    if isinstance(obj, list):
        return [clean(value) for value in obj]
    if isinstance(obj, float):
        assert isfinite(obj)
        result = round(obj, 5)
        return int(result) if result.is_integer() else result
    return obj


def export():
    assert set(labs) == {row['id'] for row in json.loads((root / 'math.json').read_text('utf-8'))}
    for key, scene in labs.items():
        scene['equal'] = key in ('m8', 'm9', '2', '10', '11', '17', '27', '36', '43', '44')
        assert len(scene['states']) >= 3 and 0 <= scene['start'] < len(scene['states'])
        for state in scene['states']:
            assert len(state) == 6 and all(state[:5]) and state[-1], key
    result = clean(labs)
    with (root / 'labs.json').open('w', encoding='utf-8', newline='\n') as f:
        f.write('{\n' + ',\n'.join('  '+json.dumps(k)+': '+json.dumps(s, ensure_ascii=False, separators=(',',':')) for k,s in result.items()) + '\n}\n')
    print(len(result), 'graphs,', sum(len(g['states']) for g in result.values()), 'interactive positions')


if __name__ == '__main__':
    export()
