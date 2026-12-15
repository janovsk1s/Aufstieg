extends "res://tests/checks_layout_tests.gd"

# A fixed flow through the controllers, including draft preservation, keyboard
# remapping, response logging and pause. Can collect an earlier build's gaps.
var prior=false
var results={}
var sector=""

func note(ok,desc):
	var entry=results[sector]
	entry.total+=1
	if not ok:
		entry.issues.append(desc)
		if not prior:test.verify(false,sector+" · "+desc)

func hit(code,down=true):
	var e=InputEventKey.new()
	e.pressed=down
	e.keycode=code
	e.physical_keycode=code
	if code>=KEY_A and code<=KEY_Z:e.unicode=code+32
	elif code>=KEY_0 and code<=KEY_9:e.unicode=code
	root.push_input(e,true)

func key(code):
	hit(code)
	hit(code,false)

func is_frozen():
	if "bindings" in g and is_instance_valid(g.bindings.cover):return true
	if g.timing.paused:return true
	match g.screen:
		"sprint","chase":return g.runner.paused
		"aurora":return g.aurora.view=="pause"
		"dispatch":return g.dispatch.view=="pause"
		"signals":return g.signals.task.state=="paused"
		"route":return g.routes.view=="paused"
		"flight":
			if g.activities.flight.menu=="relay":return g.activities.flight.relay.state=="pause"
			return g.activities.flight.paused
	return false

func pause_check():
	key(KEY_F8)
	var frozen=is_frozen()
	note(frozen,"F8 did not pause")
	if frozen:
		g._process(.05)
		key(KEY_F8)
		note(not is_frozen(),"F8 did not return")

func start(name,target=""):
	sector=name
	results[name]={"total":0,"issues":[]}
	if target:g.go(target)
	if not prior:inspect(name+" start")

func logs(expected,n=1,pressure=null):
	var path=g.answer_log.folder.path_join("answers-"+g.answer_log.session+"-0.jsonl")
	var entries=[]
	if FileAccess.file_exists(path):
		for line in FileAccess.get_file_as_string(path).split("\n",false):
			var event=JSON.parse_string(line)
			if event.kind not in ["exposure","void"]:entries.append(event)
	if entries.size()<n:
		note(false,"missing answer")
		return
	var tagged=true
	var measured=true
	var clean=true
	for i in n:
		var r=entries[-1-i]
		tagged=tagged and r.get("game","")==expected and typeof(r.get("pressure"))==TYPE_BOOL and (pressure==null or r.pressure==pressure)
		measured=measured and r.ms!=null
		clean=clean and "typed" not in r and "text" not in r and "input" not in r and "key" not in r
	note(tagged,"missing or incorrect game and timer tags")
	note(measured,"missing active duration")
	note(clean,"private answer text")
	if not prior and (expected=="dispatch" or expected=="post" or (expected=="aurora" and n==2)):
		for i in range(1,n):note(entries[-1-i].ms==entries.back().ms,"inconsistent duration within one submission")

