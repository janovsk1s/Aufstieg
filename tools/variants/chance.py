"""Stochastic applications. All data are invented. The sample never supplies an answer."""
from math import comb, exp, log, sqrt, fsum
from statistics import NormalDist, pstdev, correlation, linear_regression
from .sheets import num as f, series, grid, curve, tree


def probability(book, d):
    add = book.add
    n, p, k = 20 + 4*d, (9 + d)/100, d+3
    tail = sum(comb(n, i)*p**i*(1-p)**(n-i) for i in range(k, n+1))
    add(6, 'Reserve an der Kassa~Till reserve',
        f'{n} unabhängige Zahlungen. Je {9+d} % brauchen Hilfe. Berechnen Sie die Wahrscheinlichkeit, dass mindestens {k} Hilfe brauchen, in %.~{n} independent payments. Each needs help with probability {9+d}%. Find the chance that at least {k} need help, as a percentage.',
        f'X ∼ B({n} | {f(p)}). P(X ≥ {k}) = 1 − P(X ≤ {k-1}) = {f(100*tail,3)} %.',
        'Binomialmodell und Grenze k−1 dokumentiert, richtige Prozentzahl.~Document the binomial model and cutoff k−1. Give the correct percentage.',
        tail*100, unit='%', actions='AB')
    b = 120 + 20*d
    add(7, 'Retouren~Returns',
        f'Jede von {b} unabhängigen Sendungen kommt mit Wahrscheinlichkeit {6+d} % zurück. Berechnen Sie die erwartete Anzahl. Darf sie nicht ganzzahlig sein?~Each of {b} independent parcels is returned with probability {6+d}%. Find the expected number. Can it be fractional?',
        f'E(X) = np = {b} · {f((6+d)/100)} = {f(b*(6+d)/100)}. ' +
        'Ja, das ist der Mittelwert über viele solche Gruppen.~' +
        f'E(X) = np = {b} · {f((6+d)/100)} = {f(b*(6+d)/100)}. Yes. It is an average over many such groups.',
        'Ansatz np, Wert ohne Ganzzahlrundung und Erklärung als Mittelwert.~Show np, the unrounded mean and what a fractional mean represents.',
        b*(6+d)/100, actions='BC')
    add(56, 'Mindestens oder genau?~At least or exactly?',
        f'Pro Tag werden {n+3} Pakete unabhängig geprüft. Jedes ist mit Wahrscheinlichkeit {f(p)} defekt. Deuten Sie 1 − (1 − {f(p)})^{n+3} in diesem Kontext.~{n+3} parcels are checked independently each day. Each is faulty with probability {f(p)}. Interpret 1 − (1 − {f(p)})^{n+3} in context.',
        f'(1 − {f(p)})^{n+3} bedeutet kein Defekt. Das Gegenereignis ist mindestens ein defektes Paket an diesem Tag.~(1 − {f(p)})^{n+3} means no defect. Its complement is at least one defective parcel that day.',
        'Wahrscheinlichkeit, Tagesgruppe und „mindestens ein“ nennen. „Genau ein“ ist falsch.~State a probability for this daily batch and “at least one”. “Exactly one” is wrong.', actions='CD')
    a = 4+d
    add(116, 'Zwei sichere Aussagen~Two valid statements',
        f'X zählt Erfolge in {n} unabhängigen Versuchen mit p = {f(p)}. Wählen Sie zwei richtige Aussagen.~X counts successes in {n} independent trials with p = {f(p)}. Select two true statements.',
        f'E(X) = {n} · {f(p)} = {f(n*p)}. P(X ≥ {a}) = 1 − P(X ≤ {a-1}).',
        'Beide richtig, keine weitere Markierung.~Select both and no other statement.', [0,1],
        options=[f'E(X) = {f(n*p)}',f'P(X ≥ {a}) = 1 − P(X ≤ {a-1})',
                 f'P(X ≥ {a}) = 1 − P(X ≤ {a})',f'P(X = 0) = {f(p)}^{n}',f'Var(X) = {f(n*p)}'], actions='BC')
    population = 12+d
    add(128, 'Stichprobe vom Tisch~Sampling from a tray',
        f'Unter {population} Bauteilen sind genau 3 defekt. Sie ziehen vier ohne Zurücklegen. Begründen Sie, warum B(4 | 3/{population}) nicht exakt passt. Berechnen Sie P(kein Defekt) in %.~Exactly 3 of {population} components are faulty. Draw four without replacement. Explain why B(4 | 3/{population}) is not exact. Compute P(no defect) in percent.',
        f'Nach jeder Entnahme ändert sich die bedingte Trefferchance. P = C({population-3}, 4) / C({population}, 4) = {f(comb(population-3,4)/comb(population,4)*100,3)} %.~After each draw the conditional chance changes. P = C({population-3}, 4) / C({population}, 4) = {f(comb(population-3,4)/comb(population,4)*100,3)} %.',
        'Abhängigkeit benennen und ohne Zurücklegen rechnen. Auch ein Pfadprodukt gilt.~Identify dependence and compute without replacement. A path product also works.',
        comb(population-3,4)/comb(population,4)*100,unit='%',actions='ABD',extra=['M.3.5.3'])
    mu, sigma = 54 + d*2, 3+d
    central = [90,95,96,98][d]
    z = NormalDist().inv_cdf((1+central/100)/2)
    lo, hi = mu - sigma*z, mu + sigma*z
    add(30, 'Mittlerer Bereich~Central range',
        f'Die Abfüllmenge ist normalverteilt, μ = {mu} ml, σ = {sigma} ml. Bestimmen Sie das um μ symmetrische Intervall für {central} % der Füllungen.~Volume is normally distributed with μ = {mu} ml and σ = {sigma} ml. Find the interval symmetric about μ containing {central}% of fills.',
        f'α/2 = {f((100-central)/200)}. z = Φ⁻¹({f((100+central)/200)}) ≈ {f(z,5)}. {mu} ± {sigma} · z → [{f(lo,3)} | {f(hi,3)}] ml.',
        'Beide Randflächen gleich, Quantil und beide Grenzen in ml angeben.~Show equal tails, the quantile and both endpoints in ml.',[lo,hi],unit='ml',actions='AB')
    t = 2+d
    add(31, 'Zwei Maschinen~Two machines',
        f'A und B liefern normalverteilte Massen in g. A hat μ = {mu}, σ = {sigma}. B hat μ = 80, σ = 2. Zeigen Sie P(A ≤ {mu-sigma*t}) = P(B ≥ {80+2*t}).~A and B produce normally distributed masses in g. A has μ = {mu}, σ = {sigma}. B has μ = 80, σ = 2. Show that P(A ≤ {mu-sigma*t}) = P(B ≥ {80+2*t}).',
        f'z(A) = ({mu-sigma*t} − {mu})/{sigma} = −{t}. z(B) = ({80+2*t} − 80)/2 = {t}. Φ(−{t}) = 1 − Φ({t}).',
        'Beide Grenzen standardisieren und Symmetrie anwenden. Zwei gerundete Nullwerte sind kein Beweis.~Standardise both values and use symmetry. Two rounded zeros are not a proof.',actions='BD')
    add(49, 'Dichtekurve~Density curve',
        f'Bei einer Normaldichte liegen die Wendestellen bei μ ± σ. Lesen Sie μ und σ ab. Die Punkte markieren die Wendestellen. Eine Einheit entspricht 1 g.~A normal density has inflections at μ ± σ. Read μ and σ from the plot. Dots mark the inflections. Each unit represents 1 g.',
        f'μ = ({mu-sigma} + {mu+sigma}) / 2 = {mu} g. σ = {mu+sigma} − {mu} = {sigma} g.',
        'Zentrum und Abstand zu einem Wendepunkt, jeweils in g.~Report the centre and the distance to one inflection in g.', [mu,sigma],places=0,unit='g',
        view=grid(mu-3*sigma,mu+3*sigma,0,1.15,curve(mu-3*sigma,mu+3*sigma,lambda x:exp(-.5*((x-mu)/sigma)**2)),
                  [(mu-sigma,exp(-.5))],[(mu+sigma,exp(-.5))],axes=('g','f ∝'),ticks=(sigma,0)),actions='C')
    cutoff = mu - (d+2)
    prob=NormalDist(mu,sigma).cdf(cutoff)
    add(50, 'Lieferfenster~Delivery window',
        f'Die Fahrzeit T ist normalverteilt, μ = {mu} min, σ = {sigma} min. Wie viel Prozent dauern höchstens {cutoff} min?~Trip time T is normal with μ = {mu} min and σ = {sigma} min. What percentage take at most {cutoff} min?',
        f'P(T ≤ {cutoff}) = Φ(({cutoff} − {mu}) / {sigma}) = {f(prob*100,3)} %.',
        'Linke Fläche, richtige Parameter und Prozentwert.~Use the left tail, correct parameters and percentage.',prob*100,unit='%')
    add(113, 'Bereiche zuordnen~Match the areas',
        f'X ist normalverteilt mit μ = {mu}, σ = {sigma}. F ist die Verteilungsfunktion. Ordnen Sie zu.\n1   X > {mu+sigma}\n2   {mu-sigma} ≤ X ≤ {mu+sigma}~X is normal with μ = {mu}, σ = {sigma}. F is the CDF. Match each event.\n1   X > {mu+sigma}\n2   {mu-sigma} ≤ X ≤ {mu+sigma}',
        'Rechte Fläche über das Gegenereignis. Für das Intervall zwei linke Flächen subtrahieren.~Take the complement for the right tail. Subtract two left areas for the interval.',
        'Beide Zuordnungen müssen stimmen.~Both matches required.', [0,1],
        options=[f'1 − F({mu+sigma})',f'F({mu+sigma}) − F({mu-sigma})',f'F({mu+sigma})',f'F({mu-sigma}) + F({mu+sigma})'],actions='C')
    threshold=mu+sigma*NormalDist().inv_cdf(.9)
    add(129, 'Obere Grenze~Upper cutoff',
        f'Wartezeiten sind normalverteilt mit μ = {mu} s, σ = {sigma} s. Ab welcher Dauer liegen die längsten 10 % vor?~Waiting times are normal with μ = {mu} s and σ = {sigma} s. Where does the longest 10% begin?',
        f'P(X ≤ t) = 0.9. t = {mu} + {sigma} · Φ⁻¹(0.9) = {f(threshold,3)} s.',
        '90. Perzentil und Zeit in Sekunden.~Use the 90th percentile and report seconds.',threshold,unit='s',actions='AB')
    add(132, 'Zusatz · Unsicherheit~Extension · Uncertainty',
        f'Unabhängige Stichprobe aus einer Normalverteilung. n = 64, Mittel {mu} g, bekannte σ = {sigma} g. Berechnen Sie mit z = 1.96 ein 95-%-Konfidenzintervall für μ und erläutern Sie die 95 %.~Independent sample from a normal population. n = 64, mean {mu} g, known σ = {sigma} g. Use z = 1.96 for a 95% confidence interval for μ. Explain 95%.',
        f'{mu} ± 1.96 · {sigma}/8. Bei Wiederholung enthalten langfristig 95 % der so gebildeten Intervalle μ.~{mu} ± 1.96 · {sigma}/8. Over repeated samples about 95% of such intervals contain μ.',
        'Standardfehler, Grenzen und langfristige Überdeckung nennen. Keine Aussage über 95 % der Einzelwerte.~State standard error, limits and long-run coverage. This is not a range for 95% of individuals.',
        [mu-1.96*sigma/8,mu+1.96*sigma/8],unit='g',actions='BCD')
    # Probability trees use breadth-first branch order. One unknown at each fork.
    r, blue = 3+d, 7
    total=r+blue
    add(8, 'Ziehen ohne Zurücklegen~Draws without replacement',
        f'{r} rote und 7 blaue Lose. Zwei Ziehungen ohne Zurücklegen. R = rot, B = blau. Ergänzen Sie die drei Zweige in der Reihenfolge 1, 2, 3 als Dezimalzahlen.~{r} red and 7 blue tickets. Draw two without replacement. R = red, B = blue. Fill branches 1, 2 and 3 as decimals.',
        f'P(B) = 7/{total}. P(R | R) = {r-1}/{total-1}. P(B | B) = 6/{total-1}.',
        'Alle drei bedingungsgerechten Werte erforderlich.~All three values must reflect the previous draw.', [blue/total,(r-1)/(total-1),6/(total-1)],
        view=tree([f'R   {r}/{total}','B   [1]','R   [2]',f'B   7/{total-1}',f'R   {r}/{total-1}','B   [3]'],
                  [f'R   {r}/{total}',f'B   7/{total}',f'R   {r-1}/{total-1}',f'B   7/{total-1}',f'R   {r}/{total-1}',f'B   6/{total-1}']),actions='AB')
    p1,p2=(2+d)/10, .7
    red=f(p1)
    # For p1 = 0.3 the complement of both has the same value as
    # "at least one". Use the complement of only the second instead.
    other = f(1-p1) if p1 == 0.3 else red
    add(9, 'Zwei Stationen~Two stations',
        f'Zwei Stationen arbeiten unabhängig. Fehleranteile {red} und 0.7. Ordnen Sie die Wahrscheinlichkeiten zu.\n1   Nur die erste meldet einen Fehler.\n2   Mindestens eine meldet einen Fehler.~Two independent stations have fault probabilities {red} and 0.7. Match the probabilities.\n1   Only the first reports a fault.\n2   At least one reports a fault.',
        f'Für „nur die erste“ brauchen wir einen Fehler bei der ersten und keinen bei der zweiten. P = {red} · 0.3 = {f(p1*.3)}. '
        f'„Mindestens eine“ ist das Gegenereignis zu „keine“. P = 1 − {f(1-p1)} · 0.3 = {f(1-(1-p1)*.3)}.~'
        f'“Only the first” needs a fault at the first and none at the second. P = {red} · 0.3 = {f(p1*.3)}. '
        f'At least one is the complement of none. P = 1 − {f(1-p1)} · 0.3 = {f(1-(1-p1)*.3)}.',
        'Beide Pfadausdrücke richtig auswählen.~Both path expressions required.', [0,1],
        options=[f'{red} · 0.3', f'1 − {f(1-p1)} · 0.3',f'{red} · 0.7',f'1 − {other} · 0.7'],actions='AC')
    add(71, 'Zweite Kontrolle~Second inspection',
        f'Anteil der Linie A ist {20+10*d} %. Sonst Linie B. Auf A sind 4 %, auf B sind 9 % mangelhaft (M). Tragen Sie 1, 2 und 3 als Dezimalzahlen ein. G = gut.~Line A supplies {20+d*10}%, B supplies the rest. On A, 4% are faulty (M), on B, 9%. Complete 1, 2 and 3 as decimals. G = good.',
        f'P(A) = {red}. P(G | A) = 1 − 0.04 = 0.96. P(M | B) = 0.09.',
        'Anteile je Verzweigung ergänzen sich zu 1. Alle drei Einträge stimmen.~Probabilities at each fork sum to 1. All three entries required.',
        [p1,.96,.09],places=2,view=tree(['A   [1]',f'B   {f(1-p1)}','M   0.04','G   [2]','M   [3]','G   0.91'],
            [f'A   {red}',f'B   {f(1-p1)}','M   0.04','G   0.96','M   0.09','G   0.91']),actions='A')
    add(112, 'Mindestens eine Reklamation~At least one complaint',
        f'In {total} Bestellungen gab es {r} Reklamationen. Zwei verschiedene Bestellungen werden zufällig geprüft. Wie groß ist die Chance auf mindestens eine Reklamation in %?~Among {total} orders, {r} had complaints. Pick two distinct orders uniformly. Find the chance of at least one complaint in percent.',
        f'1 − (7/{total}) · (6/{total-1}) = {f(100*(1-42/(total*(total-1))),3)} %.',
        'Ohne Zurücklegen und Gegenereignis oder alle günstigen Pfade zeigen.~Show sampling without replacement and either the complement or all favourable paths.',
        (1-42/(total*(total-1)))*100,unit='%',actions='AB')
    add(55,'Anteil am Samstag~Saturday share',
        f'Von {240+10*d} Einkäufen am Samstag wurden {81+4*d} bar bezahlt. Ein Bon wird gleichverteilt gezogen. Berechnen Sie die Wahrscheinlichkeit für Barzahlung in %.~On Saturday, {81+4*d} of {240+10*d} purchases were paid in cash. Select a receipt uniformly. Compute the chance of a cash payment in percent.',
        f'{81+4*d} / {240+10*d} · 100 % = {f((81+4*d)/(240+10*d)*100,3)} %.',
        'Barbelege durch alle Belege, richtige Einheit.~Divide cash receipts by all receipts. Include the unit.',(81+4*d)/(240+10*d)*100,unit='%')
    add(121,'Würfelprotokoll~Dice record',
        f'Bei 60 Würfen tritt die Sechs {8+d} Mal auf. Vergleichen Sie die relative Häufigkeit mit dem Laplace-Modell für einen fairen Würfel. Beweist das Ergebnis Fairness oder Betrug?~A six occurs {8+d} times in 60 throws. Compare the observed frequency with the model of a fair die. Does the result prove fairness or cheating?',
        f'{8+d}/60 = {f((8+d)/60)}. P(6) = 1/6. Zufallsschwankungen sind möglich. Eine Stichprobe beweist weder noch.~{8+d}/60 = {f((8+d)/60)}. P(6) = 1/6. Random variation is possible. One sample proves neither.',
        'Beide Werte und eine begrenzte Schlussfolgerung angeben.~Show both values and a qualified conclusion.',actions='BCD')
    probs = [(1-p1)*(1-p2),p1*(1-p2)+p2*(1-p1),p1*p2]
    add(72,'Anzahl der Treffer~Counting hits',
        f'Zwei unabhängige Tests. Treffer T mit Wahrscheinlichkeit {red} bzw. 0.7, sonst N. Ergänzen Sie die Tabelle für die Anzahl X der Treffer.\nX        0        1        2\nP        ?        ?        ?~Two independent tests. Hit T with probability {red} and 0.7 respectively, otherwise N. Complete the distribution for the number X of hits.\nX        0        1        2\nP        ?        ?        ?',
        f'P(0) = {f(1-p1)} · 0.3. P(1) = {red} · 0.3 + {f(1-p1)} · 0.7. P(2) = {red} · 0.7.',
        'Die beiden Pfade für X = 1 addieren. Alle drei Einträge richtig.~Sum both paths to X = 1. All three entries required.',probs,places=2,
        view=tree([f'T   {red}',f'N   {f(1-p1)}','T   0.7','N   0.3','T   0.7','N   0.3'],[]),actions='AB')
    cost=11+2*d
    add(73,'Reparaturkosten~Repair cost',
        f'Eine Reparatur kostet X Euro. Berechnen Sie die erwarteten Kosten pro Auftrag.\nX         0          {cost}          80\nP       0.7       0.25       0.05~A repair costs X euros. Compute the expected cost per job.\nX         0          {cost}          80\nP       0.7       0.25       0.05',
        f'E(X) = 0 · 0.7 + {cost} · 0.25 + 80 · 0.05 = {f(cost*.25+4)} €.',
        'Gewichtete Summe samt Einheit.~Show the probability-weighted sum and unit.', cost*.25+4,unit='€',places=2)
    u=3+d
    add(130,'Risiko je Lieferung~Risk per delivery',
        f'Ein Verlust X beträgt 0 €, {u} € oder {3*u} € mit Wahrscheinlichkeiten 0.5, 0.3, 0.2. Berechnen Sie Var(X) und die Standardabweichung in dieser Reihenfolge.~Loss X is €0, €{u} or €{3*u} with probabilities 0.5, 0.3, 0.2. Compute Var(X) and then the standard deviation.',
        f'μ = {f(.9*u)} €. E(X²) = {f(2.1*u*u)} €². Var(X) = E(X²) − μ² = {f(1.29*u*u)} €². σ = {f(sqrt(1.29)*u,3)} €.',
        'Quadratisches Moment, Varianz in €² und Streuung in €.~Show the second moment, variance in €² and standard deviation in €.', [1.29*u*u,sqrt(1.29)*u],unit='€² / €')
    descriptive(book,d)
    regression(book,d)


