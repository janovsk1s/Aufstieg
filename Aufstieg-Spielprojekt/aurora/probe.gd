extends Node

## Exercise live keyboard, first-attempt logic, the campaign and local
## restart checkpoints without touching real player values or clocks.
const Search=preload("res://aurora/search.gd")
var t
var g
var a
var model
var right=-1

func key(code,down):
	var e=InputEventKey.new()
	e.pressed=down
	e.keycode=code
	e.physical_keycode=code
	get_viewport().push_input(e,true)

func press(code):
	key(code,true)
	key(code,false)

func put(value):
	a.editor.text=value
	a.editor.text_changed.emit(value)

func begin(test,resume_saved):
	t=test
	g=t.game
	g.set_process(false)
	a=g.aurora
	model=a.game
	if "--hunt" in OS.get_cmdline_user_args():
		await hunt(resume_saved)
		return
	if resume_saved:
		press(KEY_O)
		t.verify(a.view=="menu" and model.run.status=="ready","launch pad restored")
		t.verify(model.info.wake=="de" and model.info.trails.size()==2,"flight cosmetics restored")
		press(KEY_R)
		t.verify(a.view=="post_map" and a.Returns.total(a.post.chart)==5 and model.info.constellations==1,"constellation survives restart")
		press(KEY_2)
		t.verify(a.view=="post_result" and a.post.result=="review","original proof can be reopened")
		press(KEY_ESCAPE)
		press(KEY_ESCAPE)
		t.verify(model.run.status=="ready","viewing a chart preserves the current delivery")
		var n=model.info.stars
		t.ck("aur_start")
		t.verify(a.view=="ready" and model.run.leg==0 and model.card().id==g.s.air_id and not model.run.clean,"no rerolls or bonus after resume")
		await t.shot("checkpoint")
		t.ck("aur_launch")
		t.verify(a.plane.orbs.front().at==52. and absf(a.plane.orbs[2].x-g.s.air_x)<.001,"same flight")
		press(KEY_ESCAPE)
		t.ck("aur_dock")
		press(KEY_X)
		t.ck("aur_keep")
		t.verify(model.run and a.view=="menu","abandon requires confirmation")
		press(KEY_X)
		t.ck("aur_abandon")
		t.verify(not model.run and model.info.stars==n,"stars retained")
		press(KEY_ESCAPE)
		t.verify(g.screen=="home","home")
		test.finish_test()
		return
	await t.shot("home")
	press(KEY_O)
	t.verify(g.screen=="aurora" and a.view=="menu","home shortcut")
	model.rng.seed=417402
	await t.shot("aurora")
	press(KEY_L)
	await t.shot("hangar")
	await workshop()
	press(KEY_ESCAPE)
	press(KEY_1)
	press(KEY_ENTER)
	t.verify(a.view=="route" and model.run.subjects.size()==5,"mixed launch")
	await t.shot("pick")
	for i in 5:
		var old=model.info.get("stars",0)
		t.verify(a.view=="route" and model.run.leg==i,"leg "+str(i))
		var choice=i%2
		if i==4:choice=1
		press(KEY_Q if not choice else KEY_E)
		var m=model.card()
		t.verify(a.view=="problem","topic selected")
		await t.shot("mission-"+m.domain)
		if i==0:
			wrong()
			t.verify(a.view=="repair","explanation on first mistake")
			await t.shot("repair")
			press(KEY_ENTER)
			t.verify(a.view=="problem" and model.run.help,"repair from memory")
		if i==1:
			press(KEY_F1)
			await t.shot("hint")
		correct()
		t.verify(a.view=="ready" and model.run.clean==(i>1),"mission success")
		await t.shot("ready-"+str(i))
		if i==0:
			press(KEY_ENTER)
			t.verify(a.view=="fly","flight started")
			key(KEY_RIGHT,true)
			for j in 35:a.tick(.04)
			t.verify(a.plane.x>10,"manual steer")
			press(KEY_ESCAPE)
			key(KEY_RIGHT,false)
			t.verify(a.view=="pause","pause")
			await t.shot("pause")
			var at=a.plane.distance
			a.tick(.06)
			t.verify(a.plane.distance==at,"pause freezes scene")
			press(KEY_ENTER)
			t.verify(a.view=="fly" and a.pressed.is_empty(),"no stuck keys after pause")
			key(KEY_RIGHT,true)
			for j in 500:
				if a.view!="fly":break
				a.tick(.06)
			key(KEY_RIGHT,false)
			t.verify(a.view=="failed" and model.info.stars==0,"miss the quota")
			await t.shot("retry")
		if i==2 or i==3:press(KEY_F)
		press(KEY_ENTER)
		t.verify(a.view=="fly" and a.plane.assist==(i==2),"launch")
		await fly_leg(i)
		t.verify(a.view=="lit" and model.info.stars>old,"station restored")
		a.tick(3.)
		g.keys.refresh()
		await t.shot("district"+str(i))
		press(KEY_ENTER)
		await get_tree().process_frame
	t.verify(a.view=="win" and model.last.results.size()==5 and model.info.wins==1,"full mission")
	await t.shot("victory")
	await return_calls(false)
	t.ck("aur_log")
	t.verify(a.unlocked()>=2,"livery unlock")
	press(KEY_3)
	await t.shot("sunrise")
	press(KEY_ESCAPE)
	press(KEY_2)
	press(KEY_ENTER)
	t.ck("route0")
	await numeric_burst()
	press(KEY_F1)
	correct()
	t.verify(model.route()=="ma" and not model.run.clean and a.view=="ready","math flight with hint")
	t.ck("aur_launch")
	g.s.air_id=model.card().id
	g.s.air_x=a.plane.orbs[2].x
	g.save_game()
	t.verify(not g.s.has("checks") and g.s.grammar.items.size()==4 and g.s.studio.items.size()==1 and g.s.proof.is_empty(),"separate credit")
	t.finish_test()

