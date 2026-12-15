"""One possible explanation per exact alternative. No inference about intent."""
from math import atan, comb, degrees, hypot, radians, tan


def pattern(c,f,args,places,key):
    def hint(value,de,en,digits=None):
        value=round(value,places if digits is None else digits)
        if value==key:
            return {}  # Some wrong methods coincide with the required result.
        return {'value':value,'de':de,'en':en}
    if c==4:
        if f:
            return hint(args[0],"Gleicher Prozentsatz? Worauf beziehen sich die 100 % jetzt?",
                        "Same percentage? Which amount represents 100% now?")
        price,rate=args
        return hint(price*(1+rate/100),"Rabatt aufgeschlagen? War der Preis vor oder nach dem Rabatt die Bezugsgröße?",
                    "Added the discount back? Which price was the original base?",2)
    if c==12:
        n,a,b,total=args
        if f:
            return hint((b*n-total)/(b-a),"Kisten gezählt? Wie viele Flaschen enthält jede kleine Kiste?",
                        "Counted crates? How many bottles does each small crate hold?")
        return hint((a*n-total)/(a-b),"Kindertickets gezählt? Welche Gruppe war gesucht?",
                    "Counted child tickets? Which group was requested?")
    if c==13:
        n,total,last=args
        if f:
            return hint((total-2*last+6*n)/2,"Packungen statt Gläser? Was zählt die erste Variable?",
                        "Packs or jars? What does the first variable count?")
        return hint((5*total-7*last-16*n)/8,"Menü B abgelesen? Ordne die Variablen den drei Menüs zu.",
                    "Read the count for B? Link each variable to its meal.")
    if c==17:
        if f:
            length,rise=args
            return hint(degrees(atan(rise/length)),"Tangens verwendet? Liegt die bekannte Strecke waagrecht oder schräg?",
                        "Used tangent? Is the known distance horizontal or sloping?")
        x,angle,level=args
        return hint(x*tan(radians(angle)),"Nur den Höhengewinn berechnet? Auf welcher Höhe beginnt der Weg?",
                    "Only calculated the rise? What is the starting altitude?")
    if c==21:
        a,b=args
        if f:
            return hint(b-a*a/3,"Kleinste Rate berechnet? Gefragt ist der Zeitpunkt. Wo liegt das Minimum?",
                        "Found the smallest rate? At what time does it occur?")
        return hint(b*b/(4*a),"Höhe angegeben? Prüfe, ob die Aufgabe nach Metern oder Sekunden fragt.",
                    "Reported height? Does the question ask for metres or seconds?")
    if c==22:
        mass,loss,n=args
        if f:
            return hint(key-1,"Eine Stunde zu früh? Setze beide benachbarten Messzeiten in die Formel ein.",
                        "An hour early? Substitute both adjacent recording times.")
        return hint(mass*(1-n*loss/100),"Gleich viel pro Stunde abgezogen? Von welcher Masse wird der Verlust berechnet?",
                    "Subtracted a fixed amount? Which mass is each loss based on?")
    if c==35:
        v,k,t=args
        net=v*t-k*t*t/2
        if f:
            return hint(abs(net),"Betrag erst am Ende? Wie verändert der Rückweg die zurückgelegte Strecke?",
                        "Absolute value only at the end? What does the return add to distance?")
        return hint(200+net,"Endbestand berechnet? Wie unterscheidet er sich von der Änderung?",
                    "Calculated the final stock? How does it differ from the change?")
    if c==40:
        n,p=args
        p/=100
        if f:
            return hint(100*(1-(1-p)**n-n*p*(1-p)**(n-1)),
                        "Ab zwei gezählt? Reichen zwei Plätze bei genau zwei Reparaturen?",
                        "Counted two or more? Do exactly two repairs fit?")
        return hint(100*comb(n,1)*p*(1-p)**(n-1),"Genau eine Retoure? Welche weiteren Fälle gehören zu mindestens einer?",
                    "Exactly one return? Which other counts are included in at least one?")
    if c==41:
        from statistics import NormalDist
        mu,sd,value=args
        if f:
            return hint(NormalDist(mu,sd).inv_cdf(value/100),"Untere Grenze gewählt? Auf welcher Seite soll der kleine Anteil liegen?",
                        "Found the lower limit? Which side holds the smaller tail?")
        return hint(100*NormalDist(mu,sd).cdf(2*mu-value),"Rechte Fläche genommen? Markiere zuerst den Bereich unterhalb der Grenze.",
                    "Used the right tail? Mark the area below the boundary first.")
    if c==43:
        if f:
            distance,t,current=args
            return hint(distance/t,"Nur nach Norden gerechnet? Welche Komponente gleicht die Strömung aus?",
                        "Only allowed for northward speed? Which component cancels the current?")
        x,y,a,b=args
        return hint(hypot(x,y)+hypot(a,b),"Teilstrecken addiert? Zeichne den direkten Pfeil vom Start zum Ziel.",
                    "Added segment lengths? Draw the direct arrow from start to finish.")
    if c==46:
        a,d,n=args
        last=a*(1+d/100)**(n-1) if f else a+d*(n-1)
        return hint(last,"Nur das letzte Glied? Gesucht ist die Summe. Welche Glieder fehlen noch?",
                    "Only the last term? Which terms must you include in the sum?")
    if c==50:
        a,b,p,value=args
        if f:
            return hint((value-a*p/100)/b,"Wahrscheinlichkeit als Dezimalzahl? In welcher Einheit soll die Antwort stehen?",
                        "Decimal probability? What unit does the question require?",2)
        return hint((a*p+b*value)/(p+value),"Nur Gutschriften gezählt? Gehören Aufträge ohne Gutschrift zum Mittelwert?",
                    "Only counted credits? Do orders without credit belong in the mean?")
    raise ValueError('unknown pattern')
