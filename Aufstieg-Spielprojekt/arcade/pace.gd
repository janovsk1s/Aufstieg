extends RefCounted

## A small, bounded pacing policy for timed arithmetic. These thresholds
## are game tuning parameters, not a validated measure of fluency.
const WINDOW=10
const NEED=9
const CLEAN=4
const HEADROOM=.75
const STEP_PERCENT=8
const EASIEST=-3
const HARDEST=5

static func scale(step:int)->float:
	return 1.-clampi(step,EASIEST,HARDEST)*STEP_PERCENT*.01

## A strong operation cannot speed up an unfamiliar one. The overall
## ceiling makes an error on one operation ease even a mixed next item.
static func level(pace:Dictionary,operation:String="")->int:
	var ceiling=int(pace.get("overall",{}).get("step",0))
	if operation.is_empty():return ceiling
	var op=pace.get("ops",{}).get(operation,{})
	return mini(ceiling,int(op.get("step",0)))

static func record(pace:Dictionary,operation:String,ok:bool,seconds:float,budget:float,timeout:bool,first:bool):
	if budget<=0. or (ok and (not first or seconds<=0.)):return
	if not pace.has("overall"):pace.overall={}
	if not pace.has("ops"):pace.ops={}
	if not pace.ops.has(operation):pace.ops[operation]={}
	var op=pace.ops[operation]
	var easier=maxi(EASIEST,level(pace,operation)-(2 if timeout else 1))
	for sample in [pace.overall,op]:
		if not sample.has("trials"):sample.trials=[]
		if not ok:
			sample.step=easier
			# A missed retry still buys time, but isn't another independent
			# observation. Never promote from a string of repaired answers.
			if not first:
				sample.trials.clear()
				continue
		var trials=sample.trials
		trials.append(seconds/budget if ok else -1.)
		if trials.size()>WINDOW:trials.pop_front()
		if ok and trials.size()==WINDOW and ready(trials):
			sample.step=mini(HARDEST,int(sample.get("step",0))+1)
			# Another increase needs a completely fresh window.
			trials.clear()

static func ready(trials:Array)->bool:
	if trials.size()!=WINDOW:return false
	var correct=[]
	for i in WINDOW:
		if trials[i]>0.:correct.append(trials[i])
		elif i>=WINDOW-CLEAN:return false
	if correct.size()<NEED:return false
	correct.sort()
	var middle=int(correct.size()/2)
	var median=correct[middle] if correct.size()%2 else (correct[middle-1]+correct[middle])*.5
	return median<=HEADROOM

static func toggle_label(english:bool,on:bool)->String:
	if english:return "Auto pace   /   A" if on else "Fixed pace   /   A"
	return "Adaptiv   /   A" if on else "Feste Zeiten   /   A"

static func explanation(english:bool)->String:
	if english:return "Faster only after 9/10 correct first tries, including the last four. The median hit must use at most 75% of the time. A mistake eases the clock by one step, a timeout by two."
	return "Kürzer erst ab 9/10 richtigen Erstversuchen, die letzten vier davon richtig. Treffer brauchen im Median höchstens 75 % der Zeit. Bei Fehlern gibt es eine Zeitstufe mehr, bei Zeitablauf zwei."

static func clock_label(english:bool,step:int)->String:
	if step==0:return "Base time" if english else "Startzeit"
	var prefix="+" if step<0 else "−"
	return prefix+str(absi(step)*STEP_PERCENT)+(" % time" if english else " % Zeit")
