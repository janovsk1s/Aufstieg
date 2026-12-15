extends RefCounted

## Read the learning log only. A matching subject or a nearby calculation
## never clears a specific error. Question selection in the runner is separate.
var targets={}
var rng=RandomNumberGenerator.new()

func setup(rows):
	rng.randomize()
	for item in rows:
		for key in item.gates:targets[key]=item.id

func target(row):
	return targets.get(row.id+"."+str(int(row.variant)),"")

func suggest(history,items):
	var resolved={}
	for offset in history.size():
		var entry=history[history.size()-1-offset]
		var id=target(entry)
		if id.is_empty() or id in resolved:continue
		if entry.correct and not entry.guess:
			# Recognising an option does not cancel a request to type a number.
			if entry.typed:resolved[id]=true
			continue
		if int(items.get(id,{}).get("through",-1))<int(entry.get("token",0)):return id
		resolved[id]=true
	return ""

static func tally(rows):
	var counts={"typed":0,"typed_ok":0,"chosen":0,"chosen_ok":0,"skipped":0}
	for entry in rows:
		if entry.get("skipped",false):
			counts.skipped+=1
			continue
		var field="typed" if entry.typed else "chosen"
		counts[field]+=1
		if entry.correct and not entry.guess:counts[field+"_ok"]+=1
	return counts

# x in 3..9, y in 4..13 and z in 2..6. Ask for the same operation in
# alternating situations. Every numeric answer terminates in base ten.
static func values(id,x,y,z):
	var a={"x":x,"y":y,"z":z}
	var rate=[10,20,25,30,40][z-2]
	match id:
		"gate-total":
			a.key=x+y*z
		"gate-meet","gate-less":
			a.base=x+2*y
			a.price=z+2
			a.key=y+int(id=="gate-less")
		"gate-count":
			a.total=x+y*z
			a.key=y
		"gate-discount","gate-before":
			a.price=y*20
			a.rate=rate
			a.keep=100-rate
			a.reduced=a.price*a.keep/100
			a.key=a.price if id=="gate-before" else a.reduced
		"gate-twice":
			a.rate=10*z
			a.keep=100-a.rate
			a.start=100*x
			a.next=a.start*a.keep/100
			a.key=a.next*a.keep/100
		"gate-thousand":
			a.total=1000*z
			a.n=x*z
			a.key=x
		"gate-up","gate-down":
			a.start=100+y
			a.key=x if id=="gate-up" else -x*.5
			a.duration=2*z
			a.end=a.start+a.duration*a.key
			a.change=a.end-a.start
		"gate-instant":
			a.slope=2*z
			a.key=a.slope*x
		"gate-median":
			a.key=x+y
			a.list=[a.key+z,a.key-2,a.key+z+9,a.key-1,a.key]
		"gate-mean":
			a.key=x+y
			a.list=[a.key-2,a.key+z,a.key-z,a.key+2]
			a.sum=4*a.key
		"gate-relative":
			a.total=100*z
			a.n=y*z
			a.key=y
		"gate-sector":
			a.total=36*z
			a.n=y*z
			a.key=10*y
		"gate-spread":
			a.low=x+2
			a.high=a.low+y
			a.key=y
			a.list=[x,x+1,x+3,x+4,a.high-2,a.high-1,a.high+1,a.high+z]
		"gate-cross":
			a.key=x+y
		"gate-distance":
			a.goal=4*y
			a.measured=a.goal-x*.5
			a.key=x*.5
		"gate-inverse":
			a.before=z
			a.after=2*z
			a.hours=2*x
			a.work=a.hours*z
			a.key=x
		"gate-square":
			a.key=x*x
		"gate-root":
			a.factor=x*x
			a.key=x
		"gate-maximum":
			a.coefficient=2*y
			a.key=y
		"gate-minimum":
			if a.y==a.x:a.y+=1
			a.key=a.y
		"gate-axis":
			if a.y==a.x:a.y+=1
			a.key=x
		"gate-product":
			a.key=1-z*x
		"gate-turn":
			a.coefficient=3*x
			a.second=6*x
			a.key=x
		"gate-add":
			a.n=x+1
			a.key=y+x*z
		"gate-double":
			a.n=z+1
			a.key=y*int(pow(2,z))
		"gate-sum":
			a.last=y+4*z
			a.key=5*(y+2*z)
		"gate-decay":
			a.start=16*y
			a.next=12*y
			a.key=9*y
	if a.has("list"):
		for i in a.list.size():a[str(i+1)]=a.list[i]
		a.erase("list")
	return a

static func render(words,variables,page,english):
	var formatted={}
	for k in variables:
		var label=str(float(variables[k])).trim_suffix(".0").replace("-","−")
		formatted[k]=label if english else label.replace(".",",")
	return [words[0],words[2+page].format(formatted),words[4].format(formatted),words[1]+"   ___"]

func generate(pattern,state,library):
	var recent=state.get("answers",[]).duplicate()
	# Also avoid giving the original gate's answer in the follow-up.
	for key in pattern.gates:
		var source=library[key.get_slice(".",0)][int(key.get_slice(".",1))]
		if source.size()==6:recent.append(source[5])
	var vars={}
	for n in 64:
		var x=rng.randi_range(3,9) if n<54 else 3+n%7
		var y=rng.randi_range(4,13) if n<54 else 4+n%10
		var z=rng.randi_range(2,6)
		vars=values(pattern.id,x,y,z)
		if not recent.any(func(n):return float(n)==float(vars.key)):break
	var page=int(state.get("attempts",0))%2
	return {"id":pattern.id,"catalogue":pattern.catalogue,"kind":"short","follow":true,"page":page,"key":vars.key,
		"de":render(pattern.de,vars,page,false),"en":render(pattern.en,vars,page,true)}
