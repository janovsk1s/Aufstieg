"""Diagram, vector, triangle and set work. All lengths are in the specified model units."""
from math import atan, degrees, cos, sin, radians, acos, hypot, sqrt
from .sheets import num as f, grid, venn


def geometry(book,d):
    add=book.add
    h=6+d
    base=14+2*d
    add(14,'Wand eines Bechers~Cup wall',
        f'Ein gerader Kegelstumpf ist {h} cm hoch. Die Durchmesser betragen unten 8 cm und oben {base} cm. Bestimmen Sie im Achsenschnitt den spitzen Winkel zwischen Wand und waagrechter Grundfläche.~A right frustum is {h} cm high. Diameters are 8 cm below and {base} cm above. In axial section find the acute angle between wall and horizontal base.',
        f'Δr = ({base} − 8) / 2 = {3+d} cm. α = arctan({h} / {3+d}) ≈ {f(degrees(atan(h/(3+d))),3)}°.',
        'Halbe Durchmesserdifferenz und richtigen Bezug des Winkels verwenden.~Use half the diameter difference and the requested angle reference.',degrees(atan(h/(3+d))),unit='°',actions='AB',
        view=grid(0,base,0,h,[(0,h),(3+d,0),(11+d,0),(base,h),(0,h)],style='shape'))
    h=4+d
    span=8+d
    add(24,'Dachstrebe~Roof support',
        f'Das Gerüst ist {span} m breit und {h} m hoch. Die Spitze C des symmetrischen Dachs liegt weitere 2 m über dem Gerüst. Berechnen Sie die Länge der Strebe AC.~The frame is {span} m wide and {h} m tall. Apex C of the symmetric roof is 2 m above the frame. Find the length of brace AC.',
        f'AC = √(({span}/2)² + ({h}+2)²) ≈ {f(hypot(span/2,h+2),3)} m.',
        'Halbe Breite, gesamte Höhe und Satz des Pythagoras dokumentieren.~Show half width, total height and the Pythagorean calculation.',hypot(span/2,h+2),unit='m',actions='AB',
        view=grid(0,span,0,h+2,[(0,0),(span,0),(span,h),(span/2,h+2),(0,h),(0,0)],[(0,h),(span,h)],[(0,0),(span/2,h+2)],
                  labels=[[0,0,'A'],[span/2,h+2,'C']],style='shape'))
    slope=7+2*d
    add(36,'Radweg~Cycle path',
        f'Die Steigung des Radwegs beträgt {slope} %. Berechnen Sie den Steigungswinkel zur Waagrechten.~A cycle path has a grade of {slope}%. Find its angle to the horizontal.',
        f'tan(α) = {slope}/100. α ≈ {f(degrees(atan(slope/100)),3)}°.',
        'Höhenänderung pro Horizontalstrecke und Winkel in Grad.~Show rise over horizontal distance and the angle in degrees.',degrees(atan(slope/100)),unit='°')
    length, angle=80+20*d,30+5*d
    add(37,'Seilzug~Cable tension',
        f'Eine Kraft von {length} N wirkt nach links oben, {angle}° über der negativen x-Achse. Ergänzen Sie F = ( ___ | ___ ) in N. y zeigt nach oben.~A force of {length} N points up and left at {angle}° above the negative x-axis. Complete F = ( ___ | ___ ) in N. y points up.',
        f'F = (−{length} cos({angle}°) | {length} sin({angle}°)) N.',
        'Beide Beträge und Vorzeichen korrekt.~Both magnitudes and signs must be correct.',[-length*cos(radians(angle)),length*sin(radians(angle))],unit='N',actions='AB')
    x=3+d
    add(38,'Vektorprüfung~Vector check',
        f'u = ({x} | 2), v = (−2 | {x}). Welche Beziehung ist falsch?~u = ({x} | 2), v = (−2 | {x}). Which relation is false?',
        f'u · v = −2 · {x} + 2 · {x} = 0. u − v = ({x+2} | {2-x}).',
        'Nur die falsche Gleichung markieren.~Select only the false equation.',[2],
        options=['u · v = 0','|u| = |v|',f'u − v = ({x-2} | {2+x})',f'u + v = ({x-2} | {2+x})',f'2u = ({2*x} | 4)'],actions='BC')
    al,be=38+2*d,65+d
    add(39,'Quer über den Fluss~Across the river',
        f'a liegt gegenüber von {al}°, b gegenüber von {be}°. Ergänzen Sie die Formel für die Flussstrecke b mithilfe des Sinussatzes.\nb = ___~Side a is opposite {al}°, b opposite {be}°. Complete the formula for the river crossing b by the sine rule.\nb = ___',
        f'a / sin({al}°) = b / sin({be}°). b = a · sin({be}°) / sin({al}°).',
        'Sinus des Gegenwinkels von b im Zähler. Äquivalente Terme gelten.~Use the sine opposite b in the numerator. Accept equivalent forms.',actions='AC')
    speed=9+d
    side=speed/3
    target=side*sin(radians(be))/sin(radians(al))
    add(40,'Zwei Wege~Two routes',
        f'Ein Rad fährt Seite a mit {speed} km/h in 20 min. Im Dreieck liegt a gegenüber {al}° und b gegenüber {be}°. Wie lang ist der andere Weg b in km?~A bike covers side a at {speed} km/h in 20 min. In this triangle a is opposite {al}° and b opposite {be}°. Find the other route b in km.',
        f'a = {speed} · (20/60) km. b = {f(side,5)} · sin({be}°) / sin({al}°) ≈ {f(target,3)} km.',
        'Zeit in Stunden, Strecke und Sinussatz richtig einsetzen.~Convert the time to hours, find the distance and apply the sine rule.',target,unit='km',actions='AB')
    rise=2+d
    run=7+d
    add(63,'Rampe~Ramp',
        f'Eine Rampe überwindet {rise} m Höhe auf {run} m waagrechter Strecke. Berechnen Sie den Winkel zur Waagrechten.~A ramp climbs {rise} m over a horizontal run of {run} m. Find its angle to the horizontal.',
        f'α = arctan({rise} / {run}) ≈ {f(degrees(atan(rise/run)),3)}°.',
        'Beide Katheten und Umkehrfunktion korrekt verwenden.~Use the two legs and the correct inverse function.',degrees(atan(rise/run)),unit='°')
    add(64,'Projektion~Projection',
        f'Ein {run} m langes schräges Band steigt unter {angle}° zur Waagrechten an. Wie weit reicht es waagrecht?~An inclined belt {run} m long rises at {angle}° above the horizontal. Find its horizontal reach.',
        f'x = {run} · cos({angle}°) ≈ {f(run*cos(radians(angle)),3)} m.',
        'Ankathete über den Kosinus und Einheit.~Find the adjacent leg with cosine and include the unit.',run*cos(radians(angle)),unit='m')
    add(67,'Lieferweg rückwärts~Reverse a route',
        f'Endpunkt E = (8 | {5+d}). Verschiebung von S nach E ist ({x} | 2). Zeichnen Sie S und den Pfeil von S nach E.~Endpoint E = (8 | {5+d}). The displacement from S to E is ({x} | 2). Draw S and the arrow from S to E.',
        f'S = E − v = ({8-x} | {3+d}). S → E.',
        'Punkt auf der richtigen Gitterstelle, Pfeilspitze bei E.~Point on the correct grid intersection and arrowhead at E.',
        view=grid(0,10,0,10,[(8,5+d)],solution=[[(8-x,3+d),(8,5+d)]],labels=[[8,5+d,'E']],style='arrow'),actions='AC')
    add(68,'Weg über den Platz~Crossing the square',
        f'Von (−2 | 4) geht es zu ({x} | 1). Eine Einheit entspricht 1 km. Berechnen Sie die Länge der direkten Verschiebung.~Travel from (−2 | 4) to ({x} | 1). One unit is 1 km. Find the magnitude of the direct displacement.',
        f'v = ({x+2} | −3). |v| = √({x+2}² + 3²) ≈ {f(hypot(x+2,3),3)} km.',
        'Differenzvektor und Betrag zeigen.~Show the displacement and its magnitude.',hypot(x+2,3),unit='km')
    phi=degrees(acos((2*x+2)/(sqrt(x*x+1)*sqrt(8))))
    add(69,'Routenwinkel~Route angle',
        f'Wege mit Richtungsvektoren u = ({x} | 1) und v = (2 | 2) beginnen am selben Platz. Berechnen Sie den kleineren Winkel zwischen ihnen.~Routes with direction vectors u = ({x} | 1) and v = (2 | 2) start at one point. Compute the smaller angle between them.',
        f'cos(φ) = (u · v) / (|u| · |v|) = {2*x+2} / (√{x*x+1} · √8). φ ≈ {f(phi,3)}°.',
        'Skalarprodukt und beide Längen oder Differenz der Richtungswinkel, Ergebnis in Grad.~Show the dot product and both lengths or subtract direction angles. Report degrees.',phi,unit='°')
    add(70,'Ziel relativ zum Start~Relative position',
        f'S = (a | −b), E = ({x}a | b + {h}). Ergänzen Sie den Vektor von S nach E.\nSE = ( ___ | ___ )~S = (a | −b), E = ({x}a | b + {h}). Complete the vector from S to E.\nSE = ( ___ | ___ )',
        f'E − S = ({x}a − a | b + {h} + b) = ({x-1}a | 2b + {h}).',
        'Ziel minus Start für beide Komponenten. Gleichwertige Terme gelten.~Subtract start from end in both components. Equivalent terms accepted.',actions='B')
    rise=3+d
    add(83,'Blickwinkel~Viewing angle',
        f'A und B liegen {rise} m über und 2 m unter der Augenhöhe O. Beide sind waagrecht 8 m entfernt. Bestimmen Sie den gesamten Winkel AOB.~A and B are {rise} m above and 2 m below eye level O respectively. Both are 8 m away horizontally. Find the full angle AOB.',
        f'arctan({rise}/8) + arctan(2/8) ≈ {f(degrees(atan(rise/8)+atan(.25)),3)}°.',
        'Beide Teilwinkel addieren. Auch ein passender Kosinussatz gilt.~Add both partial angles. A valid cosine rule solution also works.',
        degrees(atan(rise/8)+atan(.25)),unit='°',view=grid(0,8,-2,rise,[(0,0),(8,rise),(8,-2),(0,0)],[(0,0),(8,0)],labels=[[0,0,'O'],[8,rise,'A'],[8,-2,'B']],style='shape'),actions='AB')
    add(84,'Welche Strecke?~Which segment?',
        f'AC ist {5+d} m lang. Bei B liegt ein rechter Winkel. α liegt bei A. Markieren Sie die Strecke der Länge {5+d} · sin(α) im Dreieck.~AC is {5+d} m long. B is a right angle. Angle α is at A. Mark the segment of length {5+d} · sin(α) on the triangle.',
        'sin(α) = BC / AC. Gesucht ist die Gegenkathete BC.~sin(α) = BC / AC. The opposite leg BC is required.',
        'Genau die Strecke BC markieren.~Mark segment BC only.',view=grid(0,6,0,rise,[(0,0),(6,0),(6,rise),(0,0)],solution=[[(6,0),(6,rise)]],
            labels=[[0,0,'A'],[6,0,'B'],[6,rise,'C']],style='shape'),actions='C')
    add(109,'Stufen~Steps',
        f'Die Länge entlang des Hangs ist s, der Steigungswinkel beträgt {angle}°. Ergänzen Sie die senkrechte Höhe h = ___~The length along the slope is s and the angle above horizontal is {angle}°. Complete the vertical height h = ___',
        f'h / s = sin({angle}°). h = s · sin({angle}°).',
        'Die Gegenkathete als Anteil der Hypotenuse angeben.~Give the opposite leg as a fraction of the hypotenuse.',actions='A')
    add(114,'Vektor drehen~Rotating a vector',
        f'u = ({x} | 1). Eine Drehung um 90° gegen den Uhrzeigersinn ergibt v = [1]. Dabei ist u · v = [2].~u = ({x} | 1). A 90° counterclockwise rotation gives v = [1]. Then u · v = [2].',
        f'(a | b) → (−b | a). {x} · (−1) + 1 · {x} = 0.',
        'Richtung und Skalarprodukt korrekt.~Both direction and dot product.',[1,2],options=[[f'(1 | −{x})',f'(−1 | {x})',f'(1 | {x})'],[f'{x}',f'−{x}','0']],actions='BC')
    area=x*h*sin(radians(be))/2
    distance=sqrt(x*x+h*h-2*x*h*cos(radians(be)))
    add(124,'Grundstück~Plot of land',
        f'Zwei Seiten eines Grundstücks sind {x} m und {h} m lang. Sie schließen {be}° ein. Bestimmen Sie die dritte Seite und die Fläche des Dreiecks.~Two sides of a triangular plot measure {x} m and {h} m with included angle {be}°. Find the third side and area.',
        f'c² = {x}² + {h}² − 2 · {x} · {h} · cos({be}°). A = {x} · {h} · sin({be}°) / 2.',
        'Beide Formeln, Länge und Fläche mit passenden Einheiten.~Both formulas, length and area with correct units.',[distance,area],unit='m / m²')
    add(125,'Normalenrichtung~Unit normal',
        f'Ein Weg verläuft in Richtung ({x} | 4). Berechnen Sie einen dazu senkrechten Einheitsvektor mit positiver y-Komponente.~A route runs in direction ({x} | 4). Compute a perpendicular unit vector with positive y component.',
        f'n = (−4 | {x}) / √{16+x*x}. n · ({x} | 4) = 0. |n| = 1.',
        'Senkrecht, Länge 1 und verlangtes Vorzeichen.~Perpendicular, unit length and requested sign.',[-4/hypot(x,4),x/hypot(x,4)])
    add(131,'Zusatz · Gaußsche Ebene~Extension · Complex plane',
        f'z = {x} + 2i und w = 1 + i. Berechnen Sie z · w und zeichnen Sie das Ergebnis in die Gaußsche Ebene.~z = {x} + 2i and w = 1 + i. Multiply them and plot the product on the complex plane.',
        f'({x} + 2i)(1 + i) = {x} + {x+2}i + 2i² = {x-2} + {x+2}i.',
        'i² = −1 anwenden, Realteil waagrecht und Imaginärteil senkrecht.~Use i² = −1, real part horizontal and imaginary part vertical.',
        view=grid(-2,8,-1,9,solution=[[(x-2,x+2)]],axes=('Re','Im')),actions='BC')
    add(133,'Zusatz · Materialbedarf~Extension · Materials',
        f'Pro Set A braucht man 2 rote und 1 blaue Karte, pro Set B 1 rote und 3 blaue. Stellen Sie die Bedarfsmatrix mit Zeilen rot, blau auf und multiplizieren Sie mit ({x} | 6) als Spaltenvektor. Geben Sie die beiden Gesamtmengen ein.~Kit A uses 2 red and 1 blue card. Kit B uses 1 red and 3 blue. Form a matrix with rows red, blue and multiply it by column ({x} | 6). Enter both totals.',
        f'[[2, 1], [1, 3]] · ({x} | 6)ᵀ = ({2*x+6} | {x+18})ᵀ.',
        'Matrix mit richtiger Orientierung und Mengen rot, blau.~Matrix in the right orientation and totals for red, blue.',[2*x+6,x+18],places=0,actions='AB')
    sets(book,d)


