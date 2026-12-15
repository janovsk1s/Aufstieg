"""Recompute fixed numerical keys independently of the files and Godot.
Indices are zero based, in prompt order. No dynamic eval, no third party packages.
"""
from fractions import Fraction
from math import (sqrt, floor, ceil, log, log10, log2, sin, cos, tan, radians, degrees,
                  asin, acos, atan, pi, e, comb, exp, prod, factorial, isclose)
from statistics import median, mean, pvariance, pstdev, NormalDist, correlation, linear_regression

def binom(n,p,k):
    return comb(n,k)*p**k*(1-p)**(n-k)
def cdf(n,p,k):
    return sum(binom(n,p,i) for i in range(k+1))
def quad(a,b,c,sgn=1):
    return (-b+sgn*sqrt(b*b-4*a*c))/(2*a)
def academy():
    a={
    'm1':[5-3.60,2.09+.7,12.40-6.75,3*10+8+5/100,1.8-1.08],
    'm2':[-6+4,-3-8,-1+5,-2+9,-18+4],
    'm3':[7+4*3,(48-6)/7,64/8*2,60/(5*8),2*(3*6+4)],
    'm4':[1/2+1/4,9*2/3,1.5/.25,1-3/8-1/4,18*5/3],
    'm5':[3/4,54*8/3,4.5/.75,450*14/6,3*7/1.4],
    'm6':[2*4+5,4-2*(-3),8+3*2.5,(-5+2)**2,6*(7-2)],
    'm7':[dict([(3,8)])[3],{48:6}[48],30/6*4,mean([10,2]),max([(0,3),(2,7),(4,5)],key=lambda p:p[1])[0]],
    'm8':[sqrt(49),(-4)**2,5**3,sqrt((-9)**2),round(216**(1/3))],
    'm9':[sqrt(6**2+8**2),sqrt(13**2-5**2),sqrt(9**2+12**2),sqrt(17**2-8**2),sqrt(25**2-24**2)],
    'm10':[100*10/40,100*(120-18)/120,100*(3+5)/(15+25),100*34/(80-12),100*18/40],
    '0':[floor(sqrt(20)),ceil(-sqrt(30)),Fraction('0.375').denominator,'Z','R'],
    '1':[floor(log10(56000)),floor(log10(.000072)),3.04*10**-3,-8300000/10**6,floor(log10(6e4*4e3))],
    '2':[2.35*100,1.2*100**2,.08*1000,72/3.6,.6*3600],
    '3':[round(18.476,2),ceil(53/8),floor(40/6.3),-floor(78.5+.5)/10,round(10/3*3,2)],
    '4':[.15*80,90/.75,100*(60/48-1),2500*8/1000,100*1.2*.8],
    '5':[abs(-2-5),12-.4,3.50+.08,-4-3,(7-5)/2],
    '6':[3*(-5),-4,5-2,(6*4**2+9*4)/(3*4),-7+2],
    '7':[3+4,2**-3,16**.75,3*4-5,25**-.5],
    '8':[log2(32),log10(.001),log(81/9,3),log2((2**4)**3),125**(1/3)],
    '9':[(19-3)/4,(5-20)/3,(22.50-5)/2.50,(-6-9)/(5-2),(75-9)/6],
    '10':[18*7,6**2*5/3,2**2*9/3,4*(10/2)**2,50*20*30/1000],
    '11':[90/60,2*42/12,3**2,460/230,34/2-12],
    '12':[(10+4)/2,(46-8*5)/(7-5),11-(18-11),(14-2*5)/(4-2),2*(19+1)/5-1],
    '13':[18-11,(8+9-11)/2,(24-4)/4,15-(19-15)-(27-15)/2,(10+6-8)/2],
    '14':[-sqrt(36),quad(1,-7,10),quad(1,4,-45),int(4**2-4*2*5>=0)*2,round(12/18,3)],
    '15':[log2(400/50),4*log(1/8,.5),round(log(1.5,1.05),2),log(1920/3000,.8),ceil(log(2,1.1))],
    '16':[sum(0<=n<=5 for n in (2,-1)),-sqrt(9),180-degrees(asin(.5)),sum(v!=1 for v in [2-1]),round(2**(1/3),3)],
    '17':[5/10,degrees(asin(5/10)),round(degrees(atan(.12)),1),12*cos(radians(60)),17*tan(radians(45))],
    '18':[3*5-1,7,6+(5-2)*1.5,next(i for i in [1,2,3] if [1,2,3,2].count(i)>1),120/8],
    '19':[(3-9)/(4-1),5-(-3)*2,(53-68)/(8-3),14-2*(26-14)/(5-2),(0-3)/(4+2)],
    '20':[1/-4,7**2,1/2**2,(-2)**3,round(100/3,1)],
    '21':[4,-3*0**2+12,2+sqrt(9),2+3,(6+2)/(5-3)**2],
    '22':[120*1.1**2,360*.5**(18/6),18+64*0,100*(sqrt(242/200)-1),round(log(.5,.85),2)],
    '23':[19+4,15/5,810*900/1000,25+12*15/3,79-20*2**2],
    '24':[18/3,12/2,len(set([4,4,-1])),112/7,-sqrt(9)],
    '25':[(17-5)/(2-1),18/2,(72-12)/(4+2),int(3!=3),quad(1,-6,9)],
    '26':[144-105,8*10-(40+2*10+.01*1000),500*1.04**2,floor(80/(9-5))+1,1210/1.1**2],
    '27':[radians(180)/pi,degrees(3*pi/2),sin(radians(210)),360/3,6*cos(radians(120))],
    '28':[2*3+1,4+4,2**2+1,7-2*1,4+30/float('inf')],
    '29':[(3**2-1**2)/(3-1),2*5,(30-50)/8,6*4,-6+2*0],
    '30':[12*1**2-2,3*(2*1+1)**2*2,2*2*(2+3)+2**2,7*(-2)*exp(0),exp(0)*(1+3*(0+2))],
    '31':[8/2,-sqrt(12/3),12/6,max((-3)**2,2**2),int(12*(-1)**2*12*1**2<0)],
    '32':[3*4-2,sqrt(4),(1-7)/(4-1),6/1,6*2],
    '33':[6/3,4/2*2**2+3,9-1**3-2*1,3*3**2+5,3*(-2)**4-3*(-2)**2],
    '34':[3*5,4**2-1**2,(0+2)*2,3**3-1**3,(4+10)/2*6],
    '35':[8-3,2*4+3*abs(-2),6**2/2-3*6,abs(1-2)+(3**2-2*3)-(1-2),4*3-5*2],
    '36':[360*.25,144/360*100,round((100/95-1)*100,1),240*60/360,27-18],
    '37':[median([9,2,4,7,3]),pvariance([2,4,6,8]),median([9,11,13,15])-median([1,3,5,7]),pstdev([3,3,7,7]),5*12-5-7-12-16],
    '38':[3/6*100,(1-.08)*100,100*22/80,100*binom(2,.5,1),100*len(range(4,21,4))/20],
    '39':[100*.6*.5,100*(3/5)*(2/4),100*binom(2,.2,1),100*.4*.25,100*(1-.8**2)],
    '40':[30*.4,100*(.91-.22),round(100*binom(10,.2,0),1),100*binom(5,.5,2),round(100*(cdf(20,.3,8)-cdf(20,.3,3)),1)],
    '41':[(58-50)/4,100*(.84-.16),80+1.5*6,100*(1-NormalDist(14,3).cdf(14)),round(120+1.645*8,2)],
    '42':[18+12-7,40-(21+17-9),14+19-26,len({1,2,4,8}-{2,3,8}),80-49],
    '43':[5+2,sqrt((-6)**2+8**2),3*4-2*1,-2*3/1,degrees(atan(3/3))],
    '44':[5*8*sin(radians(30))/2,sqrt(3**2+8**2-2*3*8*cos(radians(60))),5/sin(radians(30)),degrees(acos(.5)),round(sqrt(72-72*cos(radians(120))),2)],
    '45':[0,8/(-4)**2,sqrt(9),-4*2**3/(2*2),.25*(1-4)**2],
    '46':[3+4*4,5*2**5,(100*1.1+20)*1.1+20,(27-11)/(6-2),((80*.5+6)*.5+6)*.5+6],
    '47':[10**3,log10(4000/4),1/10**-2,sqrt(10*1000),exp(0)],
    '48':[7,-4*(-1),-6*2/2,1-5-(-12/2),(8-4)/(3-1)],
    '49':[2*5+3,10-(3*4+1),correlation([1,2,3],[9,6,3]),linear_regression([1,2,3,4],[2,5,6,9]).slope,2*(6/2)**3],
    '50':[mean([0,10]),.25*12-.75*4,pvariance([2,8]),100*(.2+.5),8-6],
    'b1':['Geldbestand',800-550,0,900+450-610,360],
    'b2':['Soll','Soll','Forderungen',420+84,'Haben'],
    '79':['Termine','Zustimmung',3,'Datenzugang','Buchungen'],
    '80':[8/40*100,9/60*100,22-14,'nein',180-65],
    '81':[40+75+35,1+2+(20+10)/60,'Quellenangabe','Anführungszeichen','Druckfassung'],
    '82':[5*60+30,330-60-45,'Messmethode','Vorjahr',6*60+20-5*60-40],
    '83':['Liquidität',900-650,300,'Berechnung',800-300],
    '84':[500*.2,800*.9*1.2,1200*.98,720/1.2*.2*.03,'Lieferverbindlichkeiten'],
    '85':[9000/5,2400/2,400+1700-550,8000-2*1600,'Rückstellung'],
    '86':[14-9,ceil(805/6),120*4-520,450/3000*100,12/4],
    '87':[2500-450-260,2110-150,3000+630,460+540,1840+430+230],
    '88':['nein',50-44,'Mängelrüge','Gewährleistung','Verzug'],
    '89':[120*15/60,84/28,'autoritär',104-5*18,'Befugnis'],
    '90':[20*5+15,18*3,2400/300,7*42-250,360/6],
    '91':['Pendelnde','Vertrieb',32/400*100,200/5,'Preis'],
    '92':[1100/1.1,-800+945/1.05,-1200+1331/1.1**2,36000/90000*100,'Fremdkapital']
    }
    return {f'ac/{k}/{i}':v for k,answers in a.items() for i,v in enumerate(answers)}

