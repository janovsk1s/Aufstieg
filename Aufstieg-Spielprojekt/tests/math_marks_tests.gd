extends "res://tests/checks_layout_tests.gd"

const Sheet=preload("res://learning/math_marks.gd")
const Mock=preload("res://learning/mock_evidence.gd")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"marks.txt",FileAccess.WRITE)
	g.answer_log.setup(g.dir+"marks-")
	g.s.exam={}
	g.day="2026-12-14"
	g.go("exam")
	g.hall_select("M")
	for en in [false,true]:
		g.lang.select(g,en)
		g.s.proof=[]
		for term in ["2026-01","2026-05","2026-09","2024-05","2024-09","2025-01","2025-05","2025-09","2024-06"]:
			g.hall_prepare()
			test.verify(not "marks" in g.hooks,"no preview")
			g.hall_begin({"title":term})
			test.verify(not "marks" in g.hooks,"no hints during exam")
			var r=g.s.exam.M
			r.limit-=14400
			g.hall_advance(false)
			if term=="2024-06":
				test.verify(not "marks" in g.hooks,"aggregate only on other papers")
				g.hall_commit(true)
				continue
			inspect("marking")
			test.ck("marks")
			inspect("empty grid")
			test.ck("marks_save")
			test.verify(not r.has("math_marks") and g.edits.size()==9,"reject blank")
			var spec=Sheet.protocol(term)
			var rows=[]
			for i in 9:
				var codes=""
				for part in spec[i].split(" "):
					codes+="H" if part.ends_with("*") else "1"
				rows.append(codes)
				test.put(i,codes.to_lower())
			test.put(0,rows[0].replace("1","H"))
			test.ck("marks_save")
			test.verify(not r.has("math_marks"),"incorrect partial credit rejected")
			test.put(0,rows[0])
			test.put(8,rows[8].left(-1)+"d")
			inspect("full grid")
			test.ck("marks_save")
			var expected=38.5 if term>="2026" else 39.0
			test.verify(Sheet.reconciles(r,expected) and Mock.score(r.score)==expected,"reconcile partial marks and one documentation zero")
			test.verify(not g.edits[0].editable,"avoid conflicting manual total")
			inspect("overview")
			test.ck("marks")
			test.put(0,"0")
			test.ck("marks_back")
			test.verify(Sheet.reconciles(r,expected),"discard edits preserves last grid")
			r.flags[0]=true
			r.fair=true
			r.weak="PRIVATE"
			r.evidence="PRIVATE"
			r.action="PRIVATE"
			r.score="40"
			g.hall_commit(false)
			test.verify(g.s.exam.has("M"),"contradiction rejected")
			r.score=str(expected).replace(".",",")
			g.hall_commit(false)
			test.verify(r.valid and r.passed,"accepted paper")
			var copy=JSON.parse_string(JSON.stringify(r))
			test.verify(Mock.eligible(copy,g.day),"read old save with optional grid")
			copy.math_marks[0]="?"
			test.verify(not Mock.eligible(copy,g.day),"broken grid safely ignored")
			g.hall_detail(r)
			inspect("history")
			await process_frame
	var folder=g.answer_log.folder
	var names=DirAccess.get_files_at(folder)
	var n=0
	var documented=0
	var partial=0
	for name in names:
		for line in FileAccess.get_file_as_string(folder.path_join(name)).split("\n",false):
			var entry=JSON.parse_string(line)
			test.verify(not "PRIVATE" in line,"no marker notes logged")
			if not entry.id.begins_with("paper-mark/"):continue
			test.verify((entry.kind=="open")==(entry.correct==null),"journal schema")
			n+=1
			if entry.get("documented",true)==false:documented+=1
			if entry.correct==null and entry.part==1:partial+=1
	test.verify(n==672 and documented==16 and partial==70,"42 separate external entries per completed grid")
	print("Exam task grid, ",test.nav_views," layouts, problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
