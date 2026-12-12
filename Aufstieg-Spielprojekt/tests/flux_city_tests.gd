extends SceneTree

## The learning sprint still has its original finish. FLUX has one visible
## finish per level and a continuous road underneath the extended skyline.
const City=preload("res://sprint/stadt.gd")
const Track=preload("res://sprint/kurs.gd")
const World=preload("res://flux/welt.gd")
const L=preload("res://flux/strecken.gd")
var failures=0
var checks=0
var city
func _initialize():
	if not OS.get_cmdline_user_args().has("--testlauf"):
		quit(1)
		return
	call_deferred("test")

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=5:print("FEHLER   ",msg)

func test():
	city=City.new()
	root.add_child(city)
	for i in 6:city.build_block(i)
	city.populate(Track.route(123,true))
	check(city.sprint_finish.is_visible_in_tree() or city.sprint_finish.visible,"Normales Ziel")
	var world=World.new()
	var before=Time.get_ticks_msec()
	world.menu(city,0,true)
	print("CITY   Sprint ",city.world_built_ms," ms    FLUX ",Time.get_ticks_msec()-before," ms   ",city.city_blocks.size()," Abschnitte")
	var n=city.city_blocks.size()
	check(n*Track.LENGTH>=L.LEVELS.back().end+425.,"Auslauf")
	for i in 6:
		world.menu(city,i,true)
		check(city.city_blocks.size()==n and not city.sprint_finish.visible,"Nur eine Stadt")
	for d in range(int(Track.FINISH),int(L.LEVELS.back().end+70.)):
		city.set_range(d)
		check(city.city_blocks[floori(d/Track.LENGTH)].visible,"Fahrbahn sichtbar")
		var p=Track.center(d)
		var next=Track.center(d+1)
		check(p.distance_to(next)<1.07 and absf(p.y-next.y)<.13,"Stetige Fahrbahn "+str(d))
		check(Track.basis(d).z.dot(Track.basis(d+1).z)>.9997,"Sanfte Kurven "+str(d))
		check(Track.pos(d,-Track.LANE).distance_to(Track.pos(d,Track.LANE))>6.99,"Spurbreite")
	if DisplayServer.get_name()!="headless" and "--bilder" in OS.get_cmdline_user_args():
		var folder=ProjectSettings.globalize_path("res://../../work/flux-stadt/")
		DirAccess.make_dir_recursive_absolute(folder)
		city.populate([],true)
		city.runner.show()
		var points=[1116.,1210.,1305.,1397.,1506.,1660.,1739.,1877.,1945.,2040.,2158.,2266.,2393.,2512.,2617.,2757.,2872.,2999.,3042.,3186.,3256.,3387.,3470.,3580.]
		for i in points.size():
			var d=points[i]
			var id=0
			while d>L.LEVELS[id].end-15.:id+=1
			if i%3==0:id=5
			world.light(city,id)
			city.look(d,0.,1.74,0.,-.067,.0,76.4)
			city.tick(.24,true)
			city.runner.pose(.107,35.,0.,0.,0.,0.,0.,true)
			for j in 3:await process_frame
			await RenderingServer.frame_post_draw
			print("VIEW ",int(d)," m   ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws   ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives")
			root.get_texture().get_image().save_png(folder+str(i)+".png")
	city.populate(Track.route(123,true))
	city.set_range(Track.FINISH)
	check(city.sprint_finish.is_visible_in_tree(),"Normales Ziel wieder sichtbar")
	check(city.gate_nodes.all(func(v):return v.visible),"Lerntore wieder da")
	check(not city.city_blocks[6].visible,"Erweiterung außerhalb FLUX unsichtbar")
	await process_frame
	print("CITY   ",checks," Prüfungen   ",failures," Fehler")
	quit(1 if failures>0 else 0)