def same(actual,want):
    if isinstance(want,(int,float)):
        try:return isclose(float(str(actual).replace(',','.').replace('−','-')),want,abs_tol=1e-8,rel_tol=0)
        except (ValueError,TypeError):return False
    return str(actual).strip().lower()==str(want).strip().lower()

def compare(rows,oracle):
    for k,w in oracle.items():
        key=rows[k]['key']
        if rows[k]['options'] is not None:key=rows[k]['options'][key]
        if isinstance(w,list):
            if w!=key:yield k,w,key
        elif not any(same(v,w) for v in (key if isinstance(key,list) else [key])):
            yield k,w,key
def language():
    # Solved from the prompts with the shipped answers hidden. One acceptable
    # response per slot. This does not claim uniqueness or cover every synonym.
    a={
    'd1':'hat|Morgen bringen wir|zurück|fährt|hat Lea',
    'd2':'dem Kind|dem|Genitiv|die Leiterin|den',
    '51':'voraussichtlich|sofern|Untergrenze|vielleicht|Vorstand',
    '52':'Was|Wer|Spiegeln|Bis wann|Wie',
    '53':'befragten Vereinsmitgliedern|nein|ganz|Stichprobengröße|Unterschied',
    '54':'Laut Monatsbericht|Wertung|Teilnahmen|vermutet|stieg',
    '55':'erhalten|Sie|Ihnen|bald|Ihr',
    '56':'unser|Entscheidungsträger|Kündigungsfrist|Nachbarn|endlich',
    '57':'weil|Beleg|allerdings|Maßstab|andererseits',
    '58':'Rückschritt|rhetorische|aktuelle Umstellung|einfacher schwerer|überall',
    '59':'Bezug|seien|Einzelfall|bitte|geehrte',
    '60':'Anrede|wir|Appell|ihr|heute morgen',
    '61':'Anapher|Lauffeuer|wie|Ellipse|2',
    '62':'nein|klopft|doch|vielleicht|Gegenbeleg',
    '63':'möglich|erfreulicherweise|bei Bedarf|Präsens|alle',
    '64':'Kosten|beurteilen|Maßnahmen|letzten Absatz|abschließend',
    '65':[270-248,405-398,300-45-30,683-660,210*600/(600+300)],
    '66':'ganz|Fundstelle|Dringlichkeit|Laut|Präzisierung',
    'e1':'because|if|example|with|on',
    'e2':'from|by|points|fell|evening students',
    '67':'peak|stay|on|season|economy',
    '68':'door|per|change|availability|to',
    '69':'audience|rate|out|orders|same',
    '70':'to|out|person|into|of',
    '71':'chain|on|but|lead|case',
    '72':'revenue|for|owner|even|with',
    '73':'used|would|of|to|back',
    '74':'on|club members|caused|viral|everyone',
    '75':'use|on|number of uses|into|fewer',
    '76':'from|on|answered|will|missed calls',
    '77':['compare','to','hand',240-2*60-45,'up'],
    '78':'by|point|if|example|does',
    'g0':'habe|sei|absagen müssen|sei|habe geprüft',
    'g1':'hätten|seien|würden|kämen|sei',
    'g2':'hätte|wären|hätte|hätte|wäre',
    'g3':'werden|müssen|musste|geprüft werden müssen|worden',
    'g4':'dem|deren|denen|den|dessen',
    'g5':'Worauf|Mit wem|damit|über|Wofür',
    'g6':'neuer|gutem|kurzen|hohen|klaren',
    'g7':'ob|abfährt|gewartet hat|was|kommen kann',
    'g8':'als auch|noch|sondern auch|sie prüft sowohl|oder',
    'g9':'Obwohl|buchen|knapp ist|aber|waren',
    'g10':'hatte|war|habe|prüfen|waren',
    'g11':'warten|wurde|arbeitet|gesperrte|eintrafen',
    'g12':'weil|Obwohl|Mira|zu senken|abreiste',
    'g13':'um|damit|müssen|einzusparen|Ziel',
    'g14':'um|2|sagen|den|1',
    'g15':'2|warten|Nachbarin|Apposition|1',
    'v1':'lasa|kaķis|mēs|2|izskrēja',
    'v2':'māsai|kolēģi|draudzenes|Liepājā|kaimiņiem',
    'l0':'pienāca|silts|jo|steidzās|kur',
    'l1':'2|zvanīja|pa|kavēsies|1',
    'l2':'grāmatu|2|kāpjot|Māra|uzdevumu',
    'l3':'manuprāt|0|2|0|tavuprāt',
    'l4':'Anna|2|dārgie|0|cienījamie viesi',
    'l5':'Anna|bet arī|ne|tā arī|1',
    'l6':'grāmata|Studentam|dokumenti|jāparaksta|vēstules',
    'l7':'tiltam|drauga|kolēģiem|kartēm|stacijas',
    'l8':'lietus|vētras|remontdarbu|spēcīga vēja dēļ|0',
    'l9':'veco|jaunajai|apaļo|garajos|senajiem',
    'l10':'kurai|kuri|kuru|kurām|kurā',
    'l11':'Iedama pa ielu|Iedami|Skriedamas|Nesdams|lasīdama',
    'l12':'zīmēšana|lasīšanai|nešana|plānošanu|mācīšanās',
    'l13':'uzmanīgi|rūpīgi|precīza|klusi|skaidri',
    'l14':'lasītu|mācītos|varētu|ietu|rīkotos',
    'l15':'strādājot|uzlabojoties|esot|lasot|augot',
    'l16':'varbūt|var būt|kaut kas|pagaidām|tikko',
    'l17':'auksts|augsts|labs|darbs|garšīga',
    'l18':'man|mani|manis|tevi|viņai',
    'l19':'visātrākais|visīsāko|visjaunākajai|vissiltākā|vislabākajiem'
    }
    return {f'ac/{k}/{i}':v for k,answers in a.items() for i,v in enumerate(answers if isinstance(answers,list) else answers.split('|'))}

