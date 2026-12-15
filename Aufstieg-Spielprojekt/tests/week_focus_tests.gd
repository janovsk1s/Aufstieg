extends "res://tests/checks_layout_tests.gd"

const Week=preload("res://learning/week_focus.gd")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"weeks.txt",FileAccess.WRITE)
	var now="2026-12-15"
	g.day=now
	g.stamp=g.dnum(now)
	var fixture=JSON.parse_string(FileAccess.get_file_as_string("res://tests/week_fixture.json"))
	var sample={"v":1,"as_of":now,"practice":fixture.practice}
	var practice=Week.parse(JSON.stringify(sample),now)
	test.verify(Week.parse("{",now).is_empty(),"malformed ignored")
	test.verify(Week.parse(JSON.stringify(sample),"2026-12-13").is_empty(),"future ignored")
	var bad=sample.duplicate(true)
	bad.practice.leads.append([93,"first"])
	test.verify(Week.parse(JSON.stringify(bad),now).is_empty(),"input out of range")
	bad.practice.leads=[["PRIVATE","first"]]
	test.verify(Week.parse(JSON.stringify(bad),now).is_empty(),"free text ignored")
	g.s.exam={}
	g.s.proof=fixture.rows
	var papers=Week.paper_signals(g)
	test.verify(JSON.parse_string(JSON.stringify(papers))==fixture.papers,"recorded mock priority parity")
	for i in 25:
		test.verify(JSON.parse_string(JSON.stringify(Week.picks(g,i,practice,papers)))==fixture.calendar[i],"same as CLI "+str(i))
	for en in [false,true]:
		g.lang.select(g,en)
		g.go("plan")
		inspect("plan")
		test.ck("weekly_focus")
		for i in 25:
			inspect("focus "+str(i))
			if i!=24:test.ck("next_focus")
			await process_frame
		test.verify(g.hooks.next_focus.disabled,"end of May")
		for area in Week.AREAS:
			for n in 3:
				g.go("plan")
				test.ck("weekly_focus")
				test.ck("pick_"+area+str(n))
				test.verify(g.screen=="course" and g.pf==area and g.focus_ids.size()==1,"direct field")
				inspect("skill "+area)
				await process_frame
	print("Weekly report parity 25 weeks · ",test.nav_views," views · problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
