extends RefCounted

## Independent random stream per attempt. Only the next section of road
## needs to exist. Enemy types, timings and lanes vary independently.
const L=preload("res://flux/strecken.gd")
const SIZE=12
const JUMPS="jtuvw123"
const CROUCH="bh456"
var rng=RandomNumberGenerator.new()
var serial=0
var finish=0.
var previous=""
var generated=0
var fast=false

func setup(turbo:bool,number:=0):
	if number:rng.seed=number
	else:rng.randomize()
	fast=turbo
	finish=0.
	serial=0
	previous=""
	generated=0

static func pressure(wave:int):
	# A quick initial ramp tails into progressively smaller increases.
	# Movement and visual reaction still have a real lower time bound.
	var n=float(maxi(wave-1,0))
	return n/(n+5.25)

static func cruise(wave:int,turbo:bool):
	return (28.5+16.5*pressure(wave))*(L.TURBO_SPEED if turbo else 1.)

func choose(pool:String):
	var allowed=""
	for ch in pool:
		if previous!="":
			if (previous in JUMPS and ch in JUMPS) or (previous in CROUCH and ch in CROUCH):continue
			if ch==previous:continue
		allowed+=ch
	return allowed[rng.randi_range(0,allowed.length()-1)]

func build():
	generated+=1
	var wave=generated
	var pace=pressure(wave)
	var peak=cruise(wave,fast)+L.MAX_COMBO+10.
	var base=finish
	var code=""
	var distances=[]
	var quota=5+floori(5.5*pace)
	var gauntlet=wave%3==0
	# Random positions without replacement. Guarantee some rests and
	# reserve the final three attacks for Krone every third wave.
	var places=[]
	var reserved=3 if gauntlet else 0
	for i in SIZE-reserved:places.append(i)
	var attacks=[]
	for i in quota-reserved:attacks.append(places.pop_at(rng.randi_range(0,places.size()-1)))
	for i in SIZE:
		var boss=gauntlet and i>=SIZE-3
		var ch=""
		if i in attacks or boss:
			ch=choose("xhdt" if wave>1 else "xht")
		elif wave>=3 and (rng.randf()<.24+.52*pace or (i==places[0] and not gauntlet)):
			ch=choose("123456")
		else:
			ch=choose("jbllmmrr")
		var gap=lerpf(.775,.425,pace)+rng.randf_range(-.065,.070)
		# Each gap accommodates the highest possible speed, including a
		# late boost. Leave time to cross both lanes for paired actions.
		if ch.is_valid_int():gap=maxf(.61,gap+.10)
		elif ch in "lr":gap=maxf(.606,gap+.035)
		elif ch in "jbht":gap=maxf(.508,gap)
		else:gap=maxf(.467,gap)
		if i==0:gap+=.078
		if i==SIZE-3 and gauntlet:gap+=.06
		finish+=gap*peak
		code+=ch.to_upper() if boss else ch
		previous=ch
		distances.append(finish)
	var layout=L.compile_line(code,distances,base,-1,serial)
	serial+=layout.foes
	layout.pattern=code
	return layout
