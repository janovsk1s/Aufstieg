extends RefCounted

## Cosmetic only. Weather is an extra camera layer and seasonal props are
## separate children of the existing road segments. No hitboxes or physics.
const Geo=preload("res://sprint/geo.gd")
const Track=preload("res://sprint/kurs.gd")
const AUTO=-1
const NONE=0
const WINTER=1
const SPRING=2
const SUMMER=3
const AUTUMN=4
const NAMES=["Aus","Winter","Frühling","Sommer","Herbst"]
const HIGHLIGHT=[Color.WHITE,Color("f6fbff"),Color("ffa7cb"),Color("fff794"),Color("ff7c37")]
const LAMP=Color("ffb64f")
const LIGHT=Color("fff4bf")
const SNOW=Color("deedfa")
const RED=Color("c81d25")
const STEEL=Color("2a3446")
const SPRUCE=Color("123837")
var choice=NONE
var sectors=[]
var drift
var distance=0.
var previous=-1.

static func resolve(setting:int,month:int):
	if setting!=AUTO:return clampi(setting,0,AUTUMN)
	if month==12 or month<=2:return WINTER
	if month<=5:return SPRING
	if month<=8:return SUMMER
	return AUTUMN

static func motes(three:bool,count:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=40173
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D if three else MultiMesh.TRANSFORM_2D
	batch.use_custom_data=true
	batch.mesh=QuadMesh.new()
	batch.instance_count=count
	for i in count:
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
		if three:batch.set_instance_transform(i,Transform3D.IDENTITY)
		else:batch.set_instance_transform_2d(i,Transform2D.IDENTITY)
	return batch

static func cover(root,season:int,motion:bool):
	if not season or not motion:return
	var effect=MultiMeshInstance2D.new()
	effect.multimesh=motes(false,283 if season==WINTER else 106)
	effect.multimesh.custom_aabb=AABB(Vector3(-32.,-32.,-2.),Vector3(1664.,964.,4.))
	effect.material=ShaderMaterial.new()
	effect.material.shader=preload("res://sprint/season_menu.gdshader")
	effect.material.set_shader_parameter("season",season)
	effect.material.set_shader_parameter("tint",HIGHLIGHT[season])
	root.add_child(effect)

func select(scene,season:int):
	choice=season
	if not drift and season!=NONE:
		drift=MultiMeshInstance3D.new()
		drift.multimesh=motes(true,906)
		drift.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drift.custom_aabb=AABB(Vector3(-50.,-42.,-39.),Vector3(100.,84.,39.))
		drift.material_override=ShaderMaterial.new()
		drift.material_override.shader=preload("res://sprint/flocken.gdshader")
		scene.cam.add_child(drift)
	if drift:
		drift.visible=season!=NONE
		drift.material_override.set_shader_parameter("season",season)
		drift.material_override.set_shader_parameter("tint",HIGHLIGHT[season])
	for mat in scene.paving.values():mat.set_shader_parameter("snow",season==WINTER)
	for layer in sectors:layer.visible=season==WINTER
	if season!=WINTER:return
	for i in range(sectors.size(),scene.city_blocks.size()):
		var layer=Node3D.new()
		layer.name="Winter_%02d"%i
		scene.city_blocks[i].add_child(layer)
		sectors.append(layer)
		festival(scene,layer,i)

func tick(scene,move):
	if not drift or choice==NONE:return
	drift.visible=move
	var d=scene.current_pos
	if move:
		if previous>=0.:
			var step=d-previous
			if step< -Track.LOOP_SPAN*.9:step+=Track.LOOP_SPAN
			if step>=0. and step<35.:distance=fposmod(distance+step,7200.)
		drift.material_override.set_shader_parameter("travel",distance)
		drift.material_override.set_shader_parameter("clock",scene.city_time)
	previous=d

static func star(g,p:Vector3,b:Basis,r:float):
	for j in 10:
		var a=TAU*j/10.
		var c=TAU*(j+1)/10.
		var q=p+(b.y*cos(a)+b.x*sin(a))*r*(.43 if j%2 else 1.)
		var t=p+(b.y*cos(c)+b.x*sin(c))*r*(1. if j%2 else .43)
		g.tri(p+b.z*r*.19,t,q,LIGHT if j%2 else LAMP)
		g.tri(p-b.z*r*.19,q,t,LAMP)

static func tree(g,n,p:Vector3,b:Basis,h:float,seed_id:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_id
	var up=Vector3.UP
	var wide=h*.221
	g.rod(p-up*1.17,p+up*h*.87,wide*.119,Color("574141"),6,.091)
	for row in 6:
		var s=float(row)/6.
		var at=p+up*h*(.18+.128*row)
		var rad=wide*(1.-s*.82)
		var high=h*(.277-s*.111)
		g.rod(at,at+up*high,rad,SPRUCE if row%2==0 else Color("10554c"),10,.028,false)
		g.rod(at+up*high*.16,at+up*high*1.055,rad*.889,SNOW,10,.028,false)
		for j in 10:
			var a=TAU*(float(j)+s)/10.
			var tip=at+Vector3(cos(a),0.,sin(a))*rad
			var root_pos=at+up*high*rng.randf_range(.33,.79)
			var side=Vector3(-sin(a),0.,cos(a))*rad*.39
			tip-=up*high*rng.randf_range(.055,.242)
			g.tri(root_pos,tip+side,tip-side,SNOW if j%3 else SPRUCE)
			if j%2==0 or row%2:
				var pos=tip+up*.068
				n.rod(pos-up*.054,pos+up*.054,.073,LIGHT if j%3 else LAMP,5,.048)
			else:g.rod(tip-up*.1,tip+up*.087,.104,RED,6,.067)
	star(n,p+up*h*1.035,b,h*.092)

static func festival(scene,layer,sector):
	var g=Geo.new()
	var n=Geo.new()
	var start=sector*Track.LENGTH
	for side in [-1,1]:
		for i in 72:
			var d=start+float(i)*3.
			var p=Track.pos(d,6.*side,1.)
			var q=Track.pos(d+3.,6.*side,1.)
			g.beam(p,q,.218,.088,SNOW)
		for j in 3:
			var d=start+j*72.+(12. if side<0 else 41.)
			var b=Track.basis(d)
			var base=Track.pos(d,side*8.15,-.94)
			g.plate(base-Vector3.UP*.43,Vector3(4.29,1.08,4.14),.064,STEEL,b)
			g.plate(base+Vector3.UP*.16,Vector3(4.39,.257,4.2),.067,SNOW,b)
			tree(g,n,base,b,5.3+1.23*sin(d),roundi(d+1193.))
			var last=Vector3.ZERO
			for i in 13:
				var offset=i*1.56
				var p=Track.pos(d+offset+3.46,6.43*side,2.38-.71*sin(PI*i/12.))
				if i in [0,12]:
					g.rod(p-Vector3.UP*2.88,p+Vector3.UP*.12,.063,STEEL,6)
					g.box(p+Vector3.UP*.24,Vector3(.289,.309,.251),RED,b)
					n.box(p+Vector3.UP*.24,Vector3(.303,.151,.277),LIGHT,b)
				if i>0:g.beam(last,p,.027,.039,STEEL)
				n.rod(p-Vector3.UP*.142,p,.08,LAMP if i%2 else LIGHT,6,.044)
				last=p
	g.deploy(layer,scene.solid,false)
	n.deploy(layer,scene.neon,false)
