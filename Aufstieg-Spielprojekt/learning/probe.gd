extends Node

const Budget=preload("res://learning/budget.gd")
const Evidence=preload("res://learning/practice_log.gd")
var t
var g
var clock

func press(code):
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		get_viewport().push_input(event,true)

func begin(test,resume):
	t=test
	g=t.game
	if "--real-keys" in OS.get_cmdline_user_args():
		await realtime()
		t.finish_test()
		return
	g.set_process(false)
	g.day="2026-12-12"
	g.stamp=g.dnum(g.day)
	if resume:
		t.verify(g.s.signal_checks.size()==1 and int(g.s.signal_checks[0].hit)==47,"stored reaction baseline")
		t.verify(Budget.hand_in(g,Budget.config(g))==g.dnum("2027-03-08"),"handbook deadline after load")
		t.verify(g.praxis.drafts["ma-29-a-work"]=="Δy / Δx = −1" and "ma-29-check" not in g.praxis.drafts,"only opted-in drafts")
		t.verify(Evidence.summary(g).later==1,"practice evidence after load")
		t.verify(g.studio.gates.targets.is_empty() or g.studio.gates.targets.size()==35,"follow-up loading")
		t.verify(g.s.studio.items["gate-before"].answers.size()==3 and g.s.studio.items["gate-before"].later_correct==1,"follow-up review survives restart")
		g.open_course("ma")
		t.ck("praxis29")
		t.verify(g.edits[1].text=="Δy / Δx = −1","restored method")
		t.ck("save_practice")
		t.verify(g.s.practice_notes.is_empty(),"remove saved text")
		t.finish_test()
		return
	await t.shot("home")
	press(KEY_T)
	t.verify(g.screen=="today" and g.hooks.today0.has_focus(),"T opens Today")
	await t.shot("today")
	t.ck("budget")
	var cfg=g.budget.draft
	var report=Budget.estimate(g,cfg)
	t.verify(report.intro==93*45 and report.minutes==93*45+60*60+3*360+3*390+15*60,"cumulative work")
	var earlier=report.rows.back().balance
	t.ck("more0")
	t.verify(earlier-300==Budget.estimate(g,g.budget.draft).rows.back().balance,"5 extra project hours, deducted once")
	t.put(0,"2027-02-29")
	t.ck("save_budget")
	t.verify(g.screen=="budget" and not g.s.has("study_budget"),"invalid date")
	t.put(0,"2027-02-15")
	t.ck("admitted")
	t.verify(Budget.hand_in(g,cfg)==g.dnum("2027-03-08"),"three weeks")
	await t.shot("budget")
	t.ck("save_budget")
	t.verify(g.screen=="today" and g.s.study_budget.project==65,"saved budget")
	t.ck("plan")
	await t.shot("week")
	t.ck("budget")
	press(KEY_ESCAPE)
	t.verify(g.screen=="plan","return to plan")
	g.open_course("ma")
	t.ck("praxis29")
	if g.english:
		press(KEY_F7)
		t.verify(g.praxis.question_label.text==g.memory.library.ma10[3][0],"BRP original")
		await t.shot("original")
		press(KEY_F7)
		t.verify(g.praxis.question_label.text==g.lang.gates["ma10.3"][0],"English restored")
	t.put(1,"Δy / Δx = −1")
	t.ck("save_practice")
	t.put(0,"1")
	t.ck("compare")
	t.put(0,"-1")
	t.ck("compare")
	var stats=g.s.practice_review
	t.verify(stats.events.size()==1 and stats.events[0].result=="miss","retry doesn't overwrite first attempt")
	t.ck("next")
	t.ck("show")
	var item=stats.items["ma-29"]
	t.verify(stats.events.size()==2 and item.passed==0 and item.due==g.stamp+1,"showing schedules without credit")
	g.stamp+=1
	g.day=g.dt(g.stamp)
	g.go("today")
	await t.shot("due")
	t.ck("today0")
	t.verify(g.screen=="praxis" and g.praxis.review and g.edits[0].text=="" and g.edits[1].text=="","cold delayed check")
	t.put(0,"-4")
	g.praxis.tick(1.0)
	t.verify(not g.praxis.revealed and not g.hooks.has("submit_mode"),"requires deliberate entry")
	await t.shot("check")
	t.ck("compare")
	t.verify(item.passed==1 and item.due==g.stamp+3 and Evidence.summary(g).later==1,"later-day evidence only")
	t.ck("next")
	t.verify(g.screen=="today" and g.s.coverage.is_empty() and not g.s.marks.has("ma10"),"never creates coverage or seals")
	g.s.sprint.skills.ma33={"weak":true}
	t.verify(g.open_case("ma33"),"weak topic opens help")
	g.s.sprint.skills.erase("ma33")
	t.verify(not g.open_case("ma33"),"original progress gate intact")
	await check_signals()
	await metrics()
	await targeted()
	g.go("study")
	t.ck("science")
	t.check_layout()
	t.ck("more_studies")
	g.keys.refresh()
	await t.shot("studies")
	t.ck("skill_studies")
	g.keys.refresh()
	await t.shot("studies-everyday")
	t.ck("skill_studies")
	t.ck("more_studies")
	t.check_layout()
	t.finish_test()

