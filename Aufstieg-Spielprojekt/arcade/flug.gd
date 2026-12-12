extends RefCounted
## High above the clouds. The horizon, camera, equation and single target
## are fixed during a calculation. Forward travel only follows a hit.
const Geo=preload("res://sprint/geo.gd")
const Rig=preload("res://arcade/buehne.gd")
const Math=preload("res://arcade/rechnen.gd")
const SWOOP=.73
const CENTER=Vector2(800.,420.)
const DEPTH=36.
const RADIUS=281.
var g
var world
var logic=Math.new()
var target
var rival
var paused=false
var menu="config"

func build(b):
	world=b
	b.cam.fov=60.
	b.sunlight.rotation_degrees=Vector3(-29.,-36.,0.)
	b.sunlight.light_color=Color("ffdfc2")
	b.env.ambient_light_color=Color("9fb5cf")
	b.env.ambient_light_energy=.62
	b.env.adjustment_contrast=1.
	b.sunlight.light_energy=.78
	b.back.position=Vector3(0.,0.,-960.)
	b.back.scale=Vector3.ONE*1973.
	b.backdrop_mat.albedo_color=Color("ebf0f8")
	target=b.fixture(CENTER.x,CENTER.y,DEPTH)
	build_target(b)
	rival=preload("res://sprint/fuchs.gd").new()
	b.prop.add_child(rival)
	rival.setup(b)
	rival.flags.reparent(b.prop)
	animate_scene(b,0.)

func build_target(b):
	# A thin ceramic housing in four cast sections. The two small
	# counterweights give the rim a legible silhouette in open sky.
	var shell:=Geo.new()
	var light:=Geo.new()
	var carbon=Color("182432")
	var porcelain=Color("e9eddf")
	var trim=Color("687a82")
	for i in 4:
		var angle=i*PI/2.
		shell.hoop(Vector3.FORWARD*4.,Vector3.RIGHT,Vector3.UP,RADIUS+14.,23.,24.,carbon,64,angle+.009,PI/2.-.018)
		shell.hoop(Vector3.BACK*6.,Vector3.RIGHT,Vector3.UP,RADIUS+10.,8.,8.,porcelain,64,angle+.018,PI/2.-.036)
		shell.hoop(Vector3.BACK*7.,Vector3.RIGHT,Vector3.UP,RADIUS+1.,3.,5.,trim,64,angle+.026,PI/2.-.052)
	for side in [-1,1]:
		var at:=Vector3(side*(RADIUS+8.),0.,9.)
		shell.plate(at,Vector3(26.,80.,25.),8.,carbon)
		shell.plate(at+Vector3.BACK*12.,Vector3(16.,62.,7.),6.,porcelain)
		light.plate(at+Vector3.BACK*16.,Vector3(6.,33.,1.),1.8,Rig.ORANGE)
	for i in [1,3]:
		var at:=Vector3(0.,(RADIUS+7.)*(2-i),8.)
		shell.plate(at,Vector3(62.,18.,12.),4.,carbon)
		light.plate(at+Vector3.BACK*7.,Vector3(26.,5.,1.),1.2,Rig.SHELL)
	shell.deploy(target,b.solid,false)
	light.deploy(target,b.neon,false)

func animate_scene(b,dt):
	var lap=logic.race
	var focus=logic.profile.config.focus
	var in_flight=menu=="play" and not paused and not lap.is_empty()
	var boost=in_flight and lap.phase=="boost" and g.moving
	b.back.visible=not focus
	target.visible=not focus and in_flight and (lap.phase in ["solve","count"] or boost)
	var amount=clampf(lap.phase_time/SWOOP,0.,1.) if boost else 0.
	if target.visible:
		# Accelerate straight through the aperture. No camera bank, zoom or
		# parallax while reading. No road or succession of concentric gates.
		var travel=DEPTH*1.12*amount*amount
		target.position.z=-DEPTH+travel
		if travel>=DEPTH-.1:target.hide()
	# Fuchs idles in the hangar view and falls behind on a successful pass.
	# Nothing drifts across the task while a number is being entered.
	rival.visible=not focus and (menu=="config" or boost)
	if rival.visible:
		rival.fly(0.,0,dt,g.moving)
		var rot=Basis.from_euler(Vector3(.08,-.28,.04))
		var pos=Vector3(-7.3,.04+sin(b.anim*1.6)*.08,-13.7)
		if boost:
			var side=1. if lap.log.size()%2==0 else -1.
			var u=smoothstep(.0,.8,amount)
			pos=Vector3(10.*side,2.,-30.+u*24.)
			rot=Basis.from_euler(Vector3(-.12,-.36*side,-.17*side))
		rival.transform=Transform3D(rot,pos)
