"""Compare FLUX's actual scoring boundary with independent paper and rubric transcriptions.

FLUX accepts a marker's instruction codes or criteria. These fixtures deliberately
operate at that boundary. The short answer features document what was marked.
They do not implement a general parser for maths, essays, speech or company evidence.
"""
from collections import Counter
import json
from pathlib import Path
from statistics import NormalDist
from math import atan, comb, degrees, log, sqrt, cos, radians, hypot, sin
from tools.coverage.registry import project, load
from tools.readiness.agreement import grade, criteria, compare
from tools.readiness.marks import LAYOUT, reconcile
from tools.readiness.mocks import grid_ok, project_confirmed

DATA=load(Path(__file__).with_name('source_maps.json'))
FIXTURE=project()/'tests/calibration_vectors.json'

# Individual marking decisions, in printed order. A slash separates the two
# separately credited units of one instruction. Summaries are for reviewers.
MARKED={
 '2026-01':[
  'slope-intercept|70 percent|increasing/convex|37 degrees',
  '101.2 degrees|rectangle less integral|0.15|at least once',
  '38100 in tolerance|sum 1/two ratios|0.2843',
  'polygon less integral|15 degrees|5.4 m',
  '90 mean/10 spread|59.1 FPS|lower tail/upper tail|28 seconds',
  '423.8 J|cube root volume|radius ratio|initial 0.5 m|relative discrepancy under one percent|3 and 2 places',
  'linear sequence|9 months|progression match|week 6|marked region|two instruments|intersection',
  '63.13 degrees|angle placement|two point constraints/three derivative constraints|composite area|sine area|linear fit|44 weeks',
  '32.88 degrees|diagram|third vector|opposition and dot product'
 ],
 '2026-05':[
  'exponential through four points|3.4 hours|D/A|annual factor 1.0162|2.5 percent per year',
  '0.5729|60|tree|A and C',
  'area between curves|c greater than s/p positive|7.09|58.4 percent',
  '63.43 degrees|16500 L|first trace/second trace',
  '0.3835 or 0.4142|median rises|equations I and III/equation II|2019 and Q1=2',
  'constant distance increments|150 m|slope one third and intercept 250|158 cm',
  'linear sequence|242 rows|73 complete rows|four placements|marked subset|central 90 percent|equal tails 0.1586',
  '348 and 197.37|8.96 percent of 696|3.8 years|A/C',
  '0.286 degrees|down 260|magnitude sum|sine rule|11.44 km|quadratic fit|31.9 years'
 ],
 '2026-09':[
  'coordinate equations/zero slope|degree at least four|0.4 m|integral and base',
  '875 m|last five seconds|41000 and 47000|4 percent',
  'power five|132 percent|positive curvature|greater than one/equal quantities',
  '51.4 percent|at least one|over 200 percent|0.5 within reading tolerance|slope 0.225 intercept 7.3',
  '1.2 cm|positive derivative|2 and 3 and 4',
  '88.68 degrees|0.906 m|sum/mean|range endpoints',
  'point|130 cm|111.71 degrees|reflected y',
  'conditional branches|three probabilities|0.5289|region counts|exactly one|B and A|exponential growth|positive/annual units',
  '1.993 million|ratio 0.9315|23.8 m|C/B|30.50 degrees|labelled ray'
 ]
}


def numerical_spots():
    """Recalculate selected reference features from input values without the game key."""
    q=(5/45)**(1/31)
    return {
        'Jan 3c1': (sum(comb(12,k)*.54**k*.46**(12-k) for k in range(6)),.2843,.0001),
        'Jan 5a2': (NormalDist(90,10).inv_cdf(.001),59.1,.05),
        'Jan 5b1': (log(5/28)/log(.94),28,.5),
        'Jan 6a1': (54*9.81*.8,423.8,.05),
        'May 1b1': (-log(58/211)/.38,3.4,.05),
        'May 1d1': ((298/50)**(1/111),1.0162,.0001),
        'May 2a1': (sum(comb(10,x)*.48**x*.52**(10-x) for x in range(5,11)),.5729,.0001),
        'May 2a2': (125*.48,60,.00001),
        'May 3b2': ((1.2**2*1.1-1)*100,58.4,.0001),
        'May 4a1': (degrees(atan(1.6/.8)),63.43,.01),
        'May 6b2': (hypot(150,50),158,.5),
        'May 7a3': (int(sqrt(6016)-4),73,0),
        'May 7c2': (NormalDist(150,3).cdf(147),.1586,.0001),
        'May 8b1': (1000/5/52,3.8,.05),
        'May 9b2': (80/12*sin(radians(100))/sin(radians(35)),11.44,.01),
        'Sep 2a1': (10*25+10*5/2+20*30,875,0),
        'Sep 3a2': ((616-266)/266*100,132,.5),
        'Sep 4a1': (42934/83603*100,51.4,.05),
        'Sep 6a2': (13*cos(radians(86)),.906,.001),
        'Sep 7a2': (hypot(74,107),130,.5),
        'Sep 8a3': (.43+.43*.23,.5289,.00001),
        'Sep 9b2': (45*q**9,23.8,.05)
    }


