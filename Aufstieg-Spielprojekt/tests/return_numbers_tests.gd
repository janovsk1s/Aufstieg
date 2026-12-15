extends SceneTree

const First=preload("res://aurora/numbers.gd")
const ReturnCall=preload("res://aurora/return_numbers.gd")
const Checker=preload("res://learning/retention.gd")
const LIMIT={"title":38,"prompt":230,"ask":112,"why":230}
const OPERANDS={"ma":[4,4,4,5,3,5,3,4,3,2,5,4],"bw":[5,4,4,4,4,5,4,5,4,5,5,3]}
const SAMPLES=96
var numeric=RegEx.new()
var canonical=RegEx.new()
var checks=0
var failures=0
var examples={}
var max_length={"key":0}
var mixes=0
var all_tea=0

func check(condition,note):
	checks+=1
	if condition:return
	failures+=1
	if not examples.has(note) and examples.size()<24:
		print("FAIL  ",note)
		examples[note]=true

func amounts(text:String)->Array:
	var found=[]
	for number in numeric.search_all(text):
		found.append(number.get_string().replace(",",".").to_float())
	return found

func _initialize():
	numeric.compile("[0-9]+(?:[.,][0-9]+)?")
	canonical.compile("^-?[0-9]+(?:[.][0-9]{1,2})?$")
	var rng=RandomNumberGenerator.new()
	rng.seed=321
	var known={}
	for subject in ["ma","bw"]:
		check(First.count(subject)==12,subject+" launch deck size")
		for family in First.count(subject):
			var source=First.make(subject,family,0,true,rng)
			check(not known.has(source.id),"unique launch id")
			known[source.id]=true
			exercise(subject,family,source)
			for bad in [source.id.to_upper(),source.id+" "," "+source.id,source.id+".0",source.id.substr(4)]:
				check(ReturnCall.make(bad,0,false,3).is_empty(),"reject alias "+bad)
	for unknown in ["","aur","aur_ma","aur_bw_","aur_ma_float","aur_bw_pier","aur_ma_crest_extra","aur_de_pier"]:
		check(ReturnCall.make(unknown,2,true,9).is_empty(),"unknown id "+unknown)
	check(known.size()==24,"all launch ids covered")
	check(mixes>0 and all_tea>0,"both a full load and an unused slot can win")
	print("AURORA returns    ",known.size()," families   ",known.size()*5*SAMPLES*2," localized challenges   ",checks," checks   ",failures," failures")
	print("Max lengths    ",max_length)
	quit(int(failures>0))

func exercise(subject,family,source):
	var id=source.id
	var smallest=INF
	var largest=-INF
	var decimals=0
	for rank in 5:
		var prompts={}
		var keys={}
		for n in SAMPLES:
			var seed_number=rank*19949+family*61307+n
			var en=ReturnCall.make(id,rank,true,seed_number)
			var de=ReturnCall.make(id,rank,false,seed_number)
			if en.is_empty() or de.is_empty():
				check(false,id+" missing return")
				return
			if n<3:
				# Interleave an unrelated request and a save-format round trip.
				ReturnCall.make("aur_ma_chart",3,false,seed_number+79)
				var saved=JSON.parse_string(JSON.stringify([id,rank,seed_number]))
				check(en==ReturnCall.make(saved[0],int(saved[1]),true,int(saved[2])),id+" replay")
			check(en.answers==de.answers and en.answers.size()==1,id+" same single numerical key")
			check(en.title!=source.title and en.prompt!=source.prompt and en.ask!=source.ask,id+" new decision")
			for c in [de,en]:
				check(c.size()==7 and c.id==id and c.kind=="number",id+" schema")
				for field in LIMIT:
					var line=c[field]
					max_length[field]=maxi(int(max_length.get(field,0)),line.length())
					check(not line.is_empty() and line.length()<=LIMIT[field] and not line.contains("\n"),id+" length "+field)
					check(not line.contains("%d") and not line.contains("%s") and de[field]!=en[field],id+" localization "+field)
			var key=en.answers[0]
			max_length.key=maxi(max_length.key,key.length())
			check(key is String and key.length()<=32 and canonical.search(key)!=null,id+" canonical exact number")
			var val=key.to_float()
			keys[key]=true
			prompts[en.prompt]=true
			# Recover the data only from the actual displayed challenge.
			var v=amounts(en.prompt+" "+en.ask)
			check(v==amounts(de.prompt+" "+de.ask),id+" bilingual model")
			if v.size()!=OPERANDS[subject][family]:
				check(false,id+" displayed operand count")
				continue
			var expected=math_solution(family,v) if subject=="ma" else account_solution(family,v)
			check(absf(val-expected)<.000001,id+" independent solution")
			check(amounts(en.why).has(absf(val)) and amounts(de.why).has(absf(val)),id+" worked result")
			match id:
				"aur_ma_queue":check(v[2]+val>0,"queue remains nonempty throughout projection")
				"aur_bw_cash_flow":check(v[1]>v[2] and v[2]>0,"some sales paid, some outstanding")
				"aur_bw_stocktake":check(v[0]>v[1] and v[2]>0,"positive stock after adjustment")
				_:check(val>0,id+" positive real quantity")
			smallest=minf(smallest,val)
			largest=maxf(largest,val)
			decimals+=int(key.contains("."))
			if n<6:
				check(Checker.correct(key,en) and Checker.correct(key.replace(".",",").replace("-","−"),de),id+" game accepts local input")
				check(not Checker.correct("%.2f"%(val+.01),en) and not Checker.correct(key+"x",de),id+" reject adjacent cent and junk")
		check(prompts.size()>=24 and keys.size()>=3,id+" variation at rank "+str(rank))
	if id in ["aur_ma_queue","aur_bw_stocktake","aur_bw_cash_flow"]:
		check(smallest<0. and largest>0.,id+" both signs")
	if id in ["aur_ma_uplink","aur_ma_turnaround","aur_bw_margin","aur_bw_break_even"]:
		check(decimals>0,id+" decimal practice")

