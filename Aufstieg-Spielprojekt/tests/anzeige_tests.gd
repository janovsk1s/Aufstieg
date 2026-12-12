extends SceneTree

## Count bars in the rendered image, independently of the values shown
## in the settings menu. The top strip is a CanvasItem, the rest a 3D quad.
class Screen:
	extends "res://anzeige.gd"
	func fullscreen():return true

class Host:
	extends Node
	var s={}
	var auto=true
	var screen="probe"
	var back=TextureRect.new()

var failures=0

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	call_deferred("exercise")

func check(ok,text):
	if not ok:
		failures+=1
		print("FEHLER   ",text)

func edges(img,y):
	var on=img.get_pixel(0,y).r>.55
	var n=0
	for x in range(1,img.get_width()):
		var next=img.get_pixel(x,y).r>.55
		n+=int(next!=on)
		on=next
	return n

func exercise():
	root.borderless=true
	root.size=Vector2i(3840,2160)
	var host=Host.new()
	root.add_child(host)
	host.add_child(host.back)
	var d=Screen.new()
	d.setup(host)
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.
	camera.position.z=3.
	host.add_child(camera)
	var bars=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(4,3)
	bars.mesh=quad
	var material=ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code="""shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
void fragment() {
	ALBEDO = vec3(mod(floor(FRAGCOORD.x / 4.0), 2.0));
}"""
	bars.material_override=material
	host.add_child(bars)
	var ui=ColorRect.new()
	ui.size=Vector2(1600,200)
	var plate=ShaderMaterial.new()
	plate.shader=Shader.new()
	plate.shader.code="""shader_type canvas_item;
void fragment() {
	COLOR = vec4(vec3(mod(floor(FRAGCOORD.x / 4.0), 2.0)), 1.0);
}"""
	ui.material=plate
	host.add_child(ui)
	for limit in [0,1440,1080,900,720,2160]:
		d.cfg.limit=limit
		d.refresh()
		await process_frame
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		check(image.get_size()==Vector2i(3840,2160),"Native Ausgabe")
		if image.get_height()<2160:break
		var hud=edges(image,143)
		var world=edges(image,1711)
		var expect=(d.pixels(limit).x if limit else 3840)/4-1
		check(hud==959 and absi(world-expect)<=1,"Kanten bei "+str(limit)+"p")
		print("PIXEL   ",image.get_size(),"   ",limit,"p   UI ",hud,"   3D ",world,"   erwartet ",expect)
	print("ANZEIGE    ",failures," Fehler")
	quit(1 if failures>0 else 0)
