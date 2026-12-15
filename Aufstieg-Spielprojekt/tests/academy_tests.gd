extends SceneTree

const Book = preload("res://academy/book.gd")
const AI = preload("res://academy/teacher.gd")
const Transfer = preload("res://academy/transfer.gd")
var failures = 0
var checks = 0

class Host:
	extends RefCounted
	var s = {"marks":{"old":true},"notes":{"work":"test"}}
	var syllabus = JSON.parse_string(FileAccess.get_file_as_string("res://stoff.json"))
	var english = false
	var stamp = 100
	func save_game(): pass

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",label)

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args(): quit(1);return
	var g = Host.new()
	var b = Book.new()
	b.setup(g)
	var seen = []
	var spellings = {}
	for id in b.order:
		var r = b.data[id]
		for parent in r.prev: check(parent in seen and id in b.edges[parent],id+" dependency")
		check(not r.id in seen, "unique "+id)
		seen.append(r.id)
		if r.id.is_valid_int(): check(r.ref.begins_with("https://") and r.area==g.syllabus[int(id)].f,id+" catalogue")
		for lang in [false,true] if r.area=="ma" else [false]:
			g.english = lang
			var key = "en" if lang else "de"
			var concepts = b.lesson(id)
			var steps = b.example(id)
			check(concepts.size()==6 and concepts[2].length()>64 and concepts[4]!=concepts[2],id+" explanation")
			check(steps.size()==5 and steps[4].length()>21,id+" transfer")
			if r.area=="ma":
				var graph = b.lab(id)
				check(graph.states.size()>=3 and int(graph.start)<graph.states.size(),"graph "+id)
				check(graph.states.all(func(frame): return frame.size()==6 and frame[1+int(lang)] and frame[3+int(lang)]),id+" frames")
			else: check(r.lab.size()==7,id+" comparisons")
			for slot in 5:
				var q = b.quiz(id,slot)
				check(q.size()==3 and q[0].length()>8 and q[2].length()>3,"complete "+id+" "+str(slot))
				check(not spellings.has(key+q[0]),id+" novel prompt")
				spellings[key+q[0]] = true
				check(Book.matches(id,q[1],q[1].get_slice("~",0)),"target "+id)
				if r.area=="ma": check(b.questions[id].de[slot][1]==b.questions[id].en[slot][1],"same key "+id)
	g.english = false
	for slot in ["ma","de","en","bw","gr","lv"]: check(not b.search("",slot).is_empty(),slot+" scope")
	check(b.search("latviesu","all").size()>=22,"accent-insensitive discovery")
	check("l3" in b.search("manuprat","lv"),"accentless alias")
	check(Book.matches("l3","manuprāt","manupra"+char(772)+"t"),"decomposed macron")
	check(not Book.matches("l3","manuprāt","manuprat"),"accent-sensitive answer")
	check(not Book.matches("55","Sie","sie") and Book.matches("55","Sie","Sie"),"formal pronoun")
	for guess in [""," ","0.5","00.1","1/2","zero","1","0foo","00e1000x","-",".",","]:
		check(not Book.matches("12","0",guess),"no prefix for zero "+guess)
	check(Book.matches("12","-0.5"," −0,50 "),"negative decimal")
	check(not Book.matches("12","3","35"),"no numeric prefix")
	var id = "19"
	b.set_pin(id)
	b.visit(id,"learn")
	check(g.s.marks.old and g.s.notes.work=="test" and b.search("","pins")==["19"],"isolation")
	b.record(id,0,true,true,false,8)
	check(b.get_item(id).step == "solo", "guided success resumes at solo")
	b.record(id,1,true,false,false,8)
	check(b.get_item(id).step == "apply", "solo success resumes at application")
	b.record(id,1,true,true,false,8)
	check(b.next_date(id)==107, "repeating a solved task does not schedule an unnecessary repair")
	g.stamp = 106
	check(not b.task(id),"not due")
	g.stamp = 107
	check(b.task(id).offset==7,"day 7")
	b.note_help(id)
	check(not b.task(id) and b.next_date(id)==108,"same-day help")
	g.stamp = 108
	b.begin_check(id)
	b.active(id).open.draft = "4"
	var other = Book.new()
	g.s = JSON.parse_string(JSON.stringify(g.s))
	other.setup(g)
	g.stamp = 109
	check(other.task(id).draft=="4","unfinished is not redrawn")
	check(not other.record(id,2,true,false,true,1).counted,"multi-day draft is practice")
	check(not other.record(id,2,true,false,true,2),"one entry per check")
	check(other.next_date(id)==110,"repair due")
	g.stamp = 110
	other.begin_check(id)
	other.record(id,1,true,false,true,2)
	check(other.next_date(id)==130,"repair complete")
	g.stamp = 191
	check(other.task(id).offset==90,"missed days do not stack")
	other.begin_check(id)
	g.english = true
	check(not other.record(id,4,true,false,true,2).counted,"change of test language recorded")
	var packet = Transfer.packet(other)
	var encoded = JSON.stringify(packet)
	var received = Transfer.parse(other,encoded)
	check(received and received.overlap==1 and received.added==0,"portable file accepted")
	if received:
		received.items["19"].notes = "ā ē ß"
		check(Transfer.merge(other.progress,received,true).items["19"].notes=="ā ē ß","replace matching")
		check(not Transfer.merge(other.progress,received,false).items["19"].has("notes"),"local protected")
		check(received.items["19"].checks.size()==2 and received.items["19"].offset==90,"review history transferred")
	for broken in ["", "false","null", "[]","{}",encoded.replace("flux.academy.1","other"),encoded.replace('"19":','"invalid":'),encoded.replace('"offset":90','"offset":99')]:
		check(not Transfer.parse(other,broken),"invalid packet")
	check(not Book.matches("12","0","0,"),"unfinished decimal")
	check(Book.matches("14","2/3~0.667","2 / 3"),"fraction with spaces")
	for k in ["m4","7","20"]:
		var slot = ["m4","7","20"].find(k)
		check(not "/" in b.quiz(k,slot)[1],"decimal format requested")
	var token = "sk-dummy-key-not-real"
	var prompt = AI.payload({"title":"Sample lesson","language":"en","concept":"A","rule":"B"},"What is it?")
	check(not prompt.store and prompt.text.format.strict and token not in JSON.stringify(prompt),"no tutor storage")
	for raw in ["","null","[]","false","{}","{","{\"status\":\"incomplete\"}","{\"status\":\"completed\",\"output\":[{}]}"]:
		check(not AI.parse(raw.to_utf8_buffer()),"untrusted response rejected")
	print("ACADEMY DATA ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
