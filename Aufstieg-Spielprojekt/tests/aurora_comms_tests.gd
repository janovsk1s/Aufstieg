extends SceneTree

## Radio content only. Loading and shuffling the rows must never open a save.
const Comms=preload("res://aurora/comms.gd")
const Check=preload("res://learning/retention.gd")
const LIMITS={"title":39,"prompt":240,"ask":88,"hint":140,"why":230,"payoff":94}
const STARTS={"de":["Beginne mit „","“"],"en":["Start with “","”"],"lv":["Sāc ar «","»"]}
const KEYS={
	"de":[["sei"],["deren"],["darauf"],["der"],["wüssten"],["frisches"],["angekommenen"],
		["ob"],["denjenigen"],["habe"],["fehlender"],["hätten"]],
	"en":[["whether","if"],["one"],["come off"],["since"],["up"],["have misheard"],["may","might"],
		["by"],["replace"],["whose"],["long"],["off"]],
	"lv":[["kuras"],["kuram"],["māsām"],["gaidām"],["saraksta"],["kurām"],["parādoties"],
		["jāreģistrē"],["saņemto"],["savu"],["ieradīšoties"],["saņēmušas"]]
}
var checks=0
var failures=0
var word_boundary=RegEx.new()

func expect(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=25:printerr("FAIL  ",label)

func _initialize():
	if "--testlauf" not in OS.get_cmdline_user_args():
		quit(1)
		return
	word_boundary.compile(r"[^\p{L}]+")
	var rows=Comms.all()
	var ids={}
	var prompts={}
	var titles={}
	var totals={}
	for domain in KEYS:totals[domain]=[[0,0],[0,0],[0,0]]
	for row in rows:
		var id=row.id
		expect(row.domain in KEYS and row.level in [0,1,2],"domain and level "+id)
		expect(row.kind in ["text","tiles"],"activity "+id)
		expect(id.begins_with("aur_"+row.domain+"_") and not ids.has(id),"stable ID "+id)
		ids[id]=true
		expect(not prompts.has(row.prompt) and not titles.has(row.title),"distinct mission "+id)
		prompts[row.prompt]=true
		titles[row.title]=true
		for key in LIMITS:
			var value=row[key]
			expect(value is String and not value.is_empty() and value.length()<=LIMITS[key],id+" "+key+" length")
			expect(value==value.strip_edges() and "\n" not in value and "  " not in value,id+" "+key+" spacing")
		expect(row.answers is Array and not row.answers.is_empty(),id+" answers")
		totals[row.domain][int(row.level)][int(row.kind=="tiles")]+=1
		if row.kind=="text":test_text(row)
		else:test_tiles(row)
	for domain in KEYS:
		for level in 3:
			var counts=totals[domain][level]
			expect(counts[0]>=3 and counts[0]==counts[1],"balanced "+domain+" "+str(level))
		for n in KEYS[domain].size()*2:
			expect(ids.has("aur_%s_%02d"%[domain,n+1]),"stable number "+domain+" "+str(n+1))
	var copy=Comms.all()
	expect(rows==copy,"same content on reload")
	for row in copy:
		if row.kind=="tiles":row.parts.reverse()
	expect(copy!=rows and Comms.all()==rows,"shuffle isolation")
	print("AURORA RADIO   ",rows.size()," missions   ",totals)
	print("AURORA RADIO   ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)

func includes_answer(line,answer):
	# Check whole words in all three alphabets, including Latvian macrons.
	var words=word_boundary.sub(line.to_lower()," ",true)
	return (" "+answer+" ") in (" "+words+" ")

func test_text(row):
	var n=int(row.id.get_slice("_",2))
	expect(n%2==1 and not row.has("parts"),"typed response only "+row.id)
	expect(row.prompt.count("___")==1,"one radio gap "+row.id)
	if n<=KEYS[row.domain].size()*2:
		expect(row.answers==KEYS[row.domain][(n-1)>>1],"accepted forms "+row.id)
	for answer in row.answers:
		expect(answer.length()<=32 and answer==answer.strip_edges().to_lower(),"typed key "+row.id)
		expect(Check.correct(answer,row) and Check.correct(" "+answer+" ",row),"accepted on the radio "+row.id)
		expect(not Check.correct(answer+"x",row),"reject incomplete correction "+row.id)
		for field in ["prompt","ask","hint"]:
			expect(not includes_answer(row[field],answer),"answer visible in "+field+" "+row.id)
		expect(includes_answer(row.why,answer),"worked explanation "+row.id)

func test_tiles(row):
	var p=row.parts
	expect(p.size()==4 and row.answers==[" ".join(p)],"canonical assembly "+row.id)
	expect("___" not in row.prompt,"no text gap "+row.id)
	var quote=STARTS[row.domain]
	var stem=row.ask.trim_prefix(quote[0]).get_slice(quote[1],0)
	expect(row.ask.begins_with(quote[0]) and not stem.is_empty() and p[0].begins_with(stem),"opening cue "+row.id)
	expect(row.answers[0].right(1) in [".","?","!"],"sentence punctuation "+row.id)
	for fragment in p:
		expect(not fragment.is_empty() and fragment.length()<=43 and p.count(fragment)==1,"four distinct tiles "+row.id)
		expect(fragment==fragment.strip_edges() and "  " not in fragment,"tile spacing "+row.id)
	# All 24 arrangements must produce different messages. A repeated
	# fragment or overlapping word sequence can otherwise duplicate a key.
	var messages={}
	for i in 4:
		for j in 4:
			if i==j:continue
			for k in 4:
				if k==i or k==j:continue
				var last=6-i-j-k
				var full=" ".join([p[i],p[j],p[k],p[last]])
				messages[full]=true
				expect(Check.correct(full,row)==(i==0 and j==1 and k==2),"order "+row.id)
	expect(messages.size()==24,"unique assemblies "+row.id)