def gates():
    # Keyed to the actual position within each gate pool. Missing slots are MC.
    m=[
      [2+3*4,4/(2-1),floor((9-3)/(3-2))+1,(22-7)/2.5,3+ceil(1/60)*2,(37-49)/4,quad(1,-2,-3),8*20-60-2*20-.0005*20**3],
      [2.5*1000,4.2*1000-800,None,floor(log10(.00072)),10000/250],
      [80*.75,48/.8,100*.9**2,15/3000*1000],
      [(36-3*10)/2,(26-2*8)/2,(42-8)/2,int(2!=2)],
      [10/2,36/9,2*sqrt(49),3**2*8/3,2**2],
      [quad(1,2,-48),sqrt(81)-1,quad(1,-6,0),3,quad(1,2,-24),quad(1,-3,-4)],
      [degrees(atan(1)),12*sin(radians(30)),None,round(degrees(atan(.1)),1)],
      [100*(60/50-1),None,100*.9**2,20+80*.5**2],
      [log2(40/5),log(.125,.5),None,log(.512,.8)],
      [None,20+15,2*pi/(pi/6),sin(3*pi/2)],
      [(28-10)/(5-2),2*4,(5-7)/4,-3/3],
      [8/2,0**2+7,None,2,1-2*3,12/6],
      [30+3*4,mean([2,6])*4,3**2,12-5,2**3+2*2+5,0+2,3*4-2*5],
      [median([4,17,7,6,5]),mean([6,8,8,14]),18/120*100,45/180*360,median([10,12,14,20])-median([2,4,6,8])],
      [100*3/5*2/4,100*.9**2,None,60/6,100*2*3/5*2/4],
      [100*(1-.2**2),None,50*.04,100*(1-cdf(4,.5,2))],
      [NormalDist(500,1).cdf(500)*100,100-90,(56-50)/2,(100-90)/2],
      [18+12-5,40-23-20+9,15-8,42-12],
      [sqrt(3**2+4**2),None,None,3/sqrt(3**2+4**2)],
      [None,sqrt(128-128*cos(pi/3)),5/sin(pi/6),6*8*sin(pi/6)/2],
      [None,2*(10-2*2)**2,2+2,4-1/4],
      [12+3*5,3*2**4,sum(range(10,19,2)),80*.75**2],
      [8+4*log2(8),10**3,log2(4),5-2,10*log10(100)],
      [None,None,(14-2)/2**2,6/2],
      [6+2*8],
      [.25*8,None,1-.2-.3,pvariance([0,10])],
      [None,None,min(-.8,.1,-1.2),floor(-sqrt(12))],
      [round(49,-1)*round(21,-1),floor(1467.5+.5)/100,round(27.946,1),round(1.275*8,2)],
      [5+3,abs(47.5-50),None,abs(-10+7)],
      [16**.5,None,27**(2/3)],
      [(9+7+8)/2,55+65-90,14-9,(9+11-12)/2],
      [None,None,None,len({asin(.5),pi-asin(.5)})],
      [4*6/8,None,sqrt(9),3*8/4],
      [None,None,sqrt(4)+2,2+2]]
    b=[
      [10*(7-4),200-20*3,100*(10-6)/10],
      [6*4+10,(50-10)/8,(8-5)*3,18*5+25],[],
      [None,120/8,12/200*100,900/30],[None,None,12-2*5],
      [2000-420,1800+360,None,2400+570],[],
      [50*1.2,144/1.2,90-90/1.2],
      [2400/4,3000-3*500,(1100-100)/5,800/2],
      [300*2/3,600/6*3],[12-7,80-62],
      [1200/60,.15*400,160*6/8,6000*120/300],
      [None,None,None,100*(30000-12000)/30000],[6000/1500],[],
      [None,None,None,8*25+60]]
    other={'de10.0':270-248,'de10.1':(90-20)/2,'de10.2':522-495,'de10.3':520-495,
           'en1.3':500/200,'en2.3':(108+12)/2,'en3.0':50/1000*100,'en3.3':24/600*100,
           'en5.3':(40*12+80)/40,'en8.3':8*150,'en10.3':100*(40/100-60/200)}
    return {**{f'gate/{prefix}{i}.{k}':v for prefix,sets in [('ma',m),('bw',b)]
               for i,group in enumerate(sets) for k,v in enumerate(group) if v is not None},
            **{'gate/'+k:v for k,v in other.items()}}

def extended():
    line=linear_regression([1,2,3,4],[4,5,9,10])
    transfer=[(57-30)/(5-2),2.4e6/1000,180/1.2,3*26-60,sqrt(5/.2),quad(1,-3,-4),6*tan(pi/4),
              1000*.9**3,round(log(2,1.25),2),15+4*sin(5*pi/6),3+2*2,12/2,10+12*2+3*4,
              (6*5+3*10+20)/10,100*comb(3,2)/comb(5,2),100*binom(4,.6,3),35+2*5,
              60-32-24+9,sqrt((8+4)**2+(2-7)**2),sqrt(2*100/3*(1-cos(radians(120)))),
              14*24-12*22,5*2**5,exp(log(2)+log(15)),(10-2-2*2)/4*9+2*3+2,
              line.slope*3.5+line.intercept,.3*2+.3*7,-round(sqrt(8)),floor(234*375/100+.5)/100,
              abs(2.25+5.25),64**(2/3),34-3*(112-34*3)/(2*2+6-3*3),round(log(50/150,.8),2),sqrt(4*9),2*3+1]
    follow={1:-.00072*1000,2:2*.00025*1000,3:8*128-8*127.5,4:18/.006,7:80*16**(-.75),8:5*2+2,
        10:(4/3*27)/(8*9/3),11:36/(1.2**2),13:(9+9-12)/2,15:floor(log(.5,.8))+1,16:2*2,
        17:1.2/.05,19:49-2*(37-49)/4,21:2+sqrt(9/4),22:25+75*.5,23:round(172.8*1.2),24:3/1,
        25:sum(0<=x<=2 for x in (-1,3)),26:1000*(1.03**2-1),28:2+2,29:-2*2,30:3**3+6*3**2,
        31:3*4-12*2+10,32:5+4**2+4,33:6+2**4-2**2,34:sum(2*t*.5 for t in (0,.5,1,1.5)),
        35:4*3+5*2,37:60-2,38:round(14/60*100,1),39:100*2*.6*.4,40:round(100*(cdf(40,.8,35)-cdf(40,.8,29)),1),
        41:round((28-12)/2/NormalDist().inv_cdf(.95),2),42:80-42-30+12,43:-4/5,44:180-30,
        45:5/2**4,47:round(exp(2),2),48:4-2-6/2,49:3*2**4,79:10*25+60-300,81:1+2+75/60,
        85:4000-4000/5,86:100*(6000*120/300+1600)/8000,87:2400-480,90:7*18+25,91:30*22-900}
    out={f'mission/ma{i}/transfer':v for i,v in enumerate(transfer)}
    out.update({f"practice/{'bw' if i>=79 else 'ma'}-{i}/1":v for i,v in follow.items()})
    return out

