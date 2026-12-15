extends Node3D

## A standalone flight scene. Only active in AURORA. Nothing here steps
## the ground runner, moves its camera or reads its world state.
const Ship=preload("res://aurora/skimmer.gd")
const Flight=preload("res://aurora/flight.gd")
const Isles=preload("res://aurora/isles.gd")
const Geo=preload("res://sprint/geo.gd")
const LIME=Color("f1ff38")
const PEACH=Color("ff9454")
const GLOW=Color("9effdd")
const HAZARD=Color("ff3928")
const NIGHT=Color("231536")
const TONES=[Vector3(1.,.98,1.),Vector3(.92,1.,1.),Vector3(.78,.89,1.),Vector3(1.06,.87,.94),Vector3(.66,.83,1.)]
var cam
var key
var fill
var env
var plate
var terrain
var islands
var ship
var course
var sprites=[]
var squalls=[]
var clock=0.
var mood="hangar"
var scene_id=""
var season=1
var motion=true
var progress=0.
var kick=0.
var glow=0.
var focus=0.
var rank=0
var energized=false
var dust
var thruster
var gem_mesh
var fault_mesh
var active_route

# Retain a single radiance map across visits to study rooms and back.
static func panorama():
	var sky=Sky.new()
	var plate=ShaderMaterial.new()
	plate.shader=preload("res://sprint/himmel.gdshader")
	plate.set_shader_parameter("vista",Isles.PLATE)
	plate.set_shader_parameter("region",2)
	plate.set_shader_parameter("zenith",Color("15305a"))
	plate.set_shader_parameter("horizon",Color("ffdeb8"))
	sky.sky_material=plate
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	return sky

func setup(setting,moving,sky=null):
	season=setting
	motion=moving
	cam=Camera3D.new()
	cam.name="AuroraCamera"
	cam.near=.1
	cam.far=1040.
	cam.fov=52.
	add_child(cam)
	cam.make_current()
	env=Environment.new()
	if not sky:sky=panorama()
	plate=sky.sky_material
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b3d3f0")
	env.ambient_light_energy=.58
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_light_color=Color("aecee4")
	env.fog_density=.00355
	env.fog_sky_affect=0.
	env.fog_aerial_perspective=.18
	env.fog_sun_scatter=0.
	env.adjustment_enabled=true
	env.adjustment_contrast=1.045
	env.adjustment_saturation=1.05
	env.glow_enabled=true
	env.glow_hdr_threshold=.91
	env.glow_intensity=.32
	cam.environment=env
	key=DirectionalLight3D.new()
	key.light_color=Color("ffd7ac")
	key.light_energy=.94
	key.shadow_enabled=true
	key.directional_shadow_max_distance=111.
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	key.directional_shadow_split_1=.09
	key.directional_shadow_split_2=.27
	key.directional_shadow_split_3=.58
	key.directional_shadow_blend_splits=true
	key.shadow_normal_bias=.78
	key.shadow_bias=.045
	key.shadow_opacity=.84
	add_child(key)
	key.look_at_from_position(Vector3(-.6,.83,-.44),Vector3.ZERO)
	fill=DirectionalLight3D.new()
	fill.light_color=Color("a3d8ff")
	fill.light_specular=.38
	fill.light_energy=.32
	add_child(fill)
	fill.look_at_from_position(Vector3(.74,.3,.75),Vector3.ZERO)
	ship=Ship.new()
	add_child(ship)
	ship.build()
	thruster=OmniLight3D.new()
	thruster.omni_range=6.
	thruster.light_color=Color("42eaff")
	thruster.position=Vector3(0.,-.13,2.1)
	ship.add_child(thruster)
	make_items()
	set_level(0,0,false)

func set_wake(color):
	ship.wake(color)
	thruster.light_color=color if color.a>0. else Color("42eaff")

func set_level(level,seed_number,storm):
	var id=str(level)+"-"+str(seed_number)
	var tone=TONES[level]
	tone*=Vector3(.68,.77,.96) if storm else Vector3.ONE
	plate.set_shader_parameter("tint",tone)
	env.fog_density=.00435 if storm else .00355
	env.fog_light_color=Color("516c9b") if storm else Color("829ebd")
	env.ambient_light_energy=.49 if storm else .58
	if scene_id==id:
		islands.water.set_shader_parameter("tint",tone)
		return
	rank=level
	scene_id=id
	if is_instance_valid(terrain):
		terrain.visible=false
		terrain.queue_free()
	terrain=Node3D.new()
	add_child(terrain)
	islands=Isles.new()
	var end=52.+(13+2*rank)*Flight.GAP+34.
	islands.build(terrain,level,end,season,78103+int(seed_number)%999983,motion,tone)

