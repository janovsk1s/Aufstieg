"""Direct equation writing. Give each constraint its own row, without solving."""
from math import gcd


def prices(draw):
    middle, pct, gap = [(120,25,15),(160,15,28),(90,40,22),(250,12,35)][draw]
    total = middle * (300+pct)//100 - gap
    factor = str(1+pct/100)
    de = ['Die drei Angebote',
          f'Drei Module kosten zusammen {total} €. Modul X kostet {pct} % mehr als Y. Modul Y kostet {gap} € mehr als Z. Stelle für die Preise x, y, z die drei Gleichungen auf.',
          f'Die Summe ist bekannt. Preis y liefert den Grundwert. Zu y kommen {pct} % von y hinzu. Beim letzten Vergleich ist y um {gap} € größer als z. Die drei Gleichungen reichen aus.',
          ['Gesamtkosten','Bezugsgröße der Prozente','Preisunterschied']]
    en = ['Three quotes',
          f'Three modules cost €{total} together. X costs {pct}% more than Y. Y costs €{gap} more than Z. Write three equations for the prices x, y, z.',
          f'The total gives one constraint. Use y as the base and add {pct}% of y. The last comparison says y exceeds z by €{gap}. The three equations are sufficient.',
          ['Total cost','Base of the percentage','Price difference']]
    common = gcd(100,pct)
    matrix = [[1,1,1,total],[100//common,-(100+pct)//common,0,0],[0,1,-1,gap]]
    lines = [f'x + y + z = {total}',f'x = {factor}y',f'y = z + {gap}']
    return [total,pct,gap],matrix,lines,de,en


def vertex(draw):
    k,h,t,loss = [(2,9,5,1),(3,21,1,2),(4,18,6,3),(5,30,2,2)][draw]
    other = h-loss*(t-k)**2
    de = ['Das Profil',
          f'Ein Bogen hat das Profil f(t) = at² + bt + c. Der Scheitel ist S = ({k} | {h}). Auch P = ({t} | {other}) liegt am Bogen. Stelle drei lineare Gleichungen für a, b, c auf.',
          f'Setze die beiden Punkte in f ein. Am Scheitel ist die Tangente waagrecht. Daher gilt f′({k}) = 0. Die Ableitung 2at + b liefert die dritte Bedingung.',
          ['Höhe am Scheitel','Zweiter Punkt','Steigung am Scheitel']]
    en = ['Arch profile',
          f'An arch has profile f(t) = at² + bt + c. Its vertex is S = ({k}, {h}). P = ({t}, {other}) also lies on the arch. Write three linear equations for a, b, c.',
          f'Substitute both points into f. The tangent at the vertex is horizontal, so f′({k}) = 0. The derivative 2at + b supplies the third condition.',
          ['Height at the vertex','Second point','Slope at the vertex']]
    matrix = [[k*k,k,1,h],[t*t,t,1,other],[2*k,1,0,0]]
    def point(t,y):
        return f'{t*t}a + {t}b + c = {y}' if t!=1 else f'a + b + c = {y}'
    lines=[point(k,h),point(t,other),f'{2*k}a + b = 0']
    return [k,h,t,other],matrix,lines,de,en


def models():
    for form, build in enumerate((prices,vertex)):
        for n in range(4):
            params,key,lines,de,en=build(n)
            de.append([x.replace('.',',') for x in lines])
            en.append(lines)
            yield dict(id=f'model-13-{form}-{n}',catalogue=13,kind='open',form=form,
                       draw=n,params=params,key=key,track='model',variables=('xyz','abc')[form],
                       de=de,en=en,diagnostic={})
