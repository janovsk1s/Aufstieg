extends SceneTree

## Exercise the contact axis in isolation, without loading a profile.
const Contacts=preload("res://aurora/contacts.gd")
const Check=preload("res://learning/retention.gd")
const Body=preload("res://art/fonts/Barlow-Medium.ttf")
const Strong=preload("res://art/fonts/Barlow-Bold.ttf")
const ROUTES=[["de","de"],["en","en"],["de","de"],["de","lv"],["de","en"]]
const LIMITS={"title":26,"task":192,"hint":90,"reason":145,"prompt":205,"ask":89,"tip":130,"why":200,"payoff":83}
const KEYS={
	"track_harbour1":["seien eingetroffen"],"track_harbour2":["derjenigen"],
	"track_harbour3":["verpackt worden"],"track_harbour4":["bestellten"],
	"track_cable1":["whose"],"track_cable2":["has been found"],
	"track_cable3":["where it goes"],"track_cable4":["leaving"],
	"track_clinic1":["denen"],"track_clinic2":["vorgesehene"],
	"track_clinic3":["Aufgrund","Auf Grund"],"track_clinic4":["drucken können"],
	"track_lodge1":["ankämen"],"track_lodge2":["darauf"],
	"track_lodge3":["nosūtītās"],"track_lodge4":["pienākšot"],
	"track_observatory1":["deren"],"track_observatory2":["gefunden hätte"],
	"track_observatory3":["had been sent"],"track_observatory4":["kept"]
}
const DRAWS=512
var checks=0
var failures=0
var originals={}
var coverage={}
var longest={}
var word_boundary=RegEx.new()

func expect(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=22:printerr("FAIL  ",label)

func _initialize():
	if "--testlauf" not in OS.get_cmdline_user_args():
		quit(1)
		return
	word_boundary.compile(r"[^\p{L}]+")
	var source=JSON.parse_string(FileAccess.get_file_as_string(Contacts.SOURCE))
	for row in source:
		expect(not originals.has(row.id) and row.id in KEYS,"unique story "+row.id)
		originals[row.id]=row
		coverage[row.id]={"positions":{},"contacts":{},"requests":{}}
		expect(row.reports.size()==3 and row.answers==KEYS[row.id],"story key "+row.id)
	expect(originals.size()==20,"twenty dispatches")
	for leg in ROUTES.size():
		for risk in 2:
			test_route(leg,risk)
	for id in originals:
		var seen=coverage[id]
		expect(seen.requests.size()==3,"each request selected "+id)
		expect(seen.contacts.size()>=10,"variable recipients "+id)
		# Each request must be solvable from any of three positions in the
		# spoken report and any of three positions in the visible columns.
		expect(seen.positions.size()==27,"independent ordering "+id)
	var rng=RandomNumberGenerator.new()
	expect(Contacts.make(-1,0,false,rng).is_empty(),"invalid leg")
	expect(Contacts.make(0,2,false,rng).is_empty(),"invalid route")
	expect(Contacts.make(0,0,false,null).is_empty(),"missing generator")
	print("AURORA CONTACTS   ",originals.size()," stories, ",DRAWS*10," deals. Max characters ",longest)
	print("AURORA CONTACTS   ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)

func test_route(leg,risk):
	var rng=RandomNumberGenerator.new()
	rng.seed=1234567+leg*2+risk
	var replay=RandomNumberGenerator.new()
	replay.seed=rng.seed
	var route={}
	for i in DRAWS:
		var msg=Contacts.make(leg,risk,i%2==1,rng)
		expect(msg==Contacts.make(leg,risk,i%2==0,replay),"seeded and in subject language")
		expect(msg.id in originals and msg.domain==ROUTES[leg][risk],"domain "+msg.id)
		var tmpl=originals[msg.id]
		expect(tmpl.leg==leg and tmpl.risk==risk,"route "+msg.id)
		route[msg.id]=true
		test_deal(msg,tmpl)
		# Changes to a saved message cannot affect independent future calls.
		msg.cols.reverse()
		msg.answers.clear()
	expect(route.size()==2,"two stories per route")
	var pair=route.keys()
	if pair.size()==2:
		for name in coverage[pair[0]].contacts:
			expect(not coverage[pair[1]].contacts.has(name),"disjoint next dispatch "+name)

func test_deal(msg,tmpl):
	var id=msg.id
	expect(msg.cols.size()==3 and msg.correct in [0,1,2],"column index "+id)
	expect(msg.cols.get_typed_builtin()==TYPE_STRING and msg.answers.get_typed_builtin()==TYPE_STRING,"arrays "+id)
	expect(msg.answers==KEYS[id] and msg.prompt.count("___")==1,"typed prompt "+id)
	var target=msg.cols[msg.correct]
	var seen=coverage[id]
	seen.contacts[target]=true
	# Resolve the heard statements against the question independently of
	# the generator's chosen index and the order in which the reports came in.
	var wanted=-1
	var lines=[]
	for i in 3:
		var report=tmpl.reports[i]
		if msg.task.ends_with(report.question):wanted=i
		for person in msg.cols:
			var line=report.line.format({"name":person})
			if line in msg.task:lines.append([i,person,msg.task.find(line)])
	expect(wanted!=-1 and lines.size()==3,"one report per name "+id)
	if wanted<0 or lines.size()!=3:return
	lines.sort_custom(func(a,b):return a[2]<b[2])
	var position=-1
	for i in 3:
		if lines[i][0]==wanted:
			position=i
			expect(lines[i][1]==target,"matched delivery "+id)
		var person=msg.cols[i]
		expect(person.length()<=9 and person.length()>0 and msg.cols.count(person)==1,"name "+id)
		expect(not person in msg.hint,"hint does not name contact "+id)
	seen.positions[Vector3i(wanted,position,msg.correct)]=true
	var role=tmpl.reports[wanted]
	expect(msg.reason==role.reason.format({"name":target,"item":role.item}),"reason for selected contact "+id)
	expect(target in msg.prompt and role.item in msg.prompt,"follow-up fits contact and item "+id)
	for field in LIMITS:
		var value=msg[field]
		expect(not value.is_empty() and value.length()<=LIMITS[field] and "{" not in value,field+" "+id)
		longest[field]=maxi(value.length(),longest.get(field,0))
	if seen.requests.has(wanted):return
	seen.requests[wanted]=true
	for key in msg.answers:
		expect(key.length()<=26 and Check.correct(key,{"kind":"text","answers":msg.answers}),"accepted form "+id)
		expect(key.to_lower() in msg.why.to_lower(),"worked answer "+id)
		for field in ["task","hint","reason","prompt","tip"]:
			var words=" "+word_boundary.sub(msg[field].to_lower()," ",true)+" "
			expect(not (" "+key.to_lower()+" ") in words,"answer leak "+id+" "+field)
	for sample in [[msg.task,Body,24,687,148],[msg.reason,Body,24,687,148],[msg.prompt,Body,26,942,148],[msg.ask,Strong,25,932,89]]:
		var flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
		var size=sample[1].get_multiline_string_size(sample[0],HORIZONTAL_ALIGNMENT_LEFT,sample[3],sample[2]-2,-1,flags)
		expect(size.y<=sample[4]+3 and size.x<=sample[3]+3,"radar text fit "+id)
