extends SceneTree

## Exercise the quantities that can actually reach the post-flight screen.
## Read the numbers back out of the learner's prompt, not the generator's RNG.
const Readings=preload("res://aurora/readings.gd")
const Beacon=preload("res://aurora/return_beacon.gd")
const Contacts=preload("res://aurora/contacts.gd")
const Grade=preload("res://learning/retention.gd")
const Grammar=preload("res://learning/grammar_practice.gd")
const SAMPLES=384
const LIMITS={"title":38,"prompt":230,"ask":112,"why":230}
const UNITS=[["kg","kg"],["Kisten","boxes"],["min","min"],["Plätze","seats"],["kWh","kWh"],
	["Wh","Wh"],["€","€"],["€","€"],["°","°"],["MB","MB"]]
const OUTPUTS=[["Fahrten","trips"],["Teams","teams"],["Minuten","minutes"],["Gondeln","cabins"],
	["ganze Stunden","whole hours"],["Wh","Wh"],["Euro","euros"],["Körbe","baskets"],
	["Grad pro Minute","degrees per minute"],["MB","MB"]]
const COUNTS=[[3,3],[3,4],[6,6],[4,4],[4,4],[2,3],[4,4],[3,4],[3,3],[2,2]]
var failures=0
var checks=0
var examples={}
var widths={"title":0,"prompt":0,"ask":0,"why":0,"number":0,"text":0}
var observed={}
var tokens=RegEx.new()
var calls=0

func check(ok,label):
	checks+=1
	if ok:return
	failures+=1
	if examples.size()<20 and label not in examples:
		examples[label]=true
		printerr("FAIL  ",label)

func _initialize():
	if "--testlauf" not in OS.get_cmdline_user_args():
		quit(1)
		return
	tokens.compile(r"-?[0-9]+(?:[.,][0-9]+)?")
	for leg in 5:
		for risk in 2:district(leg,risk)
	for bad in [-1,10]:check(Beacon.question(bad,20,false,false,1).is_empty(),"unknown family")
	for n in [-1,0]:check(Beacon.question(3,n,true,true,1).is_empty(),"nonpositive reading")
	for edge in ["full boat","late","on time","early","fraction Wh","whole Wh","paid","rising","falling","fraction MB","whole MB"]:
		check(edge in observed,"missing boundary "+edge)
	language()
	print("AURORA beacon   ",calls," numeric calls   ",checks," checks   ",failures," failures")
	print("Maximum lengths   ",widths)
	quit(int(failures>0))

func values(text):
	var out=[]
	for number in tokens.search_all(text.replace("−","-")):
		out.append(number.get_string().replace(",",".").to_float())
	return out

func label(n,f,en):
	var unit=UNITS[f][int(en)]
	if unit=="€" and en:return "€"+str(n)
	return str(n)+("" if unit=="°" else " ")+unit

func shape(card,id):
	for field in LIMITS:
		var s=card[field]
		widths[field]=maxi(widths[field],s.length())
		check(s is String and s.length()>0 and s.length()<=LIMITS[field],id+" "+field+" length")
		check(s==s.strip_edges() and "\n" not in s and "  " not in s,id+" "+field+" spacing")
		check("{" not in s and "}" not in s and "%%" not in s and "%d" not in s and "%s" not in s and "%02d" not in s,id+" "+field+" token")
	for a in card.answers:
		widths[card.kind]=maxi(widths[card.kind],a.length())
		check(a is String and a.length()>0 and a.length()<=(32 if card.kind=="number" else 110),id+" response length")