func numeric_burst():
	var item=model.card()
	var key_text=str(item.answers.front())
	var skills=model.info.skills.duplicate(true)
	t.verify(g.keys.owner()==a.editor,"math input focused")
	for ch in key_text:
		var e=InputEventKey.new()
		e.pressed=true
		e.unicode=ch.unicode_at(0)
		e.keycode=KEY_MINUS if ch=="-" else (KEY_PERIOD if ch=="." else KEY_0+int(ch))
		e.physical_keycode=e.keycode
		get_viewport().push_input(e,true)
		e.pressed=false
		get_viewport().push_input(e,true)
		await get_tree().process_frame
	t.verify(a.view=="ready" and model.run.clean,"typed digits trigger immediate launch page")
	# Place the next digit inside the fast-typing window regardless of
	# headless vs UHD frame duration. The real input path still does the undo.
	a.burst.start=Time.get_ticks_msec()
	press(KEY_5)
	t.verify(a.view=="problem" and a.editor.text==key_text+"5","continue number across automatic answer")
	t.verify(not model.run.tried and model.info.skills==skills,"remove provisional first-try credit")

func target(index):
	var current=g.keys.owner()
	t.verify(current==g.hooks.pin4,"center selected")
	var col=index%3
	var row=int(index/3)
	if col!=1:press(KEY_LEFT if not col else KEY_RIGHT)
	if row!=1:press(KEY_UP if not row else KEY_DOWN)
	t.verify(g.keys.owner()==g.hooks["pin"+str(index)],"cursor hits "+Search.code(index))
	press(KEY_ENTER)