def reference(term):
    """Use the ministry instructions transcribed from the PDFs, independent of the app table."""
    labels=[]
    for group,features in zip(DATA['papers'][term],MARKED[term],strict=True):
        i=group['number']
        for token,answer in zip(group['credit'].split(),features.split('|'),strict=True):
            if (answer.count('/')==1) != token.endswith('*'):
                raise ValueError(f'{term} {i}{token} inconsistent partial rule')
            labels.append((i,str(i)+token.rstrip('*'),token.endswith('*')))
    if len(labels)!=42 or len({key for _,key,_ in labels})!=42:
        raise ValueError('incomplete paper '+term)
    return labels


# Codes are assigned after applying the ministry rules. Wrong choices, missing
# units where explicitly required, incomplete data and documentation are distinct.
MISTAKES={
    '2026-01':{
        '1b2':'H',  # right direction, omitted curvature
        '2c2':'0',  # reads "at least once" as "exactly once"
        '3b1':'H',  # total only
        '3c1':'0',  # right tail, wrong event
        '5a2':'D',  # value only, no inverse distribution or parameters
        '8b1':'H',  # coordinates without derivative constraints
    },
    '2026-05':{
        '1c1':'H',  # one derivative graph
        '2a1':'0',  # uses P(Y>5) in place of P(Y>=5)
        '2c1':'0',  # one of two associations, no halves permitted here
        '4b1':'H',  # one valid trajectory
        '5b1':'H',  # I and III but missing the relative comparison
        '7a3':'0',  # rounds up an incomplete row
        '8a2':'0',  # model estimate as denominator, expressly rejected in key
        '9b2':'D',  # bare value
    },
    '2026-09':{
        '1a1':'H',  # point equations, no extremum
        '2a1':'0',  # omits triangular part
        '3a2':'0',  # percent of base confused with percent increase
        '4b1':'0',  # expected count instead of event
        '6b1':'H',  # inverted one match
        '7a2':'D',  # unexplained calculator value
        '8a3':'0',  # ignored second renewal
        '9b3':'H',  # first match only
    }
}


def vectors():
    # Totals are an independent calculation from explicit scenario deductions.
    expected={'2026-01':(20,17.5),'2026-05':(20.5,15),'2026-09':(20,15.5)}
    results=[]
    for term in MARKED:
        labels=reference(term)
        scenarios=[
            ('key', ['1']*42, (24,18), 1),
            ('typical errors',[MISTAKES[term].get(k,'1') for _,k,_ in labels],expected[term],1 if term=="2026-01" else 2),
            ('six correct, rest blank',['1']*6+['0']*36,(6,0),5),
            ('empty',['0']*42,(0,0),5),
            ('all authorised halves',['H' if half else '1' for _,_,half in labels],
             (24-sum(t[2] for t in labels[:24])/2,18-sum(t[2] for t in labels[24:])/2),1),
        ]
        for n,target in [(19.5,5),(20,4),(24.5,4),(25,3),(30.5,3),(31,2),(36.5,2),(37,1)]:
            seq=['0']*42
            if n%1:seq[next(i for i,t in enumerate(labels) if t[2])]='H'
            for i in [i for i in range(42) if seq[i]=='0'][:int(n)]:seq[i]='1'
            a=min(n,24 if n%1==0 else 23.5)
            scenarios.append((f'boundary {n}',seq,(a,n-a),target))
        for scenario,marks,(a,p),target in scenarios:
            blocks=[''.join(m for m,t in zip(marks,labels,strict=True) if t[0]==i) for i in range(1,10)]
            results.append(dict(term=term,scenario=scenario,marks=blocks,a=a,p=p,points=a+p,grade=target))
    return results

# The 2026 German commentary sets the task target, not a sample student's grade.
# Package 2 joins a text analysis to a letter. Failures are deliberate edits.
GERMAN=[
    ('source links evidence to effect, letter answers both positions',[[3,3,3,3],[3,3,3,3]],False,True),
    ('just meets each area',[[1,1,1,1],[1,1,1,1]],False,True),
    ('comment instead of required analysis',[[0,3,3,3],[4,4,4,4]],False,False),
    ('letter is only unstructured extracts',[[4,4,4,4],[1,0,3,3]],False,False),
    ('both language areas deficient',[[3,3,0,2],[4,4,3,0]],True,False),
    ('one weak language area, no reader confirmation',[[3,3,0,2],[4,4,3,3]],False,False),
    ('one weak language area, confirmed compensation',[[3,3,0,2],[4,4,3,3]],True,True),
    ('empty script',[[0,0,0,0],[0,0,0,0]],False,False),
]

