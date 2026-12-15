extends SceneTree

## Compare the same camera with and without motes at a fixed clock.
## A 0.06 per-channel threshold ignores small differences from rasterisation.
## Needs an active graphics device and --testlauf.
const City=preload("res://sprint/stadt.gd")
const Track=preload("res://sprint/kurs.gd")
const Seasons=preload("res://sprint/jahreszeit.gd")
var v=SubViewport.new()
var city=City.new()
func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":quit(1)
	else:start.call_deferred()

func capture(show):
	city.season.drift.visible=show
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	return v.get_texture().get_image()

func start():
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	v.size=Vector2i(1600,900)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	v.msaa_3d=root.msaa_3d
	root.add_child(v)
	v.add_child(city)
	for i in 6:city.build_block(i)
	city.landscape.select(city,2)
	city.populate(Track.route(123,true))
	city.light_mode(0)
	city.look(24.,0.,1.68)
	var errors=0
	for i in [1,2,3,4,0,1]:
		city.season.select(city,i)
		city.tick(.42,true)
		if i==0:
			if city.season.drift.visible:errors+=1
			continue
		var b=await capture(false)
		var a=await capture(true)
		var diff=0
		var center=0
		var strong=0
		for x in 1600:
			for y in 900:
				var p=a.get_pixel(x,y)
				var q=b.get_pixel(x,y)
				var d=max(abs(p.r-q.r),abs(p.g-q.g),abs(p.b-q.b))
				if d>.06:
					diff+=1
					if d>.2:strong+=1
					if x>670 and x<930 and y>345 and y<555:center+=1
		print("WEATHER ",i," pixels diff >.06 ",diff," obvious >.2 ",strong," center ",center," items ",city.season.sectors.size())
		if diff<40 or center>8 or city.season.sectors.size()!=6:errors+=1
		city.tick(.2,false)
		if city.season.drift.visible:errors+=1
	for month in range(1,13):
		if Seasons.resolve(-1,month)!=([1,1,2,2,2,3,3,3,4,4,4,1][month-1]):errors+=1
	print("SEASONS ",errors," issues")
	v.queue_free()
	await process_frame
	quit(1 if errors else 0)
