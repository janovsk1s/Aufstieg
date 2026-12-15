"""Paper tasks on functions, change, sequences, representation and applied models."""
from math import log, exp, sqrt
from .sheets import num as f, grid, curve


def functions(book,d):
    add=book.add
    base,period=2+d,2+d
    add(1,'Verdoppelung~Doubling time',
        f'Zu Beginn sind es {base} g Kultur. Die Masse verdoppelt sich alle {period} Stunden. Zeichnen Sie das stetige exponentielle Wachstum über zwei Verdoppelungszeiten.~A culture starts at {base} g. Its mass doubles every {period} hours. Draw continuous exponential growth for two doubling periods.',
        f'm(t) = {base} · 2^(t/{period}). (0 | {base}), ({period} | {base*2}), ({2*period} | {4*base}).',
        'Alle drei Punkte treffen und glatt mit zunehmender Steigung verbinden. Keine Geradenstücke.~Pass through all three points with a smooth curve of increasing slope. No straight segments.',
        view=grid(0,2*period,0,5*base,solution=[curve(0,2*period,lambda t:base*2**(t/period))],ticks=(1,base),axes=('h','g')),actions='AC')
    coeff=60+5*d
    add(2,'Abkühlen~Cooling',
        f'Die Temperatur nach t Minuten beträgt T(t) = 18 + {coeff} · 0.94^t in °C. Berechnen Sie, wann genau 35 °C erreicht werden. Kein Aufrunden auf volle Minuten.~After t minutes the temperature is T(t) = 18 + {coeff} · 0.94^t in °C. Find the continuous time at 35 °C. Do not round up to a whole minute.',
        f'0.94^t = (35 − 18)/{coeff}. t = ln(17/{coeff}) / ln(0.94) ≈ {f(log(17/coeff,.94),3)} min.',
        'Umgebungstemperatur abziehen, Exponentialgleichung lösen und Zeit nennen.~Remove ambient temperature, solve the exponential equation and state the time.', log(17/coeff,.94),unit='min')
    a=1+d
    add(3,'Graph und Ableitung~Graph and derivative',
        f'Die Graphen zeigen eine Parabel mit Scheitel bei x = {a} und eine Gerade. Ordnen Sie die Ableitungen zu.\n1   Parabel\n2   Gerade~The graph shows a parabola with vertex at x = {a} and a straight line. Match the derivatives.\n1   Parabola\n2   Straight line',
        f'f(x) = (x − {a})². f′(x) = 2(x − {a}). g(x) = 4 − x. g′(x) = −1.',
        'Beide Ableitungen korrekt zuordnen.~Both derivatives must be matched correctly.',[2,0],
        options=['−1','1',f'2(x − {a})',f'−2(x − {a})'],
        view=grid(a-2,a+2,-2,6,curve(a-2,a+2,lambda x:(x-a)**2),[(a-2,6-a),(a+2,2-a)]),actions='C')
    rate=1.1+.1*d
    end=100*rate**2
    add(4,'Zwei Messungen~Two readings',
        f'N(t) = c · b^t. Die Fläche beträgt nach 2 Tagen 100 cm² und nach 4 Tagen {f(end)} cm². Bestimmen Sie den täglichen Faktor b.~N(t) = c · b^t. Area is 100 cm² after day 2 and {f(end)} cm² after day 4. Find daily factor b.',
        f'N(4) / N(2) = b². b = √({f(end)} / 100) = {f(rate)}.',
        'Zeitabstand von zwei Tagen und positive Wurzel berücksichtigen.~Use the two-day interval and positive root.',rate,places=2,actions='AB')
    factor=.98-.01*d
    add(5,'Wert eines Fahrrads~Bicycle value',
        f'Nach t Monaten beträgt der Modellwert 900 · {f(factor)}^t Euro. Erklären Sie den Faktor {f(factor)} in einem Satz.~After t months the model value is 900 · {f(factor)}^t euros. Explain the factor {f(factor)} in one sentence.',
        f'Das Rad verliert jeden Monat {2+d} % seines jeweiligen Vormonatswerts.~The bike loses {2+d}% of the previous month’s value each month.',
        'Richtung, Prozentsatz, Bezugswert und Monat angeben.~State direction, percentage, reference value and time unit.',actions='C')
    limit=3+d
    add(10,'Stoffbahn~Fabric strip',
        f'Die Ränder einer Bahn verlaufen nach f(x) = {limit}x und g(x) = x² von 0 bis {limit}. Ergänzen Sie den Ausdruck für den Flächeninhalt, ohne auszurechnen.\nA = ∫ von ___ bis ___ ( ___ ) dx~The edges follow f(x) = {limit}x and g(x) = x² between 0 and {limit}. Complete the area integral without evaluating it.\nA = ∫ from ___ to ___ ( ___ ) dx',
        f'A = ∫[0, {limit}] ({limit}x − x²) dx. {limit}x ≥ x².',
        'Grenzen und oberer minus unterer Rand. Äquivalente Darstellung gilt.~Both bounds and upper minus lower edge. Equivalent forms accepted.',actions='A')
    sign=1 if d%2==0 else -1
    c=-2 if d<2 else 1
    add(11,'Parameter lesen~Read the coefficients',
        f'f(x) = ax² + c. Ergänzen Sie die Vorzeichen von a und c für den dargestellten Graphen.~f(x) = ax² + c. Fill in the signs of a and c for this graph.',
        ('a > 0' if sign>0 else 'a < 0') + (', c < 0.' if c<0 else ', c > 0.'),
        'Öffnungsrichtung für a und y-Achsenabschnitt für c verwenden. Beide Vorzeichen stimmen.~Use opening direction for a and the y-intercept for c. Both signs required.',
        view=grid(-2,2,-6,6,curve(-2,2,lambda x:sign*x*x+c),ticks=(1,2)),actions='C')
    floor=3+d
    add(12,'Höhe über dem Boden~Height above ground',
        f'Eine Schiene hat auf 0 ≤ x ≤ 3 das Profil f(x) = −x³ + 3x² + {floor} in m. Der Boden liegt bei y = −2. Berechnen Sie die maximale Höhe über dem Boden. Prüfen Sie die Randwerte.~For 0 ≤ x ≤ 3 a rail has profile f(x) = −x³ + 3x² + {floor} in metres. The ground is at y = −2. Find maximum height above ground. Check both endpoints.',
        f'f′(x) = 3x(2 − x). f(0) = f(3) = {floor}. f(2) = {floor+4}. h = {floor+4} − (−2) = {floor+6} m.',
        'Kritische Stelle, Randvergleich und Bodenbezug dokumentieren.~Document stationary point, boundary comparison and ground level.',floor+6,unit='m',places=0,actions='ABC')
    old,new=4+d,5+d
    add(13,'Neue Dosen~New cans',
        f'Alte Zylinderdose mit Radius {old} cm und Höhe 12 cm. Neue Dose mit Radius {new} cm und Höhe 10 cm. Um wie viel Prozent steigt das Volumen?~Old cylindrical can of radius {old} cm and height 12 cm. New radius {new} cm and height 10 cm. By what percentage does volume rise?',
        f'V = πr²h. 100 · (10 · {new}² / (12 · {old}²) − 1) % ≈ {f(100*(10*new**2/(12*old**2)-1),3)} %.',
        'Beide Volumina und altes Volumen als Bezugsgröße.~Use both volumes and the old volume as reference.',100*(10*new**2/(12*old**2)-1),unit='%',actions='AB')
    add(15,'Rauminhalt~Room volume',
        f'Ein Raum ist {f(4.9+d)} m lang, 3.9 m breit und 2.6 m hoch. Welche Angabe liegt dem Volumen am nächsten?~A room measures {f(4.9+d)} m by 3.9 m by 2.6 m. Which estimate is closest to the volume?',
        f'V ≈ {5+d} · 4 · 2.5 = {50+10*d} m³.',
        'Nur die passende Größenordnung mit Volumeneinheit markieren.~Choose the nearest estimate with the correct volume unit.',[1],
        options=[f'{50+10*d} l',f'{50+10*d} m³',f'{50+10*d} cm³',f'{500+100*d} m³',f'{5+d} m³'],actions='C')
    v=1+d
    add(16,'Zwei Roboter~Two robots',
        f'Beide starten bei 0 m. A fährt 2 min mit {v} m/min, wartet 2 min und fährt so weiter. B wartet 1 min, fährt dann mit {v} m/min. Zeichnen Sie beide Wegkurven von Minute 0 bis 6 und beschriften Sie sie.~Both start at 0 m. A travels for 2 minutes at {v} m/min, waits 2 minutes, then continues at the same rate. B waits 1 minute then travels at {v} m/min. Plot and label both distance graphs from minute 0 to 6.',
        f'A   (0 | 0) → (2 | {v*2}) → (4 | {v*2}) → (6 | {v*4}). B   (0 | 0) → (1 | 0) → (6 | {v*5}).',
        'Beide beschrifteten Linien, richtige Knicke und waagrechte Wartezeiten.~Both labelled lines with correct bends and horizontal waiting sections.',
        view=grid(0,6,0,v*6,solution=[[(0,0),(2,v*2),(4,v*2),(6,v*4)],[(0,0),(1,0),(6,v*5)]],axes=('min','m'),ticks=(1,v),names=['A','B']),actions='AC')
    x=6+d
    total=3*x+9
    add(19,'Drei Preise~Three prices',
        f'A, B und C kosten zusammen {total} €. B kostet doppelt so viel wie A. C kostet 9 € mehr als A. Stellen Sie ein lineares System auf, lösen Sie es mit Technologie und nennen Sie die Preise A, B, C.~A, B and C cost €{total} together. B costs twice A. C costs €9 more than A. Write the linear system, solve it with a tool and give prices A, B, C.',
        f'A+B+C = {total}, B = 2A, C = A+9. 4A = {total-9}. A = {f((total-9)/4)}. B = {f((total-9)/2)}. C = {f((total-9)/4+9)}.',
        'Drei Gleichungen, dokumentierter Lösungsbefehl und Preise in Euro.~All three equations, recorded solve command and prices in euros.',[(total-9)/4,(total-9)/2,(total-9)/4+9],unit='€',places=2,actions='AB')
    add(21,'Pausen erkennen~Identify a pause',
        f'Der Graph zeigt den zurückgelegten Weg in m über der Zeit in s. Welche Aussage ist falsch?~The graph shows distance in m against time in s. Which statement is false?',
        f'Von Sekunde 2 bis 4 ist der Weg konstant bei {2*v} m. Dort ist die Geschwindigkeit null.~From second 2 to 4, distance stays at {2*v} m. Speed there is zero.',
        'Nur die falsche Aussage auswählen.~Choose only the false statement.',[3],
        options=[f's(2) = {2*v} m',f's(6) = {4*v} m',f'v(1) = {v} m/s',f'v(3) = {v} m/s','s(2) = s(4)'],
        view=grid(0,6,0,5*v,[(0,0),(2,v*2),(4,v*2),(6,4*v)],ticks=(1,v),axes=('s','m')),actions='C')
    add(22,'Bremsweg~Braking distance',
        'Das Diagramm zeigt die Geschwindigkeit bis zum Stillstand. Bestimmen Sie den Bremsweg in m.~The diagram shows speed until the stop. Determine the braking distance in m.',
        f's = ∫ v(t) dt = {x} · 12 / 2 = {6*x} m.',
        'Dreiecksfläche unter dem v-t-Graphen und Einheit.~Show the triangular area under the speed graph and unit.',6*x,unit='m',places=0,
        view=grid(0,x,0,14,[(0,12),(x,0)],ticks=(1,2),axes=('s','m/s')),actions='BC')
    add(23,'Gerade~Straight line',
        f'Der Graph hat die Steigung −{v} und schneidet die y-Achse bei {x}. Ergänzen Sie y = ___.~The graph has slope −{v} and crosses the y-axis at {x}. Complete y = ___.',
        f'y = −{v}x + {x}.',
        'Steigung mit Vorzeichen und Achsenabschnitt korrekt. Äquivalente Formen zulässig.~Correct signed slope and intercept. Accept equivalent forms.',actions='A')
    sequences(book,d)
    calculus(book,d)


