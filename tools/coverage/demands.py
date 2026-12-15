"""Second, conservative review of the 84 sampled maths instructions.

Only exact candidate IDs or the explicitly reviewed four draws of a form may
satisfy an operation. Reviewer descriptions below substitute for exam text.
"""

# Each line preserves the print order of its scored instructions.
# A matching central operation must also satisfy the original format proxy.
# A dash in the comparison is represented by the absence of an approved ID.
DEMANDS={
 '2026-05':[
  'Draw an exponential from doubling data|Solve a shifted exponential for continuous time|Match graphs to derivatives|Recover an exponential base from two observations|Interpret a growth factor in words',
  'Calculate an upper binomial tail with a multi-event cutoff|Calculate a binomial expectation|Complete probabilities on a tree|Match two compound events to expressions',
  'Construct a symbolic area integral between two curves|Infer coefficient signs from a graph|Find full height from a cubic extremum and a boundary|Compare two cylinder volumes as a percentage',
  'Infer a flank angle from a change of diameter|Estimate volume with suitable units|Draw two piecewise distance graphs',
  'Compute dispersion from a raw table|Judge claims about location and spread including a change to the data|Form a three-variable system from totals and relative prices|Complete claims about quartiles from plots',
  'Identify an incorrect motion statement|Recover braking distance from a triangular velocity graph|Give a line equation|Find brace length in a compound diagram',
  'State the general arithmetic term|Recover an arithmetic term index|Find maximum completed rows by inverting a sum|Place four objects by membership in three sets|Shade a compound expression on three sets|Find a symmetric central normal interval|Prove equality of two different normal tails',
  'Find logarithmic model coefficients|Verify percentage deviation from an external estimate|Convert intake rates and units to years|Match regions to set descriptions',
  'Recover an angle from a gradient|Complete signed force coordinates|Identify the invalid vector relation|Express an unknown side via the sine rule|Use motion data and sine rule together|Fit a quadratic regression|Solve for a crossing time from a fitted quadratic'],
 '2026-09':[
  'Convert point and derivative conditions to a linear system|Justify minimum degree from inflections|Read a vertical offset|Identify an invalid area expression',
  'Recover distance from a piecewise velocity graph|Draw a deceleration segment|Read missing values on a normal distribution plot|Compute a lower normal tail',
  'Complete a scientific notation exponent|Find relative increase from two totals|Evaluate properties of an exponential|Relate two exponential models at different times',
  'Calculate a probability from frequency data|Interpret a binomial complement in words|Evaluate growth claims from a graph|Read a tangent slope|Build a line from two points',
  'Read a polynomial intercept|Read derivative signs from a diagram|Form a three-variable system from relationships and totals',
  'Calculate an angle from both legs|Calculate horizontal displacement from a sloping length|Match summary statistics to expressions|Complete a box plot from data',
  'Draw the start given end and displacement|Calculate magnitude of a displacement|Calculate the angle between vectors|Give vector components symbolically',
  'Complete a probability tree|Complete a probability mass table from branches|Compute a discrete expectation from a table|Fill in Venn region counts|Explain a highlighted region verbally|Match persons to expressions|Fit an exponential by regression|Interpret regression sign and units',
  'Convert currency and report scaled revenue|Give a geometric recurrence|Find an individual geometric term|Compare two geometric patterns|Combine two angles in a diagram|Identify a length from a formula']}

