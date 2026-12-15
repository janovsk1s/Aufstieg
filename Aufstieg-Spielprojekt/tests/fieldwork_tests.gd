extends SceneTree
## --headless --path . --script res://tests/fieldwork_tests.gd -- --testlauf [--english]
## Exercise all source, decision, prediction and return paths in memory.
const Fieldwork=preload("res://learning/fieldwork.gd")

class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-fieldwork-"+str(OS.get_process_id())+"-"
		prep_plan()
		load_sprint()
		setup_games()
		go("home")
		set_process(false)
	func save_game():
		wait_save=false

var g
var test
var fw=Fieldwork.new()
var checks=0

func _initialize():
	var args=OS.get_cmdline_user_args()
	if not "--testlauf" in args or "--weiter" in args or OS.has_feature("template"):
		quit(1)
		return
	call_deferred("run_all")

func verify(condition,note):
	checks+=1
	test.verify(condition,note)

func inspect():
	test.check_layout()
	for pair in g.ui_boxes:
		var node=pair[0]
		var rect=node.get_global_rect()
		verify(rect.position.x>=0 and rect.position.y>=0 and rect.end.x<=1601 and rect.end.y<=901,"off screen "+str(node.text))
		verify(node.get_theme_font_size("font_size")>=17,"too small "+str(node.text))

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g.keys.remember(e)
	verify(fw.input(e) or g.keys.input(e),"unhandled "+str(code)+" "+fw.view)

func translate(values):
	for pair in values:
		verify(pair.size()==2 and pair[0].length()>3 and pair[1].length()>3,"DE and EN content")

func verify_bank():
	verify(fw.bank.size()==15,"fifteen situations")
	var ids=[]
	for i in fw.bank.size():
		var entry=fw.bank[i]
		verify(entry.id not in ids and entry.topic==Fieldwork.AREAS.keys()[int(i/3)],"unique IDs and three cases per domain")
		ids.append(entry.id)
		verify(entry.lines.size()==5 and entry.options.size()==3 and entry.traps.size()==2,"two relevant sources, three actions and two explanations")
		translate([entry.title,entry.source,entry.brief,entry.prompt,entry.why,entry.trial,entry.measure,entry.reflect]+entry.lines+entry.options+entry.traps)
		for lang in 2:
			for group in [entry.lines,entry.options,entry.traps]:
				var seen=[]
				for pair in group:
					verify(pair[lang] not in seen,"distinct prompts in "+entry.id)
					seen.append(pair[lang])
	# Independently check the numerics in the cases.
	verify(80*5<2*300 and 80*5>300,"print run flips on separate orders")
	verify(ceil((80+15)/30.0)==4,"studio cleanup")
	verify(16.0/20==0.8,"survey denominator")
	verify(12+6+8==26 and floor((40-5)/4.0)==8 and 35+10==45,"project times")
	verify((3*2+14)/4.0==5 and (3*6+2)/4.0==5,"two different weighted means")

func restore():
	g.s.fieldwork=JSON.parse_string(JSON.stringify(g.s.fieldwork))
	fw.open(g)

func smoke():
	verify(Fieldwork.summary({},g.stamp)=={"attempts":0,"due":0,"done":0},"empty profile")
	for hook in ["fw_start","fw_line0","fw_line1","fw_lock","fw_action0","fw_trial","fw_count2","fw_save","fw_menu"]:
		test.ck(hook)
	inspect()
	verify(Fieldwork.summary(g.s,g.stamp)=={"attempts":1,"done":0,"due":0},"no same-day follow-through")
	g.stamp+=1
	restore()
	verify(Fieldwork.summary(g.s,g.stamp).due==1,"next day")
	test.ck("fw_start")
	test.ck("fw_later")
	verify(Fieldwork.summary(g.s,g.stamp)=={"attempts":1,"done":0,"due":0},"deferral is not a completed observation")
	restore()
	verify(fw.next_index==3,"first example from the next skill")
	g.stamp+=1
	restore()
	verify(fw.next_index==0 and Fieldwork.summary(g.s,g.stamp).due==1,"deferred experiment returns")
	for hook in ["fw_start","fw_count1","fw_save"]:
		test.ck(hook)
	verify(Fieldwork.summary(g.s,g.stamp)=={"attempts":1,"done":1,"due":0},"one observation")
	g.s.erase("fieldwork")
	g.keys.keyboard=true
	fw.open(g)

