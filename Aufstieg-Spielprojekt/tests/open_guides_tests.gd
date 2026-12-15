extends "res://tests/checks_layout_tests.gd"

const Guide=preload("res://learning/open_guides.gd")

func press_f6():
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_F6
	return a.input(e)

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"guide.txt",FileAccess.WRITE)
	var applications=0
	for en in [false,true]:
		g.lang.select(g,en)
		g.go("academy")
		a=g.academy
		for id in a.book.data:
			if en and a.book.data[id].area!="ma":continue
			a.pick(id)
			a.show_stage("apply")
			test.verify(not a.comparison_visible and not a.hint,"no prompt leak")
			a.field.text="A private sentence."
			a.transfer_note()
			a.field.grab_focus()
			test.verify(press_f6() and a.comparison_visible and a.hint,"keyboard in editor")
			test.verify(a.field.text=="A private sentence.","preserve draft")
			inspect("comparison "+id)
			test.verify(press_f6() and not a.comparison_visible and a.hint,"help remains flagged")
			applications+=1
			if applications%5==0:await process_frame
	test.verify(applications==208,"147 + 61")
	g.lang.select(g,false)
	var responses=0
	for id in g.cards:
		if id.begins_with("ma"):continue
		g.enter(id,true)
		g.run.phase="judge"
		g.run.flags=[false,false,false]
		for index in 3:
			g.run.follow=index
			g.play_view()
			inspect("mission "+id+" "+str(index))
			responses+=1
		await process_frame
	test.verify(responses==129,"129 follow-ups")
	g.go("drills")
	var hub=g.studio
	hub.choose("en")
	for row in hub.speeches:
		hub.oral.start(row)
		hub.oral.change("review")
		hub.oral.toggle_points()
		inspect("review "+row.id)
		hub.oral.repeat_index=1
		hub.oral.questions=row.questions.duplicate()
		hub.oral.render()
		inspect("repeat "+row.id)
		await process_frame
	for key in g.H_ASK:
		for i in 3:
			for z in 4:
				var p=g.H_ASK[key][i][z]
				var id=Guide.hall_id(g.H_ASK,key,p)
				test.verify(Guide.get_note(id).length()>20 and id=="hall/%s/%d/%d"%[key,i,z],"hall mapping "+id)
	test.verify(Guide.get_note("").is_empty(),"old term with no cue")
	test.verify(Guide._items.size()==388,"reviewed cues")
	print("Open guides ",applications," applications, ",responses," replies, 20 talk reviews, ",test.fail," problems")
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