func math_solution(f,v):
	match f:
		0:return (v[0]+v[1]-v[3])/v[2]
		1:
			for cap in 200:
				if (cap-v[3])*v[2]+v[1]>=v[0]:return cap
		2:return v[0]*v[3]/v[2]-v[1]
		3:return (v[2]-v[1]+v[0]*v[3])*v[4]/v[0]
		4:return sqrt(v[0]*v[0]-pow(v[1]*v[2],2))
		5:
			for rate in 200:
				if (v[3]+rate-v[4])*(v[1]-v[2])>=v[0]:return rate
		6:return 100.*(1.-v[2]/(v[0]*(1.-v[1]/100.)))
		7:return (v[0]+2)*v[3]-v[2]-v[0]*v[1]
		8:
			var total=v[2]
			for pulse in int(v[1]/v[0])-1:total/=2.
			return total
		9:return v[0]+v[1]-2.*v[0]*v[1]/100.
		10:
			var times=[]
			for t in range(int(v[3]),int(v[4])+1):
				if -t*t+v[0]*t+v[1]==v[2]:times.append(t)
			if times.size()==2:return times[1]
		11:
			# Integrate the linear rate over this exact time interval.
			for end in range(int(v[2])+1,250):
				var received=0.
				for i in int(v[1]):received+=lerpf(v[2],end,(i+.5)/v[1])-v[3]
				if absf(received-v[0])<.000001:return end
	return NAN

func account_solution(f,v):
	match f:
		0:return v[1]-(v[4]-v[0]+v[3])/v[2]
		1:
			for count in int(v[0])+1:
				if absf((v[0]-count)*v[1]+v[2]-v[3])<.000001:return count
		2:return (v[2]+v[1]-v[0])*v[3]
		3:return floorf((v[0]-v[2])/v[1])-v[3]
		4:return (v[0]-v[1])/((1.-v[2]/100.)*(1.-v[3]/100.))
		5:return v[1]-v[2]-(v[3]+v[4])/v[0]
		6:
			# Check the first affordable cent by enumeration, not rounding.
			for cents in 5000:
				if v[2]*cents+100*v[1]>=100*(v[0]+v[2]*v[3]):return cents/100.
		7:return v[1]-v[3]-v[4]
		8:return v[0]*v[2]*(1./v[1]-1./(v[1]+v[3]))
		9:
			for fee in 1000:
				if v[1]+v[0]*v[2]+fee>=v[3]+v[0]*v[4]:return fee-1
		10:
			var best=-1.
			var winner=0
			for tea in int(v[0]/v[1])+1:
				for coffee in int(v[0]/v[3])+1:
					if tea*v[1]+coffee*v[3]>v[0]:continue
					var score=tea*v[2]+coffee*v[4]
					if score>best:
						best=score
						winner=coffee
			if winner==0:all_tea+=1
			else:mixes+=1
			return best
		11:
			var factor=1.+v[2]/100.
			return v[0]*factor*factor-v[1]*factor
	return NAN