func hunt(resume_saved):
	press(KEY_O)
	if not resume_saved:
		model.rng.seed=1234101
		press(KEY_7)
		t.verify(model.info.focus==6,"search channel")
		await t.shot("hunter")
		press(KEY_L)
		t.verify(a.channel()!="","search logbook")
		press(KEY_ESCAPE)
		press(KEY_ENTER)
		await t.shot("dispatches")
		press(KEY_E)
		t.verify(a.view=="scan" and model.card().has("scan"),"search map")
		await get_tree().process_frame
		await t.shot("scan")
		var pos=Search.key(model.card().scan)
		g.s.search_to=Search.location(model.card().scan)
		target((pos+4)%9)
		t.verify(a.view=="scan_retry","missed location")
		await t.shot("locate")
		t.finish_test()
		return
	press(KEY_ENTER)
	t.verify(a.view=="scan_retry" and Search.location(model.card().scan)==g.s.search_to,"same reading on restart")
	press(KEY_ENTER)
	t.verify(Search.location(model.card().scan).substr(2)==g.s.search_to.substr(2) and Search.location(model.card().scan)!=g.s.search_to,"move both labels")
	for i in 5:
		if i>0:press(KEY_E if i%2 else KEY_Q)
		t.verify(a.view=="scan" and model.run.leg==i,"locate "+str(i))
		await get_tree().process_frame
		await t.shot("beacon"+str(i))
		if i==1:
			press(KEY_F1)
			t.verify(model.run.scan_help,"clue available")
			await t.shot("scan-hint")
		target(Search.key(model.card().scan))
		t.verify(a.view=="problem","identify contact")
		await t.shot("dispatch"+str(i))
		correct()
		t.verify(a.view=="ready" and model.run.clean==(i>1),"search bonus")
		if i==0:press(KEY_F)
		press(KEY_ENTER)
		t.verify(a.hud.beacon==Search.location(model.card().scan),"target on HUD")
		await fly_leg(i)
		t.verify(a.view=="lit","search flight "+str(i))
		a.tick(3.)
		await t.shot("delivery"+str(i))
		press(KEY_ENTER)
		await get_tree().process_frame
	t.verify(a.view=="win" and model.last.focus==6 and model.info.best.has("guide-6") and not g.s.has("checks"),"separate search rank")
	await return_calls(true)
	press(KEY_ESCAPE)
	t.verify(g.screen=="home","return from search")
	t.finish_test()


func return_calls(two_parts):
	var study=a.post
	var book=a.Returns
	var rewards=[model.info.stars,model.info.best.duplicate(true),model.info.history.duplicate(true)]
	t.verify(book.available(model.info) and not book.has_comet(model.info),"first chart with Comet still locked")
	press(KEY_R)
	t.verify(a.view=="post_map" and book.total(study.chart)==0,"reached the observatory")
	await t.shot("post-map")
	press(KEY_1)
	t.verify(study.questions.size()==(2 if two_parts else 1),"one challenge per station, two stages for radar calls")
	press(KEY_F1)
	t.verify(a.view=="post_source" and study.chart.stations[0].help,"original proof counts as help")
	await t.shot("post-proof")
	press(KEY_ESCAPE)
	press(KEY_F3)
	t.verify(a.view=="post_result" and study.result=="repair","showing the answer cannot light a star")
	await t.shot("post-repair")
	press(KEY_ENTER)
	t.verify(a.view=="post_task" and study.editor.text=="","repair starts from memory")
	var tested_number=false
	for i in 5:
		if i>0:press(KEY_1+i)
		var count=study.questions.size()
		for j in count:
			t.verify(a.view=="post_task" and study.part==j and g.keys.owner()==study.editor,"typing in return "+str(i)+" / "+str(j))
			var m=study.questions[j]
			await t.shot("post-call"+str(i)+"-"+str(j))
			if m.kind=="number" and not tested_number:
				study.editor.text=m.answers[0]
				study.editor.text_changed.emit()
				t.verify(study.pending>0,"match shown before pending numeric commit")
				study.editor.text=m.answers[0]+"9"
				study.editor.text_changed.emit()
				t.verify(study.pending==0 and a.view=="post_task","next digit prevents false prefix match")
				tested_number=true
			study.editor.text=m.answers[0].replace(".",",") if m.kind=="number" else m.answers[0]
			study.editor.text_changed.emit()
			if m.kind=="number":
				study.pending=Time.get_ticks_msec()-1
				a.tick(.016)
			else:press(KEY_ENTER)
			t.verify(a.view=="post_result","answer accepted")
			if j+1<count:
				t.verify(study.result=="signal" and book.total(study.chart)==i,"need both stages")
				press(KEY_ENTER)
		t.verify(book.total(study.chart)==i+1 and book.direct(study.chart.stations[i])==(i>0),"separate correction record")
		if i==4:
			t.verify(study.result=="complete" and study.unlock,"Comet unlocked once")
			await t.shot("post-clear")
			press(KEY_ENTER)
		else:
			t.verify(study.result=="star","individual star")
			press(KEY_ESCAPE)
	t.verify(a.view=="post_map" and model.info.constellations==1,"one full constellation")
	await t.shot("post-stars")
	press(KEY_1)
	t.verify(study.result=="review" and a.view=="post_result","repeat is read only")
	press(KEY_ESCAPE)
	press(KEY_C)
	t.verify(a.view=="log" and model.info.paint==4,"Comet can be inspected and worn")
	await t.shot("post-comet")
	press(KEY_ESCAPE)
	press(KEY_R)
	press(KEY_ESCAPE)
	t.verify(a.view=="menu" and model.info.constellations==1,"back to hangar from radio log")
	t.verify(rewards==[model.info.stars,model.info.best,model.info.history],"return calls never change flight points")
	t.verify(not g.s.has("checks"),"no academic data written")
