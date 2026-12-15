extends "res://tests/checks_layout_tests.gd"

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"next.txt",FileAccess.WRITE)
	g.s.studio={"history":[],"items":{}}
	g.go("today")
	var hub=g.studio
	var cases=hub.paper
	var initial=g.today.items().size()
	test.verify(not cases.recent_miss(hub),"no practice data")
	hub.record("short-5","shown","de",3.)
	test.verify(not cases.recent_miss(hub),"a reveal alone does not diagnose a gap")
	hub.record("short-5","miss","de",95.)
	var wanted=cases.key(50,0)
	test.verify(cases.recent_miss(hub)==wanted,"known miss")
	g.stamp+=28
	test.verify(not cases.recent_miss(hub),"old attempts do not dominate")
	g.stamp-=28
	hub.record("gaps-2","miss","de",104.)
	test.verify(cases.recent_miss(hub)==cases.key(40,0),"most recent topic first")
	hub.record("gaps-2","hit","de",62.)
	test.verify(cases.recent_miss(hub)==wanted,"respect more recent hit")
	for en in [false,true]:
		g.lang.select(g,en)
		test.verify(g.english==en,"actual interface language")
		g.go("today")
		var tasks=g.today.items()
		var i=tasks.map(func(job):return job.title).find("Different problem with working" if en else "Andere Aufgabe mit Rechenweg")
		test.verify(i>=0 and tasks.size()==initial,"reuse a slot")
		inspect("today")
		test.ck("today"+str(i))
		test.verify(g.screen=="drills" and int(hub.math.row.catalogue)==50 and hub.math.stage=="answer","one selection")
		test.verify(cases.recent_miss(hub)==wanted,"a view did not commit an answer")
		if not en:
			hub.math.back()
			g.s.exam.M={"done":false}
			var live=g.today.items()
			test.verify(live[0].title==g.loc(g.H_NAME.M) and not live.any(func(r):return r.title=="Andere Aufgabe mit Rechenweg"),"resume first")
			g.s.exam.erase("M")
	hub.math.answer="9999"
	hub.math.method="calculation on paper"
	hub.math.finish(false)
	test.verify(not cases.recent_miss(hub),"answered case leaves the shortcut and uses normal due date")
	test.verify(hub.item_state(wanted).due==g.stamp+1,"next day after failure")
	print("Today direct probe, problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
