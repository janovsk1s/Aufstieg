"""Crosswalk. Short English analyst labels. Numbers follow the RIS annexes.
M indices after 3.x are bullet positions, not examiner-supplied subcodes.
"""
from pathlib import Path
import json

SKILLS = {}
def section(code, names):
    for i, label in enumerate(names.split('|'), 1):
        SKILLS[f'{code}.{i}'] = label

for i, line in enumerate([
    'Active listening|Spoken rhetoric|Voice and gesture|Speaker intent|Extract key messages',
    'Oral register|Inclusive speech|Audience argument|Prosody and gesture|Give feedback',
    'Discuss a position|Respond constructively|Conversation forms|Moderate|Workplace information',
    'Represent a group|Recite|Present with media',
    'Read for meaning|Read aloud',
    'Retrieve facts|Select relevant detail|Analyse verbal or visual material|Identify genres|Trace reasoning|Connect form to meaning',
    'Select media|Test and combine sources',
    'Interpret|Evaluate interests and quality',
    'Compare texts|Use prior experience|Perspectives and values',
    'Write to purpose|Address readers|Shape a text|Inclusive writing|Write from a visual',
    'Revise|Use digital writing tools',
    'Take notes|Structure notes|Annotate',
    'Bibliography|Quote and paraphrase',
    'Cohesion|Syntax and agreement|Morphology|Spelling|Punctuation',
    'Define|Choose words|Use reference tools',
    'Spot patterns of error|Prevent errors',
    'Language varieties|Multilingual comparisons',
    'Historical change|Institutional language change',
], 1):
    section('D.'+str(i), line)
for i,label in enumerate(['Media and opinion','Media affordances','Take a social position','Work and society','Popular culture'],19):
    SKILLS['D.'+str(i)] = label

for i, line in enumerate([
    'Follow conversation|Listen to a talk|Announcement details|Technical listening|Recorded attitudes|Video comprehension',
    'Scan long texts|Triage articles|Synthesise details|Correspondence|Read opinions|Specialist sources|Read beyond specialism|Instructions|Understand passages|Infer vocabulary|Check meaning',
    'Spontaneous discussion|Respond to proposals|Polite disagreement|Solve a problem together|Negotiate|Service encounters|Handle complaints|Exchange advice|Relay arguments|Conduct interview|Answer interview',
    'Structure a talk|Argue tradeoffs|Explain procedures|Combine sources aloud|Report experience|Express aims',
    'Narrative|Structured argument|Correspondence|Professional writing|Summarise sources|Application|Minutes|Practical notes'
],1):
    section('E.'+str(i),line)
for i,line in enumerate([
    'Number systems|Decimal and scientific notation|Units|Percentages|Complex plane and arithmetic',
    'Terms and formulae|Equations and inequalities|Systems|Geometry and trigonometry|Vectors and matrices',
    'Function families|Change representation|Properties and graphs|Inverses',
    'Sequences and convergence|Limits|Continuity and rates|Derivative rules|Integration and antiderivatives|Apply integrals',
    'Descriptive statistics|Regression and association|Probability|Distributions|Inference'
],1):
    section('M.3.'+str(i),line)
section('B.3.10', 'Economy and policy|Contract and law|Operations, sales and trade|Management and projects|Staff and pay|Accounts, tax and costing|Finance and investment|Entrepreneurship')
for prefix, names in [('M','Model and transfer|Compute|Interpret and document|Argue and communicate'),('B','Recall|Understand|Apply|Analyse|Develop a solution')]:
    for k,label in zip('ABCDE',names.split('|')):
        SKILLS[prefix+'.'+k]=label

# Catalogue positions are stable IDs in both editions. A reference is a training
# target. It never asserts that every sub-skill in a descriptor has been taught.
MA = ('1.1 1.2 1.3 1.2 1.4 1.1 '
      '2.1 2.1 2.1 2.2 2.4 2.1 2.3 2.3 2.2 3.1 3.3 2.4 '
      '3.1 3.2 3.1 3.3 3.1 3.1 3.3 3.3 3.1 3.1 '
      '4.2 4.3 4.4 4.4 4.5 4.5 4.5 4.6 '
      '5.1 5.1 5.3 5.3 5.4 5.4 '
      '1.1 2.5 2.4 3.1 4.1 3.4 4.4 5.2 5.4').split()
DE = '1.5 3.2 6.2 10.1 14.2 9.3 10.1 10.2 10.2 10.2 6.6 8.1 12.2 6.2 12.2 4.3'.split()
EN = '3.6 4.2 4.6 3.3 4.4 4.3 4.5 3.1 4.2 3.11 4.1 3.2'.split()
BW = '4 4 4 4 4 6 6 6 5 2 4 3 3 7'.split()
MAP = [prefix+code for prefix, rows in (('M.3.',MA),('D.',DE),('E.',EN),('B.3.10.',BW)) for code in rows]
MISSION = dict(ma=[19,2,4,12,11,14,17,23,15,27,29,31,35,37,39,40,41,42,43,44,45,46,47,48,49,50,0,3,5,7,13,16,20,28],
               bw=[86,90,88,91,89,87,84,84,85,85,86,86,92,92,79,79,80,82,81],
               en=[72,67,68,69,70,71,73,74,75,76,77,78],de=[59,63,58,57,61,62,60,64,66,55,65,51])
EXTRA = {f'm{i}':cat for i,cat in enumerate([1,5,6,0,11,6,18,7,10,36],1)}
EXTRA.update(d1=55,d2=55,e1=77,e2=77,b1=85,b2=84)
for i in range(16):
    EXTRA['g'+str(i)] = 55
GRAMMAR = '14.3 14.3 14.3 14.2 14.2 14.3 14.3 14.2 14.2 14.1 14.2 14.2 15.2 14.2 14.5 14.5'.split()
def target(lesson):
    if lesson.isdigit():return int(lesson)
    return EXTRA.get(lesson)

def competence(cat, lesson='', fmt='', area=''):
    if cat is None:
        return []
    code = MAP[cat]
    if lesson.startswith('g'):code='D.'+GRAMMAR[int(lesson[1:])]
    if lesson=='d2':code='D.14.3'
    if lesson=='e2':code='E.4.4'
    if cat==51 and fmt!='listening':code='D.6.1'
    if cat==65: return []  # exam logistics, not a curriculum skill
    if 67<=cat<=78 and fmt in ('number','arithmetic'): return []  # numbers in English
    if cat==81: return []  # checklist logistics
    return [code]