func play_case(i,choice):
	test.ck("fw_case"+str(i))
	if choice>0:test.ck("fw_replay")
	verify(fw.view=="evidence" and g.hooks.fw_lock.disabled,"choose sources before committing")
	var p=fw.row.pending
	var sources=p.lines.duplicate()
	sources.sort()
	verify(sources==[0,1,2,3,4],"shuffled evidence")
	var actions=p.actions.duplicate()
	actions.sort()
	verify(actions==[0,1,2],"shuffled decisions")
	key(Fieldwork.HOTKEYS[p.lines.find(0)])
	key(Fieldwork.HOTKEYS[p.lines.find(0)])
	verify(p.picked.is_empty(),"selection reversible")
	fw.lock_lines()
	verify(fw.view=="evidence","lock requires exactly two")
	var good=2-choice
	for index in [[0,1],[0,2],[2,3]][choice]:
		key(Fieldwork.HOTKEYS[p.lines.find(index)])
	key(Fieldwork.HOTKEYS[p.lines.find(4)])
	verify(p.picked.size()==2 and 4 not in p.picked,"two sources maximum")
	inspect()
	key(KEY_ENTER)
	verify(fw.view=="action","locked")
	inspect()
	var slot=p.actions.find(choice)
	key(KEY_ESCAPE)
	restore()
	test.ck("fw_case"+str(i))
	verify(fw.view=="action" and int(fw.row.pending.actions[slot])==choice,"choice order survives save")
	key(g.PICK[slot])
	verify(fw.view=="feedback" and fw.row.last.action==choice and fw.row.last.relevant==good,"both axes scored")
	verify(fw.row.first and fw.row.attempts==choice+1,"replay preserves first result")
	inspect()
	key(KEY_ESCAPE)

func run_all():
	g=Game.new()
	root.add_child(g)
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"check.txt",FileAccess.WRITE)
	await process_frame
	g.screen="fieldwork"
	fw.open(g)
	fw.rng.seed=1234
	inspect()
	verify_bank()
	smoke()
	await process_frame
	for i in fw.bank.size():
		for choice in 3:
			play_case(i,choice)
			await process_frame
		test.ck("fw_case"+str(i))
		key(KEY_ENTER)
		verify(fw.view=="forecast" and g.hooks.fw_save.disabled,"no default forecast")
		inspect()
		fw.select_count(4)
		fw.save_count()
		verify(not fw.row.has("plan"),"out-of-range forecasts rejected")
		key(KEY_0+i%4)
		key(KEY_ENTER)
		verify(fw.view=="waiting" and not g.hooks.has("fw_save"),"same day lock")
		fw.count=1
		fw.save_count()
		verify(not fw.row.plan.has("observed"),"cannot save early")
		inspect()
		key(KEY_ENTER)
		inspect()
		await process_frame
	verify(Fieldwork.summary(g.s,g.stamp)=={"attempts":45,"done":0,"due":0},"fifteen queued experiments")
	g.stamp+=1
	restore()
	inspect()
	fw.rows[fw.bank[7].id].plan.day=g.stamp-4
	verify(fw.next_case()==7,"oldest outstanding observation first")
	fw.menu()
	for i in fw.bank.size():
		key(KEY_ENTER)
		verify(fw.view=="observation","next due first")
		inspect()
		key(KEY_KP_0+i%4)
		key(KEY_ENTER)
		verify(fw.view=="recorded" and fw.row.plan.observed==i%4,"observed on a later day")
		inspect()
		key(KEY_ENTER)
		verify(Fieldwork.summary(g.s,g.stamp)=={"attempts":45,"done":i+1,"due":14-i},"observe once")
		await process_frame
	restore()
	inspect()
	verify(Fieldwork.summary(g.s,g.stamp)=={"attempts":45,"done":15,"due":0},"later observations persist")
	print("FIELDWORK english=",g.english," screens=",test.nav_views," controls=",test.nav_count," checks=",checks," errors=",test.fail)
	var failure=test.fail
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(1 if failure else 0)