# The VBS guidance has no numerical scoring key here. Model visible evidence
# and check its ordering, keeping the examiner's judgement a separate field.
OBSERVATIONS={
    'DM': [
        ('five-minute presentation on the new text plus defence and revision of an actual passage', [1,1,1]),
        ('addresses slides but cannot respond to a challenge', [1,1,0]),
        ('reads an unrelated script and cannot identify the written work', [0,0,0])],
    'E': [
        ('links new source to a position and negotiates a concrete alternative', [1,1,1]),
        ('clear prepared monologue but ignores the follow-up', [1,0,1]),
        ('cannot explain the source or sustain interaction', [0,0,0])],
    'B': [
        ('approved scope, traceable costs, verifiable conclusion and submission', [1,1,1]),
        ('recalculation fails despite complete supporting documents', [1,0,1]),
        ('no company approval, no evidence and no submission', [0,0,0])],
    'BP': [
        ('free delivery with cited costs, changed volume and limits', [1,1,1]),
        ('good delivery without source for the claimed savings', [1,0,1]),
        ('reads disconnected slides, offers no evidence or response', [0,0,0])],
    'BM': [
        ('explains purchase and VAT, shows calculation and adjusts for cash discount', [1,1,1]),
        ('correct invoice but no adjustment for cash discount', [1,1,0]),
        ('records payment as fresh cost, cannot reconcile or explain', [0,0,0])],
}
# ÖSZ Praxisreihe 40, p 63. Independent HUMAN evidence on an AHS B2 model
# performance. Its four dimensions cannot be substituted for a VBS verdict.
OESZ=[9,10,9,10]


def require(condition,reason):
    if not condition:raise ValueError(reason)


def verify():
    measures=numerical_spots()
    for k,(v,ref,tol) in measures.items():
        require(abs(v-ref)<=tol,'numeric reference '+k)
    sims=vectors()
    require(sims==load(FIXTURE),'Godot calibration vectors differ')
    halves=0
    count=0
    for term in MARKED:
        labels=reference(term)
        app=[(i,str(i)+s.rstrip('*'),s.endswith('*')) for i,line in enumerate(LAYOUT[term],1) for s in line.split()]
        require(labels==app,'official layout '+term)
        for pos,(i,name,half) in enumerate(labels):
            codes=['1']*42
            codes[pos]='H'
            blocks=[''.join(v for v,r in zip(codes,labels) if r[0]==n) for n in range(1,10)]
            require(bool(reconcile(term,blocks,41.5))==half,'half at '+term+' '+name)
            halves+=half
            count+=1
        for sim in (s for s in sims if s['term']==term):
            result=reconcile(term,sim['marks'],sim['points'])
            require(result and result['a']==sim['a'] and result['p']==sim['p'] and grade(sim['points'])==sim['grade'],term+' '+sim['scenario'])
            if sim['scenario']=='typical errors':
                require(result['documentation']==1,'missing method')
        values=[x['points'] for x in sims if x['term']==term][:4]
        require(values==sorted(set(values),reverse=True),'ordering '+term)
    for name,rubric,allow,passes in GERMAN:
        row=dict(key='D',rubric=rubric,grade=1,compensation=allow)
        require(grid_ok(row)==passes and all(criteria(row))==passes,'German '+name)
    # Catch accidental reuse of a different (AHS) human-assessment scale.
    foreign=dict(v=1,values=OESZ,decision=True,independent=True)
    require(compare(dict(key="E",flags=[True]*3,passed=True),foreign) is None,"AHS scale accepted as VBS")
    for key,samples in OBSERVATIONS.items():
        scores=[]
        for name,points in samples:
            row=dict(key=key,flags=list(map(bool,points)),passed=all(points))
            scores.append(sum(criteria(row)))
            ref=dict(values=points,decision=all(points),independent=True,v=1)
            require(compare(row,ref)['agree'],name)
            require(not (compare(row,dict(ref,decision=not all(points))) or {}).get('agree',False),name)
            if key=='B':
                review=dict(row,reader_checked=True,project_review=[[i+2,n] for i,n in enumerate(points)],grade=1,
                            weak='issue',action='repeat',evidence='page')
                require(project_confirmed(review)==all(points),'project sign-off')
        require(scores==[3,2,0],key+' checklist order')
    return dict(papers=len(MARKED),instructions=count,authorised_halves=halves,forbidden_halves=count-halves,
                numerical_recalculations=len(measures),maths_score_replays=len(sims),german_rule_cases=len(GERMAN),
                incompatible_reference_rejected=True,
                illustrative_checks=sum(map(len,OBSERVATIONS.values())),external_vbs_performances=0,
                evidence='Manual scoring boundary. No automatic evaluation of an essay, recording or project.')


if __name__=='__main__':
    print(json.dumps(verify(),indent=2))
