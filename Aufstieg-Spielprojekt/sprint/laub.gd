extends RefCounted

## Each canopy is a spiral of leaf sprays around the ends of the woody
## branches. All the trees of a city block draw in a single mesh.
const Geo=preload("res://sprint/geo.gd")
var batch
var material:ShaderMaterial

func crown(center:Vector3,radius:float,hue:Color,rng:RandomNumberGenerator):
	if batch==null:
		batch=Geo.new()
		batch.uvs=true
	var angle:=rng.randf_range(.0,TAU)
	var tint:=hue.lerp(Color("428561"),.19)
	for i in 34:
		angle+=2.399963
		var h:=float(i)/33.
		var dir:=Vector3(cos(angle),0.,sin(angle))
		var across:=Vector3(-dir.z,0.,dir.x)
		var heading:=(dir*(1.13-h*.71)+Vector3.UP*(h*1.65-.57)).normalized()
		var base:=center+Vector3.UP*(h-.55)*radius*.84-dir*radius*.21
		var length:=rng.randf_range(1.11,1.58)*radius
		var tip:=base+heading*length
		var fan:=across.rotated(heading,rng.randf_range(-1.27,1.27))*length*.37
		var colour:=tint.lerp(Color("cfdd72"),h*.27).darkened(rng.randf_range(.0,.21)+.21*(1.-h))
		batch.quad(base-fan,tip-fan,tip+fan,base+fan,colour,Vector2(.287,.469),Vector2(.996,.011))

func finish(part:Node3D):
	if batch==null:return
	if material==null:
		material=ShaderMaterial.new()
		material.shader=preload("res://sprint/laub.gdshader")
		material.set_shader_parameter("leaf",preload("res://art/surface/jacaranda_tree_leaves_alpha_1k.jpg"))
		material.set_shader_parameter("veins",preload("res://art/surface/jacaranda_tree_leaves_diff_1k.jpg"))
	batch.deploy(part,material,false)
	batch=null
