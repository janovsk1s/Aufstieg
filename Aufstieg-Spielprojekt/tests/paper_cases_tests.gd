extends "res://tests/checks_layout_tests.gd"

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"paper.txt",FileAccess.WRITE)
	g.go("drills")
	var hub=g.studio
	hub.choose("ma")
	var desk=hub.math
	var bank=hub.paper
	var event=InputEventKey.new()
	event.keycode=KEY_F4
	event.pressed=true
	g.s.studio={"items":{},"history":[]}
	hub.record("short-5","miss","de",41.)
	test.verify(hub.input(event) and int(desk.row.catalogue)==50,"previous weak topic comes first")
	desk.finish(true)
	test.verify(g.s.studio.history.back().result=="shown","exposure is ungraded")
	var id=bank.key(50,0)
	var first=desk.row.id
	hub.retry(id)
	test.verify(desk.row.id!=first and int(desk.row.form)==0,"new parameters on retry")
	desk.answer=str(desk.row.key)
	desk.finish(false)
	test.verify(desk.stage=="answer","require calculation notes")
	desk.method="weight each refund and add"
	desk.finish(false)
	test.verify(desk.stage=="solution" and desk.result=="hit","numeric solution")
	test.verify(not "method" in g.s.studio.history.back(),"no raw response in study history")
	desk.paired()
	test.verify(int(desk.row.catalogue)!=50,"intervening topic")
	desk.answer="9999"
	desk.method="unrelated strategy"
	desk.finish(false)
	test.verify(desk.result=="miss" and not desk.matches_pattern(),"unrelated number, no diagnostic")
	desk.paired()
	test.verify(int(desk.row.catalogue)==50 and int(desk.row.form)==1,"return with changed problem")
	g.lang.select(g,true)
	desk.switch_terms()
	desk.finish(true)
	test.verify(g.s.studio.history.back().bridge,"language support flagged")
	g.s.studio={"items":{},"history":[]}
	var seen={}
	desk.select_kind("open")
	for i in 112:
		var old=desk.row.get("catalogue",-1)
		desk.paired()
		var row=desk.row
		test.verify(row.catalogue!=old,"interleaved")
		test.verify(not seen.has(row.id),"rotate without repeats "+row.id)
		seen[row.id]=true
		desk.method="calculation"
		if row.get("track")=="model":desk.method="\n".join(row.de[4])
		elif row.get("diagram",false):
			for k in row.key:desk.choose_region(int(k))
		else:desk.answer=str(row.key)
		desk.finish(false)
		test.verify(desk.result=="hit" and desk.stage=="solution","complete "+row.id)
		await process_frame
	test.verify(seen.size()==112,"all 112 in rotation")
	g.stamp+=1
	test.verify(hub.pending().size()==28,"due by structure")
	var matched=0
	for en in [false,true]:
		g.lang.select(g,en)
		test.verify(g.english==en,"actual interface language")
		desk.select_kind("open")
		inspect("case entry")
		for group in bank.groups.values():
			for row in group:
				desk.start(row)
				inspect(row.id+" task")
				if row.get("track")=="model":
					check_model(desk,row,en)
					await process_frame
					continue
				if row.get("diagram",false):
					check_diagram(desk,row,en)
					await process_frame
					continue
				if int(row.catalogue)==13:
					desk.method="device result in three variables"
					desk.answer="(2, 5, 6)"
					desk.finish(false)
					test.verify(desk.stage=="answer","require the quantity requested")
				desk.answer=str(row.key).replace(".",",")
				desk.method="my calculation"
				desk.finish(false)
				test.verify(desk.result=="hit","DE decimal "+row.id)
				inspect(row.id+" solution")
				test.verify(not desk.matches_pattern(),"no diagnostic on a hit")
				if row.diagnostic:
					desk.start(row)
					desk.method="test alternative"
					desk.answer=str(row.diagnostic.value).replace(".",",")
					desk.finish(false)
					test.verify(desk.matches_pattern(),"alternative "+row.id)
					matched+=1
					inspect(row.id+" feedback")
				await process_frame
	test.verify(matched==190,"95 unambiguous alternatives per language")
	print("Paired cases, rotation and bilingual layouts ",test.nav_views,", failures ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)

func check_diagram(desk,row,en):
	var board=desk.graph
	for i in 8:
		test.verify(board.region(board.SPOTS[i])==i+1,"number in region "+str(i+1))
	test.verify(board.region(Vector2(-1,15))==0,"ignore outside board")
	desk.finish(false)
	test.verify(desk.stage=="answer","blank diagram stays open")
	var press=InputEventKey.new()
	press.pressed=true
	press.keycode=KEY_2
	test.verify(desk.input(press) and desk.choices==[2],"digit enters one region")
	press.keycode=KEY_BACKSPACE
	test.verify(desk.input(press) and not desk.choices,"undo")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=board.SPOTS[7]
	board._gui_input(click)
	test.verify(desk.choices==[8],"exterior is selectable")
	if row.kind=="plot":board._gui_input(click)
	else:g.hooks.venn_undo.pressed.emit()
	test.verify(not desk.choices,"remove region")
	var values=row.key.duplicate()
	if row.kind=="plot":values.reverse()
	for k in values:
		press.keycode=(KEY_KP_1 if en else KEY_1)+int(k)-1
		test.verify(desk.input(press),"region key")
	inspect(row.id+" input")
	desk.finish(false)
	test.verify(desk.stage=="solution" and desk.result=="hit","diagram grade "+row.id)
	for k in row.key:test.verify(int(k) in desk.graph.values,"key must be visibly shaded")
	inspect(row.id+" feedback")
	desk.start(row)
	for i in (4 if row.kind=="short" else 1):
		desk.choose_region(1)
	desk.finish(false)
	test.verify(desk.result=="miss","single field or repeated 1 cannot pass")
	desk.start(row)
	desk.finish(true)
	test.verify(desk.result=="shown","no score for a reveal")

func check_model(desk,row,en):
	var terms=row.en if en else row.de
	var solution="\n".join(terms[4])
	var original=g.answer_log.serial
	var identity=desk.trace_id()
	desk.finish(false)
	test.verify(desk.stage=="answer" and g.answer_log.serial==original,"incomplete syntax does not disclose answer")
	inspect(row.id+" incomplete")
	var field=g.edits[0]
	field.text=solution
	field.text_changed.emit()
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_ENTER
	e.ctrl_pressed=true
	test.verify(desk.input(e) and desk.stage=="solution" and desk.result=="hit","displayed equations grade "+identity)
	test.verify(g.answer_log.serial==original+1 and not solution in JSON.stringify(g.s),"private input "+identity)
	inspect(row.id+" equations")
	if desk.stage!="solution":return
	test.verify(g.s.studio.history.back().id.begins_with("pair-ma-model-"),"own record independent of numeric practice")
	var helper=preload("res://learning/constraints.gd")
	var wrong=terms[4].duplicate()
	wrong[2]=terms[4][1]
	test.verify(helper.check(row,"\n".join(wrong))==[2],"duplicate not accepted")
	var zero="0=0\n0=0\n0=0"
	test.verify(helper.check(row,zero)==[0,1,2],"no zero multiple")
	desk.start(row)
	desk.method=zero
	desk.finish(false)
	test.verify(desk.result=="miss","miss for all conditions absent")
	inspect(row.id+" missed conditions")
	desk.start(row)
	desk.finish(true)
	test.verify(desk.result=="shown","no score for a reveal")
	inspect(row.id+" revealed model")
	var flipped=[]
	for i in [2,0,1]:
		var pieces=terms[4][i].split("=")
		flipped.append(pieces[1]+" = "+pieces[0])
	test.verify(helper.check(row,"\n".join(flipped))==[],"swapping sides and order")
	if row.id=="model-13-0-0":
		test.verify(helper.check(row,"-4x + 5y=0\n 2y − 2z = 30\nz+x+y=375")==[],"integer scaling and signs")
		test.verify(helper.check(row,"Y=Z+15\nx+y+z=375\nx = 1,25 · y")==[],"decimal comma, case and multiplication")
		test.verify(helper.check(row,"x=y+0.25x\nx+y+z=375\ny-z=15")==[1],"incorrect comparison base")
		for invalid in ["x+y+z","=y","x==0","x=-","1 2x=y","1.2.3x=y","0.12345x=y","2x*=y","x**y=z","x=y/2","x*y=1","xx=2","x=NaN","x=1e2","x=foo()","1".repeat(200)+"x=0"]:
			test.verify(helper.parse(invalid,"xyz").is_empty(),"invalid notation "+invalid.left(20))
