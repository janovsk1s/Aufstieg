extends SceneTree

const Dispatch=preload("res://learning/dispatch.gd")
const Cases=preload("res://learning/decisions.gd")
const Recall=preload("res://learning/recall_set.gd")
const Native=preload("res://learning/latvian.gd")
const Desk=preload("res://learning/latvian_desk.gd")
const Mentor=preload("res://learning/feedback.gd")
const Season=preload("res://sprint/jahreszeit.gd")
const Route=preload("res://learning/route_board.gd")
var checks=0
var failures=0

func verify(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:print("FAIL ",label)

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	memory()
	decisions()
	language()
	intervals()
	puzzles()
	print("LAB ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func memory():
	var d=Dispatch.new()
	d.rng.seed=341
	for i in 4:
		var n=d.count(i)
		for j in 800:
			var row=d.generate(i,"X",j%n)
			verify(row.original.size()==n and row.values.size()==n and row.changed.size()==1+int(i==3),"handover length")
			for k in n:
				verify((row.original[k]!=row.values[k])==(k in row.changed),"amendment")
				verify(d.valid(row.values[k],row.values[k],k) and not d.valid("000",row.values[k],k),"scoring")
			for change in row.updates:
				var k=change[0]
				match k:
					"Uhrzeit":
						var a=row.original[1].split(":")
						var b=row.values[1].split(":")
						verify((int(b[0])-int(a[0]))*60+int(b[1])-int(a[1])==int(change[2]),"clock carry")
					"Pakete":verify(int(row.original[2])+int(change[2])==int(row.values[2]),"added number")
					_:verify(row.values[d.FACTS.find(k)]==change[2],"replacement")
	verify(d.valid("9:05","09:05",1) and d.valid("905","09:05",1) and not d.valid("9:5","09:05",1),"time normalization")
	verify(d.adjust({"hit":9,"n":9,"late":2,"late_n":3,"stage":1})==1,"late check required")
	verify(d.adjust({"hit":4,"n":9,"late":3,"late_n":3,"stage":1})==0,"lower load")

func decisions():
	var rows=JSON.parse_string(FileAccess.get_file_as_string("res://learning/decisions.json"))
	var expected=[[55,80],[15,40],[20,60],[72,38],[15,60],[15,35],[4,30],[75,64],[1,8],[60,24],[3,111],[5,3]]
	verify(rows.size()==12,"12 skills")
	for i in rows.size():
		var topic=rows[i]
		verify(topic.cases.size()==2 and topic.title.size()==2 and topic.habit.size()==2,"translated case pair")
		for j in 2:
			var item=topic.cases[j]
			verify(Cases.solve(item.calc).number==expected[i][j],topic.id+" independent answer")
			for lang in 2:
				var options=item.options.map(func(v):return v[lang])
				verify(options.size()==3 and options[0]!=options[1] and options[0]!=options[2] and options[1]!=options[2],"distinct options")
				for k in ["ask","why","brief"]:verify(item[k][lang].length()>15,"meaningful text")

func language():
	var bank=JSON.parse_string(FileAccess.get_file_as_string("res://learning/latvian.json"))
	var jobs=JSON.parse_string(FileAccess.get_file_as_string("res://learning/latvian_writing.json"))
	var ids=[]
	verify(bank.size()==20 and jobs.size()==10,"20 rules and ten writing prompts")
	for b in bank:
		verify(b.id not in ids and b.cases.size()==4 and b.rule and b.example,"rule key")
		ids.append(b.id)
		var unique=[]
		for row in b.cases:
			verify(row.task not in unique and row.why.length()>20,"unique examples")
			unique.append(row.task)
			verify(Native.matches("  "+row.answer+" ",row) and not Native.matches(row.answer+"x",row),"bounded key")
			if b.edit:
				verify(row.task!=row.answer and row.task.replace(",","")==row.answer.replace(",",""),"only punctuation")
			else:verify(row.task.count("[")==1 and row.task.count("]")==1,"one replacement")
	verify(Native.normalize("a"+char(772)+"C"+char(780)+"k"+char(807))=="āČķ","compose diacritics")
	verify(not Native.matches("ludzu",{"answer":"lūdzu"}),"diacritics matter")
	for j in jobs:
		verify(int(j.min) in [150,200] and j.before!=j.after and j.focus.length()>20,"revision model")
		for id in j.skills:verify(id in ids,"related skill")
	var editor=Desk.new()
	verify(editor.count("šodien\n\nPērn e-pasts 1997") == 4,"Unicode words")
	for data in [{},{"status":"incomplete"},{"status":"completed","output":7},{"status":"completed","output":[{"type":"message","role":"assistant","content":[{"type":"refusal"}]}]}]:
		verify(Mentor.parse(JSON.stringify(data).to_utf8_buffer(),"").is_empty(),"unknown or declined response")
	verify(not Mentor.valid_key("sk-fake-key-with-redirect\r\nline"),"single-line authorization")

func intervals():
	var data=Recall.init({})
	var r=Recall.record(data,"test",0,100,false)
	verify(not r.delayed and r.due==101,"first miss")
	var retry=Recall.record(data,"test",1,100,true)
	verify(not retry.first and not data.items.test.independent,"retry cannot erase miss")
	for i in range(101,165):
		data=JSON.parse_string(JSON.stringify(data))
		var row=data.items.test
		verify(Recall.variant(row,2)!=int(row.seen.back()),"changed variant across restart")
		if i<row.due:continue
		var attempt=Recall.record(data,"test",Recall.variant(row,2),i,true)
		if i in [101,102,105,112,126,156]:verify(int(attempt.due)=={101:102,102:105,105:112,112:126,126:156,156:186}[i],"gap at "+str(i))
	var totals=Recall.summary(data,164)
	verify(totals.late==6 and totals.hit==6 and totals.week==3 and totals.week_hit==3,"weekly recall")
	var early=Recall.record(data,"test",0,165,true)
	verify(not early.delayed and early.due==186,"early practice alone adds no days")

func puzzles():
	for month in range(1,13):
		verify(Season.resolve(-1,month)==int(month%12/3)+1,"calendar")
		for override in 5:verify(Season.resolve(override,month)==override,"override")
	var seen={}
	var lead={}
	for d in range(20800,23800):
		var board=Route.daily(d)
		verify(board==Route.daily(d),"shared daily board")
		seen[str(board)]=true
		var first=Route.best(board,false)
		var last=Route.best(board,true)
		verify(first and last and first.code!=last.code and first.solutions>=2,"two unique optima")
		lead[first.code]=true
		verify(not Route.evaluate(board,first.code,true).ok,"must replan")
		for index in 2:
			var expected=first if index==0 else last
			for c in Route.ROUTES:
				var route="S"+c
				var time=0
				var valid=true
				for j in 3:
					var f=Route.EDGES.find(route.substr(j,2))
					if f<0:f=Route.EDGES.find(route[j+1]+route[j])
					time+=board.roads[f]
					if index and f==board.block:time+=board.extra
					if time>board.close["QWE".find(c[j])]:valid=false
				if valid:verify(c==expected.code and time==expected.time or time>expected.time,"minimal solution")
		var score=Route.assess(board,first.code,last.code,last.spare[-1])
		verify(score.initial+score.replan+score.math==3,"all three parts")
	print("DAILY ",seen.size()," distinct puzzles in 3000 days / ",lead.size()," orders")
	verify(seen.size()>=2990 and lead.size()==6,"puzzle diversity")
