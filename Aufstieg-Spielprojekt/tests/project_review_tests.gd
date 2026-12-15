extends "res://tests/checks_layout_tests.gd"

const Project=preload("res://learning/project_review.gd")
const Mock=preload("res://learning/mock_evidence.gd")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"project.txt",FileAccess.WRITE)
	g.s.proof=[]
	g.s.exam={}
	for en in [false,true]:
		g.lang.select(g,en)
		test.verify(g.english==en,"actual interface language")
		g.go("drills")
		g.studio.choose("bw")
		inspect("cases")
		test.ck("project_brief")
		inspect("brief")
		test.ck("project_back")
		test.verify(g.hooks.has("chapter0"),"back to cases")
		g.go("exam")
		g.hall_select("B")
		g.hall_prepare()
		test.ck("project_brief")
		inspect("brief from hall")
		test.ck("project_back")
		test.verify(g.hooks.has("begin"),"back to draft")
		g.hall_begin({"title":"project-"+str(en)})
		var rec=g.s.exam.B
		rec.fair=true
		rec.flags=[true,true,true]
		rec.grade=1
		rec.weak="PRIVATE"
		rec.action="PRIVATE"
		rec.evidence="PRIVATE"
		if not en:
			g.hall_commit(false)
			test.verify(g.hall_results("B").is_empty() and not g.s.proof.back().valid,"self review only")
			continue
		g.hall_grade()
		inspect("project evaluation")
		test.ck("reader")
		inspect("protocol")
		test.ck("save_project")
		test.verify(not rec.has("reader_checked") and "save_project" in g.hooks,"no default")
		for i in 3:
			test.put(i,str(5+i))
			test.ck("project_cell_%d_%d"%[i,i%2])
		test.ck("save_project")
		test.verify(Project.complete(rec.project_review) and not Project.supports(rec),"revision required")
		g.hall_commit(false)
		test.verify(g.s.exam.has("B"),"contradiction rejected")
		test.ck("reader")
		test.ck("project_cell_0_1")
		test.ck("cancel_project")
		test.verify(rec.project_review[0][1]==0,"cancel is atomic")
		test.ck("reader")
		test.ck("project_cell_0_1")
		test.ck("project_cell_2_1")
		test.ck("save_project")
		g.hall_commit(false)
		test.verify(g.hall_results("B").size()==1,"reader checked practice")
		var saved=JSON.parse_string(JSON.stringify(g.s.proof.back()))
		test.verify(Mock.eligible(saved,g.day),"roundtrip")
		saved.project_review[0][1]=0
		test.verify(not Mock.eligible(saved,g.day),"inconsistent grade")
		saved.grade=0
		saved.passed=false
		test.verify(Mock.eligible(saved,g.day),"negative remains evidence")
		saved.project_review[2][0]=0
		test.verify(not Mock.eligible(saved,g.day),"invalid page")
		g.hall_detail(rec)
		inspect("review history")
		await process_frame
	print("Project reader, history and layouts, problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
