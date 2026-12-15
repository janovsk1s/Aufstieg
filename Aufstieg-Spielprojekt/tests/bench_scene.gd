extends SceneTree

## Standalone GPU benchmark. It refuses to open a normal player profile.
## The host injects events into a test viewport, never the desktop.
class Game:
	extends "res://main.gd"
	var blur_count=0
	func pause_after_blur():
		blur_count+=1
		super.pause_after_blur()
	func _ready():
		boot()
		if not auto or not dir.simplify_path().ends_with("/work/probe-"):
			get_tree().quit(4)
			return
		dir+="bench-"+str(OS.get_process_id())+"-"
		answer_log.setup(dir)
		prep_plan()
		load_sprint()
		setup_games()
		today.setup(self)
		# Use production effects, input timing and writes inside this disposable profile.
		auto=false
		display_options.cfg.aa=3
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--aa="):display_options.cfg.aa=clampi(int(arg.trim_prefix("--aa=")),0,3)
		display_options.refresh()
		go("home")

const CASES=["ring","relay","blitz","sprint","sprint_gate","aurora","aurora_input","press","radio","grammar","latvian","post","market","shop","dispatch","signals","route","decisions","flux","endless","daily","long_run","aurora_hunt"]
var g
var game_id=""
var trace
var record=false
var clip=0
var folder=""
var problems=[]
var sample_id=0
var held=0
var active_editor
var capture_intervals=[]
var number_key=0
var step_us=75000
var period=5.0
var cfg=""
var requested=Vector2i.ZERO
var rate=0
var probe
var pressed_at=-1

func _initialize():
	var args=OS.get_cmdline_user_args()
	var name=str(ProjectSettings.get_setting("application/config/custom_user_dir_name"))
	if not "--testlauf" in args or "--weiter" in args or OS.has_feature("template") or not name.begins_with("FluxAudit_"):
		quit(3)
		return
	for entry in args:
		if entry.begins_with("--size="):
			var dims=entry.trim_prefix("--size=").split("x")
			requested=Vector2i(int(dims[0]),int(dims[1]))
		if entry.begins_with("--rate="):rate=int(entry.trim_prefix("--rate="))
		if entry.begins_with("--scene="):game_id=entry.trim_prefix("--scene=")
		if entry.begins_with("--period="):period=clampf(float(entry.trim_prefix("--period=")),.55,45.)
		if entry.begins_with("--index="):cfg=str(int(entry.trim_prefix("--index=")))
	record="--record" in args
	if game_id not in CASES or cfg.is_empty() or DisplayServer.get_name()=="headless":
		quit(3)
		return
	# Keep a background benchmark from competing with normal desktop input.
	# The virtual key path stays the same. Focus loss still invokes real pause.
	if "--no-focus" in args:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	folder=ProjectSettings.globalize_path("res://../../work/").simplify_path().path_join("bench/"+game_id+"-"+cfg)
	DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()

func fail(reason):
	if problems.size()<6 and not reason in problems:problems.append(reason)

func send(code,down):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	if code>=KEY_0 and code<=KEY_9:e.unicode=code
	elif code>=KEY_A and code<=KEY_Z:e.unicode=code+32
	elif code==KEY_MINUS:e.unicode=45
	root.push_input(e,true)

func key(code):
	send(code,true)
	send(code,false)

