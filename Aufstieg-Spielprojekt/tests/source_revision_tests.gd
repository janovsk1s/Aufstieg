extends "res://tests/checks_layout_tests.gd"

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"revision.txt",FileAccess.WRITE)
	g.go("drills")
	var hub=g.studio
	hub.choose("de")
	var desk=hub.writing
	var event=InputEventKey.new()
	event.pressed=true
	var proofs=g.s.get("proof",[]).duplicate(true)
	var start=g.answer_log.serial
	for en in [false,true]:
		g.lang.select(g,en)
		for pkg in hub.packages:
			desk.choose(pkg)
			desk.start(en)
			desk.draft.text="Erster Entwurf.\n\nErste Fassung."
			desk.switch(1)
			desk.draft.text="Mein zweiter Entwurf."
			desk.review()
			desk.rate(0,2)
			var original=desk.texts.duplicate()
			var grades=desk.scores.duplicate(true)
			for i in 2:
				desk.review_part(i)
				inspect("review "+pkg.id)
				event.keycode=KEY_F4
				event.ctrl_pressed=false
				test.verify(hub.input(event) and desk.stage=="revision","keyboard into exercise")
				var tag=pkg.id+"/"+str(i)
				var v=desk.revision_tasks[tag]
				test.verify(v.excerpt in pkg.tasks[i].body,"quotation "+tag)
				inspect("exercise "+tag)
				event.keycode=KEY_ENTER
				event.ctrl_pressed=true
				test.verify(hub.input(event) and desk.stage=="revision","empty not submitted")
				desk.revision_editor.text="Private scratch sentence"
				var serial=g.answer_log.serial
				test.verify(hub.input(event) and desk.stage=="revision_solution","keyboard to model")
				test.verify(g.answer_log.serial==serial+1 and not desk.revision_editor.editable,"one open row")
				inspect("compare "+tag)
				desk.back()
				desk.revise()
				desk.compare_revision(true)
				test.verify(desk.stage=="revision_solution" and desk.revision_editor.text=="","voluntary reveal")
				inspect("reveal "+tag)
				desk.back()
				desk.revise()
				event.keycode=KEY_ESCAPE
				event.ctrl_pressed=false
				test.verify(hub.input(event) and desk.stage=="review","escape to review")
				test.verify(original==desk.texts and grades==desk.scores,"ratings and both drafts intact")
				test.verify(not "Private scratch" in JSON.stringify(g.s),"exercise never copied to save")
				await process_frame
			desk.show()
			test.verify(desk.draft.text==original[1],"resume correct draft")
	test.verify(g.s.get("proof",[])==proofs,"no mock credit")
	test.verify(g.answer_log.serial-start==64,"two open essays and six revision events per session")
	print("SOURCE REVISION  ",test.nav_views," screens, ",test.nav_count," controls, failures ",test.fail)
	quit(1 if test.fail else 0)