def desk():
    line=linear_regression([1,2,3,4,5],[7,12,12,21,23])
    def hits(*xs):return [i for i,x in enumerate(xs) if x]
    first=200*1.05+10
    second=first*1.05+10
    result={
      'open':[floor((84-48)/(1.5-.9))+1,round(100*cdf(16,.12,2),1),floor(log(1/3,.86))+1,
              line.intercept+6*line.slope,-20/(2*(-.5))],
      'short':[100*1.2*.8,(7-16)/(8-2),sqrt(5**2+12**2),4*6-6**2/2,.5*2+.2*4],
      'plot':[[6,2+3*(6-2)/2],[(10-2)/2,4+2],[3+4,6-3],[6/2,-3**2+6*3],[mean([2,4,9]),mean([1,5,6])]],
      'pick':[hits(*(t==2 for t in (60/120,120-60,120*60,120/60,60+120))),
              hits(False,(42-12)/5==6,False,False,False),
              hits(*(v==1-2 for v in [-2,3,1,-2,-1])), # product derivative at t=0 discriminates
              hits(2*9==18,9==18,False,False,False), # only I and II have both double roots
              hits(*(isclose(radians(120),v) for v in [pi/3,3*pi/4,2*pi/3,4*pi/3,3*pi/2]))],
      'two':[hits(800*.85==680,680*.15==120,680*.85==560,680*.85==578,680*.85==400),
             # Negative derivative gives strict descent, vertical shifts and curvature unrestricted.
             hits(False,True,False,False,True),
             hits(64-20==64,100-64-38+20==20,64+38-40==62,64+38-20==82,38-20==38),
             hits(first==220,second-first==first-200,second==241,first==210,second==240),
             hits(120==3,2*60==120,2*80-120==400,5-3==2,2*40==120)],
      'gaps':[[[1,4,2].index((516-500)/8),[50,68,95].index(50)],
              [[.1,3,27].index(30*.1),[1-.9**30,.1**30,.9**30].index(binom(30,.1,0))],
              [[3,81,9/4].index(sqrt(9)),[4,2,.5].index(sqrt(4))],
              [[33,21,16].index(3*4+2*2+5),[16,21,14].index(3*4+2*2)],
              [[4/9,3/10,3/9].index(3/9),[4/25,2/15,1/3].index(4*3/(10*9))]],
      'pair':[[[12,4,2*exp(-4),-2*exp(-4)].index(v) for v in [3*2**2,-2*exp(-4)]],
              [2,0], # complement of <=1 and <=1 respectively
              [[500*1.15,500*.85,515,485].index(v) for v in [500-15,500*(1-.15)]],
              [[2*3*4,3**2*4,3**2*4/3,4*3**3/3].index(v) for v in [36,12]],
              [2,3]]} # zero derivative, then f(2)=5
    return {f'math/{kind}-{i}':v for kind,values in result.items() for i,v in enumerate(values,1)}

def checks():
    a={
       'ma_rate':[(15-51)/9,(162-138)/4,(-10+1)/3,(36-4)/4,(62-62)/3,(15-22.5)/1.5],
       'ma_base':[136/.85,100*(40/32-1),1000*45/7500,100*(40+20)/100,(76-16)/.75*.25,100*225/750],
       'ma_cross':[(18-6)/(4-3),(96-24)/(5+3),16/(16-12),quad(1,-6,5),floor(13/(4-2))+1,3],
       'ma_branch':[60*.3,100*(1-comb(3,2)/comb(6,2)),20*.6+.8*40,.75*8+.25*16,80+20*.7,40*.9+60*.2],
       'bw_inventory':[26*6+30,(272-32)/48,84-18-32-22,140-36-11,4800/600,ceil((135+20-47)/30)],
       'bw_campaign':[360/24,18*13-270,32/400*100,42-30,80-9-27,420/15],
       'bw_margin':[42-14-9-2,2100/6000*100,18/6,50*(19-14)-100,720/(8-5),360/120+6],
       'bw_period':[1200/12*3,960/8*5,14400/6/2,700*.6,280+920-450,800-320],
       'judge_terms':[floor(129/18)+1,4*14+12,90+300*.15,9+3*6+(ceil(.2)+ceil(2.3))*2,72-60,8*(23-21)],
       'judge_evidence':[24/800*100,100*(6/200-5/500),100*(12/40-30/200),median([8,10,14,88]),1+3,100*(50-30)/(50+50)],
       'judge_plan':[10+max(35,20)+10,90-17*4-4*3-5,18-12,60-24-8,6-1-2,5-1],
       'judge_risk':[(12*3+36)/4,2/20*100,.6*60-.4*30,10-6,45-36,60-45]}
    return {f'check/{k}_{i:02}':v for k,answers in a.items() for i,v in enumerate(answers,1)}

def check_words():
    a={
        'de_report':'sei|habe|könne|werde|liege|dürfe',
        'de_analysis':'Wieder|schluckt|wir|wohl|Bezahlt|nur',
        'de_task':'Vergleichen|Begründen|Analysieren|Erörtern|Bewerten|Appellieren',
        'de_edit':'Ihnen|deren|ob|dem|Ihre|Als',
        'en_negotiate':'the room is available|moving|what you mean|were|have misunderstood|to confirm',
        'en_chart':'rose|by|accounted|remained|than|peaked',
        'en_source':'residents|caused|might|sponsor|expects|median',
        'en_conditions':'unless|arrives|Despite|had left|provided|whether',
        'lv_relative':'kura|kuriem|kurām|kurā|kuru|kuras',
        'lv_agreement':'salīdzinādama|pētīdami|tulkodams|šķērsodamas|braukdama|rakstīdams',
        'lv_report':'pieaugot|gatavojoties|pietiekot|mainoties|saņemot|notiekot',
        'lv_clause':'lapaspusi|teātra|maršrutu|vēstuli|cenu|ziņām',
    }
    return {f'check/{k}_{i:02}':v for k,answers in a.items() for i,v in enumerate(answers.split('|'),1)}

