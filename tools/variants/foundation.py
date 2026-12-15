"""Tasks beyond the first two paper samples, including the 2027 selection format."""
from math import sqrt, pi, asin, log10
from .sheets import num as f, grid, curve


def curriculum(book,d):
    add=book.add
    a=d+2
    b=a+1
    add(85,'Zwischen ganzen Zahlen~Between integers',
        f'x = −√{a*a+1}. Wählen Sie genau zwei richtige Aussagen.~x = −√{a*a+1}. Choose exactly two true statements.',
        f'{a}² < {a*a+1} < {b}². −{b} < x < −{a}. {a*a+1} ist keine Quadratzahl, daher ist x irrational.~{a}² < {a*a+1} < {b}². −{b} < x < −{a}. {a*a+1} is not a perfect square, so x is irrational.',
        'Lage auf der Zahlengeraden und Zahlenmenge korrekt.~Both interval and set membership required.',[0,2],
        options=[f'−{b} < x < −{a}', 'x ∈ ℚ','x ∈ ℝ ∖ ℚ',f'x < −{b}', 'x ∈ ℤ'],actions='C')
    add(86,'Messtoleranz~Tolerance limits',
        f'Für die Abweichung vom Sollwert gilt |x − {20+a}| = {a}. Ergänzen Sie die Randwerte in aufsteigender Reihenfolge.\nx₁ = ___, x₂ = ___~Deviation from target obeys |x − {20+a}| = {a}. Fill in the limits in increasing order.\nx₁ = ___, x₂ = ___',
        f'x − {20+a} = ±{a}. x₁ = 20, x₂ = {20+2*a}.',
        'Beide Grenzen einschließlich unterem Wert.~Both bounds including the lower one.',[20,20+2*a],places=0)
    add(87,'Gemeinsamer Nenner~Common denominator',
        f'Für x ≠ 0 gilt ({a}x + 4)/(2x) − 2/x = ___. Vereinfachen Sie vollständig.~For x ≠ 0, ({a}x + 4)/(2x) − 2/x = ___. Simplify completely.',
        f'({a}x + 4 − 4)/(2x) = {a}/2 = {f(a/2)}.',
        'Zähler nach Erweitern zusammenfassen. Wert als Zahl angeben.~Combine the numerators over a common denominator. Give a number.',a/2,places=1)
    add(88,'Wurzel und Potenz~Roots and powers',
        f'Für x > 0 gilt √(x^{2*a+1}) / x = x^r. Bestimmen Sie r.~For x > 0, √(x^{2*a+1}) / x = x^r. Find r.',
        f'r = {2*a+1}/2 − 1 = {f(a-.5)}.',
        'Halbieren des Exponenten und Division durch x berücksichtigen.~Halve the exponent then account for division by x.',a-.5,places=1)
    add(89,'Ein Logarithmus~One logarithm',
        f'Für x, y > 0 schreiben Sie als einzigen Logarithmus.\n{a} ln(x) − ln(y) + ln(3) = ln( ___ )~For x, y > 0 combine as one logarithm.\n{a} ln(x) − ln(y) + ln(3) = ln( ___ )',
        f'ln(x^{a}) − ln(y) + ln(3) = ln(3 · x^{a} / y).',
        'Produkt, Quotient und Exponent an der richtigen Stelle.~Correct product, quotient and power.')
    add(90,'Leihgebühr~Rental charge',
        f'Ein Rad kostet {b} € Grundgebühr und {a} € je Stunde. Die Rechnung beträgt {b+(6+d)*a} €. Wie viele Stunden wurden verrechnet? Stellen Sie eine Gleichung auf und prüfen Sie die Lösung.~A bike costs a €{b} fixed fee and €{a} per hour. The receipt is €{b+(6+d)*a}. Write an equation for billed hours, solve and check.',
        f'{b} + {a}t = {b+(6+d)*a}. t = {6+d} h. {b} + {a} · {6+d} = {b+(6+d)*a} €.',
        'Grundgebühr getrennt, Gleichung, Lösung und Rückprobe.~Separate the fee, write the equation, solve and substitute back.',6+d,unit='h',places=0,actions='ABD')
    add(91,'Radius einer Scheibe~Radius of a disc',
        f'Die Fläche eines runden Blechs beträgt {a*a}π cm². Formen Sie A = πr² nach r um. Geben Sie den Radius an und erklären Sie, was bei einer Vervierfachung von A mit r passiert.~A circular sheet has area {a*a}π cm². Rearrange A = πr² for r. Find its radius and explain what happens to r if A quadruples.',
        f'r = √(A/π) = {a} cm. √(4A/π) = 2r.',
        'Positive Wurzel, Radius und Verdoppelung begründen.~Use the positive root, give the radius and justify doubling.',a,places=0,unit='cm',actions='BCD')
    n=21+a
    count=9+d
    revenue=3*n+2*count
    add(92,'Eintrittskarten~Admission tickets',
        f'{n} Karten zu 3 € oder 5 € bringen {revenue} €. Stellen Sie ein System auf und geben Sie zuerst die Zahl der billigeren, dann der teureren Karten an. Prüfen Sie die Einnahmen.~{n} tickets sold at €3 or €5 give €{revenue}. Write a system and find the numbers of cheaper then dearer tickets. Check the receipts.',
        f'x + y = {n}. 3x + 5y = {revenue}. 2y = {revenue-3*n}. 3 · {n-count} + 5 · {count} = {revenue}.',
        'System, richtige Anzahlen und Rückprobe.~Equations, correct counts and check.',[n-count,count],places=0,actions='AB')
    fraction=a/6
    add(93,'Zwei Pegelzeiten~Two tide times',
        f'h(t) = 8 + 6 sin(πt/6) in m. Bestimmen Sie mit Technologie beide Zeitpunkte im Intervall 0 ≤ t ≤ 12 h, an denen h = {8+a} m ist. Wann steigt das Wasser?~h(t) = 8 + 6 sin(πt/6) in m. Use a tool to find both times in 0 ≤ t ≤ 12 h when h = {8+a} m. Which crossing is rising?',
        f't₁ = 6 arcsin({a}/6)/π. t₂ = 6 − t₁. Die erste Kreuzung ist ansteigend.~t₁ = 6 arcsin({a}/6)/π. t₂ = 6 − t₁. The first crossing is rising.',
        'Bogenmaß, Gleichung mit Suchbereich, beide Zeiten aufsteigend und Deutung.~Record radians, equation with interval, both times in order and interpretation.',
        [6*asin(fraction)/pi,6-6*asin(fraction)/pi],unit='h',actions='ABC')
    add(94,'Tank füllen~Filling a tank',
        f'Bis zur Kapazität von {20+8*a} l fließen {a} l/min in einen Tank mit anfangs 20 l. Danach stoppt der Zulauf. Geben Sie die Füllmenge als Funktion für 0 bis 12 min an. Zeichnen Sie sie am Gerät und erklären Sie den Knick.~A tank initially contains 20 l. Inflow is {a} l/min up to capacity {20+8*a} l, then it stops. Give volume as a function for 0 to 12 min. Graph it with technology and explain the bend.',
        f'V(t) = 20 + {a}t für 0 ≤ t ≤ 8. Für 8 < t ≤ 12 gilt V(t) = {20+8*a}. Der Tank ist voll.~V(t) = 20 + {a}t for 0 ≤ t ≤ 8. For 8 < t ≤ 12, V(t) = {20+8*a}. The tank is full.',
        'Beide Intervalle, Knick bei 8 min und Zusammenhang mit der Kapazität.~Include both domains, change after 8 min and link to capacity.',actions='AC',
        view=grid(0,12,0,60,solution=[[(0,20),(8,20+8*a),(12,20+8*a)]],ticks=(2,10),axes=('min','l')))
    add(95,'Wurzelfunktion~Root function',
        f'Skizzieren Sie y = {a}√x für 0 ≤ x ≤ 9 und geben Sie den Wertebereich auf diesem Abschnitt an.~Sketch y = {a}√x on 0 ≤ x ≤ 9. Give its range on this interval.',
        f'(0 | 0), (1 | {a}), (4 | {2*a}), (9 | {3*a}). 0 ≤ y ≤ {3*a}.',
        'Startpunkt, Verlauf mit abnehmender Steigung und Wertebereich.~Correct start, decreasing slope and range.',actions='AC',
        view=grid(0,9,0,4*a,solution=[curve(0,9,lambda t:a*sqrt(t),90)],ticks=(1,a)))
    add(96,'Welches Modell?~Choose a model',
        f'An drei aufeinanderfolgenden Tagen wurden {a*8}, {a*12}, {a*18} Zugriffe gemessen. Passt ein lineares oder exponentielles Modell genau? Begründen Sie und berechnen Sie den Modellwert am vierten Tag.~Daily hits on three successive days were {a*8}, {a*12}, {a*18}. Which model fits exactly, linear or exponential? Justify and predict day four.',
        f'Differenzen {4*a} und {6*a}, Quotient jeweils 1.5. Exponentiell. {18*a} · 1.5 = {27*a}.~Differences {4*a} and {6*a}, ratios both 1.5. Exponential. {18*a} · 1.5 = {27*a}.',
        'Unterschiede und Quotienten vergleichen, Modell und Prognose nennen.~Compare differences and ratios, name the model and prediction.',27*a,places=0,actions='ABD')
    add(97,'Nullstelle nach dem Start~Root after launch',
        f'Die Höhe eines Springbrunnens wird durch h(t) = {5*a}t − 5t² in m modelliert. Bestimmen Sie alle Nullstellen und erklären Sie, wann das Wasser wieder auftrifft.~Fountain height follows h(t) = {5*a}t − 5t² in m. Find all zeros and explain when the water returns to ground level.',
        f'5t({a} − t) = 0. Start 0 s, Rückkehr {a} s.~5t({a} − t) = 0. Launch at 0 s, return at {a} s.',
        'Beide Zeiten in aufsteigender Reihenfolge und sinnvolle Deutung.~Give both times in rising order and explain their meanings.',[0,a],places=0,unit='s',actions='BC')
    add(98,'Zwei Kostenkurven~Two cost curves',
        f'K₁(x) = {3*a} + 2x und K₂(x) = 5x in Euro. Berechnen Sie den Schnittpunkt (Menge und Preis). Welches Angebot ist bei größeren Mengen günstiger?~K₁(x) = {3*a} + 2x and K₂(x) = 5x in euros. Find the intersection (quantity and price). Which is cheaper beyond it?',
        f'{3*a} + 2x = 5x. S = ({a} | {5*a}). K₁ steigt langsamer und ist darüber günstiger.~{3*a} + 2x = 5x. S = ({a} | {5*a}). K₁ rises less steeply and is cheaper beyond this point.',
        'Beide Koordinaten und Begründung über Steigungen.~Give both coordinates and use the slopes to justify the decision.',[a,5*a],places=0,actions='BC')
    add(99,'Gewinnfunktion~Profit function',
        f'Kosten K(x) = {20+a} + 2x + 0.01x³. Preis je Stück 8 €. Stellen Sie die Gewinnfunktion auf und prüfen Sie den Gewinn in € für 10 verkaufte Stück.~Cost K(x) = {20+a} + 2x + 0.01x³. Unit price €8. Form the profit function and check profit in euros for 10 units.',
        f'G(x) = 8x − K(x) = 6x − {20+a} − 0.01x³. G(10) = {30-a} €.',
        'Erlös minus alle Kosten und Ergebnis mit Vorzeichen.~Subtract all costs from revenue and include the sign.',30-a,places=0,unit='€',actions='AB')
    angle=30*a
    add(100,'Einheitskreis~Unit circle',
        f'Wandeln Sie {angle}° ins Bogenmaß um. Bestimmen Sie am Einheitskreis die x-Koordinate und begründen Sie ihr Vorzeichen. Geben Sie zuerst den Winkel in rad und dann x an.~Convert {angle}° to radians. Determine the unit-circle x coordinate and justify its sign. Give radians first, then x.',
        f'α = {a}π/6. x = cos(α). Rechts von der y-Achse positiv, auf ihr null, links negativ.~α = {a}π/6. x = cos(α). Positive right of the y-axis, zero on it, negative to the left.',
        'Beide Werte und Vorzeichen über die Lage im Kreis erklären.~Give both values and connect the sign to the position on the circle.',
        [pi*a/6,[.5,0,-.5,-sqrt(3)/2][d]],actions='BCD')
    add(101,'Eine Lücke schließen~Filling a hole',
        f'f(x) = (x² − {a*a})/(x − {a}) für x ≠ {a}. Bestimmen Sie den Grenzwert für x gegen {a}. Wie muss f({a}) für Stetigkeit gewählt werden?~f(x) = (x² − {a*a})/(x − {a}) for x ≠ {a}. Find the limit at {a}. What value at {a} gives continuity?',
        f'f(x) = x + {a}, x ≠ {a}. lim f(x) = {2*a}. f({a}) = {2*a}.',
        'Erst faktorisieren, dann Grenzwert und stetige Fortsetzung angeben.~Factor before evaluating the limit. State the continuous extension.',2*a,places=0,actions='BD',extra=['M.3.4.3'])
    add(102,'Produkt und Kette~Product and chain',
        f'Ergänzen Sie die Ableitungsfunktion.\nf(x) = x² · exp(−{a}x)\nf′(x) = ___~Complete the derivative.\nf(x) = x² · exp(−{a}x)\nf′(x) = ___',
        f'f′(x) = 2x · exp(−{a}x) − {a}x² · exp(−{a}x).',
        'Beide Produktterme und innere Ableitung −a, auch ausgeklammert.~Include both product terms and the inner derivative. Factoring is fine.')
    add(103,'Stammfunktion mit Startwert~Anchored antiderivative',
        f'f(x) = {3*a}x² − 4x und F(0) = {b}. Ergänzen Sie F(x) = ___ mit F′ = f.~f(x) = {3*a}x² − 4x and F(0) = {b}. Fill F(x) = ___ with F′ = f.',
        f'F(x) = {a}x³ − 2x² + {b}.',
        'Beide Potenzterme und Konstante berücksichtigen.~Include both power terms and the correct constant.')
    add(104,'Viele kurze Intervalle~Short intervals',
        f'v(t) = {a}t in m/s für 0 ≤ t ≤ 4 s. Stellen Sie aus n gleich breiten Abschnitten eine rechte Produktsumme auf und bestimmen Sie ihren Grenzwert als Weg.~v(t) = {a}t in m/s for 0 ≤ t ≤ 4 s. Give the right endpoint sum for n equal intervals and evaluate its limit as distance.',
        f'Δt = 4/n. Σ[k=1..n] {a} · (4k/n) · (4/n) = {a*8}(n+1)/n → {a*8} m.',
        'Schrittweite, rechte Stützstellen, Grenzwert und Bedeutung als Strecke.~Show width, right endpoints, limit and interpretation as distance.',8*a,unit='m',places=0,actions='ABC')
    extras(book,d)


