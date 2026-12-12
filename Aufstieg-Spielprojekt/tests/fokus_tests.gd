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