func metrics():
	var original=g.stamp
	Evidence.record(g,"ma-4",false,"number","de",false,4.0,true)
	g.stamp+=1
	var cold=Evidence.record(g,"ma-4",true,"number","de",true,4.0,true)
	t.verify(cold.first_change and not cold.delayed and not cold.passed,"first exposure to a changed case is not retention")
	var summary=Evidence.summary(g)
	t.verify(summary.correct==1 and summary.checks==1,"clean numeric denominator")
	g.stamp+=1
	Evidence.record(g,"ma-4",true,"shown","de",true,5.0,false)
	summary=Evidence.summary(g)
	t.verify(summary.correct==1 and summary.checks==2,"reveal counts as miss")
	g.stamp=original
	var math=g.activities.flight.logic
	for track in [4,7,4]:
		math.prepare({"timer":1,"track":track,"level":1})
		math.deal()
		math.set_phase("solve")
		for i in 10:
			math.race.age=1.42+.2*i
			math.race.draft=str(int(math.race.q.value)+int(i==3))
			math.check()
			math.advance()
			if not math.race.is_empty():math.set_phase("solve")
	t.ck("evidence")
	await t.shot("retention")
	t.ck("metric1")
	t.check_layout()
	t.ck("metric2")
	t.verify(g.hooks.has("history2"),"all flights")
	t.ck("history0")
	t.verify(g.hooks.has("history1") and not g.hooks.has("history2"),"identical settings only")
	await t.shot("flights")
	t.ck("evidence_go")
	t.ck("metric3")
	t.check_layout()
	t.ck("history0")
	t.verify(g.screen=="signals" and g.signals.task.state=="done","reaction history")
	t.ck("signal_exit")
	t.ck("evidence")
	t.ck("history0")
	t.verify(g.screen=="praxis","practice history opens a case")
	g.praxis.back()
	t.verify(g.screen=="today","history route home")

func targeted():
	var memory=g.memory
	var lap=memory.create_run()
	for n in [1,0]:
		var data=memory.library.ma2[n]
		lap.question={"id":"ma2","variant":n,"options":data.slice(1,4),"correct":0,"text":data[0],"number":data[5],"unit":"€","revealed":false}
		memory.commit(lap,-1,"50" if n==1 else "60")
		memory.close_gate(lap)
	var prior=memory.profile.duplicate(true)
	g.go("today")
	var hub=g.studio
	t.verify(hub.gates.suggest(memory.profile.history,{})=="gate-before","same family, different operation")
	var index=g.today.items().map(func(job):return job.title).find(hub.title("gate-before"))
	t.verify(index>=0,"targeted follow-up available")
	t.ck("today"+str(index))
	var desk=hub.math
	t.verify(g.screen=="drills" and desk.row.id=="gate-before" and desk.row.key!=60,"fresh reverse percentage")
	await t.shot("new-numbers")
	t.put(0,str(desk.row.key)+",")
	t.ck("submit_math")
	t.verify(desk.stage=="answer" and not g.s.get("studio",{}).get("items",{}).has("gate-before"),"unfinished decimal cannot be scored")
	t.put(0,str(desk.row.key))
	hub.tick(1.0)
	t.verify(desk.stage=="answer","no early submission")
	t.ck("submit_math")
	var item=g.s.studio.items["gate-before"]
	t.verify(item.due==g.stamp+1 and not g.s.studio.history.back().later,"review tomorrow")
	t.ck("math_next")
	t.verify(g.screen=="today" and hub.gates.suggest(memory.profile.history,g.s.studio.items)=="","task handed to revision")
	t.ck("evidence")
	t.ck("metric4")
	t.verify(g.screen=="history" and g.history_origin=="evidence","results link")
	await t.shot("typed")
	press(KEY_ESCAPE)
	t.verify(g.screen=="evidence","return from gates")
	t.ck("metric4")
	t.ck("event1")
	t.verify(g.screen=="answer" and g.hooks.has("new_gate_task"),"history to original gate")
	g.keys.refresh()
	await t.shot("diagnosis")
	t.ck("new_gate_task")
	t.verify(desk.row.id=="gate-before" and desk.row.key!=item.answers.back(),"new value after history")
	t.put(0,str(desk.row.key))
	t.ck("submit_math")
	t.verify(item.step==0 and item.due==g.stamp+1 and not g.s.studio.history.back().later,"no same-day promotion")
	t.ck("math_next")
	g.stamp+=1
	hub.retry("gate-before")
	t.put(0,str(desk.row.key))
	t.ck("submit_math")
	t.verify(item.step==1 and item.due==g.stamp+3 and g.s.studio.history.back().later,"later-day check")
	t.ck("new_values")
	t.verify(desk.row.id=="gate-before" and desk.row.key not in item.answers,"three most recent keys avoided")
	t.ck("back")
	t.verify(g.screen=="today","follow-up back")
	for r in hub.by_id.values():
		if not r.has("gates"):continue
		for i in 2:
			var state={"attempts":i}
			var ex=hub.gates.generate(r,state,memory.library)
			g.go("drills")
			hub.choose("ma")
			desk.start(ex)
			t.check_layout()
			t.put(0,str(ex.key))
			if g.english:
				press(KEY_F7)
				t.check_layout()
				press(KEY_F7)
				t.verify(desk.answer==str(ex.key),"draft after translation")
			t.ck("submit_math")
			t.verify(desk.result=="hit","accepted "+ex.id)
			t.check_layout()
			if ex.id=="gate-down" and i==1:await t.shot("decrease")
	t.verify(memory.profile==prior,"rechecks never modify a run, score or gate log")
	t.verify(g.s.proof.is_empty() and g.s.coverage.is_empty(),"no new exam evidence")
	t.logline("TARGETS   35 links, 30 methods, 60 prompts")