def choices(rows):
    # For single-number responses extract the numeric value of the marked option.
    # For statements s(n) is the independent choice in lexical (not game) order.
    def s(i):return ('semantic',i)
    ma=[
      [s(2 if 5+.7*12<1+1.2*12 else 0),4/.5,floor(12/(6-4))+1,floor(80/(10-6))+1],
      [3000-80*35,2*1.5*400,(100/10)**2,2.5*60/1000],
      [100*.8*.9,round(10/60*100,1),100*(50/40-1),3600/1.2],
      [s(0 if 30*12+20*7==500 else 1),(380-40*7)/5,(40-14*2)/2,(132-24*4)/3],
      [s(2 if 2**2==4 else 0),2000/10**2,36/4,s(2 if isclose(sqrt(2)**2*.5,1) else 0)],
      [s(1 if 4*6==24 and 4+6==10 else 0),quad(1,3,-40),s(0),quad(1,3,-54)],
      [round(degrees(atan(.1)),1),10*sin(pi/6),8*cos(pi/3),round(degrees(atan(6/8)),1)],
      [200*1.1**2,144*1.2,s(0),500*.8**2],
      [floor(log(3,1.5))+1,s(2 if ceil(log(50/20,1.3))==4 else 0),log(.125,.5),floor(log2(160/40))+1],
      [12+10,12-10,s(0),8*sin(1.5*pi)],
      [s(1 if (21-12)/.5==18 else 2),(3**2-1**2)/2,(60-80)/4,4*4],
      [12/2,min(20/2,8),s(2),min(18/2,7)],
      [5+3-2,3**2,4*(-3),60-4*mean([2,6])],
      [median([2,3,4,6,45]),median([2,3,4,8,10,21]),7/20*100,median([90,85,100,95,950])],
      [2/4*100,2*3*2/20*100,100*.25**2,100*4/6*3/5],
      [100*(1-.9**4),100*binom(4,.1,1),20*.85,100*binom(3,.2,1)],
      [(100-68)/2,100-84.13,s(2),(100-95.45)/2],
      [23+16-7,23+16-14,19+14-28,28+16-18],
      [sqrt(9+16),sqrt((6-3)**2+4**2),degrees(acos((-2+2)/5)),sqrt(6**2+8**2)],
      [sqrt(200-200*cos(pi/3)),sqrt(25+64-80*.5),5/sin(pi/6),round(sqrt(72-72*cos(2*pi/3)),2)],
      [(20-4)*(12-4)*2,s(1 if 12-14<0 else 0),2*2,(3+2)**3],
      [14+3*9,sum(range(14,24,3)),72-4,6*3**3],
      [10*log10(100),10**(30/10),exp(0),10**(4-2)],
      [s(1),-4/(2**2),s(1),(15-1-2*3)/4],
      [s(0),s(0 if 2.5*24-20==40 else 1),s(2),s(2 if 100>80 and .4*100+3==43 else 1)],
      [.2*5+.1*10-2,.7+.2,pvariance([1,5]),.2*15],
      [min(-1.5,-sqrt(2),-1.4),s(0 if sqrt(9).is_integer() else 1),s(0),s(2 if -3<-sqrt(5)<-2 else 1)],
      [round(19*4.9,-2),.145*30,ceil(62/9),floor(85*15/10+.5)/100],
      [abs(3+4),-6-2,-4-2,.8+1.5],
      [sqrt(81),s(1 if isclose(27**(-2/3),1/9) else 0),s(0 if 2**(3-5)==.25 else 1),s(1 if 16**(-.75)==.125 else 2)],
      [(17+15+20)/2,(17+20-15)/2,s(2),2*(33-1)/4],
      [s(2),next(x for x in range(5) if x**3+x==10),s(1 if isclose(cos(1.5*pi),0,abs_tol=1e-10) else 0),s(0)],
      [s(2),s(2 if 24/-3==-8 else 1),s(1),s(1 if 1/3**2==1/9 else 2)],
      [s(1),2+.5*(5-5),s(2),min(2*4+1,13-4)]]
    best=lambda qty:max((60,80,120),key=lambda q:(min(q,qty)*3,600-4*q+min(q,qty)*7))
    bw=[
      [best(80),best(100),s(0 if (12*(8-5),300-100+96)==(36,296) else 1),s(1 if (24*(10-6),420-180+240)==(96,480) else 0)],
      [8*4+10,5*6+10,2*(3+1),12*5+18],
      [s(1),s(0),s(0),s(2)],
      [s(1 if 18>12 else 0),s(0 if 12*12-90>6*18-90 else 2),s(2 if 300/30<180/15 else 1),s(0 if 210/14<360/18 else 2)],
      [s(1),s(0),s(1),s(0)],
      [2400-460,3000-2400-510,900+180,s(1 if (480-90,480+110)==(390,590) else 2)],
      [s(2),s(2),s(2),s(0)],
      [120/1.2,s(1 if 360/1.2==300 else 0),240-240/1.2,s(2 if 660/1.2==550 else 1)],
      [2400/4,2400-2*2400/4,900-900/3*2,3600-3*(3600-400)/4],
      [600*3/6,s(0 if 600*3/6==300 else 1),480*3/4,1200*8/12],
      [s(2 if 40-25==15 else 0),s(2 if 10*15-180==-30 else 1),(8-5)*50-90,s(0 if 540-310-260==-30 else 2)],
      [900/3000*200,900/300*12,500/250*4*3,1800/150*35],
      [s(1 if 16000+24000+10000==50000 else 0),16000/50000*100,s(2),round(100*(18000+12000)/(60000+12000),1)],
      [s(1 if 6000/2000<4800/1200 else 0),s(0 if 4800/1200<6000/(2000-800) else 1),3000/(900-300),s(0 if 5000<7000<=5000+2500 else 1)],
      [s(2),s(2),s(1),s(2)],
      [max(2+3,2),s(2 if 4+3>6 else 0),max(3+2,4),max(2+3,4)+1],
      [s(2),s(1 if (50-30)/50==.4 else 0),s(0),s(1 if 12/200<9/100 else 0)],
      [s(0),s(2 if 300-340==-40 else 1),s(1),s(2 if (70*5-380,380/5)==(-30,76) else 0)],
      [s(1),s(0),s(2 if divmod(40+85+35,60)==(2,40) else 1),s(2)]]
    import re
    def number(o):
        m=re.search(r'[−-]?\d+(?:[. ]\d{3})*(?:,\d+)?',o)
        if not m:return float('nan')
        return float(m[0].replace('−','-').replace('.','').replace(' ','').replace(',','.'))
    out={}
    for area,data in [('ma',ma),('bw',bw)]:
        for i,answers in enumerate(data):
            for part,v in zip(('intro','guide','review','alt'),answers,strict=True):
                key=f'mission/{area}{i}/{part}'
                opts=sorted(rows[key]['options'])
                if isinstance(v,tuple):out[key]=opts[v[1]]
                else:
                    matches=[o for o in opts if isclose(number(o),v,abs_tol=1e-8)]
                    if len(matches)!=1:raise ValueError((key,v,opts))
                    out[key]=matches[0]
    return out