func district(leg,risk):
	var rng=RandomNumberGenerator.new()
	var storm=risk==1
	var counts={}
	for trial in SAMPLES:
		var fixed=1234567+leg*100003+risk*999983+trial*6197
		rng.seed=fixed
		var de=Readings.instrument(leg,risk,false,rng)
		var state=rng.state
		rng.seed=fixed
		var en=Readings.instrument(leg,risk,true,rng)
		var f=de.family
		var n=de.value
		var id="gauge_"+str(f)
		check(f in [leg*2,leg*2+1] and n>0,id+" original reading")
		check(en.family==f and en.value==n and state==rng.state,id+" same instrument")
		var seed_number=fixed+7919+(leg+1)*10181
		var a=Beacon.question(f,n,storm,false,seed_number)
		var b=Beacon.question(en.family,en.value,storm,true,seed_number)
		if f not in counts:variation(f,n,storm,seed_number,a)
		counts[f]=int(counts.get(f,0))+1
		check(a.answers==b.answers and values(a.prompt)==values(b.prompt),id+" matching displayed quantities")
		for field in ["title","prompt","ask","why"]:check(a[field]!=b[field],id+" localized "+field)
		for lang in 2:
			var reading=[de,en][lang].reading
			var raw=reading.rows[reading.correct]
			check(raw==label(n,f,lang),id+" original radar label")
			verify([a,b][lang],f,n,storm,lang,raw)
	for f in [leg*2,leg*2+1]:check(counts.get(f,0)>=100,"family %d risk %d"%[f,risk])

func variation(f,n,storm,seed_number,card):
	check(Beacon.question(f,n,storm,false,seed_number)==card,"exact seed replay "+str(f))
	var variants={}
	var outcomes={}
	for i in 64:
		var alternate=Beacon.question(f,n,storm,false,seed_number+i*3181)
		variants[alternate.prompt]=true
		outcomes[alternate.answers[0]]=true
	check(variants.size()>2 and outcomes.size()>1,"changing only the seed varies work "+str(f))

func verify(c,f,n,storm,lang,raw):
	calls+=1
	var id="gauge_"+str(f)
	check(c.id==id and c.kind=="number" and c.answers.size()==1,id+" single numeric task")
	shape(c,id)
	var args=values(c.prompt)
	var expected=COUNTS[f][int(storm)]
	check(args.size()==expected,id+" number of displayed operands")
	if args.size()!=expected:return
	var plausible=args.all(func(x):return x>0)
	if f==2:
		plausible=args[0]==23 and args[4]==0 and args[1]<60 and args[5]<60 and args.min()>=0
	check(plausible,id+" physically possible quantities and times")
	if not plausible:return
	check(args[2 if f==2 else 0]==n and raw in c.prompt,id+" real reading and exact unit carried over")
	var unit=UNITS[f][lang] if storm and f in [0,1] else OUTPUTS[f][lang]
	check(unit in c.ask and "?" in c.ask,id+" requested unit "+unit)
	check("___" not in c.prompt and "___" not in c.ask,id+" self-contained")
	instructions(c,f,storm,lang)
	var solution=solve(f,args,storm)
	var answer=solution[0]
	var text=String.num(answer,1).trim_suffix(".0")
	check(c.answers==[text],id+" canonical answer")
	check(Grade.correct(text.replace(".",",").replace("-","−"),c),id+" localized input")
	check(not Grade.correct(text+" "+unit,c) and not Grade.correct(String.num(answer+0.1,1),c),id+" reject units and near miss")
	var trace=values(c.why.replace("zero","0"))
	var expected_trace=solution[1].map(func(x):return float(x))
	check(trace==expected_trace,id+" worked steps "+str(trace)+" expected "+str(expected_trace))
	if "." in text:
		check((text if lang else text.replace(".",",")) in c.why,id+" localized decimal in solution")
	if f==0 and storm and answer==0:observed["full boat"]=true
	if f==2:observed["late" if answer<0 else ("early" if answer>0 else "on time")]=true
	if f==5 and not storm:observed["fraction Wh" if "." in text else "whole Wh"]=true
	if f==6 and answer==0:observed["paid"]=true
	if f==8:observed["rising" if answer>0 else "falling"]=true
	if f==9:observed["fraction MB" if "." in text else "whole MB"]=true