func make_items():
	var gem=Geo.new()
	var dark=Color("282040")
	var light=Color("fffed4")
	# Faceted floating sun cells. A dark inner rim keeps the yellow kite
	# readable against the low winter sun and the bright snow.
	for i in 4:
		var rot=Basis(Vector3.BACK,PI*.5*i)
		var A=rot*Vector3(0,1.7,0)
		var B=rot*Vector3(.47,.47,0)
		var C=rot*Vector3(1.7,0,0)
		gem.tri(Vector3.BACK*.62,B,A,LIME)
		gem.tri(Vector3.BACK*.62,C,B,light)
		gem.tri(Vector3.FORWARD*.62,A,B,PEACH)
		gem.tri(Vector3.FORWARD*.62,B,C,LIME)
		var brace=rot*Vector3(0.,1.62,-.205)
		var aside=rot*Vector3(1.62,.0,-.205)
		gem.beam(brace,aside,.24,.15,dark,Vector3.BACK)
		gem.beam(brace+Vector3.BACK*.06,aside+Vector3.BACK*.06,.097,.083,LIME,Vector3.BACK)
	var sharp=Isles.simple(true)
	sharp.cull_mode=BaseMaterial3D.CULL_DISABLED
	gem_mesh=gem.mesh(sharp)
	var s=Geo.new()
	for i in 8:
		var dir=Basis(Vector3.BACK,TAU*i/8.)
		var p=dir*Vector3(0.,1.4,.02)
		var e=dir*Vector3(.52,2.16,-.16)
		s.beam(p,e,.31,.38,HAZARD,Vector3.BACK)
		s.beam(e,dir*Vector3(1.635,2.02,.08),.09,.12,Color("ff9375"),Vector3.BACK)
	s.rod(Vector3.FORWARD*.34,Vector3.BACK*.25,1.66,Color("db1741"),8,1.53)
	s.rod(Vector3.BACK*.26,Vector3.BACK*.49,1.42,NIGHT,8,1.35)
	for angle in [-.7854,.7854]:
		s.box(Vector3.BACK*.54,Vector3(.35,2.05,.17),Color("ff5436"),Basis(Vector3.BACK,angle))
	fault_mesh=s.mesh(sharp)

func new_marker(pos,storm):
	var pin=Node3D.new()
	course.add_child(pin)
	pin.position=pos
	var m=MeshInstance3D.new()
	m.mesh=fault_mesh if storm else gem_mesh
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pin.add_child(m)
	var color=HAZARD if storm else LIME
	islands.glint(pin,Vector3(0.,0.,-.4),8.6 if storm else 8.,color)
	var trail=Geo.new()
	for j in 3:
		var size=1.05-j*.27
		var h=-Flight.ALT+.35+j*.21
		trail.box(Vector3(0.,h,0.),Vector3(size*1.65,.057,.154),color)
	trail.deploy(pin,islands.glow_mat,false)
	return pin

func flight(model):
	active_route=model
	if is_instance_valid(course):
		course.hide()
		course.queue_free()
	course=Node3D.new()
	add_child(course)
	sprites.clear()
	squalls.clear()
	for item in model.orbs:sprites.append(new_marker(Vector3(item.x,Flight.ALT,-item.at),false))
	for item in model.gusts:squalls.append(new_marker(Vector3(item.x,Flight.ALT,-item.at),true))
	mode("fly")

func mode(kind):
	mood=kind
	progress=0.
	kick=0.
	glow=0.
	if is_instance_valid(course):course.visible=kind=="fly"
	if islands:islands.illuminate(kind in ["win","chart"] or (kind=="land" and not motion))
	render(0.)

func effects(kind):
	if kind=="storm":kick=1.
	elif kind in ["take","block"]:glow=1.

