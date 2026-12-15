"""Second calculations, alternative identities and option text checks for the paper desk.

Do not import the generation modules here. Verification takes a deserialised
draw and uses its public number. Numerical agreement cannot grade prose.
"""
from math import atan, atan2, cos, sin, radians, degrees, log, log10, sqrt, exp, erf, hypot, isclose
from itertools import combinations
from statistics import median
from .alternatives import check_options


def require(ok, label):
    if not ok:
        raise ValueError(f'paper verification failed for {label}')


def cdf(z):
    return .5 + .5*erf(z/sqrt(2))


def bisect(func, lo, hi):
    require(func(lo) <= 0 <= func(hi), 'interval')
    for _ in range(70):
        mid = (lo+hi)/2
        if func(mid) > 0:
            hi = mid
        else:
            lo = mid
    return (lo+hi)/2


def fit(xs, ys):
    # Closed form simple least squares.
    n = len(xs)
    b = (n*sum(x*y for x,y in zip(xs,ys))-sum(xs)*sum(ys))/(n*sum(x*x for x in xs)-sum(xs)**2)
    return (sum(ys)-b*sum(xs))/n, b


def check(row):
    d, name = row['draw'], row['id']
    n = row['exercise']
    pages = row['en']
    check_options(row)
    def choices(*texts):
        return [pages[5+(i if row['kind']=='gaps' else 0)].index(s) for i,s in enumerate(texts)]

    def tree(ids):
        # The visual fork labels must actually hide the requested branches.
        t = row['view']
        require(t['style']=='tree' and len(t['tags'])==6, name)
        require(all(t['tags'][k].endswith(f'[{i+1}]') for i,k in enumerate(ids)), name)
        def number(s):
            bits=s.split()[-1].split('/')
            return float(bits[0])/float(bits[-1]) if len(bits)>1 else float(bits[0])
        vals=[number(x) for x in t['reveal']]
        require(all(isclose(sum(vals[i:i+2]),1) for i in (0,2,4)), name)
        return [vals[k] for k in ids]

    # Rebuild the binomial mass by successive independent Bernoulli trials.
    b, p = 20+4*d, (9+d)/100
    dist=[1]
    for _ in range(b):
        dist = [a*(1-p)+c*p for a,c in zip(dist+[0],[0]+dist)]
    mu, sd = 54+2*d, 3+d
    u, r, x = (d+2)/10, 3+d, 6+d
    ans = None
    if n==6:
        ans=100*(1-sum(dist[:3+d]))
    elif n==7:
        ans=sum([(6+d)/100]*(120+20*d))
    elif n==8:
        ans=tree([1,2,5])
        require(ans==[7/(r+7),(r-1)/(r+6),6/(r+6)],name)
    elif n==9:
        ans=choices(f'{u} · 0.3', f'1 − {round(1-u,1)} · 0.3')
    elif n==17:
        data=[x,x+3,x+4,x+2,x+8,x-2,x+5+d,x+6]
        ans=sqrt(sum(v*v for v in data)/8-(sum(data)/8)**2)
    elif n==18:
        ans=choices('Mean rises by 1.')
    elif n==20:
        a,c=row['view']['sets']
        require(a[2]<c[2],name)
        ans=choices('less than',str(a[3]-a[1]))
    elif n==30:
        h=bisect(lambda z:cdf(z)-cdf(-z)-[.9,.95,.96,.98][d],0,5)
        ans=[mu-sd*h,mu+sd*h]
    elif n==31:
        require(isclose(cdf(-(d+2)),1-cdf(d+2)),name)
    elif n==41:
        coeff=[1+d,3+d,12+d]
        data=[float(v)for v in pages[1].split('in mm. ')[1].split('. Fit')[0].split('/')]
        err=[v-(coeff[0]*i*i+coeff[1]*i+coeff[2]) for i,v in enumerate(data)]
        require(all(sum(v*i**j for i,v in enumerate(err))==0 for j in range(3)),name)
        ans=coeff
    elif n==49:
        a,c=[p[0][0]for p in row['view']['paths'][1:]]
        ans=[(a+c)/2,(c-a)/2]
    elif n==50:
        ans=100*cdf(-(d+2)/sd)
    elif n==55:
        ans=100-100*(159+6*d)/(240+10*d)
    elif n==65:
        ans=choices(f'{sum([x,x+1,x+2,x+4,x+8])} / 5',f'{x+8} − {x}')
    elif n==66:
        v=sorted([x,x+2,x-3,x+5,x-1,x+2,x+4,x-1])
        ans=[median(v[:4]),median(v),median(v[4:])]
        require(row['view']['reveal']==[[min(v),*ans,max(v)]],name)
    elif n==71:
        ans=tree([0,3,4])
        require(ans==[u,.96,.09],name)
    elif n==72:
        ans=[1-(u+.7-u*.7),u+.7-2*u*.7,u*.7]
    elif n==73:
        ans=(5*(11+2*d)+80)/20
    elif n==77:
        # Use the actual rounded observations printed on the page.
        obs=pages[1].split('cm². ')[1].split('. Find')[0].split('/')
        ln_a,ln_b=fit(range(4),[log(float(v)) for v in obs])
        ans=[exp(ln_a),exp(ln_b)]
    elif n==78:
        ans=choices('falls',f'{7+d} kWh/d')
    elif n==105:
        ans=100*(x+2)/sum([x,x+2,18-x])
    elif n==112:
        ans=100*sum(1 for a,c in combinations(range(r+7),2) if a<r)/((r+7)*(r+6)/2)
    elif n==113:
        ans=choices(f'1 − F({mu+sd})', f'F({mu+sd}) − F({mu-sd})')
    elif n==115:
        yy=[12,13+d,19,17,26+d]
        ans=sum((i-3)*y for i,y in enumerate(yy,1))/sqrt(10*sum((y-sum(yy)/5)**2 for y in yy))
    elif n==116:
        mean=sum(i*v for i,v in enumerate(dist))
        require(isclose(sum(dist[4+d:]),1-sum(dist[:4+d])),name)
        ans=choices(f'E(X) = {round(mean,3):g}',f'P(X ≥ {4+d}) = 1 − P(X ≤ {3+d})')
    elif n==117:
        ans=choices(f'Median rises by {x} mm.','Variance is unchanged.')
    elif n==120:
        a,c=fit([0,1,2,3],[24+d,31+d,34+2*d,42+d])
        ans=a+c*log(6,2)
    elif n==128:
        outcomes=list(combinations(range(12+d),4))
        ans=100*sum(min(t)>=3 for t in outcomes)/len(outcomes)
    elif n==129:
        ans=bisect(lambda t:cdf((t-mu)/sd)-.9,0,180)
    elif n==130:
        v=3+d
        obs=[0]*5+[v]*3+[3*v]*2
        variance=sum((i-sum(obs)/10)**2 for i in obs)/10
        ans=[variance,sqrt(variance)]
    elif n==132:
        ans=[mu + s*sqrt(sd**2/64)*1.96 for s in (-1,1)]
    elif n==14:
        ans=90-degrees(atan((3+d)/(6+d)))
    elif n==24:
        a,c=row['view']['paths'][-1]
        ans=hypot(a[0]-c[0],a[1]-c[1])
    elif n==28:
        ans=[['A','C','AB','ABC'],['B','AC','','BC'],['C','B','ABC','AC'],['','BC','AB','A']][d]
        ans=[sum({'A':1,'B':2,'C':4}[letter] for letter in s) for s in ans]
    elif n==29:
        require(sorted(row['view']['reveal'])==[[1,2,3],[2,4,6],[3,5,7],[5,6,7]][d],name)
    elif n==35:
        ans=[row['view']['names'].index(c) for c in ('1','2')]
        require(ans==[[1,6],[2,5],[1,6],[4,3]][d],name)
        a,c,h=['ABC','BCA','ACB','CBA'][d]
        ans=choices(f'{a} ∖ ({c} ∪ {h})', f'({c} ∩ {h}) ∖ {a}')
    elif n==36:
        ans=degrees(atan2(7+2*d,100))
    elif n==37:
        alpha=radians(150-5*d)
        ans=[fn(alpha)*(80+20*d) for fn in (cos,sin)]
    elif n==38:
        ans=choices(f'u − v = ({d+1} | {d+5})')
    elif n==39:
        require(f'sin({65+d}°) / sin({38+2*d}°)' in pages[2],name)
    elif n==40:
        ans=(9+d)*20*sin(radians(65+d))/(60*sin(radians(38+2*d)))
    elif n==63:
        ans=degrees(atan2(d+2,d+7))
    elif n==64:
        ans=sqrt((7+d)**2-((7+d)*sin(radians(30+d*5)))**2)
    elif n==67:
        s,e=row['view']['solution'][0]
        require(e==[8,5+d] and [e[i]-s[i]for i in range(2)]==[3+d,2],name)
    elif n==68:
        ans=sqrt((d+5)**2+9)
    elif n==69:
        ans=45-degrees(atan2(1,d+3))
    elif n==70:
        require(f'({d+2}a | 2b + {d+4})' in pages[2],name)
    elif n==74:
        ans=[21+d,16-d,31+4*d]
    elif n==75:
        require(row['view']['shade']==[[3],[2],[7],[5]][d],name)
    elif n==76:
        a,c,h=['ABC','BCA','ACB','CBA'][d]
        ans=choices(f'{a} ∖ ({c} ∪ {h})',f'({a} ∩ {c}) ∖ {h}')
    elif n==83:
        ans=degrees(atan2((5+d)*8,64-2*(d+3)))
    elif n==84:
        require(row['view']['solution']==[[[6,0],[6,d+3]]],name)
    elif n==109:
        require(f's · sin({30+5*d}°)' in pages[2],name)
    elif n==114:
        ans=choices(f'(−1 | {d+3})','0')
    elif n==124:
        beta=radians(65+d)
        width=(d+4)*cos(beta)
        height=(d+4)*sin(beta)
        ans=[hypot(height,d+3-width),height*(d+3)/2]
    elif n==125:
        phi=atan2(4,3+d)
        ans=[-sin(phi),cos(phi)]
    elif n==131:
        z=(3+d+2j)*(1+1j)
        require(row['view']['solution']==[[[z.real,z.imag]]],name)
    elif n==133:
        ans=[sum(i*j for i,j in zip(line,(r,6)))for line in [[2,1],[1,3]]]
    elif n==1:
        path=row['view']['solution'][0]
        require([path[k] for k in (0,30,60)]==[[0,d+2],[d+2,2*(d+2)],[2*(d+2),4*(d+2)]],name)
    elif n==2:
        ans=bisect(lambda t:17-(60+d*5)*.94**t,0,100)
    elif n==3:
        ans=choices(f'2(x − {1+d})','−1')
    elif n==4:
        ans=bisect(lambda q:100*q**2-[121,144,169,196][d],0,2)
    elif n==5:
        require(f'{d+2}%' in pages[2],name)
    elif n==10:
        require(f'({r}x − x²)' in pages[2] and all(r*i>=i*i for i in range(r+1)),name)
    elif n==11:
        path=row['view']['paths'][0]
        require(('a >' in pages[2])==(path[0][1]>path[30][1]) and ('c <' in pages[2])==(path[30][1]<0),name)
    elif n==12:
        ans=max(-i**3+3*i*i+d+5 for i in (0,2,3))
    elif n==13:
        a,c=12*(4+d)**2,10*(5+d)**2
        ans=100*(c-a)/a
    elif n==15:
        litres=(4.9+d)*3.9*2.6*1000
        closest=min([1,.001,1000,10000,100],key=lambda v:abs(v*(50+10*d)-litres))
        require(closest==1000,name)
        ans=choices(f'{50+10*d} m³')
    elif n==16:
        a,c=row['view']['solution']
        require(a[1][1]==a[2][1] and [a[-1][1],c[-1][1]]==[4*(d+1),5*(d+1)],name)
    elif n==19:
        a,c,h=row['key']
        require(a+c+h==3*x+9 and c==2*a and h-a==9,name)
        ans=[a,c,h]
    elif n==21:
        ans=choices(f'v(3) = {d+1} m/s')
    elif n in (22,47):
        path=row['view']['paths'][0]
        ans=sum((x1-x0)*(y1+y0)/2 for (x0,y0),(x1,y1) in zip(path,path[1:]))
    elif n==23:
        require(f'−{d+1}x + {x}' in pages[2],name)
    elif n==25:
        require(f'{9+d} + (n − 1) · {d+2}' in pages[2],name)
    elif n==26:
        sequence=range(9+d,500,d+2)
        ans=1+sequence.index([37,55,75,97][d])
    elif n==27:
        vals=list(range(9+d,400,d+2))
        pieces=int(pages[1].split('with ')[1].split(' ')[0])
        ans=max(i for i in range(len(vals)) if sum(vals[:i])<=pieces)
    elif n==32:
        ans=[9+d,bisect(lambda b:exp(6/b*-1)-.25,.1,10)]
    elif n==33:
        ans=((9+d+4*log(5))/14-1)*100
    elif n==34:
        ans=(3000/(.001*(2+d)))/60/24/365
    elif n==42:
        ans=bisect(lambda t:t*t-2*(2+d)*t-1+(2+d)**2,2+d,2*(2+d))
    elif n==43:
        a,c,h=row['key']
        require(h==1 and 2*a*(2+d)+c==0 and a*(2+d)**2+c*(2+d)+h==1+(2+d)**2,name)
        ans=[a,c,h]
    elif n==44:
        require(f'deg(f) ≥ {d+4}' in pages[2],name)
    elif n==45:
        a,c=row['view']['paths']
        require(len(a)==len(c) and all(isclose(v[1]-u[1],d+2) for u,v in zip(a,c)),name)
        ans=c[0][1]-a[0][1]
    elif n==46:
        ans=choices(f'∫[0, {2*(d+2)}] f(x) dx')
    elif n==48:
        a,c=row['view']['solution'][0]
        require(a==row['view']['paths'][0][-1] and c[1]==0 and (c[1]-a[1])/(c[0]-a[0])==-2-d,name)
    elif n==51:
        ans=round(log10(10**d/1e6))
    elif n==52:
        ans=((268+10*d)/(220+10*d)-1)*100
    elif n==53:
        ans=choices(f'lim f(t) = {4+d}')
    elif n==54:
        ans=choices('four times','2')
    elif n==57:
        a=row['view']['paths'][0]
        require(a[40][1]-a[20][1]>a[20][1]-a[0][1],name)
        ans=choices('N(2) − N(1) > N(1) − N(0)')
    elif n==58:
        u,v=row['view']['paths'][1]
        ans=(v[1]-u[1])/(v[0]-u[0])
    elif n==59:
        ans=list(reversed(fit([2,6],[8+3*d,16+7*d])))
    elif n==60:
        ans=next(v for t,v in row['view']['paths'][0] if t==0)
    elif n==61:
        minimum=min(row['view']['paths'][0],key=lambda pt:pt[1])
        require(minimum[0]==d+2,name)
        ans=choices(f'f′({d+1}) < 0 < f′({r})')
    elif n==62:
        a,c,h=row['key']
        require(a+c+h==4*(d+4)+6 and c-a==3 and h==a+c,name)
        ans=[a,c,h]
    elif n==79:
        ans=(20+2*d)*1000*75*10/11/1e6
    elif n==80:
        require(f'{round(1-(25-5*d)*.01,2)} · a(n)' in pages[2],name)
    elif n==81:
        total=40
        for _ in range(7):
            total+=total*(5+d)/100
        ans=total
    elif n==82:
        ans=choices(f'{9+d} · 2^(n/2)',f'{9+d} · 2^(−n)')
    elif n==119:
        ans=choices(f'a(0) = {9+d}','lim a(n) = 0')
    elif n==85:
        a=d+2
        require(-a-1 < -sqrt(a*a+1) < -a,name)
        ans=choices(f'−{a+1} < x < −{a}', 'x ∈ ℝ ∖ ℚ')
    elif n==86:
        ans=[v for v in range(50) if abs(v-22-d)==d+2]
    elif n==87:
        ans=((d+2)*8+4)/16-2/8
    elif n==88:
        ans=log(sqrt(2**(5+2*d))/2,2)
    elif n==89:
        require(f'3 · x^{d+2} / y' in pages[2],name)
    elif n==90:
        ans=([15,25,37,51][d]-r)/(d+2)
    elif n==91:
        ans=sqrt([4,9,16,25][d])
    elif n==92:
        solutions=[[i,j] for i in range(30) for j in range(30) if i+j==23+d and 3*i+5*j==87+5*d]
        require(len(solutions)==1,name)
        ans=solutions[0]
    elif n==93:
        t=bisect(lambda t:6*sin(radians(30*t))-(d+2),0,3)
        ans=[t,bisect(lambda h:d+2-6*sin(radians(30*h)),3,6)]
    elif n==94:
        a,c,h=row['view']['solution'][0]
        require(a==[0,20] and c[1]==h[1]==36+8*d and c[0]==8,name)
    elif n==95:
        require(all(abs(y*y-x*(d+2)**2)<.0001 for x,y in row['view']['solution'][0]),name)
    elif n==96:
        ans=(d+2)*8*1.5**3
    elif n==97:
        ans=[t for t in range(15) if 5*(d+2)*t-5*t*t==0]
    elif n==98:
        ans=next([t,5*t]for t in range(30)if 5*t==6+3*d+2*t)
    elif n==99:
        ans=80-(22+d+20+.01*1000)
    elif n==100:
        ans=[radians(60+d*30),cos(radians(60+d*30))]
    elif n==101:
        h=.00001
        ans=(((d+2+h)**2-(d+2)**2)/h)
    elif n==102:
        require(f'2x · exp(−{d+2}x) − {d+2}x² · exp(−{d+2}x)' in pages[2],name)
    elif n==103:
        require(f'{d+2}x³ − 2x² + {r}' in pages[2],name)
    elif n==104:
        ans=4*(d+2)*4/2
    elif n==106:
        ans=max(v for _,v in row['view']['solution'][0])
    elif n==107:
        a,c,h=row['key']
        require(h==16*(2+d) and 16*a+4*c+h==0 and 32*a+4*c==0,name)
        ans=[a,c,h]
    elif n==108:
        require(f'(K − {d+2}) / p' in pages[2],name)
    elif n==110:
        ans=choices('zero','a local minimum')
    elif n==111:
        ans=next(t for t in range(10)if 6*t-2*(6+3*d)==0)
    elif n==118:
        ans=choices(f'K(0) = {r}',f'K(t+1) − K(t) = {d+2}')
    elif n==122:
        a,c=row['view']['solution']
        require(a[0][1]==d+2 and a[1][1]==8+d and c==[[0,0],[6,12]],name)
    elif n==123:
        ans=800
        for _ in range(4):
            ans+=ans*(2+d)/100
        ans=int(ans*100+.5+1e-8)/100
    elif n==126:
        require(all(isclose(10**(y/(2+d)),x,abs_tol=.00001)for x,y in row['view']['solution'][0]),name)
    elif n==127:
        a,c=row['view']['solution'][0]
        require((c[1]-a[1])/(c[0]-a[0])==2 and (c[0]+a[0])/2==d+2,name)
    elif n==134:
        ans=max(t for t in range(100) if 11+(2+d)*t<=90)
    elif n not in (56,121):
        raise ValueError(f'Unreviewed paper operation {name}')
    if ans is None:
        require(row['key'] is None, name)
    else:
        vals=ans if isinstance(ans,list) else [ans]
        if row['kind']=='two':
            vals.sort()
        require(isinstance(row['key'],list) and len(row['key'])==len(vals),name)
        for actual, expected in zip(row['key'],vals):
            if row['kind'] in ('pick','two','pair','gaps'):
                require(actual==expected and type(actual) is int,name)
            else:
                require(isclose(actual,round(expected,row['places']),rel_tol=0,abs_tol=1e-8),(name,actual,expected))
    return ans