def descriptive(book,d):
    add=book.add
    x=6+d
    raw=[x,x+3,x+4,x+2,x+8,x-2,x+5+d,x+6]
    data=series(raw)
    add(17,'Streuung der Wartezeit~Spread of waiting times',
        f'Wartezeiten in Minuten. {data}. Berechnen Sie die empirische Standardabweichung mit Divisor n.~Waiting times in minutes. {data}. Calculate the standard deviation using divisor n.',
        f'x̄ = {f(sum(raw)/8)}. σ = √(Σ(xᵢ − x̄)² / 8) = {f(pstdev(raw),3)} min.',
        'Datensatz und Funktion oder Rechenansatz, durch 8 teilen und Wurzel ziehen.~Identify data and function or show the formula, divide by 8 and take the root.',pstdev(raw),unit='min')
    values=[x,x+1,x+2,x+4,x+8]
    add(18,'Korrektur des Maximums~Correct the maximum',
        f'Werte in min. {series(values)}. Ersetzen Sie nur {x+8} durch {x+13}. Welche Aussage stimmt?~Values in min. {series(values)}. Replace only {x+8} by {x+13}. Which statement is true?',
        f'Δx̄ = 5/5 = 1. ΔMedian = 0. Δ(max − min) = 5.',
        'Nur die korrekte Änderung markieren.~Select only the correct change.',[0],
        options=['Mittelwert steigt um 1.~Mean rises by 1.','Median steigt um 1.~Median rises by 1.','Spannweite sinkt um 5.~Range falls by 5.',
                 'Mittelwert steigt um 5.~Mean rises by 5.','Spannweite bleibt gleich.~Range is unchanged.'],actions='C')
    add(20,'Zwei Schichten~Two shifts',
        f'Zu sehen sind zwei Boxplots der Wartezeit in min. Der Median von A ist [1] der von B. Der Quartilabstand von A beträgt [2] min.~The two box plots show waiting time in min. The median for A is [1] that for B. The interquartile range of A is [2] min.',
        f'Median A = {x}, B = {x+1}. IQR(A) = {x+3} − {x-2} = 5.',
        'Beide Lücken richtig ergänzen.~Fill both gaps correctly.',[0,1],
        options=[['kleiner als~less than','genauso groß wie~equal to','größer als~greater than'],['3','5','9']],
        view=dict(style='box',limit=18,sets=[[x-4,x-2,x,x+3,x+5],[x-3,x-1,x+1,x+2,x+6]],reveal=[]),actions='C')
    add(65,'Kennwerte~Summary statistics',
        f'Geordnete Preise in €. {series(values)}. Ordnen Sie zu.\n1   Arithmetisches Mittel\n2   Spannweite~Ordered prices in euros. {series(values)}. Match each statistic.\n1   Arithmetic mean\n2   Range',
        f'({sum(values)}) / 5 = {x+3}. {x+8} − {x} = 8.',
        'Mittel und Spannweite richtig zuordnen.~Match the mean and range correctly.', [0,1],
        options=[f'{sum(values)} / 5',f'{x+8} − {x}',str(x-2),f'({x} + {x+8}) / 2'],actions='C')
    add(66,'Boxplot ergänzen~Complete a box plot',
        f'Lieferzeiten in Tagen. {series([x,x+2,x-3,x+5,x-1,x+2,x+4,x-1])}. Verwenden Sie die Mediane der beiden Hälften. Ergänzen Sie Q1, Median und Q3.~Delivery times in days. {series([x,x+2,x-3,x+5,x-1,x+2,x+4,x-1])}. Use the medians of both halves. Supply Q1, median and Q3.',
        f'Q1 = {x-1}. Median = ({x} + {x+2}) / 2 = {x+1}. Q3 = ({x+2} + {x+4}) / 2 = {x+3}.',
        'Alle drei Werte der richtigen Position zuordnen.~Place all three values correctly.', [x-1,x+1,x+3],places=0,unit='d',
        view=dict(style='box',limit=18,sets=[[x-3,None,None,None,x+5]],reveal=[[x-3,x-1,x+1,x+3,x+5]]),actions='BC')
    add(105,'Filialbericht~Branch report',
        f'Verkäufe für A, B und C. {x}, {x+2}, {18-x}. Bestimmen Sie den Anteil von B in % und stellen Sie die relativen Häufigkeiten als Säulendiagramm dar.~Sales in A, B and C. {x}, {x+2}, {18-x}. Find the share of B in percent and draw a bar chart of relative frequencies.',
        f'n = {20+x}. A / B / C = {series([100*v/(20+x)for v in [x,x+2,18-x]],3)} %.',
        'Alle Säulen ab 0 mit gleicher Skala, Kategorien und Prozentachse sowie korrekter Anteil von B.~All bars from zero with equal scale, category labels, percentage axis and correct share of B.',100*(x+2)/(20+x),unit='%',actions='BC')
    add(117,'Verschobene Daten~Shifted data',
        f'Zu allen {12+d} verschiedenen Messwerten werden {x} mm addiert. Wählen Sie zwei richtige Aussagen.~Add {x} mm to each of {12+d} distinct measurements. Select two true statements.',
        'Abstände bleiben gleich. Lagewerte verschieben sich um die Konstante.~Differences are unchanged. Location measures shift by the added constant.',
        'Genau beide zutreffenden Aussagen.~Exactly the two true statements.',[0,1],
        options=[f'Median steigt um {x} mm.~Median rises by {x} mm.','Die Varianz bleibt gleich.~Variance is unchanged.','Das Mittel bleibt gleich.~Mean is unchanged.',
                 f'Die Spannweite steigt um {x} mm.~Range rises by {x} mm.','Die Standardabweichung steigt.~Standard deviation increases.'],actions='C')