func instructions(c,f,storm,lang):
	var p=c.prompt
	var q=c.ask
	var ok=false
	match f:
		0:
			ok=p.count(" kg")==3 and ["höchstens","up to"][lang] in p and ["voll wie möglich","as far as possible"][lang] in p
			ok=ok and ((["frei","unused"][lang] in q) if storm else (["mindestens","minimum"][lang] in q))
		1:
			ok="reserve" in p.to_lower() and (["nachbestellen","additional"][lang] in q if storm else ["vollständig","in full"][lang] in q)
		2:
			ok="23:" in p and "00:" in p and p.count(" min")==2 and "negative" in q and ["Verspätung","late"][lang] in q
		3:
			ok=["aufteilen","split"][lang] in p and ["zusätzliche","extra"][lang] in q and ["mindestens","minimum"][lang] in q
		4:
			ok=p.count(" kWh")==2 and p.count(" kW")==4 and ["Reserve","reserve"][lang] in p
		5:
			ok=" Wh" in p and "%" in p and (["Prozentpunkte","percentage points"][lang] in p if storm else ["genauen","exact"][lang] in q)
		6:
			ok=p.count("€")==3 and ["Gutschein","voucher"][lang] in p and ["Abrunden","rounding down"][lang] in q
		7:
			ok=p.count("€")==(4 if storm else 3) and ["einmalig","once"][lang] in p and ["mindestens","minimum"][lang] in q
		8:
			ok=p.count("°")==2 and ["Minuten","minutes"][lang] in p and ["Vorzeichen","sign"][lang] in q
		9:
			ok=p.count(" MB")==2 and ["fünf","five"][lang] in q and ["genauen","exact"][lang] in q
			if storm:ok=ok and ["Vier","Four"][lang] in p and ["durchschnittlich","averaging"][lang] in p
			else:ok=ok and ["drei","three"][lang] in p and ["Zwei","two"][lang] in p
	check(ok,c.id+" unambiguous instruction lang "+str(lang)+" storm "+str(storm))

# Reconstruct the physical decision from visible numbers. The second element
# lists every value that must occur, in order, in the worked explanation.
func solve(f,v,storm):
	match f:
		0:
			var cargo=v[0]+v[1]
			var trips=ceili(cargo/v[2])
			if storm:
				var unused=posmod(-int(cargo),int(v[2]))
				return [unused,[cargo,trips,trips,v[2],cargo,unused,0]]
			return [trips,[v[0],v[1],cargo,v[2],trips]]
		1:
			if storm:
				var need=v[1]*v[2]+v[3]
				return [need-v[0],[v[1],v[2],v[3],need,need,v[0],need-v[0]]]
			var stock=int(v[0]-v[1])
			var remainder=stock%int(v[2])
			return [(stock-remainder)/v[2],[stock,v[2],floori(stock/v[2]),remainder]]
		2:
			var departure=int(v[0]*60+v[1])
			var deadline=int(v[4]*60+v[5])
			var minutes=posmod(deadline-departure,24*60)
			var margin=minutes-v[2]-v[3]
			return [margin,[60,v[1],v[5],minutes,minutes,v[2],v[3],margin]]
		3:
			var left=v[0]-v[1]
			var deficit=v[2]-left
			var cabins=ceili(deficit/v[3])
			return [cabins,[v[2],v[1],v[0],deficit,v[3],cabins]]
		4:
			var hours=0
			var power=v[2]+v[3]
			while v[0]-(hours+1)*power>=v[1]:hours+=1
			return [hours,[v[0],v[1],v[0]-v[1],power,hours]]
		5:
			var full=v[0]
			if storm:
				var final=full*v[1]/100.-full*v[2]/100.
				return [final,[v[1],v[2],v[1]-v[2],full,v[1]-v[2],100,final]]
			var remaining=roundi((full-full*v[1]/100.)*10.)/10.
			return [remaining,[100,v[1],100-v[1],full,100-v[1],100,remaining]]
		6:
			var total=int(v[0]-v[3]+v[2]*v[1])
			var rem=total%int(v[1])
			var share=(total-rem)/v[1]
			return [rem,[v[0],v[1],v[2],v[3],total,share,total,v[1],share,rem]]
		7:
			var initial=v[0] if storm else 0
			var margin=v[2] if storm else v[0]
			var target=v.back()
			var profit=initial-v[1]
			var sold=0
			while profit<target:
				profit+=margin
				sold+=1
			if storm:return [sold,[target,initial,v[1],target-initial+v[1],margin,sold]]
			return [sold,[v[1],target,margin,sold]]
		8:
			var delta=v[2]-v[0]
			var change=delta/v[1]
			return [change,[v[2],v[0],delta,delta,v[1],change]]
		9:
			var sizes=[v[0],v[1],v[1],v[1],v[1]] if storm else [v[0],v[0],v[0],v[1],v[1]]
			var total=sizes.reduce(func(a,b):return a+b)
			var mean=total/sizes.size()
			if storm:return [mean,[v[1],4,v[0],total,mean]]
			return [mean,[3,v[0],2,v[1],total,5,mean]]
	return []

