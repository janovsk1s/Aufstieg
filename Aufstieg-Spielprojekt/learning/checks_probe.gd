extends Node

## Isolated profile, real viewport keyboard events, simulated dates.
const R=preload("res://learning/retention.gd")
const Grammar=preload("res://learning/grammar_practice.gd")
const Field=preload("res://learning/fieldwork.gd")
var g
var t
var c
var a
var first=0
var clock=0

func press(code,alt=false,shift=false,ctrl=false):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=code
		e.physical_keycode=code
		e.ctrl_pressed=ctrl
		e.alt_pressed=alt
		e.shift_pressed=shift
		get_viewport().push_input(e,true)

func put(editor,text):
	editor.text=text
	if editor is TextEdit:editor.text_changed.emit()
	else:editor.text_changed.emit(text)

func day(i):
	g.stamp=first+i
	g.day=g.dt(g.stamp)

func begin(test,resume):
	t=test
	g=t.game
	c=g.checks
	a=g.grammar
	g.set_process(false)
	first=g.dnum("2026-12-13")
	day(0)
	g.go("home")
	if resume:
		await resume_saved()
		t.finish_test()
		return
	await t.shot("start")
	press(KEY_A)
	t.verify(g.screen=="checks" and c.view=="menu","A opens all checks")
	await t.shot("checks")
	press(KEY_1)
	t.verify(c.domain=="ma" and c.view=="details","number selects subject")
	await t.shot("dates")
	press(KEY_ENTER)
	await t.shot("question")
	press(KEY_ENTER)
	t.verify(c.view=="write" and not g.hooks.has("reason0"),"a blank answer cannot reveal the choice")
	var locked=c.current.id
	put(c.editor,c.current.answers.front())
	press(KEY_ENTER)
	t.verify(c.view=="reason","independent answer first")
	await t.shot("reason")
	press(KEY_ESCAPE)
	t.verify(c.view=="details","escape keeps the locked answer")
	press(KEY_ENTER)
	t.verify(c.view=="reason" and c.current.id==locked,"same assignment after escape")
	select_option(1)
	write_answer("999999")
	select_option(0)
	t.ck("check_skip")
	write_answer()
	select_option(0)
	t.verify(c.view=="result" and c.picked.hit==1 and c.picked.why==2 and c.picked.first==2,"both parts needed")
	await t.shot("scores")
	press(KEY_1)
	await t.shot("worked")
	press(KEY_PAGEDOWN)
	t.verify(c.detail==1,"page through explanations")
	press(KEY_P)
	t.verify(g.screen=="praxis","matching practice opens")
	g.go("checks")
	for id in ["de","en","bw","lv","judgement"]:
		t.ck("check_"+id)
		t.ck("begin_check")
		if id=="lv":
			press(KEY_A,true)
			t.verify(c.editor.text=="ā","Latvian keyboard")
		await t.shot("task-"+id)
		clear_set()
		t.verify(c.view=="result" and c.picked.hit==4,id+" perfect")
		t.ck("item0")
		await t.shot("detail-"+id)
		t.ck("review_practice")
		var valid=g.screen in ["praxis","grammar"] if id=="de" else g.screen=={"en":"praxis","bw":"praxis","lv":"latvian","judgement":"fieldwork"}.get(id)
		t.verify(valid,id+" practice link to "+g.screen)
		g.go("checks")
	t.ck("check_ma")
	var ids=R.used_ids(g.s,"ma")
	t.ck("begin_check")
	t.verify(c.pending_run().phase=="apply" and not ids.has(c.current.id),"fresh application")
	clear_set()
	await t.shot("transfer")
	t.ck("result_dates")
	t.verify(g.hooks.phase_d7.disabled and not g.hooks.phase_apply.disabled,"no early checks")
	await t.shot("timeline")
	await math_speed()
	await memory()
	await signal_test()
	await grammar()
	await fieldwork()
	day(0)
	g.go("checks")
	t.ck("check_de")
	t.ck("begin_check")
	write_answer()
	g.s.probe_locked_id=c.current.id
	t.verify(c.view=="reason","resume after commit")
	g.save_game()
	t.verify(g.s.get("proof",[]).is_empty(),"no exam proof")
	t.finish_test()

func write_answer(value=null):
	if c.view!="write":
		t.verify(false,"expected text step, got "+c.view)
		return
	put(c.editor,c.current.answers[0] if value==null else value)
	press(KEY_ENTER)

func select_option(key):
	if c.view!="reason":
		t.verify(false,"expected explanation step, got "+c.view)
		return
	var pending=c.pending_run()
	var order=pending.deck[pending.rows.size()].order.map(func(n):return int(n))
	press(g.PICK[order.find(key)])

func clear_set():
	for i in 4:
		if c.view=="write":write_answer()
		if c.view=="reason":select_option(0)