func prepare():
	seed(39028)
	g.memory.draw.seed=9031
	match game_id:
		"ring","relay","daily":
			g.go("flight")
			var a=g.activities.flight
			a.logic.rng.seed=417402
			if game_id!="relay":
				a.setting("level",0)
				a.setting("timer",1)
				if game_id=="daily":a.setting("warm",false)
				a.action("start")
				number_key=KEY_7 if int(a.logic.race.q.value)!=7 else KEY_8
				if game_id=="daily":
					for i in 12:
						if a.logic.race.phase!="count":break
						a.tick(.25)
					a.logic.race.draft=str(int(a.logic.race.q.value)+3)
					a.submit()
					a.show_way()
					a.try_example()
					number_key=KEY_7 if int(a.example.problem.answer)!=7 else KEY_8
			else:
				a.chain_now()
				a.relay.engine.rng.seed=417402
				a.relay.start()
				number_key=KEY_7 if int(a.relay.engine.run.q.value)!=7 else KEY_8
		"sprint","sprint_gate","long_run":
			g.go("long_run" if game_id=="long_run" else "sprint")
			if game_id=="long_run" and not g.runner.continuous:fail("no continuous run")
			if g.runner.phase=="ready":g.runner.launch()
			if game_id=="sprint_gate":
				for n in 2400:
					if g.runner.phase=="think":break
					g.runner.run_frame(1./90.)
				if g.runner.phase=="think":g.runner.reveal()
				if g.runner.phase!="choice":fail("no gate choice")
		"flux","endless":
			g.go("flux")
			if game_id=="endless":g.flux.start_infinite(2897)
			else:g.flux.start(0)
			if g.runner.phase=="ready":g.runner.launch()
		"aurora_hunt":
			g.go("aurora")
			g.keys.keyboard=true
			g.aurora.game.rng.seed=1234101
			g.aurora.game.info.focus=6
			g.aurora.start()
			g.aurora.choose(1)
			if g.aurora.view!="scan":fail("no search screen")
		"aurora","aurora_input":
			g.go("aurora")
			var a=g.aurora
			a.game.rng.seed=417402
			a.game.info.focus=1
			a.start()
			a.choose(0)
			if a.view!="problem":fail("no aurora item")
			if game_id=="aurora":
				a.editor.text=str(a.game.card().answers.front())
				if a.view=="problem":a.submit()
				a.launch()
			else:
				active_editor=a.editor
				number_key=KEY_7 if str(a.game.card().answers.front())!="7" else KEY_8
		"blitz":
			g.go("blitz")
			g.blitz_start(0,0)
			active_editor=g.edits.front()
			number_key=KEY_7 if not is_equal_approx(g.s.blitz.round.q.answer,7) else KEY_8
		"dispatch":
			g.go("dispatch")
			g.dispatch.rng.seed=1347
			g.dispatch.start()
			g.dispatch.amend()
			g.dispatch.recall()
			active_editor=g.dispatch.fields.front()
		"signals":
			g.go("signals")
			g.signals.start()
			g.signals.task.start(Time.get_ticks_usec(),7357)
		"route":
			g.go("route")
			g.routes.start(true)
		"decisions":
			g.go("decisions")
			g.decisions.start(0)
			active_editor=g.decisions.field
			number_key=KEY_7
		"latvian":
			g.go("latvian")
			g.latvian.start([0,1,2])
			active_editor=g.latvian.editor
		"grammar":
			g.go("grammar")
			g.grammar.rng.seed=903
			g.grammar.start()
			active_editor=g.grammar.editor
		_:g.go(game_id)
	if is_instance_valid(active_editor):
		active_editor.grab_focus()
		if active_editor is LineEdit:active_editor.caret_column=active_editor.text.length()

func next_code():
	match game_id:
		"sprint","long_run","sprint_gate","flux","endless":
			if g.screen not in ["sprint","chase"]:return 0
			if g.runner.phase=="run":return KEY_A if g.runner.lane>=0 else KEY_D
			if g.runner.phase=="choice":return KEY_A if g.runner.selected>0 else KEY_D
			if g.runner.phase=="think":return KEY_SPACE
			return 0
		"aurora":return (KEY_A if sample_id%2==0 else KEY_D) if g.aurora.view=="fly" else 0
		"aurora_hunt":return KEY_LEFT if g.keys.owner()==g.hooks.pin5 else KEY_RIGHT
		"ring","daily","relay","blitz","dispatch","grammar","latvian","decisions","aurora_input":
			if active_editor!=null and not is_instance_valid(active_editor):return 0
			if sample_id%2==1:return KEY_BACKSPACE
			return number_key if number_key else KEY_X
		"press":return KEY_RIGHT
		"radio":return KEY_F
		"market":return KEY_D if g.s.shop.buy<4 else KEY_A
		"shop":return g.PICK[0 if g.s.shop.price!=0 else 2]
		"post":return g.PICK[sample_id%2]
		"route":return g.PICK[sample_id%3]
		"signals":
			var task=g.signals.task
			if task.state=="live" and Time.get_ticks_usec()-task.onset>160000:
				return task.KEYS[int(task.deck[task.index].key)]
	return 0