# Independently solved against alphabetically sorted options, without key positions.
# Grouped by source order. The review ledger also protects option text and order.
PICKS={
    "mission de": "1102 2002 2102 2010 1121 2002 2212 1021 2210 2121 1210 0102",
    "mission en": "2112 1101 2012 0221 0021 1020 0001 0012 1101 2010 1122 1201",
    "gate ma": "2111 1101 2020 1212 1220 2101 0122 22",
    "gate bw": "2201 1220 2211 2020 0102 1021 0220 2202 2222 211",
    "gate de": "0011 0001 1120 0112 0212 0210 1100 1020 1122 1200 2010 1220",
    "gate en": "1012 1211 1200 1020 2020 1200 2112 0102 1110 2012 1",
    "reason ma": "100101 120012 101110 002002",
    "reason bw": "222220 110201 100112 210111",
    "reason de": "212012 011122 111012 101111",
    "reason en": "212012 210121 101100 220021",
    "reason lv": "220222 110002 002122 201101",
    "reason judgement": "110221 110122 021202 212122",
    "press de": "212 010 212 202 100 011 011 020 001 000 112 201 100 022 010 201 011 020",
    "call en": "10 12 21 11 21 00 12 12 11 00 22 20",
    "post de": "210 210 012 122 122 120",
    "post en": "111 111 110 110 022 120",
    "decision judgement": "2111 2120 2102 0111 0100 2211",
    "field judgement": "212 002 101 202 022"
}

def choice_review(rows):
    out={}
    for family,codes in PICKS.items():
        p,a=family.split()
        sel=[r for r in rows.values() if r['options'] and r['id'].startswith(p+'/') and r['subject']==a]
        for r,i in zip(sel,codes.replace(' ',''),strict=True):
            out[r['id']]=sorted(r['options'])[int(i)]
    return out