def sequences(book,d):
    add=book.add
    a=9+d
    step=2+d
    i=15+d
    add(25,'Plätze je Reihe~Seats per row',
        f'Reihe 1 hat {a} Plätze. Jede weitere Reihe hat {step} mehr als die vorige. Geben Sie eine explizite Formel für Reihe n an und begründen Sie die Folgenart.~Row 1 has {a} seats. Each following row has {step} more. Give an explicit formula for row n and justify the type of sequence.',
        f'a(n) = {a} + (n − 1) · {step}. Die konstante Differenz {step} macht die Folge arithmetisch.~a(n) = {a} + (n − 1) · {step}. The constant difference {step} makes this arithmetic.',
        'Startindex 1 und konstante Differenz richtig erfassen.~Use first index 1 and explain the constant difference.',actions='AD')
    add(26,'Nummer des Fachs~Shelf number',
        f'Fach 1 enthält {a} Karten. Pro Fach kommen {step} Karten dazu. In welchem Fach liegen genau {a+(i-1)*step} Karten?~Shelf 1 holds {a} cards. Each successive shelf has {step} more. Which shelf holds exactly {a+(i-1)*step} cards?',
        f'{a} + (n − 1) · {step} = {a+(i-1)*step}. n = {i}.',
        'Ansatz für einen einzelnen Term und richtiger Index.~Set up an individual term and find its index.',i,places=0,actions='AB')
    pieces=i*(2*a+(i-1)*step)//2+2
    add(27,'Volle Reihen~Complete rows',
        f'Für die erste Reihe benötigen Sie {a} Steine, danach je {step} mehr als zuvor. Wie viele vollständige Reihen sind mit {pieces} Steinen möglich?~The first row needs {a} blocks. Each next row needs {step} more. How many complete rows can you build with {pieces} blocks?',
        f'S(n) = n · (2 · {a} + (n − 1) · {step}) / 2. S({i}) = {pieces-2} ≤ {pieces} < S({i+1}) = {pieces-2+a+i*step}.',
        'Summe aufstellen, größte ganze Zahl begründen. Aufrunden ist nicht zulässig.~Set up the sum and justify the largest integer. Do not round up.',i,places=0,actions='ABD')
    factor=.75+.05*d
    add(80,'Restmenge~Remaining stock',
        f'Ein Lager hat an Tag 0 genau {100+10*d} kg. Jeden Tag werden {25-5*d} % der Restmenge entnommen. Geben Sie Startwert und rekursive Vorschrift an. Begründen Sie die Folgenart.~At day 0 stock is {100+10*d} kg. Each day {25-5*d}% of remaining stock is removed. State the initial value and recurrence. Explain the type of sequence.',
        f'a(0) = {100+10*d}. a(n+1) = {f(factor)} · a(n). Der Quotient ist konstant, also geometrisch.~a(0) = {100+10*d}. a(n+1) = {f(factor)} · a(n). The ratio is constant, hence geometric.',
        'Index und Startwert, Restfaktor und Begründung.~Index, start, remaining factor and justification.',actions='AD')
    add(81,'Monatsende~End of month',
        f'Im ersten Monat werden 40 Geräte vermietet. Danach steigt die Anzahl im Modell je Monat um {5+d} %. Berechnen Sie den Modellwert im 8. Monat vor Rundung auf ganze Geräte.~In month 1, 40 devices are rented. Modelled rentals increase by {5+d}% each month. Compute the month 8 model value before rounding to whole devices.',
        f'a(8) = 40 · {f(1.05+d/100)}^7 ≈ {f(40*(1.05+d/100)**7,3)}.',
        'Ausgehend von Monat 1 genau sieben Wachstumsintervalle.~Use exactly seven growth intervals from month 1.',40*(1.05+d/100)**7,actions='AB')
    add(82,'Zwei Wachstumspläne~Two growth rules',
        f'Beide geometrischen Folgen beginnen bei n = 0 mit {a} und haben positive Quotienten. Ordnen Sie zu.\n1   Verdoppelung alle zwei Schritte\n2   Halbierung bei jedem Schritt~Both geometric sequences start at {a} for n = 0 with positive ratio. Match the rules.\n1   Double every two steps\n2   Halve at each step',
        'Für 1 gilt q² = 2 bei positivem q. Für 2 gilt q = 1/2.~For 1, q² = 2 with positive q. For 2, q = 1/2.',
        'Beide expliziten Terme richtig zuordnen.~Match both explicit formulas.',[0,2],
        options=[f'{a} · 2^(n/2)',f'{a} · 2^n',f'{a} · 2^(−n)',f'{a} · 2^(−n/2)'],actions='C')
    add(119,'Grenzwert~Sequence limit',
        f'a(n) = {a} · {f(factor)}^n für n ab 0. Welche zwei Aussagen gelten?~a(n) = {a} · {f(factor)}^n for n starting at 0. Which two statements hold?',
        f'0 < {f(factor)} < 1. a(n) > 0. lim a(n) = 0.',
        'Nur die beiden wahren Aussagen auswählen.~Choose only both true statements.',[1,3],options=['a(0) = 0',f'a(0) = {a}','a(1) > a(0)','lim a(n) = 0','a(2) < 0'],actions='C')
    add(32,'Logarithmisches Modell~Logarithmic model',
        f'Punkte eines Lernmodells y = a + b ln(t), t in Stunden. Nach 1 h beträgt der Wert {a}, nach 4 h beträgt er {a+6}. Bestimmen Sie a und b.~An initial learning model is y = a + b ln(t), t in hours. It gives {a} at 1 h and {a+6} at 4 h. Find a and b.',
        f'ln(1) = 0. a = {a}. b = 6 / ln(4) ≈ {f(6/log(4),3)}.',
        'Beide Gleichungen richtig einsetzen, natürliche Basis verwenden.~Use both observations and natural logarithms.',[a,6/log(4)],actions='AB')
    add(33,'Prognose prüfen~Check a forecast',
        f'Das Modell M(t) = {a} + 4 ln(t) wird bei t = 5 mit dem Messwert 14 verglichen. Um wie viel Prozent liegt das Modell über dem Messwert?~Compare the model M(t) = {a} + 4 ln(t) at t = 5 to a measurement of 14. By what percentage does the model exceed the measurement?',
        f'100 · ({a} + 4 ln(5) − 14) / 14 ≈ {f(100*(a+4*log(5)-14)/14,3)} %.',
        'Modell auswerten und Messwert als Bezugsgröße verwenden.~Evaluate the model and use the measured value as base.',100*(a+4*log(5)-14)/14,unit='%',actions='AB')
    add(34,'Tank im Dauerbetrieb~Continuous flow',
        f'Pro Minute fließen {step} ml zu. Wie viele Jahre zu je 365 Tagen dauert es, bis 3 m³ im anfangs leeren Tank sind?~Inflow is {step} ml per minute. How many 365-day years does it take to fill an empty 3 m³ tank?',
        f'3 m³ = 3 000 000 ml. t = 3 000 000 / ({step} · 60 · 24 · 365) ≈ {f(3e6/(step*525600),3)} a.',
        'Volumen und Zeit in konsistente Einheiten umrechnen.~Convert volume and time consistently.',3e6/(step*525600),unit='a')
    add(79,'Umsatz~Revenue',
        f'Ein Onlineshop verkauft {20+2*d} 000 Stück zu je 75 USD. Ein Euro entspricht 1.1 USD. Geben Sie den Umsatz in Millionen Euro an.~A store sells {20+2*d},000 units at USD 75 each. One euro buys USD 1.1. State revenue in millions of euros.',
        f'{(20+2*d)*1000} · 75 / 1.1 / 10⁶ ≈ {f((20+2*d)*.075/1.1,3)} Mio. €.',
        'Richtung des Wechselkurses und Skalierung auf Millionen.~Use the rate in the correct direction and scale to millions.',(20+2*d)*.075/1.1,unit='Mio. €~€ million')


