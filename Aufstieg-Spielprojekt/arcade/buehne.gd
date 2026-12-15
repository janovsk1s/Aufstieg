extends Node3D
## Shared lighting rig for the four games. A matte at the horizon backs
## the modeled flight target, news press, radio and market stall.
const GEO=preload("res://sprint/geo.gd")
const Finish=preload("res://art/surface/finish.gd")
const FONT=preload("res://art/fonts/BarlowCondensed-BlackItalic.ttf")
const INK=Color("111622")
const GUNMETAL=Color("334159")
const SHELL=Color("edeee4")
const ORANGE=Color("fb4816")
const GREEN=Color("d4ff09")
const BLUE=Color("1646e5")
const CYAN=Color("60eeff")
var cam:Camera3D
var sunlight:DirectionalLight3D
var env:Environment
var solid:ShaderMaterial
var neon:StandardMaterial3D
var back:MeshInstance3D
var prop:Node3D
var kind=""
var anim=0.
var actor
var g
var backdrop_mat:StandardMaterial3D

func setup(game):
	g=game
	solid=Finish.enamel()
	solid.set_shader_parameter("equipment",1.)
	solid.set_shader_parameter("grit",1.3)
	solid.set_shader_parameter("fill",.092)
	neon=StandardMaterial3D.new()
	neon.vertex_color_use_as_albedo=true
	neon.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	cam=Camera3D.new()
	add_child(cam)
	cam.fov=65.
	cam.far=1800.
	cam.near=.042
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=INK
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cbdeff")
	env.ambient_light_energy=.39
	env.adjustment_enabled=true
	env.adjustment_saturation=1.09
	env.adjustment_contrast=1.055
	cam.environment=env
	sunlight=DirectionalLight3D.new()
	sunlight.rotation_degrees=Vector3(-36.,-40.,-5.)
	sunlight.light_color=Color("ffdcad")
	sunlight.light_energy=.94
	sunlight.shadow_enabled=true
	sunlight.directional_shadow_max_distance=72.
	sunlight.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sunlight.directional_shadow_split_1=.14
	sunlight.shadow_normal_bias=.86
	sunlight.shadow_bias=.046
	sunlight.shadow_opacity=.82
	add_child(sunlight)
	backdrop_mat=StandardMaterial3D.new()
	backdrop_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	backdrop_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	back=MeshInstance3D.new()
	var frame:=QuadMesh.new()
	frame.size=Vector2(1.,.5625)
	frame.material=backdrop_mat
	back.mesh=frame
	back.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)
	back.position=Vector3(0,0,-1030.)
	back.scale=Vector3.ONE*3160.

func enter(code,controller):
	cam.environment=env
	cam.current=true
	visible=true
	if kind==code and actor==controller:return
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
	for n in cam.get_children():
		n.hide()
		n.queue_free()
	prop=Node3D.new()
	add_child(prop)
	kind=code
	actor=controller
	anim=.0
	cam.transform=Transform3D.IDENTITY
	cam.fov=65.
	back.position=Vector3(0,0,-1030.)
	back.scale=Vector3.ONE*2530.
	back.visible=true
	backdrop_mat.albedo_texture=g.art[kind]
	backdrop_mat.albedo_color=Color.WHITE
	sunlight.rotation_degrees=Vector3(-36.,-40.,-5.)
	sunlight.light_color=Color("ffdcad")
	sunlight.light_energy=.94
	env.ambient_light_color=Color("cbdeff")
	env.ambient_light_energy=.39
	env.adjustment_contrast=1.055
	actor.build(self)

func leave():
	hide()
	cam.environment=null

func tick(dt):
	anim+=dt if g.moving else 0.
	actor.animate_scene(self,dt)

func text3d(parent,caption,pos,height,col,turn=Basis.IDENTITY):
	var l:=Label3D.new()
	l.text=caption
	l.font=FONT
	l.font_size=104
	l.pixel_size=height/75.
	l.modulate=col
	l.outline_size=0
	l.shaded=false
	l.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.double_sided=false
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.transform=Transform3D(turn,pos)
	parent.add_child(l)
	return l

## One local unit in this fixture equals one logical UI pixel on its reference
## plane. That keeps the clickable type aligned with the machine at any size.
func fixture(x:float,y:float,depth:=4.) -> Node3D:
	var base:=Node3D.new()
	prop.add_child(base)
	var unit:=2.*depth*tan(deg_to_rad(cam.fov*.5))/900.
	base.position=Vector3((x-800.)*unit,(450.-y)*unit,-depth)
	base.scale=Vector3.ONE*unit
	return base