func math_speed():
	g.go("checks")
	press(KEY_7)
	t.ck("begin_check")
	await t.shot("sums")
	for i in 16:
		if i==6:
			c.suspend()
			t.ck("begin_check")
		write_answer("9999" if i==3 else null)
	t.verify(c.view=="result" and c.picked.n==16 and c.picked.hit==15 and c.picked.timed==14,"timing only uninterrupted hits")
	await t.shot("sum-result")

func memory():
	g.go("checks")
	press(KEY_8)
	await t.shot("memory-intro")
	press(KEY_ENTER)
	var d=g.dispatch
	t.verify(g.screen=="dispatch" and d.stage==1 and d.timed and d.seconds==15,"fixed memory load")
	press(KEY_ESCAPE)
	t.ck("back")
	t.verify(g.screen=="checks" and R.sessions(g.s,"memory").is_empty(),"no interrupted zero")
	t.ck("begin_check")
	for i in 4:
		if i<3:
			t.verify(d.view=="read","new handover")
			if i==0:await t.shot("recall-learn")
			press(KEY_ENTER)
			press(KEY_ENTER)
		t.verify(d.view=="recall","no feedback before last")
		for n in 4:
			put(d.fields[n],"?" if n==0 and i in [1,3] else d.job.values[n])
			press(KEY_ENTER)
	await t.shot("recall-correction")
	t.ck("memory_result")
	t.verify(c.picked.hit==11 and c.picked.late==3 and not g.s.has("dispatch"),"fixed test outside free play")
	await t.shot("recall-score")

func elapse(task,duration):
	while duration>0:
		var step=mini(30000,duration)
		clock+=step
		task.advance(clock)
		duration-=step

func signal_test():
	g.go("checks")
	press(KEY_9)
	t.ck("begin_check")
	var v=g.signals
	var task=v.task
	press(KEY_ESCAPE)
	t.ck("cancel_check")
	t.verify(g.screen=="checks" and R.sessions(g.s,"reaction").is_empty(),"cancelled signals not recorded")
	t.ck("begin_check")
	clock=Time.get_ticks_usec()
	for i in 56:
		if task.state=="break":
			v.refresh()
			task.ready(clock)
			v.build()
		task.advance(clock)
		elapse(task,task.deck[i].delay*1000)
		task.presented(task.ticket,clock)
		if i==15:
			v.refresh()
			await t.shot("signal")
		elapse(task,310000)
		var k=(task.deck[i].key+int(i==20))%4
		task.input(k,true,false,clock)
		task.input(k,false,false,clock)
		elapse(task,420000)
	v.refresh()
	t.verify(g.screen=="checks" and c.picked.hit==47 and c.picked.ms==310 and c.picked.n==48,"warm-ups excluded, median")
	await t.shot("speed-score")

func grammar():
	g.go("home")
	press(KEY_N)
	t.verify(g.screen=="grammar" and a.bank.size()==16,"advanced German")
	await t.shot("de-start")
	press(KEY_R)
	await t.shot("de-topics")
	t.ck("rule0")
	await t.shot("de-rule")
	t.ck("de_one")
	await t.shot("de-edit")
	press(KEY_A,true)
	t.verify(a.editor.text=="ä","German keyboard support")
	press(KEY_F1)
	await t.shot("de-hint")
	t.ck("de_return")
	put(a.editor,a.current.answers.front())
	press(KEY_ENTER)
	t.verify(a.view=="feedback" and not a.profile.pending.results[0].hit,"no credit for help")
	await t.shot("de-compare")
	t.ck("de_next")
	await t.shot("de-round")
	t.ck("de_again")
	put(a.editor,"Noch kein passender Satz.")
	press(KEY_ENTER)
	press(KEY_R)
	t.verify(a.view=="repair","try from memory")
	put(a.editor,a.current.answers.front())
	press(KEY_ENTER)
	t.verify(a.profile.pending.results[0].fixed and not a.profile.pending.results[0].hit,"correction preserves first result")
	for i in 3:
		t.ck("de_next")
		put(a.editor,a.current.answers[0])
		press(KEY_ENTER)
	t.ck("de_next")
	t.ck("de_home")
	press(KEY_V)
	await t.shot("de-history")
	press(KEY_ESCAPE)
	press(KEY_W)
	await t.shot("de-desk")
	t.ck("de_text0")
	var w=a.writer
	await t.shot("de-write")
	put(w.editor,"Bericht für die abwesenden Mitglieder. Es liegt noch kein Ersatztermin vor.")
	t.verify(a.profile.writing.is_empty(),"writing session only by default")
	t.ck("de_ai")
	t.verify(g.screen=="feedback" and not g.mentor.busy and not g.mentor.request,"no automatic network activity")
	press(KEY_ESCAPE)
	t.verify(g.screen=="grammar" and w.page=="write","return from consent")
	t.ck("de_local")
	press(KEY_ENTER,false,false,true)
	t.verify(w.page=="turn" and not w.row.first.is_empty(),"lock first revision")
	await t.shot("de-change")
	t.ck("de_revise")
	t.ck("de_proceed")
	t.verify(w.page=="write","require a distinct revision")
	put(w.editor,w.row.first+" Die Obfrau erklärt, sie habe die Absage nicht selbst verschickt.")
	t.ck("de_proceed")
	await t.shot("de-revision")
	put(w.editor,"Die Aussage stammt von der Obfrau. Ich habe dafür den Konjunktiv I verwendet.")
	t.ck("de_reflect")
	t.verify(w.page=="list" and a.profile.writing[w.task.id].review!="","local reflection saved")
	press(KEY_ESCAPE)
	t.ck("de_start")
	g.s.probe_de_id=a.selected.id
	g.s.probe_de_index=a.card.which
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	t.verify(g.screen=="home","grammar back to home")

