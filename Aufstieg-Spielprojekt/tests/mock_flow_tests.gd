extends "res://tests/checks_layout_tests.gd"

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"mock.txt",FileAccess.WRITE)
	g.s.proof=[]
	g.s.exam={}
	for en in [false,true]:
		g.lang.select(g,en)
		test.verify(g.english==en,"actual interface language")
		g.go("exam")
		g.hall_select("M")
		g.hall_prepare()
		g.hall_begin({"title":"2024-05" if not en else "2025-05"})
		var rec=g.s.exam.M
		if en:rec.limit-=15000
		g.hall_advance(false)
		rec.score="19,5"
		rec.weak="Test"
		rec.action="Test"
		rec.evidence="Test"
		g.hall_toggle("flags",0)
		g.hall_toggle("fair",0)
		inspect("mock "+str(en))
		if en and g.hooks.has("reader"):g.hall_toggle("reader",0)
		g.hall_commit(false)
		var proof=g.s.proof.back()
		test.verify(proof.valid==en and not proof.passed,"preserve failure, reject instant finish")
		test.verify(g.hall_results("M").size()==int(en),"count only timed work")
		test.verify(en==proof.get("reader_checked",false),"reader attestation")
		g.hall_history()
		inspect("history "+str(en))
		g.hall_detail(proof)
		inspect("detail "+str(en))
	g.s.proof.append(g.s.proof.back().duplicate(true))
	test.verify(g.hall_results("M").size()==1,"unique sitting")
	g.hall_select("M")
	g.hall_prepare()
	g.hall_begin({"title":"2025-09"})
	g.s.exam.M.limit=Time.get_unix_time_from_system()-20.
	g.hall_advance(false)
	test.verify(not g.s.exam.M.time_ok,"paper reopened past time limit")
	print("Exam timing, submission and history, problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
