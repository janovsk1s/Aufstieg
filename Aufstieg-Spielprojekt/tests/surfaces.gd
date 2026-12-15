extends SceneTree

## Offscreen captures at the same camera transforms, with no player state.
## --script res://tests/surfaces.gd -- --testlauf --uhd [--bench] [--all]
const City=preload("res://sprint/stadt.gd")
const Track=preload("res://sprint/kurs.gd")
const World=preload("res://flux/welt.gd")
const Level=preload("res://flux/strecken.gd")
var city=City.new()
var world=World.new()
var args=OS.get_cmdline_user_args()
var viewport=SubViewport.new()
var folder=""
var failed=0
var pictures=0

func _initialize():
	if not "--testlauf" in args or DisplayServer.get_name()=="headless":
		quit(1)
		return
	call_deferred("start")

func start():
	var size=Vector2i(3840,2160) if "--uhd" in args else Vector2i(1920,1080)
	var prefix="before" if "--baseline" in args else "current"
	var region=1 if "--caldera" in args else (2 if "--fjord" in args else 0)
	if region>0:prefix=city.landscape.NAMES[region].to_lower()
	if "--winter" in args:prefix+="-winter"
	folder=ProjectSettings.globalize_path("res://../../work/surface25/")+prefix+"-"+str(size.x)+"/"
	DirAccess.make_dir_recursive_absolute(folder)
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	if "--wid" not in OS.get_cmdline_args():root.position=Vector2i(-2000,-2000)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	viewport.size=size
	viewport.msaa_3d=root.msaa_3d
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(city)
	for i in 6:city.build_block(i)
	var before=Time.get_ticks_msec()
	city.landscape.select(city,region)
	if "--winter" in args:city.season.select(city,1)
	print("LANDSCAPE ",region," / ",Time.get_ticks_msec()-before," ms")
	print("DISPLAY ",RenderingServer.get_video_adapter_name()," / ",size," / MSAA ",viewport.msaa_3d," / city ",city.world_built_ms," ms")
	city.populate(Track.route(123,true))
	city.light_mode(0)
	if "--fleet" in args:
		await hangar()
	elif "--bench" in args:
		await run_sample("Sprint",10.0,23.)
		world.light(city,5)
		city.populate([],true)
		await run_sample("FLUX",1368.0,38.)
	else:
		await capture("roof",24.)
		await capture("jump",53.,1.)
		await capture("barrier",35.)
		if "--all" in args:
			await capture("low",125.,0.,.9)
			await capture("gate",209.2)
			await capture("rail",457.)
			await capture("centre",895.)
		city.light_mode(1)
		await capture("sunset",16.)
		city.light_mode(2)
		await capture("night",702.)
		for i in [0,5]:
			world.menu(city,i,true)
			await save("hangar"+str(i))
		city.populate([],true)
		city.runner.show()
		city.runner.equip(3,city.solid,city.neon)
		for i in 6:
			if i in [1,2,3,4] and "--all" not in args:continue
			world.light(city,i)
			await capture("flux"+str(i),[65.,339.,656.,846.,1190.,1419.][i])
		var rig=world.drones.spawn(city.route_root,Level.GLIDER,true)
		var d=1083.
		rig.node.transform=Transform3D(Track.basis(d),Track.pos(d,0.,2.21))
		world.drones.pose(rig,.75,.93,false)
		await capture("crown",d-7.)
		if "--all" in args:await hangar()
	print("CAPTURES ",pictures," / errors ",failed)
	viewport.queue_free()
	await process_frame
	quit(1 if failed>0 else 0)

func hangar():
	world.menu(city,0,false)
	var names=["manta","prism","switch"]
	for i in names.size():
		world.exhibit(i,false)
		await save("bay-"+names[i])
	city.populate([],true)
	city.runner.show()
	city.runner.equip(3,city.solid,city.neon)
	for turn in [[1,2],[1,3],[2,1],[2,4],[3,1],[3,4],[3,2],[3,3]]:
		var rigs=[]
		var d=1048.
		var k=turn[1]
		for i in (2 if k==Level.TWINS else 1):
			var rig=world.hangar.spawn(world.drones,city.route_root,turn[0],k)
			var y=2.166 if k==Level.GLIDER else (.552 if k==Level.RUNNER else 1.55)
			var x=(-1 if i==0 else 1)*Track.LANE if k==Level.TWINS else 0.
			rig.node.transform=Transform3D(Track.basis(d),Track.pos(d,x,y))
			world.hangar.pose(world.drones,rig,.562,.991,false)
			rigs.append(rig)
		await capture(names[turn[0]-1]+"-"+str(k),d-(4.8 if k==Level.HUNTER else 6.93))
		for rig in rigs:rig.node.queue_free()

func capture(label,d,jump=0.,slide=0.):
	city.look(d,0.,1.68+1.35*jump-.67*slide)
	city.runner.clock=.11
	city.runner.pose(.02,25.,jump,slide,0.,0.,0.,true)
	city.tick(.001,"--winter" in args)
	await save(label)

func save(label):
	for k in 6:await process_frame
	await RenderingServer.frame_post_draw
	var im=viewport.get_texture().get_image()
	if im==null or im.get_size()!=viewport.size or im.save_png(folder+label+".png")!=OK:
		push_error("Missing image "+label)
		failed+=1
	else:pictures+=1

func run_sample(label:String,start_m:float,speed:float):
	var times=[]
	var last=0
	var draws=0
	for i in 320:
		var distance=start_m+speed*i/120.
		city.look(distance,0.,1.69)
		city.tick(1./120.,true)
		city.runner.pose(1./120.,speed,0.,0.,0.,0.,0.,true)
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		if i>=80:
			times.append((now-last)*.001)
			draws+=viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		last=now
	times.sort()
	print("BENCH ",label," 240 samples, median %.2f ms, p95 %.2f ms, mean draws %d, textures %.1f MiB"%[times[120],times[228],draws/240,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.])