func fieldwork():
	g.go("home")
	press(KEY_G)
	t.verify(g.screen=="fieldwork","G opens fieldwork")
	await t.shot("field")
	t.ck("fw_start")
	await t.shot("field-lines")
	t.ck("fw_line0")
	t.ck("fw_line1")
	t.ck("fw_lock")
	await t.shot("field-actions")
	t.ck("fw_action0")
	await t.shot("field-reason")
	t.ck("fw_trial")
	t.ck("fw_count2")
	t.ck("fw_save")
	t.ck("fw_menu")
	var stats=Field.summary(g.s,g.stamp)
	t.verify(stats.attempts==1 and not stats.due and not stats.done,"prediction waits until tomorrow")

func resume_saved():
	t.verify(g.s.has("probe_locked_id"),"loaded fixture")
	press(KEY_A)
	t.ck("check_de")
	t.ck("begin_check")
	t.verify(c.view=="reason" and c.current.id==g.s.probe_locked_id and c.pending_run().split,"same locked task on disk")
	clear_set()
	t.verify(c.picked.hit==4 and not c.recorded.has(g.s.probe_locked_id),"no raw text on disk")
	day(1)
	g.go("fieldwork")
	t.verify(Field.summary(g.s,g.stamp).due==1,"observation due in real daily plan")
	t.ck("fw_start")
	await t.shot("field-next")
	t.ck("fw_count1")
	t.ck("fw_save")
	t.verify(Field.summary(g.s,g.stamp).done==1,"compare later observation")
	await t.shot("field-outcome")
	g.go("grammar")
	t.verify(a.profile.writing.values().front().review!="","saved free revision")
	t.ck("de_start")
	t.verify(a.selected.id==g.s.probe_de_id and a.card.which==g.s.probe_de_index,"same grammar attempt")
	for i in 4:
		put(a.editor,a.current.answers.front())
		press(KEY_ENTER)
		t.ck("de_next")
	day(7)
	g.go("home")
	t.verify(R.queue(g.s,g.stamp).size()==9,"all first checks scheduled")
	await t.shot("due")
	press(KEY_T)
	await t.shot("today")
	t.ck("today0")
	t.verify(g.screen=="checks" and c.view=="details","today routes to a due check")
	g.go("grammar")
	t.ck("de_start")
	t.verify(a.card.offset==7 and a.card.which==4 and not "de_hint" in g.hooks,"fresh day-seven grammar")
	press(KEY_F1)
	t.verify(a.view=="edit" and not a.profile.pending.hint,"no hints during follow-up")
	put(a.editor,a.current.answers.front())
	press(KEY_ENTER)
	t.verify(a.profile.items[a.selected.id].checks[0].hit,"delayed grammar")
	press(KEY_ESCAPE)
	g.go("checks")
	await t.shot("return")
	for delay in [7,30,90]:
		day(delay)
		g.go("checks")
		t.ck("check_ma")
		t.ck("begin_check")
		t.verify(c.pending_run().phase=="d"+str(delay),"correct interval")
		clear_set()
		if delay==90:await t.shot("long-run")
	t.verify(R.used_ids(g.s,"ma").size()==20 and R.status(g.s,"ma",g.stamp).closed,"20 distinct maths contexts")
	t.ck("result_dates")
	await t.shot("completed")
	t.ck("phase_base")
	t.verify(c.picked.phase=="base" and c.picked.hit==1,"original result available after all checks")
	g.go("today")
	t.ck("progress")
	press(KEY_A)
	t.verify(g.screen=="checks" and c.origin=="progress","via progress")
	press(KEY_ESCAPE)
	t.verify(g.screen=="progress","back to progress")
	g.go("drills")
	press(KEY_N)
	t.verify(g.screen=="grammar","from BRP")
	t.ck("de_brp")
	t.verify(g.screen=="drills" and g.studio.active==g.studio.writing,"link to full writing")
	t.verify(not g.s.proof and g.saved_ok,"no false exam progress")