def regression(book,d):
    add=book.add
    a,b,c=1+d,3+d,12+d
    # Residuals are orthogonal to the columns 1, x, x².
    ys=[a*x*x+b*x+c+e for x,e in enumerate([1,-4,6,-4,1])]
    points=series(ys)
    add(41,'Quadratische Regression~Quadratic regression',
        f'x = 0, 1, 2, 3, 4. Füllhöhe in mm. {points}. Ergänzen Sie mit einem Gerät die quadratische Ausgleichsfunktion y = ax² + bx + c. Geben Sie a, b, c ein.~x = 0, 1, 2, 3, 4. Fill height in mm. {points}. Fit the least-squares quadratic y = ax² + bx + c with technology. Enter a, b, c.',
        f'Quadratische Regression ((0 | {ys[0]}), …, (4 | {ys[-1]}), Grad 2) → {a}x² + {b}x + {c}.~Least-squares fit to the five pairs, degree 2 → {a}x² + {b}x + {c}.',
        'Alle drei Koeffizienten in der angegebenen Reihenfolge.~All three coefficients in the stated order.',[a,b,c],places=0,actions='AB')
    scale=64+16*d
    # ln(2), -2ln(2), ln(2) would be too noisy. Use factor 1.1 instead.
    obs=[scale*(1.3**i)*1.1**e for i,e in enumerate([1,-1,-1,1])]
    add(77,'Wachstumskurve~Growth curve',
        f't = 0, 1, 2, 3 h. Fläche in cm². {series(obs,5)}. Bestimmen Sie a und b in S = a · b^t durch lineare Regression von ln(S) auf t.~t = 0, 1, 2, 3 h. Area in cm². {series(obs,5)}. Find a and b in S = a · b^t by linear regression of ln(S) on t.',
        f'ln(S) ≈ {f(log(scale),5)} + {f(log(1.3),5)}t. a ≈ exp({f(log(scale),5)}) ≈ {scale}. b ≈ 1.3.',
        'Logarithmierte Werte anpassen und beide Parameter rücktransformieren.~Fit the logged observations and exponentiate both coefficients.',[scale,1.3],places=3,actions='AB')
    add(78,'Temperatur und Bedarf~Temperature and demand',
        f'ŷ = {300+d*10} − {7+d}x. x in °C, ŷ in kWh pro Tag. Pro zusätzlichem Grad [1] die Prognose um [2].~ŷ = {300+d*10} − {7+d}x. x in °C, ŷ in kWh per day. For each additional degree the prediction [1] by [2].',
        f'ŷ(x + 1) − ŷ(x) = −{7+d} kWh/d.',
        'Richtung und Einheit der Änderung müssen stimmen.~Both direction and unit must match.',[1,2],
        options=[['steigt~rises','sinkt~falls','schwankt~oscillates'],[f'{7+d} %',f'{300+d*10} kWh/d',f'{7+d} kWh/d']],actions='C')
    x=[1,2,3,4,5]
    y=[12,13+d,19,17,26+d]
    r=correlation(x,y)
    add(115,'Korrelation im Laden~Shop correlation',
        f'Werbestunden 1, 2, 3, 4, 5 und zugehörige Bestellungen {series(y)}. Ermitteln Sie Pearson r am Gerät und erklären Sie, warum der Zusammenhang keine Wirkung beweist.~Advertising hours 1, 2, 3, 4, 5 and corresponding orders {series(y)}. Compute Pearson r with a tool and explain why the association does not establish an effect.',
        f'r = {f(r,3)}. Positiver linearer Zusammenhang. Saison kann beide Größen beeinflussen.~r = {f(r,3)}. Positive linear association. Season can influence both variables.',
        'Datenpaare und Funktion, richtiger Koeffizient und konkrete Grenze der Deutung.~Document paired data and tool function, correct coefficient and a specific limitation.',r,actions='BCD')
    x=[1,2,4,8]
    y=[24+d,31+d,34+2*d,42+d]
    line=linear_regression([log(v) for v in x],y)
    estimate=line.intercept+line.slope*log(6)
    add(120,'Messreihe~Measurements',
        f'Lernzeit in h. 1, 2, 4, 8. Punktzahl. {series(y)}. Passen Sie y = a + b ln(x) mit Technologie an. Prognostizieren Sie die Punktzahl bei 6 h. Warum keine Prognose bei 0 h?~Study hours 1, 2, 4, 8. Scores {series(y)}. Fit y = a + b ln(x) using technology. Predict the score for 6 h. Why no prediction at 0 h?',
        f'y ≈ {f(line.intercept)} + {f(line.slope)} ln(x). y(6) ≈ {f(estimate,3)}. ln(0) ist nicht definiert.~y ≈ {f(line.intercept)} + {f(line.slope)} ln(x). y(6) ≈ {f(estimate,3)}. ln(0) is undefined.',
        'Funktion, eingesetzte Daten, Prognose und Grund für die untere Grenze.~Show the fit and data, prediction and domain restriction.',estimate,actions='ABC')
