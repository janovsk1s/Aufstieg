"""Paired problems. Values are authored to avoid degenerate cases and rounding ties."""
from math import asin, ceil, degrees, log, radians, sqrt, tan
from statistics import NormalDist
from .errors import pattern

CATALOGUES=(4,12,13,17,21,22,35,40,41,42,43,46,50)


def num(value):
    return str(round(float(value),8)).removesuffix(".0").replace("-","−")


def problem(cat,change,draw):
    """Return one live form. The changed form changes the question or the model."""
    code=f"paper-{cat:02}-{change}-{draw}"
    def emit(params,key,places,de,en,kind="open"):
        value=round(key,places)
        def local(words,german):
            title,prompt,work,unit=words
            if places:
                suffix=({1:" Runde auf eine Dezimalstelle.",2:" Runde auf zwei Dezimalstellen."}
                        if german else {1:" Round to one decimal place.",2:" Round to two decimal places."})
                prompt+=suffix[places]
            label=num(value)
            work=work.replace("{key}",label)
            if german:
                import re
                prompt=re.sub(r"(?<=\d)\.(?=\d)",",",prompt)
                work=re.sub(r"(?<=\d)\.(?=\d)",",",work)
            return [title,prompt,work,unit]
        return dict(id=code,catalogue=cat,kind=kind,form=change,draw=draw,params=params,
                    places=places,key=value,de=local(de,True),en=local(en,False),
                    diagnostic=pattern(cat,change,params,places,value))

    if cat==4:
        if not change:
            price,d=[(136,15),(220,12),(324,10),(238,15)][draw]
            return emit([price,d],price*100/(100-d),0,
                ("Der alte Preis",f"Nach {d} % Rabatt steht ein Gerät um {price} € im Regal. Wie hoch war der Preis vor dem Rabatt?",
                 f"Der alte Preis x entspricht 100 %. Vom alten Preis bleiben {100-d} %. Daher x · {num(1-d/100)} = {price}. Durch den Faktor teilen ergibt {{key}} €.","€"),
                ("Original price",f"A device costs €{price} after a {d}% discount. What was its price before the reduction?",
                 f"The old price x is the 100% base. The shop charges {100-d}% of it. Divide {price} by {num(1-d/100)} to get €{{key}}.","€"))
        d=[12,16,20,25][draw]
        return emit([d],100*d/(100-d),1,
            ("Wieder aufholen",f"Die Fahrgastzahl ist um {d} % gesunken. Um wie viel Prozent muss sie vom neuen Stand aus steigen, um den alten Stand zu erreichen?",
             f"Setze den alten Stand auf 100. Jetzt sind es {100-d}. Die fehlenden {d} beziehen sich auf {100-d}. Gesucht ist 100 · {d} / {100-d} = {{key}} %.","%"),
            ("Back to normal",f"Passenger numbers fell by {d}%. By what percentage must the new figure rise to return to the original level?",
             f"Start at 100. The new base is {100-d}. Restoring {d} relative to {100-d} takes a rise of 100 × {d} / {100-d} = {{key}}%.","%"))
    if cat==12:
        if not change:
            n,adult,child,x=[(73,12,7,47),(86,14,9,38),(91,15,8,66),(68,11,6,42)][draw]
            sales=x*adult+(n-x)*child
            return emit([n,adult,child,sales],x,0,
                ("An der Kassa",f"{n} Tickets bringen {sales} €. Jedes kostet entweder {adult} € für Erwachsene oder {child} € für Kinder. Wie viele Erwachsenentickets wurden verkauft?",
                 f"x + y = {n} und {adult}x + {child}y = {sales}. Setze y = {n} − x ein. Jedes Erwachsenenticket bringt {adult-child} € mehr. Daraus folgen {{key}} Erwachsenentickets.","Tickets"),
                ("Box office",f"A venue sells {n} tickets for €{sales}. Each ticket costs either €{adult} for an adult or €{child} for a child. How many adult tickets were sold?",
                 f"x + y = {n} and {adult}x + {child}y = {sales}. Substitute y = {n} − x. Each adult adds €{adult-child} over a child. The result is {{key}} adult tickets.","tickets"))
        n,a,b,x=[(31,4,7,17),(25,6,10,9),(42,3,8,26),(39,5,9,16)][draw]
        total=x*a+(n-x)*b
        return emit([n,a,b,total],x*a,0,
            ("Volle Kisten",f"Eine Lieferung umfasst {n} volle Kisten zu je {a} oder {b} Flaschen. Es sind insgesamt {total} Flaschen. Wie viele Flaschen befinden sich in den kleinen Kisten zusammen?",
             f"Mit x kleinen Kisten gilt {a}x + {b}({n} − x) = {total}. Das ergibt x = {x} Kisten. Jede enthält {a} Flaschen, also insgesamt {{key}} Flaschen.","Flaschen"),
            ("Full crates",f"A shipment of {n} full crates contains {total} bottles. Each crate holds {a} or {b} bottles. How many bottles in total are in the small crates?",
             f"For x small crates, {a}x + {b}({n} − x) = {total}. There are {x} small crates. Multiply by {a} bottles per crate to get {{key}} bottles.","bottles"))
    if cat==13:
        if not change:
            x,y,z=[(14,27,19),(21,17,26),(18,25,11),(32,13,23)][draw]
            n=x+y+z
            revenue=6*x+9*y+13*z
            time=2*x+3*y+7*z
            equations=f"x+y+z={n}, 6x+9y+13z={revenue}, 2x+3y+7z={time}"
            return emit([n,revenue,time],z,0,
                ("Drei Menüs",f"Eine Küche verkauft {n} Menüs. A, B und C kosten 6, 9 bzw. 13 € und erfordern 2, 3 bzw. 7 Arbeitsminuten. Erlös {revenue} €, Aufwand {time} Minuten. Wie oft wurde C verkauft? Löse am Gerät und prüfe.",
                 f"x, y, z zählen A, B, C. Löse am Gerät {equations}. Ergebnis ({x} | {y} | {{key}}). Prüfe jede Summe durch Einsetzen. z zählt Verkäufe, keine Euro.","Menüs C"),
                ("Three meals",f"A kitchen sells {n} meals. A, B and C cost €6, €9 and €13 and take 2, 3 and 7 staff minutes respectively. Revenue is €{revenue} for {time} staff minutes. How many C meals? Solve with a tool and check.",
                 f"x, y, z count A, B, C. Enter {equations} in a system solver. It returns ({x}, {y}, {{key}}). Substitute to check all three totals. z counts sales, not euros.","C meals"))
        x,y,z=[(16,25,14),(21,25,9),(28,12,17),(17,22,10)][draw]
        n=x+y+z
        count=2*x+4*y+6*z
        cost=3*x+5*y+6*z
        equations=f"x+y+z={n}, 2x+4y+6z={count}, 3x+5y+6z={cost}"
        return emit([n,count,cost],2*x,0,
            ("Verpackung",f"{n} Packungen enthalten insgesamt {count} Gläser und kosten zusammen {cost} €. Packungen zu 2, 4 bzw. 6 Gläsern kosten 3, 5 bzw. 6 €. Wie viele Gläser sind in allen Zweierpacks? Löse am Gerät und prüfe.",
             f"x, y, z zählen Packungen. Löse am Gerät {equations}. Setze ({x} | {y} | {z}) zur Probe ein. Gefragt sind Gläser, also 2 · {x} = {{key}}.","Gläser"),
            ("Packaging",f"{n} packs contain {count} jars in total and cost €{cost} altogether. Packs of 2, 4 and 6 jars cost €3, €5 and €6 respectively. How many jars are in the two-packs combined? Solve with a tool and check.",
             f"x, y, z count packs. Enter {equations} in a solver. Check ({x}, {y}, {z}) by substitution. The question asks for jars, so use 2 × {x} = {{key}}.","jars"))
    if cat==17:
        if not change:
            x,angle,level=[(230,12,481),(340,17,512),(190,22,325),(270,14,614)][draw]
            return emit([x,angle,level],level+x*tan(radians(angle)),1,
                ("Am Hang",f"Ein gerader Weg steigt mit {angle}° zur Waagrechten an. Die waagrechte Entfernung beträgt {x} m, die Starthöhe {level} m über dem Meer. Wie hoch liegt das Ziel über dem Meer?",
                 f"Im Gradmaß gilt tan({angle}°) = Höhengewinn / {x}. Die waagrechte Entfernung ist die Ankathete. Zielhöhe = {level} + {x} · tan({angle}°) ≈ {{key}} m.","m"),
                ("On the hillside",f"A straight trail climbs at {angle}° above horizontal. The horizontal distance is {x} m and the starting altitude is {level} m. Find the final altitude above sea level.",
                 f"In degree mode tan({angle}°) = vertical rise / {x}. The horizontal side is adjacent. Add the rise to the start, {level} + {x} × tan({angle}°) ≈ {{key}} m.","m"))
        length,rise=[(310,92),(230,68),(420,119),(370,146)][draw]
        return emit([length,rise],degrees(asin(rise/length)),1,
            ("Die Verbindung",f"Eine geradlinige Verbindung zwischen zwei Stationen ist {length} m lang und steigt insgesamt um {rise} m. Unter welchem Winkel zur Waagrechten verläuft sie?",
             f"Hier ist {length} m die schräge Länge. Mit sin(α) = {rise}/{length} erhältst du im Gradmaß α = arcsin({rise}/{length}) ≈ {{key}}°.","Grad"),
            ("Between stations",f"The straight line between stations is {length} m long and rises {rise} m. Find its angle above the horizontal in degrees.",
             f"The given length {length} m is the hypotenuse. In degree mode use sin(α) = {rise}/{length} and α = arcsin({rise}/{length}) ≈ {{key}}°.","degrees"))
    if cat==21:
        if not change:
            a,b=[(2,20),(3,24),(1,14),(2,36)][draw]
            return emit([a,b],b/(2*a),0,
                ("Am höchsten Punkt",f"Für 0 ≤ t ≤ {b//a} beschreibt h(t) = −{a}t² + {b}t die Höhe eines Wasserstrahls in m. Ergänze den Zeitpunkt der größten Höhe.",
                 f"h′(t) = −{2*a}t + {b} ist bei t = {{key}} null. Die Parabel ist nach unten geöffnet. Hier ist die Zeit gefragt, die Höhe wäre h({b//(2*a)}).","t = ___ s"),
                ("At the top",f"For 0 ≤ t ≤ {b//a}, a water jet has height h(t) = −{a}t² + {b}t in metres. Complete the time at which it reaches its greatest height.",
                 f"h′(t) = −{2*a}t + {b} vanishes at t = {{key}}. This downward-opening parabola has its maximum there. Report the time.","t = ___ s"),"short")
        a=[3,2,6,8][draw]
        b=3*a*a+6
        return emit([3*a,b],a,0,
            ("Der Wechsel",f"Die Messkurve f(t) = t³ − {3*a}t² + {b}t gilt für 0 ≤ t ≤ {2*a}. Bestimme, wann die Änderungsrate ihren kleinsten Wert hat. Begründe den Wechsel.",
             f"Gesucht ist das Minimum von f′(t) = 3t² − {6*a}t + {b}. Die Ableitung davon, f″(t) = 6t − {6*a}, wechselt bei t = {{key}} von negativ zu positiv.","t"),
            ("Turning the corner",f"A sensor follows f(t) = t³ − {3*a}t² + {b}t for 0 ≤ t ≤ {2*a}. When is its rate of change smallest? Justify the change in behaviour.",
             f"Minimise f′(t) = 3t² − {6*a}t + {b}. Its derivative f″(t) = 6t − {6*a} changes from negative to positive at t = {{key}}.","t"))
    if cat==22:
        mass,loss,hours=[(960,8,7),(750,9,5),(430,12,8),(650,6,9)][draw]
        factor=1-loss/100
        if not change:
            return emit([mass,loss,hours],mass*factor**hours,1,
                ("Nach der Trocknung",f"Eine Probe hat anfangs {mass} g. Beim Trocknen verliert sie jede Stunde {loss} % der jeweils vorhandenen Masse. Welche Masse hat sie nach {hours} Stunden?",
                 f"Jede Stunde bleibt der Faktor {num(factor)} der vorigen Masse. Der Faktor wird {hours}-mal angewendet. {mass} · {num(factor)}^{hours} ≈ {{key}} g.","g"),
                ("After drying",f"A sample starts at {mass} g. It loses {loss}% of its current mass each hour while drying. What mass remains after {hours} hours?",
                 f"Each hour retains {num(factor)} of the previous mass. Apply that factor {hours} times. {mass} × {num(factor)}^{hours} ≈ {{key}} g.","g"))
        threshold=[380,300,155,350][draw]
        n=ceil(log(threshold/mass,factor))
        return emit([mass,loss,threshold],n,0,
            ("Messprotokoll",f"Ein Messsignal fällt von {mass} Einheiten jede Stunde um {loss} % des aktuellen Werts. Nur zu vollen Stunden wird gemessen. Nach wie vielen Stunden liegt die erste Messung unter {threshold}?",
             f"Löse {mass} · {num(factor)}^t < {threshold}. Beim Teilen durch ln({num(factor)}) dreht sich das Zeichen um. Nach {n-1} h sind es noch {num(round(mass*factor**(n-1),1))}, nach {{key}} h nur {num(round(mass*factor**n,1))}.","h"),
            ("Recorded signal",f"An instrument starts at {mass} units and loses {loss}% of the current reading each hour. It records only at whole hours. After how many hours is the first reading below {threshold}?",
             f"Solve {mass} × {num(factor)}^t < {threshold}. Dividing by ln({num(factor)}) reverses the inequality. The reading is {num(round(mass*factor**(n-1),1))} at hour {n-1} and {num(round(mass*factor**n,1))} at hour {{key}}.","h"))
    if cat==35:
        v,k,t=[(8,2,10),(12,4,8),(15,3,12),(18,3,10)][draw]
        u=v//k
        area=v*t-k*t*t/2
        if not change:
            return emit([v,k,t],area,0,
                ("Am Behälter",f"Ein Tank enthält anfangs 200 l. Der Nettozufluss ist r(t) = {v} − {k}t in l/min für 0 ≤ t ≤ {t}. Bestimme die Änderung des Inhalts mit Vorzeichen in Litern.",
                 f"Integriere r von 0 bis {t}. Mit R(t) = {v}t − {num(k/2)}t² folgt R({t}) − R(0) = {{key}} l. Ab Minute {u} fließt mehr ab als zu. Die Anfangsmenge gehört erst zum Endbestand.","l"),
                ("Storage tank",f"A tank initially holds 200 L. The net inflow is r(t) = {v} − {k}t in L/min for 0 ≤ t ≤ {t}. Find the signed change in contents in litres.",
                 f"Integrate r from 0 to {t}. An antiderivative is R(t) = {v}t − {num(k/2)}t². Thus R({t}) − R(0) = {{key}} L. Outflow dominates after minute {u}. Only add the initial contents to find the final stock.","L"))
        dist=v*u-area
        return emit([v,k,t],dist,0,
            ("Hin und zurück",f"Ein Wagen fährt auf einer Geraden mit v(t) = {v} − {k}t in m/s für 0 ≤ t ≤ {t}. Wie viele Meter legt er insgesamt zurück? Begründe, wie du den Richtungswechsel berücksichtigst.",
             f"Bei t = {u} wechselt v das Vorzeichen. Integriere |v|. Die beiden Dreiecke ergeben {num(v*u/2)} m und {num(k*(t-u)**2/2)} m. Addiere die Beträge zu {{key}} m.","m"),
            ("There and back",f"A trolley moves on a straight line with velocity v(t) = {v} − {k}t in m/s for 0 ≤ t ≤ {t}. Find the total distance travelled. Explain the change of direction.",
             f"At t = {u} the sign changes. Integrate |v|. The triangles have areas {num(v*u/2)} m and {num(k*(t-u)**2/2)} m. Add both magnitudes to get {{key}} m.","m"))
    if cat==40:
        n,p=[(12,10),(15,8),(18,12),(21,9)][draw]
        prob=p/100
        q=1-prob
        if not change:
            return emit([n,p],100*(1-q**n),2,
                ("Eine Rücksendung",f"Jede der {n} Bestellungen eines Tages wird unabhängig mit {p} % Wahrscheinlichkeit retourniert. Mit welcher Wahrscheinlichkeit in Prozent gibt es mindestens eine Retoure?",
                 f"Das Gegenereignis ist keine Retoure. Alle {n} bleiben mit Wahrscheinlichkeit {num(q)}^{n} beim Käufer. 100 · (1 − {num(q)}^{n}) ergibt gerundet {{key}} %.","%"),
                ("Any returns?",f"Each of today's {n} orders has an independent {p}% probability of being returned. Find the percentage probability of at least one return.",
                 f"The complement is no returns. All {n} stay with the buyers with probability {num(q)}^{n}. Take 100 × (1 − {num(q)}^{n}) to obtain {{key}}%.","%"))
        from math import comb
        value=100*(1-sum(comb(n,k)*prob**k*q**(n-k) for k in range(3)))
        return emit([n,p],value,2,
            ("Zwei freie Plätze",f"Für {n} Geräte stehen zwei Reparaturplätze bereit. Jedes Gerät braucht unabhängig mit {p} % Wahrscheinlichkeit einen Platz. Wie wahrscheinlich ist es in Prozent, dass die Plätze nicht reichen?",
             f"X zählt die Reparaturen und ist binomialverteilt mit n = {n}, p = {num(prob)}. Genau zwei passen noch. Verwende am Gerät die kumulierte Wahrscheinlichkeit bis 2. 100 · (1 − P(X ≤ 2)) ≈ {{key}} %.","%"),
            ("Two service slots",f"Two repair slots are available for {n} machines. Each machine independently needs one slot with probability {p}%. What is the percentage probability that capacity is insufficient?",
             f"Let X count repairs. Use a binomial model with n = {n}, p = {num(prob)}. Exactly two fit. Use the cumulative probability through 2. Then 100 × (1 − P(X ≤ 2)) ≈ {{key}}%.","%"))
    if cat==41:
        mu,sd,end,tail=[(510,8,498,5),(430,10,417,8),(805,15,788,10),(355,12,345,15)][draw]
        model=NormalDist(mu,sd)
        if not change:
            return emit([mu,sd,end],100*model.cdf(end),2,
                ("Abfüllung",f"Die Füllmenge X ist normalverteilt mit Mittelwert {mu} ml und Standardabweichung {sd} ml. Wie viel Prozent der Flaschen enthalten weniger als {end} ml?",
                 f"Berechne die linke Fläche bis {end}. Standardisiere mit z = ({end} − {mu}) / {sd}. Die Verteilungsfunktion der Standardnormalverteilung liefert 100 · Φ(z) ≈ {{key}} %.","%"),
                ("Bottle filling",f"Fill volumes are normal with mean {mu} mL and standard deviation {sd} mL. What percentage of bottles contain less than {end} mL?",
                 f"Find the area to the left of {end}. Standardise with z = ({end} − {mu}) / {sd}. The standard normal cumulative function gives 100 × Φ(z) ≈ {{key}}%.","%"))
        return emit([mu,sd,tail],model.inv_cdf(1-tail/100),1,
            ("Warteschwelle",f"Die Dauer eines Arbeitsgangs ist normalverteilt mit Mittelwert {mu} s und Standardabweichung {sd} s. Welche Zeitgrenze wird nur in {tail} % der Fälle überschritten?",
             f"Unter der Grenze liegen {100-tail} %. Verwende die inverse Normalverteilung mit der linken Fläche {num(1-tail/100)}, μ = {mu}, σ = {sd}. Die Grenze {{key}} s liegt über dem Mittelwert.","s"),
            ("Time threshold",f"Process times are normal with mean {mu} s and standard deviation {sd} s. Find the time exceeded in only {tail}% of cases.",
             f"The area below the boundary is {100-tail}%. Use the inverse normal function with left area {num(1-tail/100)}, μ = {mu}, σ = {sd}. The boundary of {{key}} s is above the mean.","s"))
    if cat==42:
        from .sets import case
        return case(change,draw)
    if cat==43:
        if not change:
            x,y,a,b=[(7,5,-2,7),(9,4,4,-9),(11,2,6,-10),(7,7,-12,8)][draw]
            dist=sqrt((x+a)**2+(y+b)**2)
            return emit([x,y,a,b],dist,1,
                ("Am Startpunkt",f"Zwei Verschiebungen in der Ebene lauten ({x} | {y}) m und ({num(a)} | {num(b)}) m. Bestimme den direkten Abstand zwischen Start und Ziel in Metern.",
                 f"Addiere zuerst die Vektoren zu ({num(x+a)} | {num(y+b)}). Der Betrag des Summenvektors ist √(({num(x+a)})² + ({num(y+b)})²) ≈ {{key}} m. Die Weglänge wäre eine andere Größe.","m"),
                ("Direct distance",f"Two successive displacements in a plane are ({x}, {y}) m and ({num(a)}, {num(b)}) m. How far is the end point from the starting point in a straight line?",
                 f"Add the vectors to obtain ({num(x+a)}, {num(y+b)}). Its magnitude is √(({num(x+a)})² + ({num(y+b)})²) ≈ {{key}} m. Distance travelled is a different quantity.","m"))
        distance,seconds,current=[(120,60,1.5),(180,90,1.2),(210,70,1.4),(100,40,1.1)][draw]
        speed=distance/seconds
        return emit([distance,seconds,current],sqrt(speed**2+current**2),2,
            ("Quer zum Strom",f"Ein Boot soll in {seconds} s genau {distance} m nach Norden fahren. Das Wasser strömt mit {num(current)} m/s nach Osten. Welche konstante Geschwindigkeit als Betrag relativ zum Wasser braucht das Boot?",
             f"Über Grund braucht es (0 | {num(speed)}) m/s. Ziehe die Strömung ab. Der Bootsvektor relativ zum Wasser ist (−{num(current)} | {num(speed)}). Sein Betrag ist rund {{key}} m/s.","m/s"),
            ("Across the current",f"A boat must travel exactly {distance} m due north in {seconds} s. Water flows east at {num(current)} m/s. What constant speed relative to the water is required?",
             f"The required ground velocity is (0, {num(speed)}) m/s. Subtract the current. The boat's velocity relative to the water is (−{num(current)}, {num(speed)}). Its magnitude is about {{key}} m/s.","m/s"))
    if cat==46:
        if not change:
            a,d,n=[(18,3,14),(16,2,17),(24,4,13),(22,3,12)][draw]
            return emit([a,d,n],n*(2*a+(n-1)*d)/2,0,
                ("Alle Reihen",f"In der ersten Sitzreihe sind {a} Plätze. Jede weitere Reihe hat {d} Plätze mehr als die vorige. Wie viele Plätze haben die ersten {n} Reihen zusammen?",
                 f"Zwischen Reihe 1 und {n} liegen {n-1} Zuwächse. Die letzte Reihe hat {a+(n-1)*d} Plätze. Multipliziere den Mittelwert aus erster und letzter Reihe mit {n}. Das ergibt {{key}} Plätze.","Plätze"),
                ("All rows",f"The first row has {a} seats. Each further row has {d} more than the previous one. How many seats are in the first {n} rows together?",
                 f"From row 1 to row {n} there are {n-1} increases. The last row has {a+(n-1)*d} seats. Multiply the mean of the first and last counts by {n} for {{key}} seats.","seats"))
        a,d,n=[(120,6,8),(180,5,10),(240,4,7),(210,7,9)][draw]
        f=1+d/100
        return emit([a,d,n],a*(f**n-1)/(f-1),2,
            ("Wartungsvertrag",f"Die erste Jahresgebühr beträgt {a} €. Jede weitere ist um {d} % höher als im Vorjahr. Wie viel wird für die ersten {n} Jahre insgesamt gezahlt? Erst am Ende runden.",
             f"Summiere die Gebühren von {a} bis {a} · {num(f)}^{n-1}. Die geometrische Summe ist {a} · ({num(f)}^{n} − 1) / {num(f-1)} ≈ {{key}} €. Das letzte Glied allein wäre zu wenig.","€"),
            ("Service contract",f"The first annual fee is €{a}. Each later fee is {d}% above the previous one. Find the total paid for the first {n} years. Round only at the end.",
             f"Sum the fees from {a} to {a} × {num(f)}^{n-1}. The geometric sum is {a} × ({num(f)}^{n} − 1) / {num(f-1)} ≈ €{{key}}. The last term alone omits the earlier payments.","€"))
    if cat==50:
        a,b,p,q=[(8,30,25,12),(12,42,30,14),(6,25,28,8),(10,32,16,19)][draw]
        expected=(a*p+b*q)/100
        if not change:
            return emit([a,b,p,q],expected,2,
                ("Gutschriften",f"Ein Auftrag führt mit {p} % Wahrscheinlichkeit zu {a} € und mit {q} % zu {b} € Gutschrift. Sonst gibt es keine. Die Fälle schließen einander aus. Berechne die mittlere Gutschrift je Auftrag auf lange Sicht.",
                 f"Gewichte jeden Betrag mit seiner Wahrscheinlichkeit. Auch die {100-p-q} % ohne Gutschrift gehören dazu. E(X) = 0 + {a} · {num(p/100)} + {b} · {num(q/100)} = {{key}} €. Das ist ein Mittelwert über viele Aufträge.","€"),
                ("Customer credit",f"An order earns €{a} in credit with probability {p}% or €{b} with probability {q}%, and otherwise nothing. Outcomes are mutually exclusive. Find the long-run mean credit per order.",
                 f"Weight each amount by its probability, including the {100-p-q}% without credit. E(X) = 0 + {a} × {num(p/100)} + {b} × {num(q/100)} = €{{key}}. This is an average over many orders.","€"))
        a,b,p,q=[(5,20,24,17),(7,25,20,13),(9,45,40,7),(4,18,35,15)][draw]
        mean=(a*p+b*q)/100
        return emit([a,b,p,mean],q,0,
            ("Die fehlende Quote",f"Die einzige Erstattung pro Buchung beträgt 0 €, {a} € oder {b} €. In {p} % der Fälle sind es {a} €. Der Erwartungswert beträgt {num(mean)} €. Wie hoch ist der Anteil der Fälle mit {b} € in Prozent?",
             f"Der Beitrag der kleinen Erstattung ist {num(a*p/100)} €. Setze für die gesuchte Wahrscheinlichkeit q an. {num(a*p/100)} + {b}q = {num(mean)}. Nach q auflösen und mit 100 multiplizieren ergibt {{key}} %.","%"),
            ("The missing share",f"Each booking receives exactly one refund of €0, €{a} or €{b}. In {p}% of cases it is €{a}. The mean refund is €{num(mean)}. What percentage of bookings receive €{b}?",
             f"The smaller refund contributes €{num(a*p/100)} to the mean. Let q be the probability of the larger one. Solve {num(a*p/100)} + {b}q = {num(mean)}. Multiply q by 100 for {{key}}%.","%"))
    raise ValueError(cat)


def generate():
    from .models import models
    return [problem(cat,form,draw) for cat in CATALOGUES for form in range(2) for draw in range(4)]+list(models())
