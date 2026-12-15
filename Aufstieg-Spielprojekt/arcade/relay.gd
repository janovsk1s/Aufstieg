extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Each hit supplies the next operand. After every three single steps a
## fourth, compound problem requires an untyped intermediate result. A
## missed link is replaced with new numbers at the same position.
const CALC=preload("res://arcade/rechnen.gd")
const Pace=preload("res://arcade/pace.gd")
const OPS=[" + "," − "," × "," ÷ "]
const BURST=.115
const LIVES=3
const LENGTH=4
const RESERVE=[9.,7.5,6.]
var rng:=RandomNumberGenerator.new()
var profile={}
var run={}
var prior={}
var observer:WeakRef
var elapsed=1.

func setup(data):
	rng.randomize()
	if not data.has("relay"):data.relay={}
	profile=data.relay
	profile.merge({"current":{},"best":{},"last":{},"openings":[],"rounds":0,"adaptive":true,"pace":{}})
	run=profile.current
	if not run.is_empty():
		for k in ["level","hits","lives","combo","longest","timeouts","score","attempts"]:run[k]=int(run[k])

static func n(x):
	return str(int(x)).replace("-","−")

static func term(step):
	return OPS[int(step.op)]+str(int(step.b))

static func expression(q):
	var first=n(q.a)+term(q.steps[0])
	if q.steps.size()==1:return first
	return "("+first+")"+term(q.steps[1])

static func workings(q):
	var rows=[]
	var v=q.a
	for step in q.steps:
		rows.append(n(v)+term(step)+" = "+n(step.value))
		v=step.value
	return rows

func start(level:int):
	if not run.is_empty():return
	prior={}
	elapsed=1.
	run={"level":clampi(level,0,2),"hits":0,"lives":LIVES,"combo":0,"longest":0,"elapsed":0.,
		"adaptive":profile.adaptive,"first_n":0,"first_correct":0,"retry":false,
		"attempts":0,"timeouts":0,"score":0,"phase":"solve","tail":[],"mistakes":[],"times":[],"recent":[]}
	if run.adaptive:run.pace=profile.pace.get(str(run.level),{}).duplicate(true)
	profile.current=run
	var seed_number=0
	for i in 12:
		seed_number=rng.randi_range(13+9*level,37+24*level)
		if seed_number not in profile.openings:break
	profile.openings.append(seed_number)
	if profile.openings.size()>8:profile.openings.pop_front()
	next(seed_number)
	run.time=capacity()

func stage():
	return 1+int(run.hits/LENGTH)

func operation():
	# Don't attribute a two-step error to either of its component steps.
	return "double" if run.q.steps.size()>1 else str(int(run.q.steps[0].op))

func pressure():
	return Pace.level(run.pace) if run.get("adaptive",false) else 0

func refill_step():
	return Pace.level(run.pace,operation()) if run.get("adaptive",false) else 0

func capacity():
	return maxf(4.5,RESERVE[run.level]*Pace.scale(pressure()))

func refill():
	var extra=1.2 if run.q.steps.size()>1 else 0.
	return (3.10-.33*run.level+extra)*Pace.scale(refill_step())

func draw(a:int,tier:int,prev:int,unused:int):
	var ceiling=[68,118,180,260,400,560,780][tier]
	var scale=[19,29,44,59,84,108,149][tier]
	var options=[]
	var answer=0
	for k in range(2,7+mini(tier*2,9)):
		if a%k==0 and absi(a/k)>=3:options.append([3,k,int(a/k)])
		if absi(a*k)<=ceiling:options.append([2,k,a*k])
	for i in 6:
		var b=rng.randi_range(6,scale)
		if absi(a+b)<=ceiling:options.append([0,b,a+b])
		if a-b>=3 or (tier>=2 and a-b<=-3 and absi(a-b)<=ceiling):options.append([1,b,a-b])
	# When the chain nears a limit, draw a larger counter-step to
	# return to multiplication range. The result is always an integer.
	if absi(a)>ceiling*.46:
		var dest=rng.randi_range(7,mini(58,int(ceiling*.36)))
		options.append([1 if a>0 else 0,absi(a-dest),dest])
	var best=-INF
	var selected=[]
	for candidate in options:
		var op:int=candidate[0]
		var b:int=candidate[1]
		var value:int=candidate[2]
		if absi(value)<3 or absi(value)>ceiling or value==a:continue
		var rank=rng.randf()*3.
		if value==unused:rank-=8.
		if op==prev:rank-=3.9
		if op>=2:rank+=.8
		if tier>=2 and b%10==0:rank-=.4
		if op==1 and a>0 and b>a and tier>=2:rank+=.22
		if rank>best:
			best=rank
			selected=candidate
	if selected.is_empty():
		answer=13 if a!=13 else 17
		selected=[0 if a<answer else 1,absi(a-answer),answer]
	return {"op":selected[0],"b":selected[1],"value":selected[2]}