def sets(book,d):
    # Region labels use bit 0 for A, bit 1 for B, bit 2 for C.
    add=book.add
    regions=['∅','A','B','A,B','C','A,C','B,C','A,B,C']
    members=([1,4,3,7],[2,5,0,6],[4,2,7,5],[0,6,3,1])[d]
    given='   /   '.join(f'{i+1} → {regions[v]}' for i,v in enumerate(members))
    add(28,'Vier Anhänger~Four tags',
        f'Alle Zugehörigkeiten sind angegeben. ∅ bedeutet keine.\n{given}.\nTragen Sie für die Anhänger 1 bis 4 die Nummern der Felder ein.~All memberships are given. ∅ means none.\n{given}.\nEnter the region numbers for tags 1 through 4.',
        'Nur die genannten Kreise dürfen den Anhänger enthalten. Die Mitte gehört zu allen drei Mengen.~Only the named circles may contain each tag. The centre belongs to all three.',
        'Alle vier Platzierungen müssen stimmen.~All four placements must be correct.',members,places=0,view=venn(names=[str(i)for i in range(8)]),actions='C')
    x,y,z=['ABC','BCA','ACB','CBA'][d]
    # The last two draws deliberately switch operation as swapping union operands
    # alone would repeat an identical region.
    m={c:1<<i for i,c in enumerate('ABC')}
    if d<2:
        expr=f'({x} ∪ {y}) ∖ {z}'
        mask=[i for i in range(8)if i&(m[x]|m[y]) and not i&m[z]]
        solution=f'Alle Teile von {x} oder {y} außerhalb von {z}.~All parts of {x} or {y} outside {z}.'
    else:
        expr=f'{x} ∩ ({y} ∪ {z})'
        mask=[i for i in range(8)if i&m[x] and i&(m[y]|m[z])]
        solution=f'In {x} und mindestens einer der Mengen {y}, {z}. Auch die Mitte zählt.~In {x} and at least one of {y}, {z}. Include the centre.'
    add(29,'Flächen markieren~Shading regions',
        f'Zeichnen Sie die drei Kreise ab und schraffieren Sie genau {expr}.~Copy the three circles and shade exactly {expr}.',solution,
        'Alle und nur die geforderten Teilflächen schraffieren.~Shade all and only the required regions.',view=venn(solution=mask),actions='C')
    only=m[x]
    pair=m[y]|m[z]
    add(35,'Zwei Felder~Two regions',
        f'Ordnen Sie den Feldern 1 und 2 die passenden Ausdrücke zu. Keines der beiden Felder enthält die Mitte. Beginnen Sie mit dem Feld in {x}.~Match regions 1 and 2 to expressions. Neither includes the centre. Start with the region inside {x}.',
        f'1 liegt nur in {x}. 2 liegt in {y} und {z}, außerhalb von {x}.~1 is in {x} only. 2 is in {y} and {z}, outside {x}.',
        'Beide Ausdrücke müssen den gesamten jeweiligen Bereich beschreiben.~Both expressions must describe the entire corresponding region.',[0,2],
        options=[f'{x} ∖ ({y} ∪ {z})',f'{x} ∩ {y}',f'({y} ∩ {z}) ∖ {x}',f'{y} ∪ {z}'],
        view=venn(names=['1' if i==only else '2' if i==pair else '' for i in range(8)]),actions='C')
    n,a,b,both=80+5*d,33+2*d,28,12+d
    add(74,'Zwei Abos~Two subscriptions',
        f'{n} Personen. A haben {a}, B haben {b}, beide haben {both}. Niemand hat C. Ergänzen Sie 1 (nur A), 2 (nur B), 3 (keines).~{n} people. {a} have A, {b} have B, {both} have both. Nobody has C. Fill 1 (A only), 2 (B only), 3 (neither).',
        f'1 = {a} − {both}. 2 = {b} − {both}. 3 = {n} − ({a} + {b} − {both}).',
        'Schnittmenge bei der Vereinigung nur einmal zählen. Alle drei Einträge korrekt.~Count the overlap only once in the union. All three entries required.',
        [a-both,b-both,n-a-b+both],places=0,view=venn(names=['[3]','[1]','[2]',str(both),'0','0','0','0']),actions='AB')
    de=['A und B, aber nicht C','nur B','alle drei Angebote','A und C, aber nicht B'][d]
    en=['A and B but not C','only B','all three offers','A and C but not B'][d]
    add(75,'Was bedeutet die Fläche?~What does the region mean?',
        'A = Bus, B = Bahn, C = Rad. Beschreiben Sie in einem Satz, welche Pendler durch das markierte Feld erfasst werden.~A = bus, B = train, C = bike. Describe in one sentence which commuters are in the marked region.',
        f'Es sind die Personen, die {de} nutzen. A steht für Bus, B für Bahn und C für Rad.~These commuters use {en}. A denotes bus, B train and C bike.',
        'Ein- und Ausschlüsse in Alltagssprache benennen. Eine Formel alleine reicht nicht.~State all inclusions and exclusions in everyday language. A formula alone is insufficient.',
        view=venn(shade=[[3],[2],[7],[5]][d]),actions='CD')
    add(76,'Drei Vereine~Three clubs',
        f'1   Lea ist nur in {x}.\n2   Sam ist in {x} und {y}, aber nicht in {z}.\nOrdnen Sie jeder Person die kleinste passende Region zu.~1   Lea belongs only to {x}.\n2   Sam belongs to {x} and {y} but not to {z}.\nMatch each person to the exact region.',
        f'Lea schließt {y} und {z} aus. Für Sam muss man aus {x} ∩ {y} noch {z} entfernen.~Lea excludes {y} and {z}. For Sam remove {z} from {x} ∩ {y}.',
        'Beide Personen richtig zuordnen.~Match both people correctly.',[1,3],options=[f'{y} ∖ {x}',f'{x} ∖ ({y} ∪ {z})',f'{z} ∩ {x}',f'({x} ∩ {y}) ∖ {z}'],actions='C')