func mapping():
	start("settings","options")
	if prior:
		note(false,"no remapping")
		return
	test.verify(g.play_cap(239.99)==239 and g.play_cap(-1)==120 and g.play_cap(120)==120 and g.play_cap(360)==240,"refresh follows available rate")
	var b=g.bindings
	g.hooks.keymap.pressed.emit()
	note(g.screen=="bindings","open settings by button")
	inspect("mapping")
	b.listen(g,1,1)
	key(KEY_A)
	note(b.awaiting.size()==2 and b.warning!="","reject word-tile collision")
	key(KEY_H)
	note(b.awaiting.size()==2 and b.warning!="","reserve H for the proofreading and radio hints")
	inspect("mapping conflict")
	key(KEY_ESCAPE)
	note(g.screen=="bindings" and not b.awaiting,"cancel binding")
	b.listen(g,1,0)
	key(KEY_W)
	note(b.codes[1]==[KEY_W,KEY_Q,KEY_E],"swap conflicting positions")
	b.reset(g)
	b.listen(g,1,0)
	key(KEY_U)
	b.listen(g,0,0)
	key(KEY_J)
	b.listen(g,2,0)
	key(KEY_V)
	b.listen(g,3,0)
	key(KEY_F9)
	var saved=JSON.parse_string(JSON.stringify(g.s.action_keys))
	g.s.action_keys={"signal":[1],"pick":["U",6,7],"run":[65,65,66,67,68]}
	b.setup(g)
	note(b.codes==b.DEFAULTS,"corrupt key fields fall back")
	g.s.action_keys=saved
	b.setup(g)
	note(b.codes[0][0]==KEY_J and b.label(1,0)=="U" and b.signal_layout(g)=="VFJK","binding reload")
	g.s.checks["reaction"]={"sessions":[{"layout":"BCDE"}]}
	note(b.signal_layout(g,true)=="BCDE","personal assessment keeps first layout")
	g.s.checks.erase("reaction")
	note(b.cue("A A + SHIFT")=="J J + SHIFT","live cue respects repeated remapped lane key")
	g.go("guide")
	inspect("custom guide")
	g.go("bindings")
	b.close(g)
	note(g.screen=="options","close bindings")

func calculation():
	start("ring","flight")
	var f=g.activities.flight
	f.setting("level",0)
	f.setting("timer",1)
	f.setting("warm",false)
	f.action("start")
	for i in 12:
		if f.logic.race.phase!="count":break
		f.tick(.25)
	note(f.logic.race.phase=="solve","flight started")
	var r=f.logic.race
	var t=r.age
	pause_check()
	note(r.age==t,"clock advanced across pause")
	r.draft=str(int(r.q.value)+3)
	f.submit()
	note(r.phase=="repair","missing worked correction")
	logs("ring",1,true)
	f.show_way()
	f.try_example()
	start("daily")
	pause_check()
	f.example.draft=str(f.example.problem.answer)
	f.example.check(f)
	logs("daily",1,false)
	f.example.close()
	f.showing_way=false
	f.logic.discard()
	f.action("config")
	f.chain_now()
	var relay=f.relay
	relay.start()
	start("relay")
	pause_check()
	var run=relay.engine.run
	run.draft=str(int(run.q.value)+1)
	relay.submit()
	logs("relay",1,true)
	note(relay.state=="feedback","relay correction")
	start("blitz","blitz")
	g.blitz_start(0,0)
	var editor=g.edits.front()
	editor.text="12345"
	pause_check()
	note(is_instance_valid(editor) and editor.text=="12345","lost typed number")
	g.blitz_submit(editor)
	logs("blitz",1,true)

func simulation():
	start("market","market")
	pause_check()
	var a=g.activities.market
	var initial=g.stage
	key(KEY_E)
	note(g.s.shop.price==2 and a.price.text=="9 €","market price and receipt disagree")
	if not prior:note(g.stage==initial,"market changed focus tree")
	a.sell()
	note(g.s.shop.phase=="receipt","missing receipt")
	logs("market",1,true)
	a.next_day()
	start("shop","shop")
	pause_check()
	key(KEY_Q if prior else KEY_U)
	note(g.s.shop.price==0,"price key")
	if not prior:
		var old=g.stage
		key(KEY_E)
		note(g.stage==old and g.shop_cells.margin.text.contains("5 €"),"price margin did not refresh")
		key(KEY_U)
	g.shop_sell()
	note(g.s.shop.phase=="receipt","missing shop receipt")
	logs("shop",1,true)
	start("post","post")
	pause_check()
	var stage=g.stage
	for k in [KEY_Q if prior else KEY_U,KEY_W,KEY_E]:key(k)
	if not prior:note(stage==g.stage and not g.hooks.post_send.disabled,"post picker replaced focus or failed to unlock")
	var draft=g.s.post.drafts[g.post_id()]
	note(not draft.picked.has(-1),"compose by keyboard")
	g.post_send()
	logs("post",3,true)
	start("press","press")
	var p=g.activities.press
	p.select_word(p.targets.front())
	pause_check()
	key(KEY_Q if prior else KEY_U)
	logs("press",1,true)
	start("radio","radio")
	var radio=g.activities.radio
	if radio.compose:radio.toggle_compose()
	var radio_page=g.stage
	key(KEY_F)
	note(radio.compose and not g.hooks.has("reply0"),"revealed free speech choices")
	key(KEY_F)
	note(not radio.compose and g.hooks.has("reply0"),"radio controls missing")
	if not prior:note(radio_page==g.stage,"radio rebuilt the view")
	pause_check()
	key(KEY_Q if prior else KEY_U)
	logs("radio",1,true)

