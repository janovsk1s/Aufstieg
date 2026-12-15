extends RefCounted

## Shared resources. Texture colour is measured relative to each scan. Normals
## and roughness are data, and all of the maps use imported mip chains.
const COAT=preload("res://sprint/keramik.gdshader")
const RUNWAY=preload("res://sprint/bahn.gdshader")
const GLOVE=preload("res://sprint/textil.gdshader")
const STEEL=preload("res://art/surface/blue_metal_plate_rough_1k.jpg")
const STEEL_N=preload("res://art/surface/blue_metal_plate_nor_gl_1k.jpg")

static func road(accent:Color) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=RUNWAY
	mat.set_shader_parameter("stone",preload("res://art/surface/clean_asphalt_diff_2k.jpg"))
	mat.set_shader_parameter("stone_n",preload("res://art/surface/clean_asphalt_nor_gl_2k.jpg"))
	mat.set_shader_parameter("stone_r",preload("res://art/surface/clean_asphalt_rough_1k.jpg"))
	mat.set_shader_parameter("scuff",STEEL)
	mat.set_shader_parameter("side_color",accent)
	return mat

static func enamel() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=COAT
	mat.set_shader_parameter("alloy",STEEL)
	mat.set_shader_parameter("alloy_n",STEEL_N)
	mat.set_shader_parameter("stone",preload("res://art/surface/concrete_wall_009_diff_1k.jpg"))
	mat.set_shader_parameter("stone_n",preload("res://art/surface/concrete_wall_009_nor_gl_1k.jpg"))
	return mat

static func textile() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=GLOVE
	mat.set_shader_parameter("weave",preload("res://art/surface/cotton_jersey_diff_1k.jpg"))
	mat.set_shader_parameter("weave_n",preload("res://art/surface/cotton_jersey_nor_gl_1k.jpg"))
	mat.set_shader_parameter("grip",preload("res://art/surface/leather_white_diff_1k.jpg"))
	mat.set_shader_parameter("grip_n",preload("res://art/surface/leather_white_nor_gl_1k.jpg"))
	return mat