func workshop():
	press(KEY_B)
	t.verify(a.view=="trails" and model.info.trails.is_empty(),"no academic awards just for looking")
	await t.shot("trails")
	press(KEY_1)
	t.verify(g.screen=="drills" and g.studio.math.selected=="open","trail to documented maths")
	t.ck("problem0")
	var task=g.studio.math
	task.answer=str(task.row.key)
	task.method="A(x) = B(x)"
	task.finish(false)
	for i in 3:press(KEY_ESCAPE)
	t.verify(g.screen=="aurora" and a.view=="trails" and model.info.trails==["ma"],"return with maths colour")
	press(KEY_1)
	t.verify(model.info.wake=="ma","trial colour")
	press(KEY_0)
	t.verify(model.info.wake=="","default colour")
	press(KEY_2)
	t.verify(g.screen=="grammar","trail to grammar")
	t.ck("de_start")
	for i in 4:
		var writing=g.grammar
		writing.editor.text=writing.current.answers[0]
		writing.editor.text_changed.emit()
		press(KEY_ENTER)
		t.ck("de_next")
	t.ck("de_home")
	press(KEY_ESCAPE)
	t.verify(a.view=="trails" and model.info.trails==["ma","de"],"German colour after four rules")
	t.ck("wake1")
	t.verify(model.info.wake=="de" and model.info.stars==0,"colour without flight points")
	await t.shot("ember")

func wrong():
	var m=model.card()
	if m.kind=="tiles":
		for n in [2,0,1,3]:press(g.GAME_KEYS[m.order.find(n)])
	else:
		put("9999999")
		press(KEY_ENTER)

func correct():
	var m=model.card()
	if m.kind=="tiles":
		for i in 4:t.verify(g.hooks["part"+str(i)].get_child(0).text==OS.get_keycode_string(g.GAME_KEYS[i]),"tile shows actual control")
		press(KEY_Q)
		t.verify(model.run.tiles.size()==1,"keyboard tile")
		press(KEY_BACKSPACE)
		t.verify(model.run.tiles.is_empty(),"undo tile")
		for n in 4:press(g.GAME_KEYS[m.order.find(n)])
	else:
		var entry=str(m.answers[0])
		put(entry.replace(".",",") if m.kind=="number" else entry)
		if m.kind!="number":press(KEY_ENTER)

func fly_leg(i):
	var turn=0
	var boosting=false
	for j in range(1200):
		if a.view!="fly":break
		var m=a.plane
		var target=0
		if not m.assist and m.next<m.orbs.size():
			var d=m.orbs[m.next].x-m.x-.05*m.velocity
			if absf(d)>.66:target=int(signf(d))
		if turn!=target:
			if turn!=0:key(KEY_D if turn>0 else KEY_A,false)
			if target:key(KEY_D if target>0 else KEY_A,true)
			turn=target
		if j in [120,160]:
			boosting=not boosting
			key(KEY_SPACE,boosting)
		a.tick(1./30.)
		if j==102:await t.shot("live"+str(i))
		if j==143 and i==1:await t.shot("boost")
		if j%180==0:await get_tree().process_frame
	if turn:key(KEY_D if turn>0 else KEY_A,false)
	if boosting:key(KEY_SPACE,false)