func practice():
	start("grammar","grammar")
	g.grammar.start()
	var editor=g.grammar.editor
	editor.grab_focus()
	editor.text="Übung"
	editor.set_caret_column(editor.text.length())
	key(KEY_U)
	note(editor.text=="Übungu","mapped key swallowed text")
	pause_check()
	note(is_instance_valid(editor) and editor.text=="Übungu","lost sentence")
	g.grammar.submit(false)
	logs("grammar",1,false)
	start("latvian","latvian")
	g.latvian.start([0,1,2])
	var text=g.latvian.editor
	text.text="Rīgā"
	pause_check()
	note(is_instance_valid(text) and text.text=="Rīgā","lost Latvian draft")
	g.latvian.check()
	logs("latvian",1,false)
	start("decisions","decisions")
	g.decisions.start(0)
	g.decisions.field.text="23"
	pause_check()
	g.decisions.commit()
	key(KEY_Q if prior else KEY_U)
	logs("decisions",2,false)
	start("route","route")
	g.routes.start(true)
	key(KEY_Q if prior else KEY_U)
	note(g.routes.choice=="Q","mapped stop")
	pause_check()
	note(g.routes.choice=="Q","lost route")
	key(KEY_W)
	key(KEY_E)
	g.routes.accept()
	logs("route",1,false)
	start("dispatch","dispatch")
	var d=g.dispatch
	d.timed=true
	d.start()
	d.amend()
	d.recall()
	d.fields[0].text="99"
	d.fields[1].text="09:15"
	d.fields[1].grab_focus()
	d.fields[1].caret_column=3
	pause_check()
	if prior:
		d.pause()
		d.resume()
	note(d.view=="recall" and d.fields[0].text=="99" and d.fields[1].has_focus() and d.fields[1].text=="09:15" and d.fields[1].caret_column==3,"lost handover draft or focus")
	if d.view!="recall":d.recall()
	d.submit()
	logs("dispatch",d.job.values.size(),true)
	note(d.interrupted,"interrupted dispatch counted")
	start("signals","signals")
	var s=g.signals
	s.start()
	if not prior:note(s.layout=="VFJK" and s.active_keys[0]==KEY_V,"wrong letters")
	pause_check()
	var task=s.task
	task.deck[0].key=0
	task.state="live"
	task.onset=Time.get_ticks_usec()-256000
	key(KEY_D if prior else KEY_V)
	note(task.state=="feedback" and task.last.outcome=="hit","reaction mapping")
	logs("signals",1,true)
	if not prior:
		g.s.signal_checks=[{"protocol":1,"device":"keyboard","n":48},{"protocol":1,"device":"keyboard","n":48,"layout":"VFJK"}]
		note(s.history().size()==1 and s.history()[0].layout=="VFJK","mixed reaction layouts")

