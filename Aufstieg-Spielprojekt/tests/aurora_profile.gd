extends SceneTree

## Graphical endurance and frame-interval check. Do not mix with movie
## output, a frame cap or artificial delta. The AppData profile is unused.
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/learning26/")+"air-perf-"
		prep_plan()
		load_sprint()
		setup_games()
		today.setup(self)
		go("home")
	func save_game():wait_save=false

var g
var failures=0

func _initialize():
	var args=OS.get_cmdline_user_args()
	if not "--testlauf" in args or "--weiter" in args or DisplayServer.get_name()=="headless" or OS.has_feature("template"):
		quit(1)
		return
	begin.call_deferred()

func read():
	return [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))]

func begin():
	g=Game.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(g)
	Engine.max_fps=0
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels=root.get_texture().get_image().get_size()
	print("PROFILE   ",pixels,"   window=",root.size,"   3D=",root.scaling_3d_scale)
	if "--uhd" in OS.get_cmdline_user_args() and (pixels!=Vector2i(3840,2160) or not is_equal_approx(root.scaling_3d_scale,1.)):
		failures+=1
	var a=g.aurora
	var before=[]
	var last=[]
	for i in 32:
		g.go("aurora")
		a.trails()
		await process_frame
		await process_frame
		g.go("home")
		for j in 3:await process_frame
		if i in [3,15,31]:
			last=read()
			if i==3:before=last
			print("HANGAR   ",i+1,"   ",last)
	if last[0]>before[0]+2 or last[1]>before[1]+4 or last[2]>before[2] or last[3]>before[3]+262144:failures+=1
	g.go("aurora")
	a.game.rng.seed=1234101
	a.focus(1)
	a.start()
	a.choose(1)
	a.editor.text=a.game.card().answers[0]
	a.submit()
	a.toggle_guide()
	a.launch()
	var times=[]
	var last_us=Time.get_ticks_usec()
	var start=last_us
	while a.view=="fly" and Time.get_ticks_usec()-start<35000000:
		await process_frame
		var now=Time.get_ticks_usec()
		if now-start>500000:times.append((now-last_us)*.001)
		last_us=now
	if a.view!="lit" or times.is_empty():failures+=1
	else:
		times.sort()
		print("FLIGHT  n=",times.size()," median=%.3f ms   p95=%.3f ms    p99=%.3f ms    max=%.3f ms"%[
			times[int(.5*times.size())],times[int(.95*times.size())],times[int(.99*times.size())],times.back()])
	g.go("home")
	for j in 3:await process_frame
	# Check the actual flight scene too. A user's first takeoff can cache
	# additional materials and fonts. Repeated launches should plateau.
	for i in 16:
		g.go("aurora")
		a.abandon()
		a.reset()
		a.game.rng.seed=1234101+i
		a.focus(1)
		a.start()
		a.choose(i%2)
		a.editor.text=a.game.card().answers[0]
		a.submit()
		a.launch()
		if a.view!="fly":failures+=1
		for j in 5:await process_frame
		g.go("home")
		for j in 4:await process_frame
		if i in [3,7,15]:
			last=read()
			if i==3:before=last
			print("RELAUNCH   ",i+1,"   ",last)
	if last[0]>before[0]+2 or last[1]>before[1]+4 or last[2]>before[2] or last[3]>before[3]+262144:failures+=1
	print("FINAL    ",read(),"   failures=",failures)
	quit(1 if failures>0 else 0)
