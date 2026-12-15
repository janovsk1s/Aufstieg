extends SceneTree
# Exercise OS-style notification propagation, not a direct call to _notification.
# No production saves. Run --script res://tests/fokus_tests.gd -- --testlauf.
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-focus-"
		prep_plan()
		load_sprint()
		setup_games()
		auto=false
		go("home")

var g
var failures=0
var checks=0
func _initialize():
	if not OS.get_cmdline_user_args().has("--testlauf"):
		quit(1)
		return
	call_deferred("run_all")

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		print("FEHLER   ",msg)

func blur():
	print("FOCUS   ",g.screen)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	await process_frame
	var visible=g.timing.modal if g.timing.paused else g.stage
	check(is_instance_valid(visible) and visible.is_inside_tree() and visible.is_visible_in_tree(),"Pause sichtbar "+g.screen)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame

func stroke(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	if code==KEY_X:event.unicode=120
	elif code>=KEY_0 and code<=KEY_9:event.unicode=code
	event.pressed=true
	root.push_input(event,true)
	var up=event.duplicate()
	up.pressed=false
	root.push_input(up,true)

func input_and_blur():
	var f=g.activities.flight
	f.action("config")
	f.logic.discard()
	f.setting("timer",0)
	f.setting("warm",false)
	f.action("start")
	for i in 12:
		if f.logic.race.phase=="solve":break
		f.tick(.25)
	var r=f.logic.race
	var code=KEY_7 if int(r.q.value)!=7 else KEY_8
	for i in 62:
		if i==9:
			await blur()
			var keep=r.draft
			stroke(KEY_BACKSPACE)
			check(f.paused and r.draft==keep,"Ring input blocked while focus gone")
			stroke(KEY_F8)
			check(not f.paused and r.draft==keep,"Ring input resumes with same digit")
		var previous=r.draft
		stroke(KEY_BACKSPACE if i%2 else code)
		check(not f.paused and previous!=r.draft,"Ring action "+str(i))
	g.go("dispatch")
	var hand=g.dispatch
	hand.start()
	hand.amend()
	hand.recall()
	for i in 62:
		if i==49:
			await blur()
			stroke(KEY_BACKSPACE)
			check(hand.view=="pause","Handover holds draft while paused")
			stroke(KEY_F8)
			check(hand.view=="recall" and hand.fields.front().text=="x" and hand.fields.front().has_focus(),"Handover gives draft back")
		var previous=hand.fields.front().text
		stroke(KEY_BACKSPACE if i%2 else KEY_X)
		check(previous!=hand.fields.front().text,"Handover action "+str(i))
	g.go("shop")
	stroke(KEY_Q)
	await blur()
	var before=g.s.shop.price
	stroke(KEY_E)
	check(g.timing.paused and before==g.s.shop.price,"Shop input waits for focus")
	stroke(KEY_F8)
	stroke(KEY_E)
	check(not g.timing.paused and before!=g.s.shop.price,"Shop accepts price on return")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	g.go("sprint")
	g.runner.launch()
	await blur()
	check(g.runner.paused,"Lauf hält an")
	g.resume_sprint()
	g.runner.start_thinking()
	await blur()
	check(g.runner.paused,"Frage hält an")
	g.leave_track()
	g.go("flight")
	g.activities.flight.action("start")
	await blur()
	check(g.activities.flight.paused,"Ringflug hält an")
	await input_and_blur()
	for screen in ["press","radio","market","play","post"]:
		if screen=="play":g.enter("ma0")
		else:g.go(screen)
		await blur()
		var age=g.timing.item.seconds
		await process_frame
		check(g.timing.paused and is_equal_approx(age,g.timing.item.seconds),"Uhr ruht "+screen)
		g.timing.resume()
	g.go("home")
	g.go("flux")
	g.flux.start(0)
	await blur()
	check(g.runner.paused and g.hooks.flux_resume.is_visible_in_tree(),"FLUX hält an")
	g.go("home")
	await g.stop_audio()
	print("FOCUS CHECKS ",checks,"    FAILURES ",failures)
	quit(1 if failures>0 else 0)