# tuple of accepted forms, then why the topic/format proxy can overstate a match.
# Each numeric pair is (catalogue, form). A string is one legacy maths desk ID.
REVIEW={
 '2026-05/1/2': ([], 'Whole-step decay lacks the shifted asymptote and continuous solution.'),
 '2026-05/1/4': ([], 'In the drills the growth factor is given.'),
 '2026-05/1/5': ([], 'Computing a value does not practise interpreting the factor.'),
 '2026-05/2/1': ([(40,1)], 'The capacity case requires an upper tail beyond one event. The older case asks for a lower tail.'),
 '2026-05/2/2': ([], 'A tail probability is different from the expected count.'),
 '2026-05/3/1': ([], 'The rate task asks for a value, not construction of the integral.'),
 '2026-05/3/2': ([], 'The water arc asks for a vertex time without a diagram.'),
 '2026-05/3/3': ([], 'Quadratic optimum with fixed bounds lacks the cubic and vertical separation.'),
 '2026-05/3/4': ([], 'The percentage drills do not require calculating both volumes.'),
 '2026-05/4/1': ([], 'A missing leg must first be recovered from two widths.'),
 '2026-05/4/3': ([], 'Plotting one point cannot train two motion graphs.'),
 '2026-05/5/2': (['pick-2'], 'Both require evaluating claims about mean, median and range after changing the data.'),
 '2026-05/5/3': ([('model',0)], 'The explicit system requires total, relative price and absolute difference as separate constraints.'),
 '2026-05/6/2': ([], 'An algebraic velocity function is supplied in the drill. The graph must be decoded in the paper.'),
 '2026-05/7/1': ([], 'A sum is different from a general term.'),
 '2026-05/7/2': ([], 'An inverse term index is missing.'),
 '2026-05/7/3': ([], 'A forward total lacks the inverse step and the final integer decision.'),
 '2026-05/7/4': ([(42,0)], 'Same three-circle placement operation.'),
 '2026-05/7/5': ([(42,1)], 'Same region selection from a compound set expression.'),
 '2026-05/7/6': ([], 'A one-sided quantile omits splitting a central interval across tails.'),
 '2026-05/7/7': ([], 'A single tail does not prove equivalence.'),
 '2026-05/8/2': ([], 'Requires a model prediction before the denominator choice.'),
 '2026-05/9/1': ([], 'Side and hypotenuse are given in the drill. Converting a slope to an angle requires a different ratio.'),
 '2026-05/9/2': ([], 'Vector magnitude does not give signed coordinates.'),
 '2026-09/1/1': ([('model',1)], 'Two point equations and the zero-slope equation are required, not just the fitted coefficients.'),
 '2026-09/1/2': ([], 'Locating a minimum is different from defending a degree.'),
 '2026-09/1/3': ([], 'Vertex time does not test a vertical offset.'),
 '2026-09/2/1': ([], 'The practice velocity is one analytic expression. Reading a graph in pieces is missing.'),
 '2026-09/2/4': ([(41,0)], 'Same lower-tail computation.'),
 '2026-09/3/2': ([(4,1)], 'Both require selecting the comparison base and computing a relative increase.'),
 '2026-09/4/2': ([], 'The complement drill asks for a number instead of a contextual interpretation.'),
 '2026-09/5/1': ([], 'A vertex calculation does not test intercept reading.'),
 '2026-09/5/3': ([('model',0)], 'Total and direct relationships between three unknowns must each be represented.'),
 '2026-09/6/1': ([], 'The inverse-trig drill supplies a hypotenuse. The paper requires the ratio of two legs.'),
 '2026-09/6/2': ([], 'The given length in practice is horizontal. The required projection is missing.'),
 '2026-09/7/1': ([], 'The drill draws the final point. The paper gives the end and asks for the start.'),
 '2026-09/7/2': ([(43,0)], 'Both require calculating a planar vector magnitude. The exercise adds two vectors first.'),
 '2026-09/7/3': ([], 'A length exercise does not require a dot product or angle.'),
 '2026-09/7/4': ([], 'No symbolic component entry.'),
 '2026-09/8/2': ([], 'Expected value cannot replace constructing a probability distribution.'),
 '2026-09/8/3': ([(50,0)], 'Both require calculating an expectation once the probabilities are known.'),
 '2026-09/8/4': ([], 'Object membership does not test deriving missing region counts.'),
 '2026-09/9/2': ([], 'Computing a sum does not elicit a recurrence.'),
 '2026-09/9/3': ([], 'A geometric sum does not require reporting an individual term.'),
 '2026-09/9/5': ([], 'The individual inverse ratio omits constructing and adding two angles.')}

def order():
    return {f'{term}/{i}/{j}':label for term,problems in DEMANDS.items()
            for i,group in enumerate(problems,1) for j,label in enumerate(group.split('|'),1)}

def accepted(methods):
    for method in methods:
        if isinstance(method,str):
            yield 'math/'+method
        else:
            c,form=method
            for draw in range(4):
                if c=='model':yield f'paper-drill/model-13-{form}-{draw}'
                else:yield f'paper-drill/paper-{c:02d}-{form}-{draw}'

def review(units):
    labels=order()
    result=[]
    positions = {key:i for i,key in enumerate(labels,1)}
    for unit in units:
        if unit['subject']!='ma':
            continue
        key=unit['unit']
        label=labels.pop(key)
        lookup=unit['item_ids'].split()
        if any(not k.startswith('sheet/') for k in lookup) and key not in REVIEW:
            raise ValueError('review new match '+key)
        methods,why=REVIEW.get(key,([], 'No matching topic and format in the release sample.'))
        # A sheet ID is approved only for its own operation, never for an
        # adjacent task with the same catalogue label. Covered by audit_pages.
        sheets=[k for k in lookup if k.startswith(f'sheet/w{positions[key]:03}-')]
        refs=sorted((set(accepted(methods)) & set(lookup)) | set(sheets))
        if sheets:
            why='Dedicated paper exercise and point guide for this operation. No claim of equivalent difficulty.'
        result.append(dict(unit=key,component=unit['component'],catalogue=unit['catalogue'],format=unit['format'],
                           demand=label,topic_format=bool(lookup),narrow=bool(refs),matched_ids=' '.join(refs),comment=why))
    if labels:raise ValueError('unmatched scoring positions')
    return result

def write(directory,units,rows):
    from .report import csv_write, opportunities
    now=review(units)
    base=review(opportunities({k:v for k,v in rows.items() if not k.startswith(('paper-drill/','sheet/'))}))
    prior=review(opportunities({k:v for k,v in rows.items() if not k.startswith("sheet/")}))
    for b,old,a in zip(base,prior,now,strict=True):
        if b['unit']!=a['unit']:raise ValueError('order changed')
        a['original_narrow']=b['narrow']
        a['prior_280']=old['narrow']
    csv_write(directory/'math-demand.csv',now)
    return dict(original_270=sum(r['narrow'] for r in base),before=sum(r['narrow'] for r in prior),after=sum(r['narrow'] for r in now),total=len(now))
