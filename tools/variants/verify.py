"""Second solutions. No calls to the item writer, its formula helpers or the key."""
from math import atan2, cos, degrees, erfc, hypot, isclose, radians, sin, sqrt
from statistics import mean


def unique(xs):
    only, = list(xs)
    return only


def solve(cat, form, args):
    if cat == 4:
        if form:
            (lost,) = args
            return (100/(100-lost)-1)*100
        sale, reduction = args
        return unique(x for x in range(1,1000) if x*(100-reduction)==sale*100)
    if cat == 12:
        n, a, b, total = args
        x = unique(i for i in range(n+1) if i*a+(n-i)*b==total)
        return total-(n-x)*b if form else x
    if cat == 13:
        n, first, second = args
        coefficients = ((2,4,6),(3,5,6)) if form else ((6,9,13),(2,3,7))
        def matches(triple):
            return all(sum(a*b for a,b in zip(row,triple))==total
                       for row,total in zip(coefficients,(first,second)))
        x,y,z = unique((i,j,n-i-j) for i in range(n+1) for j in range(n-i+1)
                       if matches((i,j,n-i-j)))
        return 2*x if form else z
    if cat == 17:
        if form:
            length, rise = args
            return degrees(atan2(rise, sqrt(length**2-rise**2)))
        horizontal, angle, level = args
        return level + horizontal/cos(radians(angle))*sin(radians(angle))
    if cat == 21:
        a, b = args
        # The slope of a cubic around the midpoint differs from f' by a
        # constant. These authored extrema lie at whole times.
        if form:
            def f(t):
                return t**3-a*t*t+b*t
            return min(range(2*a//3+1), key=lambda t: f(t+1)-f(t-1))
        return max(range(b//a+1), key=lambda t: t*(b-a*t))
    if cat == 22:
        mass, percent, param = args
        for t in range(1000):
            if (form and mass < param) or (not form and t == param):
                return t if form else mass
            mass -= mass*percent/100
        raise ValueError('threshold not reached')
    if cat == 35:
        v, k, end = args
        if v % k:
            raise ValueError('change of direction inside integration step')
        # Midpoint quadrature is exact for each affine segment.
        steps=[v-k*(t+.5) for t in range(end)]
        return sum(map(abs,steps)) if form else sum(steps)
    if cat == 40:
        n, percent = args
        masses = [1.]
        p = percent/100
        for _ in range(n):
            new=[0.]*(len(masses)+1)
            for i,probability in enumerate(masses):
                new[i] += (1-p)*probability
                new[i+1] += p*probability
            masses = new
        return sum(masses[3 if form else 1:])*100
    if cat == 41:
        mu, sd, value = args
        if form:
            left, right=mu-8*sd,mu+8*sd
            for _ in range(60):
                mid=(left+right)/2
                if 50*erfc((mid-mu)/(sd*sqrt(2))) > value:
                    left=mid
                else:
                    right=mid
            return mid
        return 50*erfc((mu-value)/(sd*sqrt(2)))
    if cat == 43:
        if form:
            distance, seconds, current=args
            return hypot(distance, current*seconds)/seconds
        x,y,a,b=args
        return hypot(x+a,y+b)
    if cat == 46:
        term, delta, n = args
        total=0
        for _ in range(n):
            total += term
            term += term*delta/100 if form else delta
        return total
    if cat == 50:
        a,b,p,value=args
        def average(q):
            return mean([a]*p+[b]*q+[0]*(100-p-q))
        if form:
            return unique(q for q in range(101-p) if isclose(average(q),value))
        return average(value)
    raise ValueError('unknown skill')


def regions(row):
    # Independent labelled partitions and ordinary set operations.
    names = {1:"A",2:"B",3:"AB",4:"C",5:"AC",6:"BC",7:"ABC",8:""}
    if row["form"] == 0:
        if len(row["params"]) != 4 or row["kind"] != "short":
            raise ValueError("four placements needed")
        return [unique(i for i,s in names.items() if s==value) for value in row["params"]]
    U = set(names)
    A,B,C = ({i for i,s in names.items() if ch in s} for ch in "ABC")
    expected = {"(A ∪ B) ∖ C":(A|B)-C, "C ∩ (A ∪ B)":C&(A|B),
                "(A ∩ C) ∪ (B ∖ A)":(A&C)|(B-A), "U ∖ (B ∪ C)":U-(B|C)}
    expr, = row["params"]
    if row["kind"]!="plot" or expr not in expected or not all(expr in row[t][1] for t in ("de","en")):
        raise ValueError("ambiguous Venn task")
    return sorted(expected[expr])


def verified(rows):
    """Return all keys independently. Reject ambiguous rounding or stale scripts."""
    prompts=set()
    keys=set()
    out={}
    for row in rows:
        k=row['id']
        c,f,n=row['catalogue'],row['form'],row['draw']
        prefix='model' if row.get('track')=='model' else 'paper'
        if k in out or k!=f'{prefix}-{c:02}-{f}-{n}' or n not in range(4) or f not in range(2):
            raise ValueError('bad id '+k)
        if prefix=='model':
            out['paper-drill/'+k]=constraints(row)
            continue
        if c==42:
            y=regions(row)
            if (not row.get("diagram") or row["diagnostic"] or y!=row["key"] or (c,tuple(y)) in keys or
                    not all(len(row[t])==4 and all(row[t]) for t in ("de","en"))):
                raise ValueError("wrong or repeated set key "+k)
            keys.add((c,tuple(y)))
            out["paper-drill/"+k]=y
            continue
        x=solve(c,f,row['params'])
        p=row['places']
        if p not in range(3) or isclose(x*10**p%1,.5,abs_tol=1e-8):
            raise ValueError('rounding '+k)
        y=round(x,p)
        if type(row['key']) not in (int,float) or y!=row['key'] or (c,y) in keys:
            raise ValueError('wrong or repeated key '+k)
        keys.add((c,y))
        wrong=alternative(row,y)
        tag=row['diagnostic']
        if wrong==y:
            if tag:
                raise ValueError('ambiguous feedback '+k)
        elif wrong!=tag.get('value') or not tag.get('de') or not tag.get('en'):
            raise ValueError('feedback mismatch '+k)
        for lang in ('de','en'):
            title,prompt,work,unit=row[lang]
            label=str(y).removesuffix('.0').replace('-','−')
            if lang=='de':
                label=label.replace('.',',')
            if (not title or not unit or not prompt or prompt in prompts
                    or label not in work or '{' in prompt+work):
                raise ValueError('model or prompt '+k)
            prompts.add(prompt)
        out['paper-drill/'+k]=y
    return out

def alternative(r,y):
    """Certify the diagnostic value separately from the required result."""
    c,f,args,p=r['catalogue'],r['form'],r['params'],r['places']
    if c==4:
        return args[0] if f else round(args[0]+args[0]*args[1]/100,2)
    if c==12:
        return y/args[1] if f else args[0]-y
    if c==13:
        if f:
            return y/2
        n,total,minutes=args
        return unique(i for i in range(n-y+1) if 6*(n-y-i)+9*i+13*y==total)
    if c==17:
        a,b,*level=args
        if not f:
            return round(solve(c,0,[a,b,0]),p)
        return round(degrees(atan2(b,a)),p)
    if c==21:
        a,b=args
        return 3*y*y-2*a*y+b if f else y*(b-a*y)
    if c==22:
        mass,loss,n=args
        if f:
            return next(t-1 for t in range(1,100) if solve(c,0,[mass,loss,t])<n)
        return round(mass-sum([mass*loss/100]*n),p)
    if c==35:
        net=solve(c,0,args)
        return abs(net) if f else 200+net
    if c==40:
        n,percent=args
        none,one=1.,0.
        prob=percent/100
        for _ in range(n):
            none,one=none*(1-prob),one*(1-prob)+none*prob
        return round((1-none-one if f else one)*100,p)
    if c==41:
        return round(2*args[0]-solve(c,1,args) if f else 100-solve(c,0,args),p)
    if c==43:
        if f:
            return round(args[0]/args[1],p)
        return round(sum(sqrt(x*x+y*y) for x,y in (args[:2],args[2:])),p)
    if c==46:
        a,d,n=args
        return round(solve(c,f,args)-solve(c,f,[a,d,n-1]),p)
    if c==50:
        a,b,small,other=args
        return y/100 if f else round(mean([a]*small+[b]*other),p)
    raise ValueError(c)


def constraints(row):
    """Check each condition against its semantic specification and a known solution.
    Vectors represent three coefficients and the constant on the right.
    """
    from fractions import Fraction
    if row['form']==0:
        total,pct,gap=row['params']
        factor=1+Fraction(pct,100)
        middle=(total+gap)/(2+factor)
        solution=[factor*middle,middle,middle-gap]
        expected=[[1,1,1,total],[factor.denominator,-factor.numerator,0,0],[0,1,-1,gap]]
        if min(solution)<=0 or not 0<pct<100 or gap<=0:
            raise ValueError('invalid comparison')
        letters='xyz'
    else:
        u,v,t,w=row['params']
        if u==t or v<=w:
            raise ValueError('invalid vertex')
        a=Fraction(w-v,(t-u)**2)
        solution=[a,-2*a*u,v+a*u*u]
        def coefficients(x):
            return [x**degree for degree in (2,1,0)]
        slope=[(i-j)//2 for i,j in zip(coefficients(u+1),coefficients(u-1))]
        expected=[coefficients(u)+[v],coefficients(t)+[w],slope+[0]]
        letters='abc'
    if (row['key']!=expected or row.get('variables')!=letters or row['catalogue']!=13
            or row['kind']!='open' or row['diagnostic']
            or any(sum(x*y for x,y in zip(line,solution))!=line[3] for line in expected)):
        raise ValueError('invalid model')
    for lang in ('de','en'):
        title,prompt,why,hints,lines=row[lang]
        if (not title or not why or len(hints)!=3 or len(lines)!=3 or not all(hints+lines)
            or not all(str(val) in prompt for val in row['params'])):
            raise ValueError('missing condition in wording')
    return expected