def calculus(book,d):
    add=book.add
    x=2+d
    top=4+d
    add(42,'Rückkehr zur Marke~Back to the line',
        f'Das angepasste Höhenmodell h(t) = −t² + {2*x}t + 1 in m gilt von 0 bis {2*x} s. Wann erreicht der Ball nach dem höchsten Punkt wieder {x*x} m?~A fitted height model h(t) = −t² + {2*x}t + 1 in m applies from 0 to {2*x} s. When does the ball return to {x*x} m after its peak?',
        f'−(t − {x})² + {x*x+1} = {x*x}. t = {x} ± 1. t > {x} → {x+1} s.',
        'Quadratische Gleichung lösen und späteren Zeitpunkt begründen.~Solve the quadratic and justify choosing the later root.',x+1,unit='s',places=0,actions='ABC')
    add(43,'Drei Bedingungen~Three constraints',
        f'f(t) = at² + bt + c. f(0) = 1. Der höchste Punkt liegt bei ({x} | {1+x*x}). Stellen Sie das lineare System auf und lösen Sie es am Gerät für a, b, c.~f(t) = at² + bt + c. f(0) = 1. The highest point is ({x} | {1+x*x}). Set up the linear system and use a tool to solve for a, b, c.',
        f'c = 1. {x*x}a + {x}b + c = {1+x*x}. {2*x}a + b = 0. (a, b, c) = (−1, {2*x}, 1).',
        'Beide Punkte, Ableitung null, dokumentierter Lösungsbefehl und Ergebnis.~Both points, zero derivative, documented solver call and result.',[-1,2*x,1],places=0,actions='AB')
    add(44,'Wie groß muss der Grad sein?~Minimum polynomial degree',
        f'Eine Polynomfunktion hat {x} verschiedene Wendestellen. Begründen Sie, welchen Grad sie mindestens haben muss.~A polynomial has {x} distinct inflection points. Justify the minimum possible degree.',
        f'f″ hat mindestens {x} Nullstellen mit Vorzeichenwechsel. Grad(f″) ≥ {x}, also Grad(f) ≥ {x+2}. Möglich durch {x} einfache Nullstellen von f″.~f″ has at least {x} sign-changing zeros. Hence deg(f″) ≥ {x} and deg(f) ≥ {x+2}. Choosing {x} simple roots of f″ attains this bound.',
        'Gradabnahme um zwei und Mindestzahl der Nullstellen von f″ verbinden.~Connect the fall by two in degree to the minimum number of zeros of f″.',actions='D')
    add(45,'Verschiebung~Vertical shift',
        f'Die Parabeln unterscheiden sich nur in der Höhe. f ist die untere, g die obere. Ergänzen Sie g(x) = f(x) + ___.~The parabolas differ only in height. f is lower and g is upper. Complete g(x) = f(x) + ___.',
        f'g(0) − f(0) = {x+1} − 1 = {x}.',
        'Senkrechte Differenz an derselben Stelle.~Read the vertical difference at the same x.',x,places=0,
        view=grid(-2,2,0,x+6,curve(-2,2,lambda t:t*t+1),curve(-2,2,lambda t:t*t+x+1)),actions='C')
    add(46,'Fläche und Vorzeichen~Area and sign',
        f'f(x) = x − {x} für 0 ≤ x ≤ {2*x}. Welcher Ausdruck ergibt NICHT den geometrischen Flächeninhalt zwischen Graph und x-Achse?~f(x) = x − {x} for 0 ≤ x ≤ {2*x}. Which expression does NOT give the geometric area between the graph and x-axis?',
        f'∫[0, {2*x}] f(x) dx = 0. A = 2 · {x}² / 2 = {x*x}.',
        'Nur das Integral mit Aufhebung der Vorzeichen wählen.~Select only the integral where signed areas cancel.',[2],
        options=[f'∫[0, {2*x}] |f(x)| dx',f'2 · ∫[{x}, {2*x}] f(x) dx',f'∫[0, {2*x}] f(x) dx',f'−2 · ∫[0, {x}] f(x) dx',f'{x}²'],actions='C')
    add(47,'Fahrt mit drei Phasen~Three-stage trip',
        'Bestimmen Sie den gesamten Weg in m aus der Geschwindigkeit über der Zeit.~Determine total distance in metres from the speed-time graph.',
        f's = 2 · {top}/2 + 3 · {top} + 3 · {top}/2 = {f(5.5*top)} m.',
        'Zwei Dreiecke und das Rechteck berücksichtigen, Einheit nennen.~Include both triangles and the rectangle, with units.',5.5*top,unit='m',places=1,
        view=grid(0,8,0,top+1,[(0,0),(2,top),(5,top),(8,0)],axes=('s','m/s')),actions='BC')
    add(48,'Ausrollen~Slowing down',
        f'Ergänzen Sie den Graphen der Geschwindigkeit. Ab t = 3 s sinkt sie gleichmäßig um {x} m/s je Sekunde bis zum Stillstand.~Complete the speed graph. At t = 3 s speed starts falling at a constant {x} m/s per second until the vehicle stops.',
        f'a = −{x} m/s². Δt = {3*x}/{x} = 3 s. (3 | {3*x}) → (6 | 0).',
        'Gerade vom letzten Punkt bis zum Stillstand bei t = 6 s, nicht unter null fortsetzen.~Draw a straight segment to rest at 6 s. Do not extend below zero.',
        view=grid(0,8,0,x*4,[(0,3*x),(3,3*x)],solution=[[(3,3*x),(6,0)]],axes=('s','m/s'),ticks=(1,x)),actions='AC')
    add(51,'Mikrometer~Micrometres',
        f'Ergänzen Sie die Hochzahl. {x*10**d} µm = {x} · 10^( ___ ) m.~Fill in the exponent. {x*10**d} µm = {x} · 10^( ___ ) m.',
        f'1 µm = 10^(−6) m. {d} − 6 = {d-6}.',
        'Richtiger Exponent einschließlich Vorzeichen.~Correct signed exponent.',d-6,places=0)
    add(52,'Jahresvergleich~Year-on-year change',
        f'Der Absatz stieg von {200+x*10} auf {248+x*10} Stück. Berechnen Sie die relative Zunahme in %.~Sales went from {200+x*10} to {248+x*10} units. Find the relative increase in percent.',
        f'100 · 48 / {200+x*10} ≈ {f(4800/(200+x*10),3)} %.',
        'Differenz auf das erste Jahr beziehen.~Divide the increase by the first value.',4800/(200+x*10),unit='%')
    add(53,'Abnehmende Größe~A decreasing quantity',
        f'f(t) = {top} + 20 · 0.5^t für t ≥ 0. Welche Aussage gilt?~f(t) = {top} + 20 · 0.5^t for t ≥ 0. Which statement holds?',
        f'0.5^t → 0. f(t) → {top}. f(0) = {20+top}.',
        'Nur die richtige Grenzwertaussage wählen.~Select only the true limit statement.',[3],
        options=[f'f(0) = {top}','f(1) > f(0)','lim f(t) = 0',f'lim f(t) = {top}',f'f(1) = {10+top/2}'],actions='C')
    add(54,'Zwei Kulturen~Two cultures',
        f'A(t) = {x} · 2^t, B(t) = {4*x} · 2^t. B(0) ist [1] so groß wie A(0). B(t) entspricht A(t + [2]).~A(t) = {x} · 2^t, B(t) = {4*x} · 2^t. B(0) is [1] as large as A(0). B(t) equals A(t + [2]).',
        f'{4*x}/{x} = 4 = 2². B(t) = A(t + 2).',
        'Faktor und Zeitverschiebung richtig ergänzen.~Correct factor and time shift.',[1,2],
        options=[['doppelt~twice','viermal~four times','achtmal~eight times'],['1','4','2']],actions='C')
    add(57,'Vergleich am Graphen~Compare growth',
        'Welche Aussage über den Bestand N im gezeigten Zeitraum ist richtig? t ist die Zeit in Tagen.~Which statement about stock N over the plotted period is true? t is time in days.',
        f'N(0) = {x}, N(1) = {x+1}, N(2) = {x+4}. ΔN = 1, 3.',
        'Nur die zutreffende Aussage auswählen.~Select the only true statement.',[4],
        options=['N(0) = 0','N(2) = N(0) + 2','N(1) > N(2)','N(3) − N(2) = 1','N(2) − N(1) > N(1) − N(0)'],
        view=grid(0,3,0,16,curve(0,3,lambda t:t*t+x),axes=('t','N'),ticks=(1,2)),actions='C')
    add(58,'Tangente am Weg~Tangent to distance',
        'Der Graph zeigt s(t) in m. Lesen Sie die Geschwindigkeit bei t = 2 s mithilfe der eingezeichneten Tangente ab.~The graph shows distance in metres. Use the drawn tangent to read speed at t = 2 s.',
        f'v(2) = Δs/Δt = ({4*x} − 0) / (3 − 1) = {2*x} m/s.',
        'Zwei Punkte der Tangente verwenden, Quotient mit Einheit bilden.~Use two points on the tangent, take the difference quotient and include units.',
        2*x,unit='m/s',places=0,view=grid(0,4,0,8*x,curve(0,4,lambda t:x*t*t/2),[(1,0),(4,6*x)],axes=('s','m'),ticks=(1,x)),actions='BC')
    add(59,'Tarif aus zwei Belegen~Tariff from two receipts',
        f'Ein linearer Tarif kostet bei 2 km {top+2*x} € und bei 6 km {top+6*x} €. Bestimmen und deuten Sie Steigung und Grundbetrag.~A linear fare costs €{top+2*x} at 2 km and €{top+6*x} at 6 km. Determine and interpret the slope and base fee.',
        f'k = ({top+6*x} − {top+2*x})/4 = {x} €/km. d = {top+2*x} − 2 · {x} = {top} €. K(s) = {x}s + {top}.',
        'Preis pro km und Startgebühr aus beiden Belegen ableiten.~Derive price per km and starting fee from both receipts.',[x,top],places=0,unit='€/km / €',actions='ABC')
    add(60,'Startwert des Polynoms~Polynomial at zero',
        'Ergänzen Sie den y-Achsenabschnitt der gezeigten Funktion. f(0) = ___.~Read the y-intercept of the function shown. f(0) = ___.',
        f'x = 0 → y = {x}.','Schnitt mit der senkrechten Achse ablesen.~Read the crossing of the vertical axis.',x,places=0,
        view=grid(-2,2,-2,9,curve(-2,2,lambda t:x+t**3/2)),actions='C')
    add(61,'Vorzeichen der Ableitung~Signs of the derivative',
        f'Der Graph hat sein einziges Minimum bei x = {x}. Welche Aussage gilt?~The graph has its only minimum at x = {x}. Which statement is true?',
        f'Links von {x} fällt die Parabel, rechts steigt sie. f′({x}) = 0.~The parabola falls to the left of {x} and rises to the right. f′({x}) = 0.',
        'Nur die richtige Vorzeichenkombination.~Select the correct sign combination.',[2],
        options=[f'f′({x-1}) > 0',f'f′({x}) < 0',f'f′({x-1}) < 0 < f′({x+1})',f'f′({x+1}) = 0',f'f′({x+1}) < 0'],
        view=grid(0,2*x,0,x*x+x,curve(0,2*x,lambda t:(t-x)**2),ticks=(1,x)),actions='C')
    add(62,'Warenkorb~Cart total',
        f'In drei Kisten sind insgesamt {4*top+6} kg Obst. B enthält 3 kg mehr als A. C enthält so viel wie A und B zusammen. Erstellen Sie das Gleichungssystem und bestimmen Sie A, B, C mit Technologie.~Three crates hold {4*top+6} kg in total. B holds 3 kg more than A. C has the combined mass of A and B. Form the equations and use a tool to solve for A, B, C.',
        f'A+B+C = {4*top+6}. B−A = 3. C−A−B = 0. 4A = {4*top}. (A | B | C) = ({top} | {top+3} | {2*top+3}) kg.',
        'Alle Bedingungen und Lösungseingabe am Gerät dokumentieren. Massen zuordnen.~Document all conditions and the solver input. Label the masses.',[top,top+3,2*top+3],places=0,unit='kg',actions='AB')