func moving_games():
	g.go("home")
	start("aurora_hunt","aurora")
	var a=g.aurora
	a.game.rng.seed=1234101
	a.game.info.focus=6
	a.start()
	a.choose(1)
	note(a.view=="scan","no search grid")
	if a.view=="scan":
		pause_check()
		a.pin(0)
		logs("aurora",2,false)
	a.game.reset()
	g.go("home")
	start("aurora","aurora")
	a.game.info.focus=1
	a.game.rng.seed=417402
	a.start()
	key(KEY_Q if prior else KEY_U)
	note(a.view=="problem","route key")
	if a.view!="problem":a.choose(0)
	start("aurora_input")
	pause_check()
	a.editor.text=str(a.game.card().answers.front())
	if a.view=="problem":a.submit()
	logs("aurora",1,false)
	sector="aurora"
	a.launch()
	hit(KEY_A if prior else KEY_J)
	note(a.pressed.has(KEY_A),"steer")
	hit(KEY_A if prior else KEY_J,false)
	note(not a.pressed.has(KEY_A),"stuck steering")
	pause_check()
	start("sprint","sprint")
	if g.runner.phase=="ready":g.runner.launch()
	key(KEY_A if prior else KEY_J)
	note(g.runner.lane==-1,"mapped left lane")
	pause_check()
	for i in 2400:
		if g.runner.phase=="think":break
		g.runner.run_frame(1./90.)
	start("sprint_gate")
	if g.runner.phase=="think":g.runner.reveal()
	pause_check()
	note(g.runner.phase=="choice","no gate prompt")
	if not prior:
		note(g.city.gates.size()>=5,"missing gate screens")
		for lane in 3:
			note(g.city.gates.all(func(row):return row[lane][1].text==g.bindings.pick(lane)),"wrong key on gate "+str(lane))
	key(KEY_Q if prior else KEY_U)
	note(g.runner.phase=="feedback","pick a gate")
	logs("sprint",1,true)
	g.leave_track()
	start("long_run","long_run")
	if g.runner.phase=="ready":g.runner.launch()
	note(g.runner.continuous,"missing continuous mode")
	var from_lane=g.runner.lane
	key(KEY_A if prior else KEY_J)
	note(g.runner.lane==from_lane-1,"left input")
	pause_check()
	g.leave_track()
	for name in ["flux","endless"]:
		start(name,"flux")
		if name=="endless":g.flux.start_infinite(2897)
		else:g.flux.start(0)
		if g.runner.phase=="ready":g.runner.launch()
		var before=g.runner.lane
		key(KEY_A if prior else KEY_J)
		note(g.runner.lane==before-1,"left input")
		var at=g.runner.distance
		pause_check()
		note(g.runner.distance==at,"pause changed distance")
		if not prior:
			key(KEY_F9)
			note(is_frozen(),"custom pause")
			key(KEY_F9)
			note(not is_frozen(),"custom unpause")
		g.go("home")

func run_all():
	g=Game.new()
	root.add_child(g)
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"flow.txt",FileAccess.WRITE)
	await process_frame
	prior=not "bindings" in g
	g.s["checks"]={}
	g.answer_log.setup(g.dir+"flow-")
	if not prior:
		var journal=g.answer_log
		journal.watch("clock/test")
		journal.hold()
		var t=journal.seconds("clock/test")
		await process_frame
		test.verify(journal.seconds("clock/test")==t and journal.interrupted,"paused time counted")
		journal.resume()
		test.verify(journal.stopped_at==-1 and journal.seconds("clock/test")-t<.1,"time did not restart")
		journal.clear()
	g.timing.profile.mode=1
	mapping()
	await process_frame
	calculation()
	await process_frame
	simulation()
	await process_frame
	practice()
	await process_frame
	moving_games()
	await process_frame
	if not prior:
		g.go("bindings")
		g.bindings.reset(g)
		g.go("options")
		g.change_language()
		g.bindings.open(g)
		inspect("mapping EN")
		g.bindings.listen(g,3,0)
		inspect("mapping waiting EN")
	var f=FileAccess.open(ProjectSettings.globalize_path("res://../../work/")+"game-flow.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(results,"  "))
	f.close()
	test.testfile.close()
	print("GAME FLOWS ",results.size()," prior ",prior," problems ",test.fail)
	for id in results:
		if results[id].issues:print(id," ",results[id].issues)
	var failed=test.fail
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(1 if failed else 0)