func advance(task,duration):
	while duration>0:
		var step=mini(30000,duration)
		clock+=step
		task.advance(clock)
		duration-=step

func check_signals():
	t.ck("signals")
	await t.shot("signals")
	t.ck("signal_start")
	var view=g.signals
	var task=view.task
	clock=Time.get_ticks_usec()
	task.advance(clock)
	advance(task,100000)
	press(KEY_ESCAPE)
	t.verify(task.state=="paused" and task.rows.is_empty(),"pause discards incomplete trial")
	await t.shot("paused")
	t.ck("resume_check")
	clock=Time.get_ticks_usec()
	for i in 56:
		if task.state=="break":
			view.refresh()
			if i==32:await t.shot("break")
			task.ready(clock)
			view.build()
		task.advance(clock)
		advance(task,task.deck[i].delay*1000)
		task.presented(task.ticket,clock)
		if i==12:
			view.refresh()
			await t.shot("live")
		advance(task,266000+i*1000)
		var key=(task.deck[i].key+int(i==20))%4
		task.input(key,true,false,clock)
		task.input(key,false,false,clock)
		advance(task,420000)
	view.refresh()
	view.refresh()
	g.keys.refresh()
	t.verify(task.state=="done" and g.s.signal_checks.size()==1 and g.s.signal_checks[0].hit==47,"exactly one saved result")
	await t.shot("result")
	t.ck("signal_history")
	await t.shot("records")
	t.ck("signal_row0")
	t.ck("signal_exit")
	t.verify(g.screen=="today","signal return")

# Realtime smoke test of actual render completion -> Godot keyboard dispatch.
# The synthetic latency is for testing the protocol, never a player measure.
func realtime():
	press(KEY_T)
	t.ck("signals")
	press(KEY_ENTER)
	var task=g.signals.task
	var until=Time.get_ticks_msec()+180000
	var sampled=false
	while Time.get_ticks_msec()<until and task.state!="done":
		await get_tree().process_frame
		if task.state=="break" or task.state=="paused":
			press(KEY_ENTER)
		elif task.state=="live" and Time.get_ticks_usec()-task.onset>=240000:
			var idx=task.index
			press(task.KEYS[(task.deck[idx].key+int(idx==17))%4])
			if idx==23:t.logline("REALTIME   first measured block in progress")
		elif task.state=="live" and task.index==8 and not sampled:
			sampled=true
			await t.shot("real")
	t.verify(task.state=="done" and sampled,"full realtime test")
	if task.state!="done":return
	var result=task.summary()
	t.logline("REALTIME   "+JSON.stringify(result))
	t.verify(result.hit==47 and result.wrong==1 and result.n==48 and result.ms>=240,"real keyboard dispatch")
	await t.shot("real-result")
