extends "res://tests/checks_layout_tests.gd"

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"challenge.txt",FileAccess.WRITE)
	g.s.studio={"history":[],"items":{}}
	g.s.proof=[]
	g.go("drills")
	var hub=g.studio
	hub.choose("en")
	var oral=hub.oral
	for i in 10:
		var r=hub.speeches[i]
		var count=g.s.studio.history.size()
		oral.start(r)
		test.verify(oral.observer==-1 and not g.hooks.has("listener0"),"no earlier feedback")
		test.verify(oral.questions.size()==3 and oral.questions[2]==oral.challenges[r.id].prompt,"last constraint")
		test.verify(oral.questions[0] in r.questions and oral.questions[1] in r.questions,"original topics")
		test.verify(not oral.questions[2] in r.questions,"unrehearsed detail")
		hub.tick(601.)
		oral.advance()
		hub.tick(227.)
		oral.advance()
		for n in 3:
			test.verify((g.answer_log.target=="challenge/"+r.id)==(n==2),"no preview")
			hub.tick(19.)
			oral.advance()
		test.verify(not g.hooks.has("listener1"),"no partner by default")
		oral.rate_reply(1)
		test.verify(oral.observer==-1,"no solo rating")
		oral.toggle_partner()
		oral.rate_reply(i%2)
		inspect(r.id+" feedback")
		if i<2:oral.toggle_partner()
		oral.select_focus(2)
		oral.finish(i==0)
		var entry=g.s.studio.history.back()
		test.verify(g.s.studio.history.size()==count+1,"one talk recorded")
		if i<2:test.verify(not entry.has("listener_check"),"withdrawn observation")
		else:test.verify(entry.listener_check==i%2 and entry.reply_s==19,"observer result")
		if i==0:
			test.verify(oral.questions.size()==3 and oral.observer==-1,"fresh rating after repeat")
			for prompt in r.questions:test.verify(prompt in oral.questions,"original pool retained")
			oral.menu()
		await process_frame
	test.verify(not g.hall_results("E"),"no mock outcome")
	print("English constraint changes, problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
