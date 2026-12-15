extends SceneTree

## Offline return calls share the original radio IDs, never the questions
## or answers used for the German practice sets and later checks.
const Comms=preload("res://aurora/comms.gd")
const Check=preload("res://learning/retention.gd")
const SOURCE="res://aurora/return_german.json"
const LIMITS={"title":38,"prompt":230,"ask":112,"why":230}
const SENTENCES={4:".",5:"?",8:".",24:"."}
# Each mutation should change the exact form this caller needs.
const CONTRASTS=[
	["seien","sind"],["mit dem","mit den"],["dessen","deren"],
	["erhalten hat, bleibt","hat erhalten, bleibt"],["Womit","Worauf"],
	["als auch","und auch"],["denen","die"],["sortierte, schrieb","sortierte schrieb"],
	["nähmen","nehmen"],["gewogen werden musste","gewogen musste werden"],
	["knusprigen","knusprigem"],["worden war","geworden war"],
	["zurückgekehrten","zurückgekehrt"],["worden seien","worden sind"],
	["empfangen hat","hat empfangen"],["entdeckt hatte","entdeckt hat"],
	["diejenigen, denen","denjenigen, denen"],["vorlesen müssen","vorlesen gemusst"],
	["schicken können","schicken gekonnt"],["zugestellt werden konnte","zugestellt werden kann"],
	["verblassenden","verblassten"],["dessen","deren"],
	["hätten","haben"],["berichtigt worden war","berichtigt wurde"]
]
var failures=0
var checks=0
var used={}
var ids={}

func expect(condition,label):
	checks+=1
	if condition:return
	failures+=1
	if failures<=24:printerr("FAIL  ",label)

func read(path):
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func key(text):
	return Check.normalize(text).to_lower().trim_suffix(".").trim_suffix("?")

func block(row):
	for field in ["title","source","prompt","model","why","cue"]:
		if row.has(field) and row[field] is String:used[key(row[field])]=true
	for answer in row.get("answers",[]):used[key(answer)]=true

func check_text(text,limit,label):
	expect(text is String and text.length()>=1 and text.length()<=limit,label+" length")
	expect(text==Check.normalize(text) and "\n" not in text and "\r" not in text,label+" spacing")

func test_answer(row,n,answer):
	var id=row.id
	check_text(answer,110,id+" answer")
	expect(not used.has(key(answer)),id+" fresh production")
	expect(key(answer) not in key(row.prompt+" "+row.ask),id+" no supplied answer")
	expect(Check.correct(answer,row),id+" accepted")
	expect(Check.correct(" "+answer.replace(" ","   ")+" ",row),id+" normalized spaces")
	var other=answer.left(1).to_lower() if answer.left(1)==answer.left(1).to_upper() else answer.left(1).to_upper()
	expect(not Check.correct(other+answer.substr(1),row),id+" case required")
	expect(not Check.correct(answer+"!",row) and not Check.correct(answer.left(-1),row),id+" exact end")
	if n in SENTENCES:
		expect(answer.ends_with(SENTENCES[n]) and answer.left(1)==answer.left(1).to_upper(),id+" full sentence")
	else:
		# The report about the lost receipt starts with the proper name Emil.
		var opening=answer.begins_with("Emil ") if n==16 else answer.left(1)==answer.left(1).to_lower()
		expect(answer.right(1) not in [".","?","!",","] and opening,id+" gap only")
	var pair=CONTRASTS[n-1]
	expect(pair[0] in answer and not Check.correct(answer.replace(pair[0],pair[1]),row),id+" reject near miss")
	for mark in ["ä","ö","ü","ß"]:
		if mark in answer:expect(not Check.correct(answer.replace(mark,{"ä":"a","ö":"o","ü":"u","ß":"ss"}[mark]),row),id+" exact spelling")

func _initialize():
	if "--testlauf" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var originals={}
	for message in Comms.all():
		if message.domain=="de":originals[message.id]=message
		block(message)
	for contact in read("res://aurora/contacts.json"):block(contact)
	for path in ["de_precision","de_style"]:
		for topic in read("res://learning/"+path+".json"):
			block(topic)
			for item in topic.cases:block(item)
	for topic in read("res://learning/check_bank.json"):
		if topic.domain=="de":
			for item in topic.variants:block(item)
	var calls=read(SOURCE)
	expect(calls is Array and calls.size()==24 and originals.size()==24,"24 German follow-ups")
	for row in calls:
		var id=row.id
		expect(id in originals and id not in ids,id+" one per original")
		if id not in originals:continue
		ids[id]=true
		var n=int(id.get_slice("_",2))
		expect(row.size()==7 and row.kind=="text" and row.answers is Array and row.answers.size()>0,id+" typed only")
		for field in LIMITS:
			check_text(row[field],LIMITS[field],id+" "+field)
			if field!="ask":expect(not used.has(key(row[field])),id+" unique "+field)
		expect(row.prompt.count("___")==int(n not in SENTENCES),id+" response format")
		expect(not Check.correct("",row) and not Check.correct("   ",row),id+" empty entry")
		for answer in row.answers:
			expect(row.answers.count(answer)==1,id+" unique key")
			test_answer(row,n,answer)
		if n==21:
			for form in ["Schriftzugs","Schriftzuges"]:
				expect(Check.correct("des allmählich verblassenden "+form,row),id+" genitive variant "+form)
		block(row)
	for n in range(1,25):expect("aur_de_%02d"%n in ids,"numbered call "+str(n))
	print("AURORA German returns   ",ids.size()," calls   ",checks," checks   ",failures," failures")
	quit(int(failures>0))
