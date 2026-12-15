extends SceneTree

const Readings=preload("res://aurora/readings.gd")
const MAXIMA={"task":177,"hint":90,"reason":148}
const OPERANDS=[[2,4],[3,4],[4,5],[3,4],[3,5],[2,3],[3,4],[3,4],[3,5],[3,3]]
const UNITS=["kg","boxes","min","seats","kWh","Wh","€","€","°","MB"]
const SAMPLES=512
var numbers=RegEx.new()
var checks=0
var failures=0
var widths={"task":0,"hint":0,"reason":0,"row":0}
var printed={}

func check(condition,note):
	checks+=1
	if condition:return
	failures+=1
	if not printed.has(note) and printed.size()<16:
		print("FAIL  ",note)
		printed[note]=true

func _initialize():
	numbers.compile("[0-9]+")
	for leg in 5:
		for risk in 2:run_leg(leg,risk)
	for outside in [-1,5]:
		check(Readings.make(outside,0,true,RandomNumberGenerator.new()).is_empty(),"invalid district")
	print("AURORA radar    ",5*2*SAMPLES*2," localized readings    ",checks," checks    ",failures," failures")
	print("Max lengths    ",widths)
	quit(int(failures>0))

func values(text:String)->Array:
	var result=[]
	for number in numbers.search_all(text):result.append(number.get_string().to_int())
	return result

func family(leg:int,task:String)->int:
	# Detect the problem solely by the vocabulary in the visible prompt.
	match leg:
		0:return 0 if " kg" in task else 1
		1:return 2 if ":" in task else 3
		2:return 4 if "kWh" in task else 5
		3:return 6 if "nights" in task else 7
		4:return 8 if "°" in task else 9
	return -1

func row_values(card:Dictionary,f:int,en:bool)->Array:
	var result=[]
	var unit=UNITS[f]
	if not en:
		if f==1:unit="Kisten"
		elif f==3:unit="Plätze"
	check(card.rows.is_typed() and card.rows.get_typed_builtin()==TYPE_STRING,"typed string rows")
	check(card.rows.size()==3 and card.correct is int and card.correct in [0,1,2],"grid shape")
	for row in card.rows:
		widths.row=maxi(widths.row,row.length())
		var parsed=values(row)
		check(parsed.size()==1 and row.length()<=11,"one short value per row")
		var n=parsed[0]
		var label="€"+str(n) if en and unit=="€" else str(n)+("" if unit=="°" else " ")+unit
		check(row==label and n>0 and n not in result,"unique plausible values and localized units")
		result.append(n)
	for field in MAXIMA:
		var line=card[field]
		widths[field]=maxi(widths[field],line.length())
		check(line.length()<=MAXIMA[field] and not line.is_empty(),"length "+field+" "+str(f))
		check(not line.contains("%d") and not line.contains("%s") and not line.contains("\n"),"no format tokens")
	check(("beacon" if en else "Funkfeuer") in card.task and card.task.ends_with("?"),"beacon question")
	return result

func run_leg(leg:int,risk:int):
	var rng=RandomNumberGenerator.new()
	var combinations={}
	var prompts={}
	for f in [2*leg,2*leg+1]:
		combinations[f]={}
		prompts[f]={}
	for i in SAMPLES:
		var seed_number=9813+10007*leg+1373*risk+i
		rng.seed=seed_number
		var en=Readings.make(leg,risk,true,rng)
		var state=rng.state
		rng.seed=seed_number
		var de=Readings.make(leg,risk,false,rng)
		check(state==rng.state and de.correct==en.correct,"language independent random stream")
		if i<8:
			var replay=RandomNumberGenerator.new()
			replay.seed=seed_number
			check(Readings.make(leg,risk,true,replay)==en,"seed replay")
		var f=family(leg,en.task)
		check(en.size()==5 and de.size()==5,"only learner fields and answer index")
		var choices=row_values(en,f,true)
		check(choices==row_values(de,f,false),"same values in the same order")
		var args=values(en.task)
		check(args==values(de.task) and values(de.reason)==values(en.reason),"same visible quantities and solution")
		if args.size()!=OPERANDS[f][risk]:
			check(false,"missing visible data "+str(f))
			continue
		var expected=solve(f,risk,args)
		check(is_equal_approx(float(choices[en.correct]),float(expected)),"independent solution "+str(f))
		check(choices[en.correct] in values(en.reason),"worked answer "+str(f))
		check(de.hint!=en.hint and de.reason!=en.reason,"translated support")
		prompts[f][en.task]=true
		var sorted=choices.duplicate()
		sorted.sort()
		var axis=sorted.find(choices[en.correct])*3+en.correct
		combinations[f][axis]=int(combinations[f].get(axis,0))+1
		if i==0 and risk and leg==1:print("Example    ",en)
	for f in combinations:
		check(prompts[f].size()>=50,"procedural variety "+str(f))
		check(combinations[f].size()==9,"all magnitude and position combinations "+str(f))
		for axis in 9:
			check(int(combinations[f].get(axis,0))>=5,"no fixed answer position "+str(f))

func solve(f,risk,v):
	match f:
		0:return v[0]*v[1]-v[0]*v[2]+v[3] if risk else v[0]*v[1]
		1:return v[0]+v[3]-v[1]*v[2] if risk else v[0]+v[1]-v[2]
		2:
			var from_time=60*v[0]+v[1]
			var to_time=60*v[2]+v[3]
			return posmod(to_time-from_time,1440)-(v[4] if risk else 0)
		3:return v[0]*v[1]-v[2]*v[1]-v[3] if risk else v[0]*v[1]-v[2]
		4:return v[0]+v[4]-v[1]*v[3]-v[2]*v[3] if risk else v[0]-v[1]*v[2]
		5:return v[2]/((v[1]-v[0])*.01) if risk else v[0]*v[1]*.01
		6:return v[0]*v[1]*(1.-v[2]*.01)+v[3] if risk else v[0]*v[1]-v[2]
		7:return v[1]-v[2]*v[0]-v[3] if risk else v[0]-v[1]-v[2]
		8:return v[1]+(v[4]-v[0])*(v[3]-v[1])/float(v[2]-v[0]) if risk else v[0]+v[1]*v[2]
		9:return v[2]+v[0]*(v[2]-v[1]) if risk else (v[0]+v[1]+v[2])/3.
	return NAN