func state_of_response():
	match game_id:
		"ring":return g.activities.flight.logic.race.get("draft","")
		"relay":return g.activities.flight.relay.engine.run.get("draft","")
		"sprint","long_run","sprint_gate","flux","endless":
			return str([g.runner.phase,g.runner.lane,g.runner.selected]) if g.runner else "over"
		"daily":return g.activities.flight.example.draft
		"aurora_hunt":return g.keys.owner()
		"aurora":return g.aurora.pressed.keys()
		"press":return g.activities.press.cursor
		"radio":return g.activities.radio.compose
		"market":return g.s.shop.buy
		"shop":return g.s.shop.price
		"post":return g.s.post.drafts[g.post_id()].picked.duplicate()
		"signals":return g.signals.task.state
		"route":return g.routes.choice
	return active_editor.text if is_instance_valid(active_editor) else "unavailable"

var took_step=0

func play_clip(seconds):
	if seconds<1.6:return false
	if game_id in ["sprint","long_run","aurora","flux","endless","signals"]:return false
	if took_step==0:
		took_step=1
		match game_id:
			"ring":
				var a=g.activities.flight
				a.logic.race.draft=""
				for ch in str(int(a.logic.race.q.value)):a.write(ch)
			"relay":
				var b=g.activities.flight.relay
				b.engine.run.draft=""
				for ch in str(int(b.engine.run.q.value)):b.write(ch)
			"daily":
				var f=g.activities.flight
				f.example.draft=str(int(f.example.problem.answer)+1)
				f.example.check(f)
			"aurora_hunt":key(KEY_F1)
			"blitz":
				active_editor.text="9999"
				g.blitz_submit(active_editor)
			"sprint_gate":
				key(g.PICK[(int(g.runner.lap.question.correct)+1)%3])
			"aurora_input":
				active_editor.text="9999"
				if g.aurora.view=="problem":g.aurora.submit()
			"press":g.activities.press.select_word(g.activities.press.targets.front())
			"radio":
				if g.activities.radio.compose:g.activities.radio.show_options()
			"grammar":
				active_editor.text="Die beiden Termine ist bestätigt."
				g.grammar.submit(false)
			"latvian":
				active_editor.text="Abi lēmums ir pieņemti."
				g.latvian.check()
			"post":g.post_send()
			"market":
				key(KEY_W)
				g.activities.market.match_stock()
			"shop":g.shop_match()
			"dispatch":
				var hand=g.dispatch
				for i in hand.fields.size():
					hand.fields[i].text=hand.job.values[i] if i>0 else "0"
			"route":
				g.routes.choice=""
				for ch in ["Q","E","W"]:g.routes.add(ch)
			"decisions":
				active_editor.text="99"
				g.decisions.commit()
	elif seconds>2.9 and took_step==1:
		took_step+=1
		match game_id:
			"ring":
				var f=g.activities.flight
				f.logic.race.draft=str(int(f.logic.race.q.value)+1)
				f.submit()
			"relay":
				var relay=g.activities.flight.relay
				relay.engine.run.draft=str(int(relay.engine.run.q.value)+1)
				relay.submit()
			"aurora_hunt":key(KEY_ENTER)
			"radio":key(KEY_Q)
			"press":key(KEY_W)
			"market":g.activities.market.sell()
			"shop":g.shop_sell()
			"dispatch":g.dispatch.submit()
			"route":g.routes.accept()
			"decisions":g.decisions.decide(0)
	elif seconds>4.35 and took_step==2:
		took_step+=1
		if game_id=="ring":g.activities.flight.show_way()
		elif game_id in ["post","press","decisions","grammar"]:key(KEY_F8)
	return true

func capture():
	var img=root.get_texture().get_image()
	if img==null or img.is_empty():
		fail("empty capture")
		return
	img.resize(960,540,Image.INTERPOLATE_BILINEAR)
	if img.save_jpg(folder.path_join("%04d.jpg"%clip),.9)!=OK:fail("capture write")
	clip+=1

func inspect():
	var old=probe.fail
	probe.check_layout()
	if probe.fail!=old:fail("layout")

func benchmark_frame():
	var code=next_code()
	if not code:return
	var value=state_of_response()
	var t0=Time.get_ticks_usec()
	send(code,true)
	var elapsed=Time.get_ticks_usec()-t0
	var ok=state_of_response()!=value
	if game_id=="aurora":held=code
	else:send(code,false)
	if not ok:
		if trace.get("first_drop",-1)==-1:
			trace.first_drop=trace.attempts
			trace.blurs_at_drop=g.blur_count
			trace.flight_paused=game_id in ["ring","daily"] and g.activities.flight.paused
			trace.relay_paused=game_id=="relay" and g.activities.flight.relay.state=="pause"
			trace.track_paused=g.screen in ["sprint","chase"] and g.runner.paused
			trace.aurora_paused=g.screen=="aurora" and g.aurora.view=="pause"
			trace.dispatch_paused=game_id=="dispatch" and g.dispatch.view=="pause"
			trace.active_editor=is_instance_valid(active_editor) and active_editor.has_focus()
			trace.clock_paused=g.timing.paused
			trace.focus=g.focus_pending
		fail("input had no effect "+OS.get_keycode_string(code)+" "+g.screen)
	if ok:trace.cpu.append(elapsed*.001)
	trace.attempts+=1
	if ok:pressed_at=t0
	sample_id+=1

