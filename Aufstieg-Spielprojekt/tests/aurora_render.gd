extends SceneTree

const World=preload("res://aurora/world.gd")
const Flight=preload("res://aurora/flight.gd")
var w
var out

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	render.call_deferred()

func shot(label):
	await process_frame
	await RenderingServer.frame_post_draw
	var texture=root.get_texture().get_image()
	texture.save_png(out+label+".png")
	print("Scene ",label)

func render():
	out=ProjectSettings.globalize_path("res://../../work/learning26/")
	w=World.new()
	root.add_child(w)
	var began=Time.get_ticks_msec()
	w.setup(1,true)
	w.mode("hangar")
	print("Build ms ",Time.get_ticks_msec()-began)
	for n in 6:
		w.render(.1)
		await process_frame
	await shot("hangar")
	for level in [0,2,4]:
		w.set_level(level,411145,level==2)
		var stage=Flight.new()
		stage.create(13037,level,int(level==2),true)
		w.flight(stage)
		for n in 35:
			stage.update(.08,.15*sin(n*.45),false)
			w.render(.08)
		await shot("flight"+str(level))
		while not stage.done:stage.update(.08,.07*sin(stage.clock),false)
		w.mode("land")
		w.render(3.)
		await shot("land"+str(level))
	quit()