func next(number:int):
	# Stages still mark the four-link rhythm. Only demonstrated fluency
	# raises the operand range. Fixed Pro exposes the hardest range at once.
	var tier=mini(6,run.level*2+maxi(0,pressure())) if run.get("adaptive",false) else run.level*3
	var count=2 if (run.hits+1)%LENGTH==0 else 1
	var old=run.get("q",{})
	var prev=-1 if old.is_empty() else int(old.steps.back().op)
	var skip=0 if old.is_empty() else int(old.a)
	var q={}
	for attempt in 32:
		var steps=[]
		var v=number
		for i in count:
			var row=draw(v,tier,prev if i==0 else int(steps[0].op),skip if i==0 else number)
			steps.append(row)
			v=int(row.value)
		q={"a":number,"steps":steps,"value":v}
		if v!=number and v!=skip and expression(q) not in run.recent:break
	run.recent.append(expression(q))
	if run.recent.size()>14:run.recent.pop_front()
	run.q=q
	run.draft=""
	run.phase="solve"
	run.age=0.

func type_key(ch:String):
	if run.is_empty() or run.phase!="solve":return "none"
	if not prior.is_empty() and elapsed<BURST and ch.is_valid_int():
		if observer:Trace.retract(observer.get_ref())
		run.clear()
		run.merge(prior.run)
		rng.state=prior.state
		prior={}
		var delay=elapsed
		elapsed=1.
		if tick(delay):return "miss"
	var before=run.draft
	if ch=="⌫":run.draft=before.left(maxi(0,before.length()-1))
	elif ch in ["-","−"]:run.draft=before.trim_prefix("-") if before.begins_with("-") else "-"+before
	elif before.length()<7 and ch.is_valid_int():run.draft+=ch
	if run.draft==before:return "none"
	if str(run.draft).is_valid_int() and int(run.draft)==int(run.q.value):
		prior={"run":run.duplicate(true),"state":rng.state}
		elapsed=0.
		submit()
		return "hit"
	return "edit"

func submit(timeout=false):
	if run.is_empty() or run.phase!="solve":return false
	if not timeout and not str(run.draft).is_valid_int():return false
	var ok=not timeout and int(run.draft)==int(run.q.value)
	var gain=refill()
	var first=not run.get("retry",false)
	var row={"q":run.q,"ok":ok,"typed":run.draft,"seconds":run.age,"timeout":timeout,"position":run.hits+1,
		"first":first,"allowance":gain}
	if observer:
		var id=Trace.instance_id("generator/relay/"+str(int(run.q.steps[0].op)),run.q)
		Trace.mark(observer.get_ref(),id,ok,run.age,false,{"kind":"timeout" if timeout else "answer",
			"automatic":not prior.is_empty(),"first":first,"instant_mode":true})
	if first and run.has("first_n"):
		run.first_n+=1
		run.first_correct+=int(ok)
	if run.get("adaptive",false):
		# Compare to the sustainable refill on this link, never the whole
		# reserve. A banked surplus shouldn't turn a slow hit into a fast one.
		Pace.record(run.pace,operation(),ok,run.age,gain,timeout,first)
	run.attempts+=1
	run.tail.append(row)
	if run.tail.size()>12:run.tail.pop_front()
	if not ok:
		prior={}
		run.mistakes.append(row)
		run.lives-=1
		run.combo=0
		if timeout:run.timeouts+=1
		run.phase="feedback"
		return true
	run.retry=false
	var value=int(run.q.value)
	run.hits+=1
	run.combo+=1
	run.longest=maxi(run.longest,run.combo)
	run.times.append(run.age)
	if run.times.size()>101:run.times.pop_front()
	var bonus=roundi(clampf(1.-run.age/gain,0.,1.)*30.)
	row.points=100*run.q.steps.size()+bonus+mini(20,run.combo)
	run.score+=row.points
	var reserve=minf(capacity(),run.time+gain)
	row.gain=reserve-run.time
	run.time=reserve
	next(value)
	return true

func tick(dt:float):
	if run.is_empty() or run.phase!="solve":return false
	elapsed+=dt
	if elapsed>=BURST and not prior.is_empty():prior={}
	var spend=clampf(dt,0.,run.time)
	run.time-=spend
	run.age+=spend
	run.elapsed+=spend
	if run.time<=.00001:return submit(true)
	return false

func continue_after_miss():
	if run.is_empty() or run.phase!="feedback":return
	if run.lives<=0:
		finish()
		return
	run.retry=true
	run.time=capacity() if run.get("adaptive",false) else maxf(run.time,capacity()*.8)
	next(int(run.q.a))

func record_key(level:int):
	var auto=profile.adaptive if run.is_empty() else run.get("adaptive",false)
	return str(level)+("-auto" if auto else "")

func best(level:int):
	return profile.best.get(record_key(level),{})

func finish():
	if run.is_empty() or run.attempts==0:return false
	var previous=best(run.level)
	var entry={"level":run.level,"hits":run.hits,"attempts":run.attempts,"timeouts":run.timeouts,"score":run.score,
		"longest":run.longest,"elapsed":run.elapsed,"median":CALC.median(run.times)}
	if run.has("first_n"):
		entry.merge({"first_n":run.first_n,"first_correct":run.first_correct,"adaptive":run.adaptive})
	if run.get("adaptive",false):profile.pace[str(run.level)]=run.pace
	var record=entry.hits>0 and (previous.is_empty() or entry.hits>previous.hits or
		(entry.hits==previous.hits and (entry.attempts<previous.attempts or
		(entry.attempts==previous.attempts and entry.elapsed<previous.elapsed))))
	if record:profile.best[record_key(run.level)]=entry.duplicate()
	entry.record=record
	entry.mistakes=run.mistakes
	entry.tail=run.tail
	profile.last=entry
	profile.rounds=int(profile.rounds)+1
	profile.current={}
	run=profile.current
	prior={}
	return true
