extends RefCounted

## Independent streams for obstacles, visuals and (in endlos.gd) late lane
## decisions. A fixed seed is reproducible for cue tests and film capture.
const L=preload("res://flux/strecken.gd")
const SIZE=12
const HISTORY=8
const JUMPS="jtuvw123"
const CROUCH="bh456"
var rng=RandomNumberGenerator.new()
var lights=RandomNumberGenerator.new()
var serial=0
var finish=0.
var previous=""
var generated=0
var fast=false
var crowns_at=0
var sky=-1
var recent=[]
var opening={}

func setup(turbo:bool,number:=0,history:=[]):
	if number:rng.seed=number
	else:rng.randomize()
	lights.seed=rng.seed^4056723
	fast=turbo
	finish=0.
	serial=0
	previous=""
	generated=0
	recent=history
	opening={}
	sky=int(recent[0].sky) if recent else -1
	next_sky()

func next_sky():
	# Sample without the current lighting preset, including across retries.
	var count=L.SKY.size()
	var next=lights.randi_range(0,count-2 if sky>=0 else count-1)
	sky=next+1 if sky>=0 and next>=sky else next
	return sky

static func pressure(wave:int):
	# A quick initial ramp tails into progressively smaller increases.
	# Movement and visual reaction still have a real lower time bound.
	var n=float(maxi(wave-1,0))
	return n/(n+5.25)

static func cruise(wave:int,turbo:bool):
	return (28.5+16.5*pressure(wave))*(L.TURBO_SPEED if turbo else 1.)

static func action(ch:String):
	if ch in JUMPS:return "j"
	if ch in CROUCH:return "b"
	if ch in "dx":return "x"
	return ch

func choose(pool:String,prior:String,skip:String):
	var allowed=""
	for ch in pool:
		if prior!="":
			if (prior in JUMPS and ch in JUMPS) or (prior in CROUCH and ch in CROUCH):continue
			if ch==prior:continue
		if action(ch) in skip:continue
		allowed+=ch
	return allowed[rng.randi_range(0,allowed.length()-1)]

func sequence(pace:float,boss_at:int,quota:int):
	var code=""
	var moves=""
	var first_attack=""
	var prior=previous
	var avoid=recent[0] if generated==1 and recent else {}
	var places=[]
	var attacks=[]
	for i in SIZE:
		if boss_at>=0 and i>=boss_at and i<boss_at+3:attacks.append(i)
		else:places.append(i)
	# Vary the onset of a burst as well as which enemy leads it.
	if generated==1:attacks.append(places.pop_at(rng.randi_range(0,3)))
	while attacks.size()<quota:
		attacks.append(places.pop_at(rng.randi_range(0,places.size()-1)))
	for i in SIZE:
		var boss=boss_at>=0 and i>=boss_at and i<boss_at+3
		var skip=""
		if i==0 and avoid:skip=avoid.moves[0]
		var ch=""
		if i in attacks:
			if first_attack=="" and avoid:skip+=avoid.foe
			ch=choose("xhdt",prior,skip)
			if first_attack=="":first_attack=action(ch)
		elif (generated>1 or i>=4) and rng.randf()<.17+.54*pace:
			ch=choose("123456",prior,skip)
		else:
			# The centre lane requires no response at spawn.
			ch=choose("jbllrr" if generated==1 and i==0 else "jbllmmrr",prior,skip)
		code+=ch.to_upper() if boss else ch
		moves+=action(ch)
		prior=ch
	return {"code":code,"moves":moves,"foe":first_attack}

func build():
	generated+=1
	var wave=generated
	var pace=pressure(wave)
	var peak=cruise(wave,fast)+L.MAX_COMBO+10.
	var base=finish
	var distances=[]
	# One three-hit Crown in every three-wave block, two to four waves
	# apart. Neither the wave nor the position within it is fixed.
	if wave%3==1:crowns_at=wave+rng.randi_range(1,2)
	var boss_at=rng.randi_range(1,SIZE-3) if wave==crowns_at else -1
	var quota=clampi(5+floori(5.5*pace)+rng.randi_range(0,1),5,10)
	var line=sequence(pace,boss_at,quota)
	if wave==1:
		# Compare the required actions, not the model names. A low bar
		# and a ground sweep both mean jump. Keep generation bounded.
		for attempt in 24:
			if not recent.any(func(old):return line.moves.begins_with(old.moves)):break
			line=sequence(pace,boss_at,quota)
		opening={"moves":line.moves.left(5),"foe":line.foe,"sky":sky}
	var code:String=line.code
	for i in SIZE:
		var ch=code[i].to_lower()
		var gap=lerpf(.775,.425,pace)+rng.randf_range(-.148,.149)
		# Keep the original minimum reaction and double-lane budgets at
		# peak speed. A shorter beat never requires an earlier input.
		if ch.is_valid_int():gap=maxf(.61,gap+.10)
		elif ch in "lr":gap=maxf(.606,gap+.035)
		elif ch in "jbht":gap=maxf(.508,gap)
		else:gap=maxf(.467,gap)
		if i==0:gap+=.078
		if i==boss_at:gap+=.06
		finish+=gap*peak
		previous=ch
		distances.append(finish)
	var layout=L.compile_line(code,distances,base,-1,serial)
	serial+=layout.foes
	layout.pattern=code
	return layout
