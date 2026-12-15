extends SceneTree

const Numbers=preload("res://aurora/numbers.gd")
const LIMIT={"title":39,"prompt":240,"ask":88,"hint":140,"why":230,"payoff":94}
const OPERANDS={"ma":[3,2,3,4,3,5,3,4,3,2,4,5],"bw":[4,4,5,3,4,5,3,4,4,4,6,4]}
const SAMPLES=96
var numeric=RegEx.new()
var checks=0
var failures=0
var examples={}
var max_length={}

func check(condition,note):
	checks+=1
	if condition:return
	failures+=1
	if not examples.has(note) and examples.size()<32:
		print("FAIL  ",note)
		examples[note]=true

func _initialize():
	numeric.compile("[0-9]+(?:[.,][0-9]+)?")
	check(Numbers.count("de")==0,"non-numeric subject")
	var ids={}
	for subject in ["ma","bw"]:
		check(Numbers.count(subject)==12,subject+" count")
		for family in Numbers.count(subject):
			var id=run_family(subject,family)
			check(not ids.has(id),"unique "+id)
			ids[id]=true
		for index in [-1,Numbers.count(subject)]:
			check(Numbers.make(subject,index,1,false,RandomNumberGenerator.new()).is_empty(),"invalid family")
	print("AURORA numbers    ",ids.size()," families    ",ids.size()*5*SAMPLES*2," bilingual cards    ",checks," checks    ",failures," failures")
	print("Max lengths    ",max_length)
	quit(int(failures>0))

func samples(prompt:String)->Array:
	var values=[]
	for match_number in numeric.search_all(prompt):
		values.append(match_number.get_string().replace(",",".").to_float())
	return values

func run_family(subject,family):
	var id=""
	var min_value=INF
	var max_value=-INF
	var fractions=0
	var rng=RandomNumberGenerator.new()
	for rank in 5:
		var prompts={}
		var keys={}
		var tea_advantages=0
		for n in SAMPLES:
			var seed_number=197553*(family+1)+rank*3307+n
			rng.seed=seed_number
			var de=Numbers.make(subject,family,rank,false,rng)
			var after=rng.state
			rng.seed=seed_number
			var en=Numbers.make(subject,family,rank,true,rng)
			if id.is_empty():id=de.id
			check(de.id==id and en.id==id and id.begins_with("aur_"+subject+"_"),id+" stable id")
			check(after==rng.state and de.answers==en.answers,id+" language-independent RNG and key")
			if n==0:
				var replay=RandomNumberGenerator.new()
				replay.seed=seed_number
				check(de==Numbers.make(subject,family,rank,false,replay),id+" replay")
			for card in [de,en]:
				check(card.domain==subject and card.kind=="number",id+" routing")
				check(card.answers.size()==1 and card.answers[0] is String and card.answers[0].is_valid_float(),id+" numeric key")
				for field in LIMIT:
					var line=card[field]
					max_length[field]=maxi(int(max_length.get(field,0)),line.length())
					check(line.length()<=LIMIT[field] and not line.is_empty() and not line.contains("\n"),id+" "+field+" length")
					check(not line.contains("%d") and not line.contains("%s") and line!=card.answers[0],id+" "+field+" formatting")
					check(de[field]!=en[field],id+" "+field+" translation")
			prompts[de.prompt]=true
			keys[de.answers[0]]=true
			# Solve from only the operands visible to the player. Changing
			# the generator's internal answer or dropping data must fail.
			var values=samples(en.prompt)
			check(values==samples(de.prompt),id+" same operands")
			if values.size()!=OPERANDS[subject][family]:
				check(false,id+" displayed operand count")
				continue
			var expected=math_key(family,values) if subject=="ma" else business_key(family,values)
			var actual=de.answers[0].to_float()
			check(absf(expected-actual)<.000001,id+" independent solution")
			check(absf(actual*100.-roundf(actual*100.))<.000001,id+" exact hundredths")
			check(samples(en.why).has(absf(actual)) and samples(de.why).has(absf(actual)),id+" worked value")
			check(samples(en.why)==samples(de.why),id+" bilingual steps")
			check(samples(en.payoff).has(absf(actual)) and samples(de.payoff).has(absf(actual)),id+" meaningful consequence")
			if subject=="bw" and family==10:
				tea_advantages+=int(values[2]/values[1]>values[5]/values[4])
			min_value=minf(min_value,actual)
			max_value=maxf(max_value,actual)
			fractions+=int(not is_equal_approx(actual,roundf(actual)))
		check(prompts.size()>=20 and keys.size()>=3,id+" variety at rank "+str(rank))
		if subject=="bw" and family==10:
			check(tea_advantages>0 and tea_advantages<SAMPLES,"scarcity alone never identifies the best cargo")
	if (subject=="ma" and family==3) or (subject=="bw" and family in [7,11]):
		check(min_value<0. and max_value>0.,id+" both directions")
	if (subject=="ma" and family in [7,9]) or (subject=="bw" and family in [1,4]):
		check(fractions>0,id+" decimal practice")
	return id

func math_key(f,v):
	match f:
		0:return v[0]-v[1]*v[2]
		1:return ceilf(v[0]/v[1])
		2:return v[0]*v[2]/(v[1]+v[2])
		3:return (v[3]-v[1])/(v[2]-v[0])
		4:return sqrt(v[0]*v[0]+v[1]*v[1])*v[2]
		5:return v[1]+v[0]/(v[2]+v[3]-v[4])
		6:return v[2]/((1.-v[0]/100.)*(1.-v[1]/100.))
		7:return (v[0]*v[1]+v[2]*v[3])/(v[0]+v[2])
		8:
			var lights=v[0]
			var minutes=0.
			while lights<v[2]:
				lights*=2
				minutes+=v[1]
			return minutes
		9:return v[0]+v[1]-v[0]*v[1]/100.
		10:
			var highest=0.
			for t in range(int(v[2]),int(v[3])+1):
				highest=maxf(highest,-t*t+v[0]*t+v[1])
			return highest
		11:
			# The midpoint rule is exact for a linear arrival rate.
			var remaining=v[0]
			for minute in int(v[1]):
				remaining-=lerpf(v[2],v[3],(minute+.5)/v[1])-v[4]
			return remaining
	return NAN

func business_key(f,v):
	match f:
		0:return v[0]+v[1]*v[2]-v[3]
		1:return (v[0]-v[2])*v[1]+v[3]
		2:return (v[0]+v[1]-v[2]-v[3])*v[4]
		3:return v[0]*v[1]+v[2]
		4:return v[0]*(1.-v[1]/100.)*(1.-v[2]/100.)+v[3]
		5:return v[0]*(v[1]-v[2]-v[3])
		6:
			for sold in 1000:
				if v[1]*sold>=v[0]+v[2]*sold:return sold
		7:return v[0]+v[2]-v[3]
		8:return v[3]+v[0]*(v[2]/v[1])
		9:
			for boxes in 1000:
				if v[0]+v[1]*boxes<v[2]+v[3]*boxes:return boxes
		10:
			# Exhaust every legal loading plan, including partial capacity.
			var best=0.
			for tea in int(v[3])+1:
				for coffee in int(v[0]/v[4])+1:
					if tea*v[1]+coffee*v[4]<=v[0]:
						best=maxf(best,tea*v[2]+coffee*v[5])
			return best
		11:
			var factor=1.+v[3]/100.
			return (v[1]+v[2]/factor)/factor-v[0]
	return NAN