def edits():
    groups={
'dp_report':"""Mira erklärt, sie habe die Unterlagen gestern geordnet.
Amir berichtet, er sei am Freitag in Linz angekommen.
Die Leiterin sagte, der Kurs habe im Jänner begonnen.
Pia betont, sie habe den Betrieb zweimal angerufen.
Der Obmann meldet, die Sitzung sei auf Montag verschoben worden.
Lukas bestätigt, die Führung sei wegen des Regens ausgefallen.
Die Zeugin erklärt, sie habe die Sitzung früher verlassen müssen.""",
'dp_substitute':"""Die Gäste sagen, sie hätten noch eine Frage.
Die Teams erklären, sie könnten den Raum teilen.
Die Lehrlinge sagen, sie würden am Freitag länger arbeiten.
Beide berichten, sie nähmen den ersten Zug.
Die Zeugen sagen, sie hätten den Bus noch gesehen.
Die Händler sagen, sie kämen nur am Samstag zum Markt.
Beide erklären, sie würden den Antrag im März einreichen.""",
'dp_counterfactual':"""Wenn Lea den Bus erreicht hätte, wäre sie pünktlich angekommen.
Wenn der Zug später abgefahren wäre, hätten wir den Termin verpasst.
Wenn ich den Plan gekannt hätte, hätte ich den Fehler erklären können.
Wenn Nora die Karte verloren hätte, hätte sie zu Fuß gehen müssen.
Wenn Oskar die Datei hätte retten können, wäre der Entwurf erhalten geblieben.
Wir hätten die Ausstellung besuchen können, wenn der Zug pünktlich gewesen wäre.
Das Fest wäre ausgefallen, wenn die Gruppe den Saal nicht hätte nutzen dürfen.""",
'dp_passive':"""Der Bericht muss vor der Sitzung überarbeitet werden.
Die Fotos dürfen erst ab Montag gezeigt werden.
Das Tor konnte am Abend geschlossen werden.
Wir warten, weil die Liste noch geprüft werden muss.
Den Gästen kann am Eingang geholfen werden.
Der Antrag und der Beleg sollen nächste Woche zurückgeschickt werden.
Lena weiß, dass die Akten vorerst nicht geöffnet werden dürfen.""",
'dp_relative':"""Ich spreche mit dem Techniker, den die Schule empfohlen hat.
Wir begrüßen die Gäste, denen unser Team die Werkstatt zeigt.
Ich besuche den Betrieb, dessen Lehrling den Wettbewerb gewonnen hat.
Wir suchen zwei Archive, in denen alte Fotos lagern.
Ich treffe die Autorin, deren zweites Buch ich gerade lese.
Wir laden die Musikerin, mit der wir gestern geprobt haben, ein.
Die Stadt fördert zwei Projekte, deren Ziele einander ergänzen.""",
'dp_prepositions':"""Wir warten darauf.
Worum bittet der Verein?
Das Büro rechnet mit einem raschen Rückruf.
Mit wem spricht Mira?
Die Jugendlichen setzen sich dafür ein.
Woran zweifeln wir?
Auf wen verlässt sich das Team?""",
'dp_endings':"""Die Studie enthält aktuelles statistisches Material.
Das Team prüft die neuen technischen Unterlagen.
Der erfahrene technische Zeichner prüft den Plan.
Die Küche kocht mit frischem österreichischem Gemüse.
Die Auswertung aktueller regionaler Daten dauert eine Woche.
Der Verein sammelt das gut erhaltene technische Gerät.
Das Studio arbeitet mit neuer digitaler Technik.""",
'dp_questions':"""Nora fragt, wann der Kurs beginnt.
Emil möchte wissen, ob die Probe heute stattfindet.
Die Klasse fragt, weshalb sich der Beginn verschoben hat.
Der Lehrling fragt, bis wann das Formular eingereicht werden muss.
Ana möchte wissen, ob der Lesesaal offen bleibt, wenn die Bibliothek früher schließt.
Paul fragt, wer den Raum kennt, in dem die Gruppe probt.
Die Gäste fragen, ob die neuen Pläne schon veröffentlicht worden sind.""",
'ds_parallel':"""Das Stipendium deckt sowohl die Kurskosten als auch die Fahrtkosten.
Die Betriebsrätin sprach nicht nur mit den Lehrlingen, sondern auch mit den Ausbilderinnen.
Die Auskunft enthält weder eine Frist noch eine Begründung.
Wir können die Belege entweder im Original abgeben oder digital übermitteln.
Die Prüferin hat nicht nur die Unterlagen gesichtet, sondern auch einen Widerspruch entdeckt.
Die Stadt gewährt den Betrieben weder einen Zuschuss noch ein Darlehen.
Der Beirat hat sowohl dem Entwurf zugestimmt als auch auf einer schriftlichen Begründung bestanden.""",
'ds_konzessiv':"""Obwohl die Frist knapp war, legte die Redaktion den Entwurf vor.
Die Strompreise sind gesunken, trotzdem bleibt die Rechnung hoch.
Obgleich die Finanzierung offen war, stimmte der Ausschuss zu.
Die Bahnstrecke war gesperrt, dennoch hat die Delegation Graz pünktlich erreicht.
Noch zwei Belege fehlten, gleichwohl wurde die Rückzahlung freigegeben.
Obgleich alle Unterlagen vorlagen, musste die Sitzung verschoben werden.
Die Besucherin fand den Eingang, obwohl die Wegbeschreibung lückenhaft war.""",
'ds_tempus':"""Nachdem die Kassierin die Kassa zugesperrt hatte, schrieb sie den Tagesbericht.
Als ich die Haltestelle erreichte, war der Bus bereits abgefahren.
Erst nachdem die Technikerin das Gerät geprüft hat, gibt sie es frei.
Während die Juristin den Vertrag las, prüfte der Buchhalter die Beträge.
Nachdem die Unterlagen digitalisiert worden waren, entsorgte der Verein die Papierkopien.
Bevor die Leiterin den Vertrag unterschrieb, ließ sie ihn prüfen.
Sobald die erste Lieferung eingetroffen war, setzten wir die Produktion fort.""",
'ds_partizip':"""Wir prüfen die Rechnungen, die gestern eingelangt sind.
Die Kurse, die von der Gemeinde finanziert werden, beginnen im Jänner.
Die am Projekt mitarbeitenden Nachbarinnen erhalten einen Schlüssel.
Der Ausschuss berät über den im Juni vom Architekten überarbeiteten Plan.
Wir berichten über den Entwurf, den die Jury einstimmig empfohlen hat.
Wir arbeiten mit einem vom Rechenzentrum laufend aktualisierten Programm.
Die Fahrgäste, die vor dem Gemeindeamt auf den Bus warteten, suchten Schutz vor dem Regen.""",
'ds_nominal':"""Weil die Heizung ausfiel, blieb die Bibliothek geschlossen.
Trotz des Rückgangs der Nachfrage hielt die Bäckerei die Preise stabil.
Nachdem die Behörde die Unterlagen geprüft hatte, erhielt Lea den Bescheid.
Wegen der Verschiebung des Termins durch den Lieferanten änderten wir den Dienstplan.
Wenn der Auftragnehmer die vereinbarte Frist überschreitet, informiert die Bauleitung die Gemeinde.
Nach der Ablehnung des Antrags durch den Gemeinderat zog der Verein die Pläne zurück.
Obwohl ich mich rechtzeitig angemeldet hatte, erhielt ich keinen Kursplatz.""",
'ds_zweck':"""Ich notiere die Zählerstände, um den Verbrauch vergleichen zu können.
Die Leiterin schickt den Link, damit alle Lehrlinge am Kurs teilnehmen können.
Um den ersten Bus nicht zu versäumen, stellt Lea einen Wecker.
Der Verein sammelt Spenden, damit er ein Lastenrad anschaffen kann.
Damit Berufstätige ihre Räder auch abends abholen können, verlängert die Werkstatt die Öffnungszeiten.
Ich gehe früher zur Post, um das Paket vor Dienstbeginn aufgeben zu können.
Die Leiterin verlängert die Frist, damit alle Bewerberinnen eine Korrektur vornehmen können.""",
'ds_infinitiv':"""Der Verein hat beschlossen, den Beitrag für Lehrlinge zu senken.
Die Bitte, den Betrag in zwei Raten zu zahlen, blieb unbeantwortet.
Ohne das Original vorzuzeigen, erhielt der Kunde eine Ersatzkarte.
Die Mitarbeiterin hofft, die Abrechnung bis Freitag abschließen zu können.
Er versprach, den Antrag noch heute zu prüfen, und legte den Akt auf seinen Schreibtisch.
Der Lehrling bat seine Betreuerin, das Protokoll vor der Abgabe zu lesen.
Die Vorsitzende beschloss, nach der Sitzung die Mitglieder zu informieren.""",
'ds_einschub':"""Der Bus, der zum Bahnhof fährt, hält vor dem Bezirksamt.
Frau Novak, unsere neue Kursleiterin, hat die Termine bestätigt.
Der Empfang, so erklärte die Leiterin, bleibe bis Mittag besetzt.
Wir übergaben Herrn Berger, dem Leiter des Bauamts, die Pläne.
Frau Moser, die Leiterin des Archivs, öffnete den Schrank, der bisher versperrt war, und zeigte uns die Akten.
Dem Antrag, den die Firma im Jänner gestellt hatte, fehlte eine Beilage.
Wir betraten das Kulturhaus, eine umgebaute Fabrik, und sahen uns die Ausstellung an.""",
'boundary':'Ja termiņu pārcels, mēs paspēsim sagatavot pielikumu.|Lai gan vilciens kavējās par desmit minūtēm, mēs paguvām pārsēsties.|Kamēr redaktore pārbaudīja skaitļus, es pārlasīju secinājumus.|Tā kā līgums vēl nebija parakstīts, abas puses atturējās no komentāriem.',
'inside':'Vēstule, ko nosūtīju vakar, vēl nav saņemta.|Cilvēki, kuri dzīvo ārpus Latvijas, arī var balsot.|Vieta, kur pērn notika koncerts, šogad ir tukša.|Iemesls, kāpēc autobuss kavējās, tā arī netika noskaidrots.',
'participle':'Pārbaudot datus, atradu vienu neatbilstību.|Ilze, atgriezusies no Vīnes, sāka darbu redakcijā.|Mēs pārskatījām plānu, ņemot vērā kolēģu ieteikumus.|Izlasījis abus rakstus, Jānis mainīja domas.',
'stance':'Šis pamatojums, manuprāt, nav pietiekams.|Diemžēl šis reiss ir atcelts.|Vai šī pieeja, tavuprāt, derēs arī mazākai grupai?|Rīt varbūt saņemsim atbildi.',
'address':'Kolēģi, pārbaudiet jauno grafiku!|Vai tu, Liene, vari pārņemt maiņu?|Cienījamie viesi, aicinām jūs zālē!|Paldies par atbildi, skolotāj!',
'paired':'Kursā apgūsim gan rakstīšanu, gan rediģēšanu.|Man vajadzīgs ne tikai paraksts, bet arī datums.|Par izmaiņām informēja kā pasniedzējus, tā arī studentus.|Pielikumā nebija ne tabulu, ne attēlu.',
'debitive':'pieteikums|informācija|ziņojumi|virsraksts',
'prepositions':'ceturtdienai|dalībniekiem|atļaujas|datiem',
'cause':'slimības dēļ|remontdarbu dēļ|stiprā sniega dēļ|divu kļūdu dēļ',
'definite':'jaunā|garo|mazajā|jaunajiem',
'relative':'kurai|kurus|kuru|kuras',
'agreement':'gaidīdama|iedami|runādamas|lasīdams',
'formation':'parakstīšanas|apgūšana|apstrādāšanai|vadīšanu',
'adverb':'pārliecinoši|nepārprotami|atšķirīgi|savlaicīgi',
'conditional':'pārbaudītu|piedalītos|ieteiktu|atgrieztos',
'reported':'meklējot|kavējoties|strādājot|esot',
'spelling':'joprojām|kaut gan|ikviens|pēc iespējas',
'proof':'izziņu|diskusija|atbildi|atbildību',
'pronoun':'viņām|mūs|tev|jums',
'superlative':'vissvarīgākais|vispārliecinošāko|visklusākajā|visradošākajiem'}
    return {f'edit/{k}/{i}':s for k,v in groups.items() for i,s in enumerate(v.replace('\n','|').split('|'))}

# All ordered responses below were read in context. Their hashes are change
# alarms, not evidence that hashes can establish linguistic correctness.
REVIEWED={
    'call':'52ffa5234543f7135199bfa8b43e10d79b8a9b20529109ff26853537e959ea48',
    'comms':'9c29e26e3aeacdd7961770b7d850c25a4742e1b42f84c1335ef33461ecf7ed81',
    'report':'dc298ec46aade0e45a3b78da284934c1e4c84b87bf3e09f1e33224357cfa8a73',
    'return_german':'d5401c0fd225f08d3b2b058b91251540dfac217559e1d7c9f234b7091e39f1da',
    'return_hunt':'e26a80f8465300beed6a48438bf43f4bd36e8ceecf9a9ea0763f79d6f4868842',
    'return_radio':'4919238db2364b44b1fc0ffe8547812e78c80a12df35d2a6c42109673660dc32',
    'contacts':'7fc9cc3fe121688919da9e790aeb05d73b7cc573052530691555c1bf84746d06',
    'field':'7f0658f458d06043f6662e68ebb4a53f6bd178cf5cf6479b0f980dcc2738749a'
}

