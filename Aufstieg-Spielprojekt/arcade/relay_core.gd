extends RefCounted

## In-world rotary alternator. Each quarter has its own conductor and
## the internal fan can coast independently of the outer mechanism.
const P=preload("res://sprint/parts.gd")
const Rig=preload("res://arcade/buehne.gd")
const Relay=preload("res://arcade/relay.gd")
const METAL=Color("657386")
const CHARCOAL=Color("0c172a")
const WHITE=Color("eceee1")
const ORANGE=Color("ff5512")
const MINT=Color("4cfad4")
var g
var engine=Relay.new()
var prop
var rotor
var fields=[]
var face
var angle=0.
var state="lobby"
var keys_visible=false

func build(b):
	b.cam.fov=55.
	b.back.position=Vector3(0.,0.,-960.)
	b.back.scale=Vector3.ONE*1780.
	b.backdrop_mat.albedo_color=Color("aab9e2")
	b.sunlight.rotation_degrees=Vector3(-29.,28.,-10.)
	b.sunlight.light_color=Color("ffe3bb")
	b.sunlight.light_energy=1.02
	b.env.ambient_light_color=Color("9fc4ff")
	b.env.ambient_light_energy=.61
	prop=b.fixture(1188.,442.,13.5)
	prop.scale*=.88
	fields=[]
	var body=P.new()
	var light=P.new()
	var fins=P.new()
	var hub=P.new()
	var x:=Vector3.RIGHT
	var y:=Vector3.UP
	var z:=Vector3.BACK
	for band in [[253.,48.,82.,0.,CHARCOAL],[262.,6.,104.,-2.,METAL],[239.,21.,75.,-4.,WHITE],[232.,3.,79.,3.,ORANGE],
		[213.,18.,52.,-11.,CHARCOAL],[190.,31.,6.,-11.,METAL],[129.,39.,29.,23.,CHARCOAL],[121.,11.,26.,38.,ORANGE],[109.,6.,25.,43.,WHITE]]:
		body.hoop(z*band[3],x,y,band[0],band[1],band[2],band[4],96)
	for i in 4:
		var start:=i*PI*.5+.054
		var cell=P.new()
		body.hoop(z*31.,x,y,265.,52.,75.,WHITE,32,start,PI*.5-.108)
		body.hoop(z*70.,x,y,254.,8.,6.,METAL,32,start+.02,PI*.5-.148)
		body.hoop(z*70.,x,y,281.,10.,4.,CHARCOAL,32,start+.018,PI*.5-.144)
		cell.hoop(z*73.,x,y,281.,5.,4.,MINT,32,start+.044,PI*.5-.196)
		cell.hoop(z*45.,x,y,223.,8.,12.,MINT,32,start+.003,PI*.5-.114)
		for j in 17:
			var a:=start+.082+j*.078
			var r:=Basis(z,a)
			var p:=r.x*265.+z*71.
			body.box(p,Vector3(10.,1.24,2.),METAL,r)
			cell.box(r.x*245.+z*71.,Vector3(5.,9.,3.),WHITE,r)
		for v in [start+.042,start+1.414]:
			body.screw(Vector3(cos(v),sin(v),0.)*263.+z*71.,5.3)
		fields.append(cell.deploy(prop,b.neon,false))
		fields.back().material_override=b.neon.duplicate()
		var mount:=Basis(z,i*PI*.5)
		var pin:=mount.x*267.
		body.plate(pin,Vector3(96.,62.,128.),12.,CHARCOAL,mount)
		body.plate(pin+z*72.,Vector3(85.,52.,20.),9.,ORANGE,mount)
		body.plate(pin+z*83.,Vector3(36.,36.,8.),5.,WHITE,mount)
		body.screw(pin+z*88.,11.4)
		body.grille(pin+mount.x*29.+z*83.,13.,33.,5,mount)
		for s in [-1,1]:
			body.screw(pin+mount.y*15.*s-mount.x*28.+z*83.,5.1)
	for j in 36:
		var r:=Basis(z,j*TAU/36.)
		var t:=Basis(z,(j+.81)*TAU/36.)
		fins.quad(r.x*104.-z*18.,t.x*226.+z*16.,t.x*226.+t.y*25.+z*18.,r.x*104.+r.y*8.-z*3.,METAL)
		fins.beam(r.x*104.-z*3.,t.x*223.+z*17.,2.74,2.1,WHITE,z)
		if j%3==0:fins.box(r.x*199.+z*20.,Vector3(31.,4.,3.),ORANGE,r)
	for i in 6:
		var r:=Basis(z,TAU*i/6.)
		body.plate(r.x*132.+z*54.,Vector3(29.,33.,21.),6.,METAL,r)
		body.screw(r.x*132.+z*66.,6.)
		light.hoop(z*60.,x,y,108.,3.,6.,MINT,14,TAU*i/6.,.89)
	hub.rod(-z*22.,z*64.,103.,WHITE,96)
	body.deploy(prop,b.solid)
	light.deploy(prop,b.neon,false)
	rotor=fins.deploy(prop,b.solid,false)
	face=ShaderMaterial.new()
	face.shader=preload("res://arcade/coil.gdshader")
	hub.deploy(prop,face,false)
	animate_scene(b,0.)

func animate_scene(b,dt):
	var playing=state=="solve"
	var focused=g.activities.flight.logic.profile.config.focus
	var r=engine.run
	var power=0 if r.is_empty() else int(r.hits)%Relay.LENGTH
	var burst=0. if r.is_empty() or not playing else 1.-smoothstep(.0,.54,engine.elapsed)
	var warn=not r.is_empty() and playing and r.time<=2.4
	var motion=g.moving and state in ["lobby","solve"]
	prop.visible=not focused and not (keys_visible and playing)
	b.back.visible=not focused
	if not prop.visible:return
	var time=b.anim if motion else .0
	if motion:angle+=dt*(.09+.055*power+burst*1.7)
	rotor.rotation.z=angle if motion else .0
	prop.rotation=Vector3(.162+.083*sin(time*.49),-.26+.16*sin(time*.39),.19+.037*sin(time*.64))
	var lit=4 if state=="lobby" or (power==0 and burst>.0) else power
	for i in 4:
		fields[i].material_override.albedo_color=Color("ff6c45") if warn else (Color("d4ff00") if i<lit else Color("184251"))
	face.set_shader_parameter("hot",warn)
	face.set_shader_parameter("intensity",.45+power*.11+(burst*.8 if motion else 0.))
	face.set_shader_parameter("spin",angle if motion else 0.)