def extras(book,d):
    add=book.add
    a=d+2
    b=a+1
    add(106,'Querschnitt einer Rinne~Channel profile',
        f'Eine Rinne hat auf −2 ≤ x ≤ 2 das Profil h(x) = {a}(x² − 4)² in cm über der Grundlinie. Entwickeln Sie das Polynom vierten Grades, skizzieren Sie es und bestimmen Sie die größte Höhe.~A channel profile is h(x) = {a}(x² − 4)² cm above the baseline for −2 ≤ x ≤ 2. Expand the quartic, sketch it and find the maximum height.',
        f'h(x) = {a}x⁴ − {8*a}x² + {16*a}. h′(x) = {4*a}x(x² − 4). h(±2) = 0. h(0) = {16*a} cm.',
        'Polynom, symmetrische Skizze, Kandidaten und Randwerte vergleichen.~Expand, sketch symmetrically and compare all stationary points and endpoints.',16*a,unit='cm',places=0,actions='ABC',
        view=grid(-2,2,0,20*a,solution=[curve(-2,2,lambda t:a*(t*t-4)**2)],ticks=(1,4*a)))
    add(107,'Profil aus Bedingungen~Profile from constraints',
        f'Brückenprofil h(x) = ax⁴ + bx² + c. In der Mitte ist h(0) = {16*a} m. Es fällt bis x = 2 auf null mit waagrechter Tangente. Stellen Sie das System auf und bestimmen Sie a, b, c.~Bridge profile h(x) = ax⁴ + bx² + c. Centre height h(0) = {16*a} m. At x = 2 it reaches zero with a horizontal tangent. Form the system and find a, b, c.',
        f'c = {16*a}. 16a + 4b + c = 0. 32a + 4b = 0. b = −8a. (a | b | c) = ({a} | −{8*a} | {16*a}).',
        'Wert- und Steigungsbedingungen getrennt modellieren und lösen.~Model height and slope conditions separately and solve.',[a,-8*a,16*a],places=0,actions='AB')
    add(108,'Formel freistellen~Rearrange a formula',
        f'Für eine Fahrt gilt K = {a} + pt mit p > 0. Ergänzen Sie t = ___.~A trip costs K = {a} + pt with p > 0. Complete t = ___.',
        f't = (K − {a}) / p.',
        'Gesamte Differenz durch p teilen.~Divide the entire difference by p.')
    add(110,'Krümmung und Steigung~Curvature and slope',
        f'f(x) = x³ − {3*a*a}x. Bei x = {a} ist f′ [1] und der Graph hat dort [2].~f(x) = x³ − {3*a*a}x. At x = {a}, f′ is [1] and the graph has [2].',
        f'f′({a}) = 3 · {a}² − {3*a*a} = 0. f″({a}) = {6*a} > 0.',
        'Beide Lücken richtig ergänzen.~Both gaps must be correct.',[1,2],options=[['negativ~negative','null~zero','positiv~positive'],
                ['ein lokales Maximum~a local maximum','einen Wendepunkt~an inflection','ein lokales Minimum~a local minimum']],actions='BC')
    add(111,'Wendestelle~Inflection',
        f'f(x) = x³ − {3*a}x² + 7. Ergänzen Sie die x-Koordinate der Wendestelle. x = ___.~f(x) = x³ − {3*a}x² + 7. Complete the x coordinate of the inflection. x = ___.',
        f'f″(x) = 6x − {6*a}. f″({a}) = 0, f‴({a}) = 6 ≠ 0.',
        'x-Wert mit Krümmungswechsel.~The x coordinate where curvature changes.',a,places=0)
    add(118,'Tarif lesen~Read the fare',
        f'Ein Tarif in Euro ist K(t) = {a}t + {b} für t Stunden. Welche beiden Aussagen gelten?~A fare in euros is K(t) = {a}t + {b} for t hours. Which two statements hold?',
        f'K(0) = {b}. K(t+1) − K(t) = {a}. K(2) = {2*a+b}.',
        'Nur beide wahren Aussagen auswählen.~Select the two true statements only.',[1,3],options=[f'K(0) = {a}',f'K(0) = {b}',f'K(2) = {2*b+a}',f'K(t+1) − K(t) = {a}','K(1) = K(2)'],actions='C')
    add(122,'Zwei Tarife zeichnen~Graph two tariffs',
        f'A(t) = {a} + t, B(t) = 2t. Zeichnen Sie die Kosten in Euro für 0 bis 6 Stunden und begründen Sie, warum es nur einen gemeinsamen Preis gibt.~A(t) = {a} + t, B(t) = 2t. Plot costs in euros for 0 to 6 hours. Explain why there is only one common price.',
        f'S = ({a} | {2*a}). Unterschiedliche Steigungen, ein Schnittpunkt im Bereich.~S = ({a} | {2*a}). Different slopes and one intersection in range.',
        'Zwei richtig beschriftete Geraden, Schnittpunkt und Begründung.~Two correctly labelled lines, intersection and explanation.',actions='ACD',
        view=grid(0,6,0,12,solution=[[(0,a),(6,a+6)],[(0,0),(6,12)]],axes=('h','€'),ticks=(1,2),names=['A','B']))
    from decimal import Decimal, ROUND_HALF_UP
    balance=float((Decimal(800)*(1+Decimal(a)/100)**4).quantize(Decimal('.01'),rounding=ROUND_HALF_UP))
    add(123,'Zinseszins~Compound interest',
        f'Ein Rechenmodell verzinst 800 € vier Jahre lang jährlich mit {a} %. Zinsen bleiben liegen. Keine Abzüge. Bilden Sie die Funktion und berechnen Sie das Endkapital in Euro.~A model credits €800 at {a}% annually for four years. Interest stays invested. No deductions. Form the function and compute the final amount in euros.',
        f'K(t) = 800 · {f(1+a/100)}^t. K(4) ≈ {balance:.2f} €.',
        'Faktor pro Jahr und vier Perioden. Erst den Endwert auf Cent runden.~Use the annual factor for four periods. Round only the final amount to cents.',balance,unit='€',places=2,actions='AB')
    add(126,'Umkehrfunktion~Inverse function',
        f'Ein Sensor bildet x > 0 auf y = {a} log₁₀(x) ab. Skizzieren Sie den Graphen von x = 1 bis x = 10. Begründen Sie die Umkehrbarkeit und geben Sie die Umkehrfunktion an.~A sensor maps x > 0 to y = {a} log₁₀(x). Sketch the graph from x = 1 to 10. Justify invertibility and give the inverse.',
        f'(1 | 0), (10 | {a}). Streng steigend. x = 10^(y/{a}).~(1 | 0), (10 | {a}). Strictly increasing. x = 10^(y/{a}).',
        'Abflachende Kurve, Monotonie und korrekte Umkehrfunktion.~Flattening curve, strict monotonicity and correct inverse.',
        view=grid(0,10,0,b,solution=[curve(1,10,lambda t:a*log10(t))]),actions='ACD')
    add(127,'Änderung skizzieren~Sketch the derivative',
        f'Dargestellt ist f(x) = (x − {a})². Zeichnen Sie den Graphen von f′ in dasselbe Koordinatensystem.~The graph shows f(x) = (x − {a})². Draw f′ in the same coordinate system.',
        f'f′(x) = 2(x − {a}). ({a} | 0), ({b} | 2).',
        'Gerade mit Steigung 2 und richtiger Nullstelle.~Straight line with slope 2 and correct zero.',
        view=grid(a-2,a+2,-4,4,curve(a-2,a+2,lambda t:(t-a)**2),solution=[[(a-2,-4),(a+2,4)]]),actions='BC')
    add(134,'Zusatz · Obergrenze~Extension · Upper bound',
        f'Pro Auftrag braucht man {a} Minuten. Vorher fallen 11 min an. Es bleiben 90 min insgesamt. Lösen Sie die Ungleichung und geben Sie die größte mögliche ganze Auftragszahl an.~Each job takes {a} minutes. Preparation takes 11 min. You have 90 min in total. Solve the inequality for the largest feasible whole number of jobs.',
        f'11 + {a}n ≤ 90. n ≤ 79 / {a}. n_max = {79//a}.',
        'Ungleichung mit Zeitgrenze, auf ganze Aufträge abrunden.~Show the time constraint and round down to whole jobs.',79//a,places=0,actions='AB')