func render(dt):
	progress+=dt
	if motion or mood=="fly":clock+=dt
	kick=maxf(0.,kick-dt*3.1)
	glow=maxf(0.,glow-dt*2.35)
	var speed=0.
	var steer=0.
	var charge=.1
	var power=.18
	var drift=sin(clock*1.16)
	var float_y=drift*.135
	if mood=="fly":
		var m=active_route
		speed=.74+.26*m.throttle
		steer=m.lean
		charge=maxf(glow,m.throttle)
		power=speed
		ship.position=Vector3(m.x,Flight.ALT+float_y*.7,-m.distance)
		ship.rotation=Vector3(.027*drift+.047*m.throttle,-steer*.19,-steer*.55)
		cam.fov=56.+(m.throttle*5. if motion else 0.)
		var shake=Vector3(sin(clock*35.),cos(clock*42.),0.)*kick*.1 if motion else Vector3.ZERO
		cam.position=Vector3(m.x*.898,Flight.ALT+3.,8.5-m.distance)+shake
		cam.look_at(Vector3(m.x*.925+steer*1.34,Flight.ALT+.15,-m.distance-7.9),Vector3.UP)
		if motion:cam.rotate_object_local(Vector3.BACK,-steer*.047)
		for i in sprites.size():
			var node=sprites[i]
			node.visible=i>=m.next and m.orbs[i].at-m.distance<185.
			if not node.visible:continue
			node.position.y=Flight.ALT+.16*sin(clock*2.6+i)
			node.get_child(0).rotation=Vector3(0.,.41*sin(clock*2.4+i),.16*sin(clock*1.72+i))
		for i in squalls.size():
			var node=squalls[i]
			node.visible=i>=m.next_gust and m.gusts[i].at-m.distance<185.
			if node.visible:
				node.get_child(0).rotation.z=.15*sin(clock*4.2+i)
				node.position.y=Flight.ALT+.19*cos(clock*2.24+i)
	elif mood in ["land","fail","win"]:
		if mood=="land" and progress>.52 and not islands.lit.visible:islands.illuminate(true)
		var shift=clampf(progress*.56,0.,1.) if motion else 1.
		var ease=1.-pow(1.-shift,3.)
		var destination=islands.route_end
		var end_x=active_route.x if active_route else 0.
		ship.position=Vector3(lerpf(end_x,-2.8,ease),Flight.ALT+float_y,-destination-4.*ease)
		ship.rotation=Vector3(.015*drift,-.14*ease,.038*drift)
		cam.position=Vector3(lerpf(end_x*.9,-.85,ease),7.15+.24*ease,10.-destination)
		cam.fov=54.
		cam.look_at(Vector3(7.5*ease,6.4,-destination-15.),Vector3.UP)
		charge=.85 if mood!="fail" else .19
	elif mood=="chart":
		# The five return calls light up a foreground chart over the real
		# observatory. Keep its silhouette low and to the right of the list.
		var destination=islands.route_end
		cam.fov=52.
		cam.position=Vector3(10.,7.6,4.-destination)
		cam.look_at(Vector3(-25.,26.,-destination-46.),Vector3.UP)
		ship.position=Vector3(-1.,4.7+float_y,-destination-12.)
		ship.rotation=Vector3(.04*drift,.55,.095)
	elif mood=="trails":
		# See both nozzles in the hangar, even with reduced motion.
		ship.rotation=Vector3(-.06*drift,-.87+.05*drift,.067)
		ship.position=Vector3(3.55,5.35+float_y,-5.7)
		cam.position=Vector3(.1,7.6,3.8)
		cam.fov=38.6
		cam.look_at(Vector3(.08,5.7,-5.1),Vector3.UP)
		power=.54
		charge=.55+.19*drift
	else:
		var yaw=sin(clock*.19)*.12
		ship.rotation=Vector3(.056*drift,2.48+yaw,.085*sin(clock*.81)-.09)
		ship.position=Vector3(2.13,4.93+float_y,-5.34)
		cam.position=Vector3(.1,6.45,2.38)
		cam.fov=39.8
		cam.look_at(Vector3(.08,5.39,-5.24),Vector3.UP)
		charge=.29+.18*drift
	thruster.light_energy=.38+charge*.71
	ship.animate(dt if motion or mood=="fly" else 0.,power,steer,charge)
	islands.tick(clock,speed,cam.global_position,ship.global_position)