# Independent answer key by origin, including complete sentences,
# inflected Latvian forms, and the contracted English alternative.
const HUNT={
	"track_harbour":["habe verlassen","denjenigen","sei geöffnet worden","gedruckten"],
	"track_cable":["Call the company whose paint has peeled off.","have been returned","Do you know when the last car left?","not leaving"],
	"track_clinic":["deren","einstudierten","Weil die Freigabe verspätet erfolgte, begann die Vorstellung später.","hätten drucken können"],
	"track_lodge":["ob gewesen seien","Wir hatten uns darauf verlassen, dass die Lieferung pünktlich ankommen würde.","nosūtīto","esot ieradies"],
	"track_observatory":["dessen","geklopft hätte","had been corrected","had not changed"]
}

func language():
	var source=JSON.parse_string(FileAccess.get_file_as_string(Contacts.SOURCE))
	var replies=JSON.parse_string(FileAccess.get_file_as_string("res://aurora/return_hunt.json"))
	var bank={}
	for contact in source:bank[contact.id]=contact
	var ids={}
	var prompts={}
	var forms=0
	var variants=0
	check(replies.size()==20 and bank.size()==20,"all language contacts")
	for reply in replies:
		var id=reply.id
		check(id in bank and id not in ids,id+" one reply")
		if id not in bank:continue
		ids[id]=true
		var original=bank[id]
		var roster=Contacts.LATVIAN if original.domain=="lv" else Contacts.NAMES
		check(reply.kind=="text" and reply.answers.size()>0 and reply.prompt.count("{name}")==1,id+" caller")
		check(reply.prompt!=original.prompt and reply.prompt not in prompts,id+" fresh prompt")
		prompts[reply.prompt]=true
		for who in roster[int(original.pool)]:
			var item=reply.duplicate()
			item.prompt=reply.prompt.format({"name":who})
			check(who in item.prompt,id+" contact identity")
			shape(item,id)
			variants+=1
		var approved=[HUNT[id.left(-1)][int(id.right(1))-1]]
		if id=="track_observatory4":approved.append("hadn't changed")
		for target in approved:check(Grammar.matches(target,reply.answers),id+" expected form")
		for answer in reply.answers:
			forms+=1
			check(Grammar.matches(answer,approved),id+" authorised variant")
			check(answer.to_lower() not in (reply.prompt+" "+reply.ask).to_lower(),id+" no verbatim solution")
			check(Grammar.matches(" "+answer.replace(" ","  ")+" ",reply.answers),id+" spaced variant")
			check(not Grammar.matches(answer.left(-1),reply.answers),id+" complete spelling and punctuation")
			check(not Grammar.matches(answer+"!",reply.answers),id+" no extra punctuation")
			check(not Grammar.matches(answer,original.answers),id+" original response cannot be replayed")
		check(not Grammar.matches("",reply.answers),id+" blank")
	for id in bank:check(id in ids,id+" has a return call")
	print("AURORA hunt   ",ids.size()," language calls   ",variants," caller permutations   ",forms," accepted forms")