def audit_pages(pages):
    from .sheets import descriptor, DRAWS, generate
    from tools.coverage.report import FORMATS, PAPERS
    slots=[token for groups in PAPERS.values() for group in groups for token in group.split()]
    found=set()
    keys={}
    for row in pages:
        n,d=row['exercise'],row['draw']
        cat,kind,skill=descriptor(n)
        name=row['id']
        require(0<=d<DRAWS and (n,d) not in found and name==f'w{n:03}-{d}',name)
        found.add((n,d))
        require((row['catalogue'],row['kind'],row['skills'][0])==(cat,kind,skill),name)
        if n<=84:
            slot=slots[n-1]
            require((cat,kind)==(int(slot[:-1]),FORMATS[slot[-1]]),name)
        for lang in ('de','en'):
            title,prompt,answer,criterion,unit,*options=row[lang]
            require(title.strip() and len(prompt)>18 and answer.strip() and len(criterion)>16,name)
            if options:
                require(all(len(set(group))==len(group)for group in options),name)
        if kind=='plot':
            view=row['view']
            require(bool(view.get('solution') or view.get('reveal')),name)
        if check(row) is not None:
            keys['sheet/'+name]=row['key']
    require(len(found)==134*DRAWS,'missing exercises')
    if pages!=generate():
        raise ValueError('paper bank differs from reviewed generation')
    return keys