func run():
	g=Game.new()
	root.add_child(g)
	await process_frame
	if not g.dir.contains("probe-bench-"):
		quit(6)
		return
	probe=preload("res://probe.gd").new()
	root.add_child(probe)
	probe.game=g
	probe.testfile=FileAccess.open(folder.path_join("layout.txt"),FileAccess.WRITE)
	var boot_cap=Engine.max_fps
	if rate>0:Engine.max_fps=rate
	if requested!=Vector2i.ZERO:DisplayServer.window_set_size(requested)
	for i in 12:await process_frame
	var meta={"stock":boot_cap,"name":game_id,"width":root.size.x,"height":root.size.y,"msaa":int(root.msaa_3d),
		"scale":root.scaling_3d_scale,"gpu":RenderingServer.get_video_adapter_name(),
		"hz":DisplayServer.screen_get_refresh_rate(),"vsync":DisplayServer.window_get_vsync_mode(),
		"cap":Engine.max_fps,"engine":Engine.get_version_info().string,"record":record,
		"no_focus":DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS),
		"active_only":game_id in ["flux","endless"] and not record}
	trace={"meta":meta,"cpu":[],"frames":[],"submitted":[],"attempts":0}
	var t0=Time.get_ticks_usec()
	prepare()
	if rate>0 and Engine.max_fps!=rate:Engine.max_fps=rate
	trace.open_cpu=(Time.get_ticks_usec()-t0)*.001
	await RenderingServer.frame_post_draw
	trace.load_ms=(Time.get_ticks_usec()-t0)*.001
	meta.cap=Engine.max_fps
	if g.screen in ["sprint","chase"]:meta.phase=g.runner.phase
	inspect()
	if record:capture()
	var start=Time.get_ticks_usec()
	var prev=-1
	var input_at=start+295000
	var grab=start+66000
	var ready_at=start+250000
	while Time.get_ticks_usec()-start<period*1e6:
		await process_frame
		var now=Time.get_ticks_usec()
		# Never measure the result panel or crash animation as runner gameplay.
		if meta.active_only and (g.screen!="chase" or g.runner.phase!="run"):break
		if game_id=="signals" and g.signals.task.state=="break":
			g.signals.resume()
		if held:
			send(held,false)
			held=0
		var acting=record and play_clip((now-start)*.000001)
		if now>=input_at and not acting:
			benchmark_frame()
			input_at=now+(190000 if record else step_us)
		await RenderingServer.frame_post_draw
		var end=Time.get_ticks_usec()
		if pressed_at>=0:
			trace.submitted.append((end-pressed_at)*.001)
			pressed_at=-1
		if prev>0:trace.frames.append((end-prev)*.001)
		if end>=ready_at:prev=end
		if record and end>=grab:
			capture_intervals.append((end-start)*.000001)
			capture()
			grab=end+64000
	if held:send(held,false)
	if not trace.attempts and (game_id!="signals" or period>=3.):fail("zero inputs")
	inspect()
	trace.end_screen=g.screen
	trace.blur_count=g.blur_count
	trace.measured_ms=(Time.get_ticks_usec()-start)*.001
	if game_id=="aurora":trace.flight_end=g.aurora.view
	if g.screen in ["sprint","chase"]:trace.track_end=g.runner.phase
	trace.problems=problems
	trace.clip=clip
	if record:trace.capture_times=capture_intervals
	var out=FileAccess.open(folder.path_join("trace.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(trace))
	out.close()
	print("BENCH ",JSON.stringify(meta)," frames ",trace.frames.size()," inputs ",trace.cpu.size(),"/",trace.attempts," issues ",problems)
	probe.testfile.close()
	g.answer_log.flush()
	g.set_process(false)
	g.set_process_input(false)
	await g.stop_audio()
	g.queue_free()
	probe.queue_free()
	await process_frame
	quit(0 if not problems else 1)
