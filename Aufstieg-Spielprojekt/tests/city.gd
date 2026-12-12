extends SceneTree
const City=preload("res://sprint/stadt.gd")
const Track=preload("res://sprint/kurs.gd")
var city
func _initialize():
	call_deferred("test")
func test():
	city=City.new()
	root.add_child(city)
	root.msaa_3d=Viewport.MSAA_4X
	for i in 6:
		city.build_block(i)
		print("block ",i," after ",city.world_built_ms," ms")
	city.populate(Track.route(123,true))
	city.light_mode(0)
	var holder=ProjectSettings.globalize_path("res://../../work/")+"city-"
	var distances=[0.,31.,62.,103.,148.,209.2,262.,452.,691.,890.,1152.]
	for mode in 3:
		if mode>0:
			city.light_mode(mode)
			distances=[15.,490.,715.]
		for i in distances:
			city.look(i,0.,1.7)
			city.tick(.42,true)
			city.runner.pose(.107,19.,1. if i==62 else 0.,.9 if i==148 else .0,0.,0.,0.,true)
			if i==209.2:city.select_gate(0,1)
			for j in 3:await process_frame
			await RenderingServer.frame_post_draw
			print("frame ",i,"  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"  ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			root.get_texture().get_image().save_png(holder+str(mode)+"-"+str(int(i))+".png")
	quit()
