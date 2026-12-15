extends "res://tests/checks_layout_tests.gd"

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	var journal=g.answer_log
	journal.setup(g.dir+"evidence-")
	g.go("academy")
	a=g.academy
	a.pick("19")
	a.show_stage("solo")
	var fails=[]
	if not g.hooks.has("confidence"):fails.append("missing F5")
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F5
	for i in 3:g._input(key)
	if journal.probability!=3:fails.append("confidence keyboard")
	a.field.text=a.book.quiz("19",1)[1].get_slice("~",0)
	a.submit()
	if g.hooks.has("confidence"):fails.append("confidence after feedback")
	g.stamp+=7
	a.pick("19")
	if journal.probability!=0:fails.append("confidence carried over")
	a.field.text="incorrect"
	a.submit()
	a.retry()
	a.field.text=a.book.quiz("19",2)[1].get_slice("~",0)
	a.submit()
	g.go("checks")
	c=g.checks
	var skill=c.lookup(g.english).all[0]
	var task=skill.variants[0]
	c.domain=skill.domain
	var slot={"id":task.id,"skill":skill.id,"order":[0,1,2]}
	var run={"started":g.stamp,"phase":"base","en":g.english,"deck":[slot],"rows":[],"locked":{},"split":false}
	g.s.checks={c.domain:{"sessions":[],"pending":run}}
	c.present()
	c.editor.text="incorrect"
	c.commit(false)
	c.choose(0)
	var practice=g.praxis
	practice.start(g.syllabus[1],"",null)
	practice.field.text="77777"
	practice.edit_number(practice.field.text)
	practice.switch_mode()
	practice.compare()
	practice.start(g.syllabus[2],"",null)
	practice.field.text="77777"
	practice.edit_number(practice.field.text)
	practice.compare()
	practice.start(g.syllabus[51],"",null)
	practice.transcript_seen=false
	if not g.hooks.has("transcript"):g.hooks.transcript=Button.new()
	var substitute=g.hooks.transcript
	practice.toggle_transcript()
	practice.toggle_transcript()
	if practice.transcript or not practice.transcript_seen:fails.append("transcript evidence")
	if not substitute.is_inside_tree():
		g.hooks.erase("transcript")
		substitute.free()
	practice.activity("written")
	var folder=journal.folder
	var names=DirAccess.get_files_at(folder)
	if names.size()!=1:fails.append("single journal file")
	else:
		var records=[]
		for line in FileAccess.get_file_as_string(folder.path_join(names[0])).split("\n",false):
			var entry=JSON.parse_string(line)
			if entry.kind!="exposure":records.append(entry)
		if records.size()!=8:fails.append("journal size")
		else:
			if records[0].get("display",-1)!=1:fails.append("missing first-display link")
			if records[0].confidence!=75 or not records[0].correct:fails.append("pre-feedback confidence")
			if records[1].offset!=7 or records[1].lag_days!=7 or records[1].correct:fails.append("first attempt")
			if records[2].kind!="correction" or not records[2].hints_used:fails.append("assisted correction")
			if records[3].id!="check/"+task.id or records[4].id!="reason/"+task.id:fails.append("check and rationale")
			if not records[5].instant_mode or records[6].instant_mode:fails.append("instant mode across changes")
			if not records[7].hints_used:fails.append("hidden transcript used")
			if records[3].correct or not records[4].correct:fails.append("reason cannot overwrite response")
	print("Journal UI, staged answers and keyboard confidence, problems ",fails)
	g.queue_free()
	await process_frame
	quit(0 if fails.is_empty() else 1)