def fixed_checks(rows,base=None):
    import hashlib,json,operator
    from tools.coverage.registry import project
    from tools.content.ordered import solutions
    out=academy()|language()|gates()|extended()|desk()|checks()|check_words()|edits()|choices(rows)|choice_review(rows)
    method={k:'independent solution' for k in out}
    from tools.variants.bank import generate
    from tools.variants.verify import verified
    for k,value in verified(generate()).items():
        out[k]=value
        method[k]='recomputed modelling constraints' if k.startswith('paper-drill/model-') else 'recomputed diagram' if isinstance(value,list) else 'recomputed paired calculation'
    from tools.variants.proofs import audit_pages
    from tools.coverage.registry import load
    for k,value in audit_pages(load((base or project())/'learning/paper_work.json')).items():
        out[k]=value
        method[k]='verified paper result'
    for k,r in rows.items():
        if r['alias'] and r['key'] is not None:
            out[k]=out[r['alias']]
            method[k]='same source as '+r['alias']
        if k.startswith('legacy/'):
            out[k]={'legacy/ma22.0':10*log10(100),'legacy/ma33.2':2+2}.get(k,out[k.replace('legacy/','gate/')])
            method[k]='recomputed legacy'
    expected=[95-18-12-10,130-15-25-10,45/3,18*4-32,48/240*100,72/120*100,
        min(40,24,35)*3,max(min(48,42,30),min(38,52,30),min(38,42,40)),16*60-(15*60+20)-25,
        12*90-10*90-2*60,.75*20,.7*50,15-11,3*(20-2*5),6*8+12+15,ceil(14/4)*16,40/10-27/9,
        82-74,12/20*100,max(10*1,8*6)/2,15-12,max(140-35,115-4),75-48-12-10,45-min(51,42)]
    decisions=[r for k,r in rows.items() if k.startswith('decision/') and not r['options']]
    errors=list(compare(rows,out))
    for r,w in zip(decisions,expected,strict=True):
        tokens=r['key']
        v=tokens[0]
        for op,n in zip(tokens[1::2],tokens[2::2],strict=True):
            v={'+':operator.add,'-':operator.sub,'×':operator.mul,'/':operator.truediv}[op](v,n)
        if not isclose(v,w):errors.append((r['id'],w,v))
        method[r['id']]='independent arithmetic'
    ordered=solutions(base or project())
    for k,answer in ordered.items():
        key=rows[k]["key"]
        if key!=answer and (not isinstance(key,list) or answer not in key):
            errors.append((k,answer,key))
        method[k]="independent contextual completion"
    for family,checksum in REVIEWED.items():
        group=[(k,r['key']) for k,r in rows.items() if k.split('/')[0]==family and not r['options']]
        if hashlib.sha256(json.dumps(group,ensure_ascii=False).encode()).hexdigest()!=checksum:
            errors.append((family,'reviewed key list','changed, inspect in context'))
        for k,_ in group:
            if k not in ordered:errors.append((k,'missing contextual solution','not checked'))
    return method,errors

def business_models(cases):
    """Check the numeric claims in open model responses, never grade a learner's words."""
    import re
    # Chapter and case, explanation before and after the changed assumption.
    lot=lambda n,h:1200/n*30+h*n/2
    npv=lambda b:round(5800/1.05+b/1.05**2-10000,2)
    checks={
        '1-1':([1000*.9,900*.2,900*1.2],[1080*.02,1080*.98,900*.02,180*.02]),
        '1-2':([720/1.2,720-600],[600/3,120/3,720/3,720*2/3]),
        '1-3':([360],[360-60,360-300]),'1-4':([800],[800-5,800-795]),
        '1-5':([6000*.2,6000*1.2],[300*.2,300*1.2,6000+300]),
        '2-1':([2400/12,200*3,200*9],[200*6]),
        '2-2':([380*20,8400-380*20],[330*20+50*12,50*8,8400-7200]),
        '2-3':([1800],[1800-1500]),
        '2-4':([24000/8,24000/16,24000-1500],[24000-2*3000,24000-1.5*3000]),
        '2-5':([1500/3,1500*2/3],[1500/2]),
        '3-1':([40-25,4500/15],[37-25,4500/12,abs(350*12-4500)]),
        '3-2':([24/12,35/20,120*2,120*1.75],[max(a*24+(120-12*a)//20*35 for a in range(6))]),
        '3-3':([6000*3/4,6000/4],[6000*350/400,6000*50/400]),
        '3-4':([20*1.1+30*1.6],[70*.15,70*1.15,85-70*1.15]),
        '3-5':([100*(14-11)-180],[20*9,abs(120-20*9)]),
        '4-1':([2300+180,2480-420-260,1800-100],[1700+90]),
        '4-2':([3000-540-380],[3000+630,540+630]),
        '4-3':([160*18,8*18,8*9,168*18+8*9],[4*27,160*18+4*27]),
        '4-4':([2600+780+120],[3500+3200,6700-6500]),
        '4-5':([2700-470-310,1920-1820],[1920-1820]),
        '5-1':([],[60*28,60*28+90]),'5-2':([(120-116)*15],[]),'5-5':([],[900+40]),
        '6-1':([240*6,240*6/60],[300*7,300*7/60,round(35/6,2)]),
        '6-5':([],[30/1000*100,24/600*100]),
        '7-1':([200*8*.95+90,200*7.9,1610-1580],[200*8*.95,1580-1520]),
        '7-2':([36*5+70],[42*7+70,364-250,42*7,294-250]),
        '7-3':([mean([50000,30000]),240000/40000,360/6],[240000/48000,360/5]),
        '7-4':([lot(n,2)for n in [100,300]],[lot(n,4)for n in [100,300]]),
        '7-5':([50*300,2*4000,15*200],[]),'8-1':([84/120*100],[]),
        '8-3':([40/800*100,40*18-600],[(40-15)*18-600]),
        '8-4':([100*30,3000/25],[110*25,3000-110*25]),
        '8-5':([32/200*100],[12/100*100]),
        '9-1':([80000+25000+15000+10000,130000-52000-48000,52/130*100],[130000-10000,round(52/120*100,1),30000-10000]),
        '9-2':([9000+23000-28000,4000-3000],[4000-8000,3000-(4000-8000)]),
        '9-3':([18000+5*1200,5*5000,25000-24000],[18000+3*1200,3*5000,21600-15000]),
        '9-4':([npv(5800)],[npv(4500)]),
        '9-5':([40000*.06],[40000*.06*2/3,40000*.06/3,sum(40000*.06*n/3 for n in range(1,4)),3*40000*.06])}
    by_id={c['id']:c for c in cases}
    for tag,pair in checks.items():
        r=by_id['case-'+tag]
        for k,values in zip(('solution','reason'),pair):
            numbers=[float(n.replace('−','-').replace('.','').replace(',','.'))
                     for n in re.findall(r'[−+-]?\d+(?:[.,]\d+)*',r[k])]
            for v in values:
                if not any(isclose(v,n,abs_tol=1e-8) for n in numbers):yield tag,k,v
