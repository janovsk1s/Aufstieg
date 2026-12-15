extends Node3D

## Wien, 2091. The city is authored in metres. Only the small interactive pieces
## move at runtime. Cranes, railings and the facades share batched block meshes.
const Geo=preload("res://sprint/geo.gd")
const Parts=preload("res://sprint/parts.gd")
const Track=preload("res://sprint/kurs.gd")
const SkyFX=preload("res://sprint/himmel.gdshader")
const Finish=preload("res://art/surface/finish.gd")
const BLACK=Color("141c2b")
const STEEL=Color("414e60")
const BONE=Color("eeeede")
const WHITE=Color("fffdf2")
const BLUE=Color("1546e1")
const ORANGE=Color("ff5016")
const RED=Color("ed2827")
const LIME=Color("d0ff00")
const GLASS=Color("21436b")
const TEAL=Color("2cc9c1")
const ICE=Color("9cbed4")
const FONT=preload("res://art/fonts/BarlowCondensed-Bold.ttf")
const SPORT=preload("res://art/fonts/BarlowCondensed-BlackItalic.ttf")
var language
var cam:Camera3D
var sunlight:DirectionalLight3D
var skylight:DirectionalLight3D
var env:Environment
var sky_mat:ShaderMaterial
var solid:ShaderMaterial
var signals:ShaderMaterial
var paving:={}
var glass:StandardMaterial3D
var windows_mat:ShaderMaterial
var district=preload("res://sprint/viertel.gd").new()
var foliage=preload("res://sprint/laub.gd").new()
var neon:StandardMaterial3D
var backdrop:StandardMaterial3D
var rng:=RandomNumberGenerator.new()
var leaf_rng:=RandomNumberGenerator.new()
var trains:=[]
var rotors:=[]
var spinners:=[]
var wind_turbines:=[]
var ballons:=[]
var route_root:Node3D
var pieces:=[]
var gates:=[]
var gate_nodes:=[]
var cell_mesh:ArrayMesh
var obstacle_meshes:={}
var day_mode:=0
var city_time:=0.
var city_blocks:=[]
# Road, signals, gates and scenery have separate roots. A landscape
# switch changes only the surroundings, including during an Endless loop.
var landscape=preload("res://sprint/landschaft.gd").new()
var season=preload("res://sprint/jahreszeit.gd").new()
var skyline_root:Node3D
var looping=false
var sprint_finish:Node3D
var sprint_skyline:MeshInstance3D
var finish_signs=[]
var finish_banner
var extended_route:=false
var current_pos:=0.
var runner
var fox=preload("res://sprint/fuchs.gd").new()
var world_built_ms:=0

func make_materials():
	solid=Finish.enamel()
	signals=solid.duplicate()
	signals.set_shader_parameter("equipment",1.)
	signals.set_shader_parameter("safety_paint",1.)
	signals.set_shader_parameter("fill",.18)
	for color in Track.ACCENT:
		paving[color]=Finish.road(color)
	windows_mat=ShaderMaterial.new()
	windows_mat.shader=preload("res://sprint/fenster.gdshader")
	district.setup(self)
	glass=StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo=true
	glass.roughness=.21
	glass.metallic=.23
	glass.metallic_specular=.32
	neon=StandardMaterial3D.new()
	neon.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	neon.vertex_color_use_as_albedo=true
	backdrop=StandardMaterial3D.new()
	backdrop.vertex_color_use_as_albedo=true
	backdrop.roughness=.97

func setup():
	if cam:return
	make_materials()
	cam=Camera3D.new()
	cam.fov=71
	cam.near=.045
	cam.far=900.
	add_child(cam)
	cam.current=true
	var sky:=Sky.new()
	sky_mat=ShaderMaterial.new()
	sky_mat.shader=SkyFX
	sky.sky_material=sky_mat
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b1ccf6")
	env.ambient_light_energy=.62
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_light_color=Color("ccdfed")
	env.fog_density=.0029
	env.fog_sky_affect=.0
	env.adjustment_enabled=true
	env.adjustment_saturation=1.02
	env.adjustment_contrast=1.045
	env.glow_enabled=true
	env.glow_hdr_threshold=.83
	env.glow_hdr_scale=1.24
	env.glow_intensity=.24
	env.fog_aerial_perspective=.18
	env.fog_sun_scatter=.0
	cam.environment=env
	sunlight=DirectionalLight3D.new()
	sunlight.light_color=Color("fff4db")
	sunlight.light_energy=1.12
	sunlight.rotation_degrees=Vector3(-49,-39,0)
	sunlight.shadow_enabled=true
	sunlight.directional_shadow_max_distance=116.
	sunlight.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sunlight.directional_shadow_split_1=.09
	sunlight.directional_shadow_split_2=.27
	sunlight.directional_shadow_split_3=.58
	sunlight.directional_shadow_blend_splits=true
	sunlight.shadow_bias=.055
	sunlight.shadow_normal_bias=.85
	sunlight.shadow_opacity=.85
	sunlight.light_angular_distance=.42
	add_child(sunlight)
	# Diffuse bounce from the open sky keeps painted signals legible
	# in the bridge shadow without another shadow map.
	skylight=DirectionalLight3D.new()
	skylight.rotation_degrees=Vector3(-36.,-29.,0.)
	skylight.light_specular=.14
	skylight.light_energy=.34
	add_child(skylight)
	route_root=Node3D.new()
	add_child(route_root)
	create_items()
	add_child(fox)
	fox.setup(self)
	runner=preload("res://sprint/kuriere.gd").new()
	cam.add_child(runner)
	runner.equip(0,solid,neon)
	look(0.,0.,1.68)

## Set lighting only at the start of a run. Reuse city and shadow resources.
func light_mode(index:int):
	day_mode=index
	env.fog_density=[.00214,.00268,.00252][index]
	env.adjustment_saturation=1.02
	sky_mat.set_shader_parameter("eclipse",0.)
	sky_mat.set_shader_parameter("solar_axis",Vector3(.26,.285,-1.))
	var tone=[
		["063973","ffebc5","e1f2ff","ff641e","b3d4ff","ffe1b3","88b5d5",.49,.78,.036],
		["372b76","ffb675","ff8361","fffbb1","b3aeed","ffb486","e1a49d",.46,.86,.045],
		["070e2f","5279a9","2e5387","c7fbff","7c9dde","94ccff","2c477f",.42,.51,.061]
	][index]
	for i in 4:
		sky_mat.set_shader_parameter(["zenith","horizon","cumulus","disc"][i],Color(tone[i]))
	env.ambient_light_color=Color(tone[4])
	sunlight.light_color=Color(tone[5])
	env.fog_light_color=Color(tone[6])
	env.ambient_light_energy=tone[7]
	sunlight.light_energy=tone[8]
	solid.set_shader_parameter("fill",tone[9])
	sunlight.rotation_degrees=Vector3([-32.,-21.,-41.][index],[148.,145.,-65.][index],0)
	surface_light(tone,[.28,.47,.86][index],[.0,.22,.85][index])

func surface_light(tone:Array,damp:float,night:float):
	landscape.light(self,tone,night)
	sky_mat.set_shader_parameter("night",night)
	skylight.light_color=Color("bddbff").lerp(Color(tone[4]),.54)
	skylight.light_energy=lerpf(.36,.14,night)
	env.glow_intensity=lerpf(.24,.48,night)
	for mat in [solid,signals,district.prints]:
		mat.set_shader_parameter("bounce",Color(tone[6]))
		mat.set_shader_parameter("night",night)
	if runner and runner.fabric:runner.fabric.set_shader_parameter("bounce",Color(tone[6]))
	for mat in paving.values()+[windows_mat]:
		mat.set_shader_parameter("haze",Color(tone[1]))
		mat.set_shader_parameter("sky",Color(tone[0]))
		mat.set_shader_parameter("sun",Color(tone[3]))
		mat.set_shader_parameter("solar_axis",sky_mat.get_shader_parameter("solar_axis"))
		mat.set_shader_parameter("night",night)
		if mat!=windows_mat:
			mat.set_shader_parameter("wetness",damp)
			mat.set_shader_parameter("region",landscape.index)

func build_block(i:int):
	var start:=Time.get_ticks_msec()
	if i==0:
		setup()
		rng.seed=18002091
		leaf_rng.seed=2724
		skyline_root=landscape.city_group(self)
		skyline()
	var part:=Node3D.new()
	part.name="Wien_%02d"%i
	add_child(part)
	city_blocks.append(part)
	road(part,i)
	architecture(landscape.city_group(part),i)
	if i<Track.STAGES:
		make_gate(part,i)
	else:
		sprint_finish=Node3D.new()
		part.add_child(sprint_finish)
		finish_hall(sprint_finish)
	world_built_ms+=Time.get_ticks_msec()-start

func set_range(distance:float):
	current_pos=distance
	for i in city_blocks.size():
		var rel:=Track.LENGTH*i-distance
		# Reuse distant sectors beyond the last bend while keeping all
		# geometry around the camera close to the origin.
		if i>=6 and i<=8:
			var ahead=looping and distance>Track.LOOP_END-458.
			if ahead:rel+=Track.LOOP_SPAN
			var z:float=-Track.LOOP_SPAN if ahead else 0.
			if city_blocks[i].position.z!=z:city_blocks[i].position.z=z
		city_blocks[i].visible=(i<6 or extended_route) and rel<425. and rel>-Track.LENGTH-61.

func look(d:float,x:float,h:float,tilt:=0.,pitch:=-.064,yaw:=0.,field:=71.):
	if not cam:return
	var aim:=Track.pos(d+7.0,x*.98,h)-Track.pos(d-2.,x,h)
	cam.global_transform=Transform3D(Basis.looking_at(aim,Vector3.UP)*Basis.from_euler(Vector3(pitch,yaw,tilt)),Track.pos(d,x,h))
	cam.fov=field
	set_range(d)

# Sign meshes are reused when switching modes. Keep the original label
# so changing language does not require rebuilding any geometry.
func write_sign(label:Label3D,source:String):
	label.set_meta("sign_source",source)
	label.text=language.text(source) if language else source

func refresh_signs():
	for label in find_children("*","Label3D",true,false):
		if label.has_meta("sign_source"):write_sign(label,label.get_meta("sign_source"))

func lettering(parent:Node3D,caption:String,at:Vector3,height:float,col:Color,rot:=Basis.IDENTITY,bold:=false):
	var text:=Label3D.new()
	write_sign(text,caption)
	text.font=SPORT if bold else FONT
	text.font_size=112
	text.pixel_size=height/79.0
	text.outline_size=0
	text.modulate=col
	text.shaded=false
	text.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
	text.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	text.double_sided=false
	text.transform=Transform3D(rot,at)
	text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(text)
	return text

func road(part:Node3D,i:int,color_index:=-1):
	var deck:=Geo.new()
	deck.uvs=true
	var trim:=Geo.new()
	var glows:=Geo.new()
	var start:=int(i*Track.LENGTH)
	var end:=int(start+Track.LENGTH)
	if i==0:start=-36
	var accent:Color=Track.ACCENT[i if color_index<0 else color_index]
	for d in range(start,end,3):
		var a:=Track.center(d)
		var b:=Track.center(d+3.)
		var x1:=Track.basis(d).x
		var x2:=Track.basis(d+3.).x
		deck.quad(a-x1*6.,a+x1*6.,b+x2*6.,b-x2*6.,WHITE,Vector2(-6.,d),Vector2(6.,d+3.))
		trim.beam(a+Vector3.DOWN*.86,b+Vector3.DOWN*.86,11.9,1.58,STEEL)
		for side in [-1,1]:
			var p:Vector3=a+x1*side*6.
			var q:Vector3=b+x2*side*6.
			trim.beam(p-Vector3.UP*.15,q-Vector3.UP*.15,.35,.76,BONE)
			trim.beam(p+Vector3.UP*.165,q+Vector3.UP*.165,.355,.105,BLACK)
			trim.beam(p+Vector3.UP*.52,q+Vector3.UP*.52,.085,.09,STEEL)
			trim.beam(p+Vector3.UP*.91,q+Vector3.UP*.91,.15,.13,WHITE if d%12!=0 else accent)
			trim.box(p+Vector3.UP*.46,Vector3(.125,.99,.14),BLACK)
			if d%6==0:
				glows.beam(p-x1*side*.108+Vector3.UP*.86,p.lerp(q,.49)-x1*side*.108+Vector3.UP*.86,.062,.105,LIME)
			if d%24==0 and d<end-17:
				rail_light(trim,glows,p,Track.basis(d),side,accent)
		if d%24==0:
			trim.rod(a-Vector3.UP*42.,a-Vector3.UP*1.,1.8,BONE,10,2.45)
			trim.rod(a-Vector3.UP*6.,a-Vector3.UP*3.2,2.58,accent,10)
		if d%48==0 and d<end-27:
			lamps(trim,glows,d,(-1 if d%96==0 else 1))
	deck.deploy(part,paving[accent])
	trim.deploy(part,solid)
	glows.deploy(part,neon,false)

func rail_light(g,l,p:Vector3,b:Basis,side:int,accent:Color):
	# Flush access hatch facing the track, three retroreflectors facing
	# the runner. Everything shares the rail's two material batches.
	var inside:Vector3=-b.x*side
	g.plate(p+b.y*1.25,Vector3(.46,2.52,.47),.098,accent,b)
	g.box(p+b.y*.2,Vector3(.51,.39,.56),BLACK,b)
	g.box(p+b.y*.42,Vector3(.48,.054,.51),STEEL,b)
	g.box(p+b.y*2.41,Vector3(.49,.19,.52),BLACK,b)
	l.box(p+b.y*2.55,Vector3(.45,.1,.464),WHITE,b)
	g.box(p+b.y*2.63,Vector3(.48,.074,.50),STEEL,b)
	var hatch:=p+inside*.233+b.y*1.66
	g.box(hatch,Vector3(.037,1.22,.342),BLACK,b)
	g.box(hatch+inside*.021,Vector3(.025,1.1,.28),accent.darkened(.29),b)
	g.box(hatch+inside*.037-b.z*.084,Vector3(.021,.936,.034),STEEL,b)
	for k in 3:
		g.box(p+b.y*(1.56+k*.18)+b.z*.244,Vector3(.35,.071,.036),WHITE,b)
		g.box(hatch+inside*.042+b.z*.041+b.y*(.207+k*.108),Vector3(.022,.048,.118),BLACK,b)
	g.box(hatch+inside*.041-b.y*.37,Vector3(.023,.085,.194),BONE,b)

func lamps(g,l,d:float,side:int):
	var p:=Track.pos(d,6.45*side,-.58)
	var b:=Track.basis(d)
	var peak:=p+Vector3.UP*6.86
	var corner:=peak-b.x*1.43*side+Vector3.UP*1.12
	var end:=corner-b.x*1.92*side
	g.beam(p,peak,.195,.235,BLACK)
	g.beam(peak,corner,.245,.21,BLACK)
	g.beam(corner,end,.26,.21,BLACK)
	l.beam(corner-Vector3.UP*.12,end-Vector3.UP*.12,.147,.05,WHITE)
	g.beam(p+Vector3.UP*.5,p+Vector3.UP*2.91,.37,.31,ORANGE)
	g.box(peak+Vector3.UP*.38,Vector3(.47,.35,.4),BONE,b)

func skyline():
	var g:=Geo.new()
	var far:=Geo.new()
	var panes:=Geo.new()
	var horizon:=Geo.new()
	var river:=Geo.new()
	river.box(Vector3(0,-31,-540),Vector3(3100,1.3,3000),Color("2a95b5"))
	for side in [-1,1]:
		g.box(Vector3(side*85,-33,-600),Vector3(93,20,1610),Color("8996a9"))
		for j in 128:
			var center:=Vector3(side*rng.randf_range(89.,235.),-3.,rng.randf_range(-1510.,115.))
			var w:=rng.randf_range(8.,28.)
			var height:=rng.randf_range(15.,102.)
			var z:=rng.randf_range(10.,32.)
			var color:Color=[Color("90a5b2"),Color("cfdadd"),Color("556783"),Color("778799"),Color("bad3e6")][rng.randi()%5]
			panes.box(center+Vector3.UP*(height-32.)*.5,Vector3(w,height+32.,z),color)
			for k in range(0,int(height),4):
				far.box(center+Vector3.UP*k,Vector3(w+.4,.77,z+.4),ICE if j%2==0 else STEEL)
			if j%2==0:
				far.box(center+Vector3.UP*height,Vector3(w*.67,5.,z*.48),STEEL)
				far.rod(center+Vector3.UP*height,center+Vector3.UP*(height+13.),.17,BLACK,6)
		for j in 29:
			var base:=Vector3(side*rng.randf_range(28.,78.),-15,rng.randf_range(-1420.,-1250.))
			var w:=rng.randf_range(9.,19.)
			var height:=rng.randf_range(26.,135.)
			horizon.box(base+Vector3.UP*(height*.5),Vector3(w,height,26.),ICE)
			horizon.box(base+Vector3.UP*height,Vector3(w*.8,4,19.),STEEL)
		for j in 22:
			var a:=Vector3(side*385,-40,-120.*j+460.)
			far.rod(a,a+Vector3(21,110+rng.randf()*64.,30.),150.,Color("496693"),7,4.)
	g.deploy(skyline_root,solid,false)
	far.deploy(skyline_root,backdrop,false)
	panes.deploy(skyline_root,windows_mat,false)
	# These distant silhouettes close the sprint skyline. FLUX runs through it.
	sprint_skyline=horizon.deploy(skyline_root,backdrop,false)
	river.deploy(skyline_root,glass,false)
	donauturm(Vector3(-40,-31,-166),1.0)
	donauturm(Vector3(56,-31,-918),1.31)
	wheel(Vector3(46,-6,-355),33.5)
	wheel(Vector3(-51,4,-1175),47.)
	metro(Vector3(0,11,-93),.27)
	metro(Vector3(0,17,-483),-.20)
	metro(Vector3(0,20,-784),.13)
	metro(Vector3(0,21,-961),-.32)
	metro(Vector3(0,33,-1154),.15)

func donauturm(p:Vector3,s:float):
	var g:=Geo.new()
	var n:=Geo.new()
	for layer in [
		[0.,98.,4.7,1.7,BONE],[96.,100.,1.9,8.2,STEEL],[99.,100.1,8.7,8.7,WHITE],
		[100.1,103.6,7.27,7.7,GLASS],[103.6,104.6,8.6,8.6,WHITE],
		[104.6,105.1,8.6,8.6,RED],[105.1,111.,3.2,3.8,STEEL],[110.,111.,6.9,6.9,WHITE],
		[111.,114.,6.9,6.9,GLASS],[114.,115.,6.9,6.4,BONE],[115.,120.,3.6,2.,STEEL],
		[120.,123.,2.1,1.25,WHITE],[123.,157.,.8,.12,RED]
	]:
		g.rod(p+Vector3.UP*layer[0]*s,p+Vector3.UP*layer[1]*s,layer[2]*s,layer[4],32,layer[3]*s)
	for j in 5:
		var y:=124.+6.*j
		g.rod(p+Vector3.UP*y*s,p+Vector3.UP*(y+3)*s,(.86-.12*j)*s,WHITE,8,(.82-.12*j)*s)
	for i in 28:
		var v:=Vector3(cos(i*TAU/28),0,sin(i*TAU/28))
		g.rod(p+(100.*Vector3.UP+v*7.26)*s,p+(Vector3.UP*104.+v*7.76)*s,.10*s,BLACK,5)
		n.rod(p+(101.5*Vector3.UP+v*7.5)*s,p+(Vector3.UP*103.25+v*7.72)*s,.06*s,TEAL,5)
	n.rod(p+Vector3.UP*157.*s,p+Vector3.UP*158.*s,.51*s,RED,6)
	g.deploy(skyline_root,solid,false)
	n.deploy(skyline_root,neon,false)

func wheel(p:Vector3,r:float):
	var frame:=Geo.new()
	var spin:=Node3D.new()
	skyline_root.add_child(spin)
	spin.position=p
	var face:=Node3D.new()
	spin.add_child(face)
	var disk:=Geo.new()
	var bulbs:=Geo.new()
	var across:=Vector3.RIGHT
	var up:=Vector3.UP
	var depth:=Vector3.BACK
	for h in [-1,1]:
		for side in [-1,1]:
			var foot:Vector3=p+across*r*.72*h+depth*side*6.0-up*(p.y+28.)
			frame.beam(foot,p+depth*side*3.4,1.02,1.31,BONE)
			frame.beam(foot+Vector3.RIGHT*1.98*h,p+depth*side*3.4,.51,.51,STEEL)
		disk.hoop(depth*h*1.6,across,up,r,.62,.48,RED,60)
		disk.hoop(depth*h*1.6,across,up,r-2.,.30,.3,WHITE,60)
		bulbs.hoop(depth*h*1.7,across,up,r+.04,.125,.51,Color("ffc86d"),60)
		var prev:=Vector3.ZERO
		for i in 60:
			var radial:=Vector3(cos(TAU*i/60.),sin(TAU*i/60.),0.)
			var pt:Vector3=depth*h*1.6+radial*(r-(0 if i%2 else 1.9))
			disk.beam(depth*h*3.,pt,.125,.13,BONE)
			if i>0:disk.beam(prev,pt,.21,.23,RED)
			prev=pt
	frame.rod(p-depth*4.,p+depth*4.,2.,RED,18)
	frame.rod(p-depth*4.25,p+depth*4.25,1.5,WHITE,18)
	var cabins:=[]
	var pod:=Geo.new()
	pod.plate(Vector3(0,-.8,0),Vector3(4.,2.5,3.),.4,RED)
	pod.box(Vector3(0,-.42,0),Vector3(3.62,.92,3.12),GLASS)
	pod.box(Vector3(0,.37,0),Vector3(4.1,.29,3.38),BONE)
	var cabin=pod.mesh(solid)
	for i in 15:
		var v:=Vector3(cos(TAU*i/15.),sin(TAU*i/15.),0.)
		var n:=MeshInstance3D.new()
		n.mesh=cabin
		n.position=v*r
		face.add_child(n)
		cabins.append(n)
	frame.deploy(skyline_root,solid,false)
	disk.deploy(face,solid,false)
	bulbs.deploy(face,neon,false)
	rotors.append([face,cabins])

func metro(p:Vector3,angle:float):
	var bridge:=Node3D.new()
	skyline_root.add_child(bridge)
	bridge.transform=Transform3D(Basis(Vector3.UP,angle),p)
	var g:=Geo.new()
	g.box(Vector3.ZERO,Vector3(420,1.85,5.7),BONE)
	g.box(Vector3(0,-.44,0),Vector3(420,.38,5.87),BLUE)
	g.box(Vector3(0,.95,0),Vector3(420,.43,4.9),BLACK)
	for k in range(-5,6):
		var x:=float(k*34)+18.
		g.box(Vector3(x,-28,0),Vector3(2.91,53,4.2),BONE)
		for side in [-1,1]:
			g.beam(Vector3(x,-6,0),Vector3(x+7.*side,-.84,0),1.5,3.91,BONE,Vector3.BACK)
	for k in range(-48,49):
		g.box(Vector3(k*4.,1.,2.75),Vector3(.24,.57,.53),BLACK)
	# Cable trays below the platform edge, including the return side.
	for side in [-1,1]:
		g.box(Vector3(0,.66,side*2.89),Vector3(420,.116,.16),STEEL)
		g.box(Vector3(0,.53,side*2.90),Vector3(420,.052,.09),BLACK)
	g.deploy(bridge,solid)
	var car:=Geo.new()
	var lighting:=Geo.new()
	for j in 4:
		var x:=(float(j)-1.5)*14.
		if j>0:
			car.box(Vector3(x-7.,1.61,0),Vector3(.94,2.59,2.78),BLACK)
			for rib in [-1,1]:
				car.box(Vector3(x-7.+rib*.08,1.61,0),Vector3(.073,2.72,2.89),STEEL)
		car.plate(Vector3(x,1.7,0),Vector3(13.71,3.13,3.52),.61,RED)
		car.plate(Vector3(x,1.73,0),Vector3(13.74,2.4,3.58),.48,BONE)
		car.plate(Vector3(x,1.94,0),Vector3(13.77,1.38,3.61),.38,BLACK)
		car.box(Vector3(x,.23,0),Vector3(12.58,.36,3.58),BLACK)
		car.box(Vector3(x,3.28,0),Vector3(9.2,.37,2.41),STEEL)
		car.box(Vector3(x,3.46,0),Vector3(8.76,.11,2.52),BONE)
		# The door wells and the window band are separate, so the seals
		# stay continuous across the red and ivory livery.
		for k in 5:
			var dx:=x+(k-2.)*1.45
			car.plate(Vector3(dx,1.96,0),Vector3(1.34,1.12,3.66),.091,GLASS)
			car.box(Vector3(dx,2.295,0),Vector3(1.31,.335,3.682),Color("496581"))
			car.box(Vector3(dx,1.58,0),Vector3(1.31,.165,3.68),Color("162b47"))
			car.box(Vector3(dx+.277,1.96,0),Vector3(.053,1.12,3.69),STEEL)
			lighting.box(Vector3(dx,2.47,0),Vector3(1.21,.059,3.706),Color("ffd68e") if (k+j)%3 else Color("b8e4ff"))
		for side in [-1,1]:
			var door:float=x+side*4.54
			car.plate(Vector3(door,1.58,0),Vector3(1.74,2.73,3.712),.12,BLACK)
			car.plate(Vector3(door,1.58,0),Vector3(1.62,2.6,3.747),.09,RED)
			car.box(Vector3(door,1.58,0),Vector3(.059,2.6,3.768),BLACK)
			for leaf in [-1,1]:
				car.plate(Vector3(door+leaf*.36,1.92,0),Vector3(.5,1.24,3.793),.09,GLASS)
			car.plate(Vector3(x+side*6.02,1.96,0),Vector3(.97,1.12,3.66),.144,GLASS)
			car.box(Vector3(door,.36,0),Vector3(1.63,.085,3.79),STEEL)
			for rib in 5:
				car.box(Vector3(x+side*(2.64+rib*.27),3.347,0),Vector3(.118,.132,2.47),BLACK)
	var train:=Node3D.new()
	bridge.add_child(train)
	car.deploy(train,solid)
	lighting.deploy(train,neon,false)
	trains.append([train,angle>0.,rng.randf()*181.])

func architecture(part:Node3D,i:int):
	var g:=Geo.new()
	var windows:=Geo.new()
	var lights:=Geo.new()
	var seg:=Track.LENGTH*i
	# Different silhouettes on each side keep sightlines across the water.
	for side in [-1,1]:
		for j in 7:
			var d:=seg+float(j)*31.+8.
			var at:=Track.center(d)
			var col:Color=Track.ACCENT[(i+int(j/3))%5]
			var off:=rng.randf_range(31.,53.)
			var height:=rng.randf_range(16.,71.)
			if (i==1 and side==1) or (i==0 and side==-1) or (i==4 and side==-1):
				height*=.38
			if i==5:height*=.73
			if i==2 and j<4:height*=.57
			var ground:=Vector3(at.x+off*side,-21.,-d)
			if j%3!=1:
				highrise(g,windows,lights,ground,Vector3(16+rng.randf()*11.,height,26.),col,j+i*3)
			else:
				rounded_block(g,windows,lights,ground,height+7.,col)
			var tall:=Vector3(at.x+side*rng.randf_range(57.,87.),-30.,-d-20.)
			highrise(g,windows,lights,tall,Vector3(22.,rng.randf_range(44.,106.),22.),col,j+i*7)
		for j in 4:
			var d=seg+26.+j*48.
			var at:=Track.center(d)
			var loc:=at+Vector3(14.55*side,-7.3,-4.)
			if (j+i)%2==0 and i<5:
				terrace(g,windows,lights,loc,side,i)
			else:
				pipes(g,lights,loc,side,Track.ACCENT[i])
			if (i*3+j)%3==0 and not (i==0 and j==0 and side==1):
				banner(part,g,lights,d,side,i)
	if i==2:
		station(part,g,lights,i)
	if i==1 or i==3 or i==0:
		turbine(part,g,Track.center(seg+118.)+Vector3(22. if i==0 else -28.,18.,0))
	if i<5:
		balloon(part,Track.center(seg+151.)+Vector3((-1 if i%2 else 1)*13.2,15,-26.),i)
	district.build(part,i,g,lights)
	foliage.finish(part)
	g.deploy(part,solid)
	windows.deploy(part,windows_mat)
	lights.deploy(part,neon,false)

func highrise(g,w,l,base:Vector3,sz:Vector3,tint:Color,index:int):
	var top:=base+Vector3.UP*sz.y
	var foot:=base+Vector3.UP*sz.y*.5
	var frame:Color=[BONE,Color("bac7cc"),STEEL,WHITE,Color("8099b1")][index%5]
	w.box(foot,sz,GLASS if index%3 else Color("588a9c"))
	var width:float=sz.x*.5
	var depth:float=sz.z*.5
	var level:=3.6 if index%3 else 5.2
	for j in int(sz.y/level):
		var here:=base+Vector3.UP*(j*level+1.)
		g.box(here,Vector3(sz.x+.69,.88 if index%2 else 1.68,sz.z+.76),frame)
		if j%5==1:
			g.box(here+Vector3.UP*.39,Vector3(sz.x+.73,.43,sz.z+.79),tint)
		if j%3==1:
			l.box(here+Vector3.UP*1.43,Vector3(sz.x+.06,.167,sz.z+.09),Color("ffc762") if index%2==0 else Color("8debff"))
		if j%2==0 and index%2==1:
			w.box(here+Vector3.UP*1.86,Vector3(sz.x+.045,1.13,sz.z+.05),Color("536a83"))
	for n in 7:
		var u:float=(float(n)+.32)/6.64
		var size:=.17 if n%3 else .77
		g.box(foot+Vector3(lerpf(-width,width,u),0.,0.),Vector3(size,sz.y,sz.z+.87),frame if n%3==0 else STEEL)
		g.box(foot+Vector3(0.,0.,lerpf(-depth,depth,u)),Vector3(sz.x+.94,sz.y,size),frame if n%3==0 else STEEL)
	if index%3!=1:
		g.box(foot+Vector3(width*.37,0.,depth+.72),Vector3(3.63,sz.y+1.67,1.67),tint)
		for z in 7:
			g.box(top+Vector3(width*.37,-2.-z*.59,depth+1.59),Vector3(2.61,.23,.12),WHITE)
	g.box(top,Vector3(sz.x+1.21,.86,sz.z+1.29),BONE)
	g.box(top+Vector3(1.,1.3,0.),Vector3(sz.x*.58,2.71,sz.z*.69),STEEL)
	for j in (index%4)+1:
		var root:=top+Vector3(j*1.7,1.,2.)
		g.rod(root,root+Vector3.UP*(4.+j*1.72),.16,WHITE,5)
		l.box(root+Vector3.UP*(4.17+j*1.72),Vector3(.31,.38,.31),RED)

func rounded_block(g,w,l,base:Vector3,height:float,tint:Color):
	var top:=base+Vector3.UP*height
	w.rod(base,top,9.35,GLASS,16)
	for layer in int(height/5):
		var h:=base+Vector3.UP*5.*layer
		g.rod(h,h+Vector3.UP*1.41,10.,BONE if layer%4!=3 else tint,16)
		l.rod(h+Vector3.UP*1.41,h+Vector3.UP*1.52,9.91,Color("d4f4ff"),16,-1.,false)
	g.rod(top-Vector3.UP*2.,top,10.3,WHITE,20,11.44)
	g.rod(top,top+Vector3.UP*2.,6.41,BLACK,16)
	for j in 8:
		var v:=Vector3(cos(j*PI/4.),0,sin(j*PI/4.))*9.56
		g.rod(base+v,top+v,.53,tint if j%4 else STEEL,6)

func pipes(g,l,p:Vector3,side:int,tint:Color):
	g.box(p+Vector3.DOWN*10,Vector3(4.,20.,5.),STEEL)
	g.box(p,Vector3(7.7,.67,33.),BONE)
	for j in 3:
		var a:=p+Vector3(j*1.35*side,1.1,-16.)
		var b:=a+Vector3.BACK*32.
		g.rod(a,b,.58,STEEL if j==1 else tint,10)
		for k in 6:
			var u:=a+Vector3.BACK*(2+k*5.)
			g.rod(u,u+Vector3.BACK*.51,.69,BLACK,8)
			l.rod(u,u+Vector3.BACK*.11,.71,WHITE,8)
	for v in [-10,2,10]:
		var root:=p+Vector3(-2.*side,2.,v)
		g.box(root,Vector3(.34,4.,1.4),BONE)
		g.box(root+Vector3(2.*side,1.65,0),Vector3(4.4,.74,1.4),STEEL)

func grove(g,center:Vector3,r:float,hue:Color):
	foliage.crown(center,r,hue,leaf_rng)
	for i in 4:
		var a:=i*1.571+.54
		var twig:=Vector3(cos(a)*.56,.33+sin(a)*.25,sin(a)*.56)
		g.rod(center,center+twig*r,r*.048,Color("48312a"),5,r*.018)

func terrace(g,w,l,p:Vector3,side:int,i:int):
	var at:=p+Vector3.UP*(3.3 if i%2 else 4.9)
	w.box(at-Vector3.UP*16,Vector3(9.5,31.,34.),GLASS)
	g.box(at,Vector3(10.,1.2,35.),BONE)
	g.box(at+Vector3.UP*.43,Vector3(10.13,.37,35.04),Track.ACCENT[i])
	l.box(at-Vector3.UP*.62,Vector3(10.08,.087,35.),WHITE)
	for j in 14:
		var q:=at+Vector3(rng.randf_range(-2.6,3.8)*side,.55,rng.randf_range(-15.,15.))
		var tall:=rng.randf_range(1.63,3.51)
		var green:Color=[Color("5dac21"),Color("20886c"),Color("81be44"),Color("acae1e"),Color("e7551e")][(j+i)%5]
		var crown:=q+Vector3.UP*tall
		g.rod(q,crown,.14,Color("563b32"),5,.085)
		for k in 3:
			var dir:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(.43,1.4),rng.randf_range(-1.,1.)).normalized()
			var end:=crown+dir
			g.rod(crown-Vector3.UP*.77,end,.085,STEEL,4,.041)
			var r:=rng.randf_range(.71,1.46)
			grove(g,end,r,green)
	# Rooftop strips of fine wild flowers.
	for j in 80:
		var root:=at+Vector3(-side*rng.randf_range(3.,4.81),.6,rng.randf_range(-16.,16.))
		var v:=Vector3(-.2,.7,-.13)*rng.randf_range(.45,1.8)
		var k:Color=[Color("95ad25"),Color("557e29"),Color("d0de56"),Color("ff6920")][j%4]
		g.tri(root,root+Vector3.BACK*.24,root+v,k)
		g.tri(root+Vector3.BACK*.24,root,root+v,k)

func turbine(part,g,p:Vector3):
	g.rod(p+Vector3.DOWN*46,p,1.1,BONE,12,.54)
	g.rod(p+Vector3.FORWARD*2,p+Vector3.BACK*1.38,.83,WHITE,10)
	var rotor:=Geo.new()
	rotor.rod(Vector3.ZERO,Vector3.BACK,1.04,ORANGE,10,.17)
	for j in 3:
		var dir:=Vector3(cos(j*TAU/3.),sin(j*TAU/3.),0)
		var tangent:=dir.cross(Vector3.BACK)
		rotor.beam(dir*.4,dir*8.6+tangent*.66,.53,.9,BONE,tangent)
		rotor.beam(dir*8.6+tangent*.66,dir*10.4+tangent*.82,.47,.86,ORANGE,tangent)
	var v=rotor.deploy(part,solid,false)
	v.position=p+Vector3.BACK*1.31
	wind_turbines.append(v)

func balloon(part,p:Vector3,index:int):
	var a:=Node3D.new()
	part.add_child(a)
	a.position=p
	var g:=Geo.new()
	var col:Color=[ORANGE,BLUE,RED,LIME,TEAL][index]
	g.rod(Vector3.DOWN*3.1,Vector3.ZERO,1.91,col,24,4.81)
	g.rod(Vector3.ZERO,Vector3.UP*1.26,4.81,BLACK,24,4.85)
	g.rod(Vector3.UP*1.26,Vector3.UP*3.6,4.85,col,24,3.94)
	g.rod(Vector3.UP*3.6,Vector3.UP*4.83,3.94,WHITE,24,2.1)
	g.rod(Vector3.UP*4.83,Vector3.UP*5.18,2.1,BLACK,24,1.02)
	for j in 6:
		var off:=Vector3(cos(j*TAU/6.),0,sin(j*TAU/6.))
		g.rod(off*1.78-Vector3.UP*3.1,off*.83-Vector3.UP*4.67,.074,BLACK,5)
	g.plate(Vector3.DOWN*4.99,Vector3(1.81,.81,1.81),.19,BONE)
	g.deploy(a,solid,false)
	lettering(a,"0"+str(index+1),Vector3(0,.63,4.94),1.96,WHITE,Basis.IDENTITY,true)
	ballons.append([a,p])

func banner(part,g,l,d:float,side:int,i:int):
	var at:=Track.pos(d,side*8.4)
	var color:Color=Track.ACCENT[i]
	var b:=Track.basis(d)*Basis(Vector3.UP,-side*.38)
	g.box(at+Vector3.UP*.5-b.z*.22,Vector3(.34,13.,.34),STEEL,b)
	g.plate(at+Vector3.UP*5.1,Vector3(3.47,8.52,.42),.34,color,b)
	g.box(at+Vector3.UP*8.65+b.z*.218,Vector3(3.47,.38,.04),BLACK,b)
	l.box(at+Vector3.UP*8.92+b.z*.218,Vector3(2.74,.117,.05),WHITE,b)
	lettering(part,"0"+str(i+1),at+Vector3.UP*6.86+b.z*.23,1.78,WHITE,b,true)
	var caption=lettering(part,Track.SIGN[i],at+Vector3.UP*5.32+b.z*.235,.55,WHITE,b)
	if i==5:finish_signs.append(caption)
	for j in 3:
		var center:=at+Vector3.UP*(2.5+.62*j)+b.z*.26
		for k in [-1,1]:
			var end:Vector3=center+b.x*k*1.12-Vector3.UP*.62
			l.beam(center,end,.05,.33,LIME if j==2 else WHITE,b.y)

func station(part,g,l,i:int):
	var start:=i*Track.LENGTH
	for j in 13:
		var d:=start+19.+j*6.
		var at:=Track.center(d)
		var b:=Track.basis(d)
		var tint:Color=Track.ACCENT[i]
		var color:=BONE if j%4 else tint
		var left:=at-b.x*7.32
		var right:=at+b.x*7.32
		for side in [-1,1]:
			var p:=left if side==-1 else right
			var q:=p+b.y*6.92
			g.beam(p-b.y*12,q,.89,.98,color,b.z)
			g.beam(q,q-b.x*side*1.7+b.y*1.46,.75,.91,color,b.z)
			g.beam(q-b.y*4.1,q-b.y*1.2,.97,1.02,BLACK,b.z)
			l.beam(q-b.x*side*.51-b.y*4.0,q-b.x*side*.51-b.y*1.3,.14,.31,LIME,b.z)
			for height in [1.2,4.1]:
				g.box(q-b.y*height,Vector3(1.13,.14,1.09),STEEL,b)
			for k in 4:
				g.box(q-b.y*(1.62+k*.173)+b.z*.504,Vector3(.632,.073,.04),STEEL,b)
			g.box(q-b.y*3.69+b.z*.502,Vector3(.54,.158,.062),tint,b)
			if j<12:
				g.beam(q+b.y,Track.pos(d+6.,side*7.32,7.92),1.35,1.31,STEEL)
		g.box(at+b.y*8.4,Vector3(12.1,.69,.97),color,b)
		if j<12 and i==2:
			g.box(at+b.y*8.95-b.z*3.,Vector3(13.45,.42,6.54),STEEL,b)
		g.box(at+b.y*8.032,Vector3(9.08,.129,.711),BLACK,b)
		l.box(at+b.y*7.947,Vector3(8.67,.069,.41),Color("fff2cc"),b)
		if j==0:
			g.plate(at+b.y*8.33,Vector3(14.86,2.14,1.04),.27,BLACK,b)
			lettering(part,["","","NORDBAHNHOF","","RINGSTRASSE"][i],at+b.y*8.3+b.z*.537,1.06,WHITE,b,true)

func make_gate(part:Node3D,i:int):
	var d:float=(i+1)*Track.LENGTH
	var p:=Track.center(d)
	var accent:Color=Track.ACCENT[i]
	var g:=Parts.new()
	var n:=Geo.new()
	var gate:=Node3D.new()
	part.add_child(gate)
	gate_nodes.append(gate)
	gate.position=p
	g.plate(Vector3(0,4.76,0),Vector3(12.54,1.29,1.27),.25,BLACK)
	g.plate(Vector3(0,5.51,0),Vector3(12.07,.31,1.21),.12,BONE)
	g.plate(Vector3(0,5.79,0),Vector3(10.49,.31,1.),.09,accent)
	for j in 4:
		var x:=(j-1.5)*Track.LANE
		g.plate(Vector3(x,2.,0),Vector3(.34,4.37,1.4),.15,STEEL)
		g.plate(Vector3(x,.66,0),Vector3(.51,1.44,1.5),.09,BLACK)
		g.box(Vector3(x,1.45,.02),Vector3(.47,.38,1.5),accent)
		g.plate(Vector3(x,3.8,0),Vector3(.48,.92,1.49),.17,BONE)
		n.box(Vector3(x,2.77,.71),Vector3(.077,1.36,.06),WHITE)
		for a in 3:
			g.box(Vector3(x,.55-.13*a,.762),Vector3(.27,.055,.05),BONE)
		g.grille(Vector3(x,1.98,.705),.215,.39,6)
		for h in [-1,1]:
			g.screw(Vector3(x+h*.14,3.8,.748),.041)
			g.screw(Vector3(x+h*.163,1.055,.753),.031)
		g.plate(Vector3(x,3.11,.708),Vector3(.177,.19,.085),.036,BLACK)
		n.box(Vector3(x,3.13,.755),Vector3(.077,.067,.013),accent)
	var tabs:=[]
	for lane in [-1,0,1]:
		var location:=Vector3(lane*Track.LANE,0.,0.)
		var t:=Node3D.new()
		gate.add_child(t)
		t.position=location
		var stripe:=Parts.new()
		var leds:=Geo.new()
		for h in [-1,1]:
			var foot:=Vector3(h*1.52,0,.68)
			var corner:=Vector3(h*1.52,3.55,.68)
			var top:=Vector3(h*1.035,4.06,.68)
			leds.beam(foot,corner,.124,.12,WHITE)
			leds.beam(corner,top,.124,.12,WHITE)
			leds.beam(foot,foot+Vector3.BACK*5.,.077,.051,WHITE)
			leds.beam(top,Vector3(0,4.06,.68),.124,.12,WHITE)
		var bar=leds.deploy(t,neon,false)
		stripe.plate(Vector3(0,4.73,.69),Vector3(2.84,.94,.13),.125,BONE)
		for side in [-1,1]:
			stripe.screw(Vector3(1.284*side,4.73,.757),.049)
			stripe.grille(Vector3(.94*side,5.27,.641),.56,.116,3)
		stripe.deploy(t,signals,false)
		var digit=lettering(t,["Q","W","E"][lane+1],Vector3(0,4.71,.78),.635,BLACK,Basis.IDENTITY,true)
		var mat=neon.duplicate()
		bar.material_override=mat
		tabs.append([mat,digit])
	for h in [-1,1]:
		g.plate(Vector3(h*6.,3.63,0.),Vector3(.86,7.96,1.12),.23,accent)
		for j in 5:
			n.box(Vector3(h*6.,5.8+j*.31,.58),Vector3(.57,.14,.08),WHITE)
	g.deploy(gate,signals)
	n.deploy(gate,neon,false)
	gates.append(tabs)
	select_gate(i,-1)

func select_gate(i:int,lane_idx:int,feedback:=-1):
	if i>=gates.size():return
	for j in 3:
		var pair=gates[i][j]
		var col:=Color("d9eaff")
		if feedback>=0:col=LIME if j==feedback else (ORANGE if lane_idx==j else STEEL)
		elif lane_idx==j:col=LIME
		elif lane_idx!=-1:col=Color("657399")
		pair[0].albedo_color=col

func finish_hall(part:Node3D):
	var g:=Geo.new()
	var n:=Geo.new()
	var p:=Track.center(Track.FINISH)
	var b:=Track.basis(Track.FINISH)
	for side in [-1,1]:
		g.plate(p+b.x*side*6.28+Vector3.UP*2.,Vector3(1.6,14.,2.),.5,ORANGE,b)
		for j in 6:
			n.box(p+b.x*side*6.28+b.z*1.02+Vector3.UP*(4.+.55*j),Vector3(1.21,.29,.11),WHITE,b)
		for j in 12:
			var spot:=Track.pos(Track.FINISH-4.*j,side*6.21,3.41)
			g.beam(spot-Vector3.UP*4.,spot+Vector3.UP*3.2,.15,.15,BLACK)
			var cloth:Vector3=spot+b.x*side*.86+Vector3.UP*1.25
			g.box(cloth,Vector3(1.65,3.91,.083),ORANGE if j%2==0 else LIME,b)
	g.plate(p+Vector3.UP*6.65,Vector3(13.71,2.5,1.88),.51,BLACK,b)
	finish_banner=lettering(part,"Z I E L",p+Vector3.UP*6.64+b.z*.96,1.72,LIME,b,true)
	for j in 14:
		for k in 3:
			if (j+k)%2==0:g.box(p+b.x*.78*(j-6.5)+b.z*.78*k+Vector3.UP*.021,Vector3(.78,.04,.78),BLACK,b)
	g.deploy(part,solid)
	n.deploy(part,neon,false)

func chevron(g,center:Vector3,wide:float,dir:float,c:Color,depth:=.08):
	for side in [-1,1]:
		g.beam(center+Vector3(-wide*side,0,0),center+Vector3(0,dir*wide*.57,0),depth,wide*.27,c)

func create_items():
	var coin:=Geo.new()
	# Angular hollow power cells with white reflective corner guards.
	coin.hoop(Vector3.ZERO,Vector3.RIGHT,Vector3.UP,.46,.137,.138,BLACK,6,PI*.5)
	coin.hoop(Vector3.BACK*.077,Vector3.RIGHT,Vector3.UP,.435,.109,.059,LIME,6,PI*.5)
	coin.hoop(Vector3.FORWARD*.077,Vector3.RIGHT,Vector3.UP,.435,.109,.059,LIME,6,PI*.5)
	coin.plate(Vector3.ZERO,Vector3(.24,.24,.188),.043,LIME,Basis(Vector3.BACK,PI/4))
	for dir in [-1,1]:
		coin.box(Vector3(.392*dir,0,0),Vector3(.049,.22,.179),WHITE)
	var power=ShaderMaterial.new()
	power.shader=preload("res://sprint/ladung.gdshader")
	cell_mesh=coin.mesh(power)
	for what in [Track.HIGH,Track.LOW,Track.WALL,Track.RAMP]:
		for span in [1,3]:
			var g:=Parts.new()
			var n:=Geo.new()
			var size:float=span*3.5-.25
			if what==Track.LOW:
				g.plate(Vector3(0,.51,0),Vector3(size,1.02,.91),.144,BLACK)
				g.plate(Vector3(0,.581,.04),Vector3(size-.09,.84,.964),.124,ORANGE)
				g.box(Vector3(0,1.08,0),Vector3(size-.24,.13,.8),BONE)
				for k in span:
					var x:float=(k-(span-1)*.5)*Track.LANE
					g.plate(Vector3(x,.56,.52),Vector3(1.71,.74,.15),.13,BLACK)
					chevron(n,Vector3(x,.402,.62),.65,1.,WHITE)
					g.grille(Vector3(x,.368,.597),.37,.121,3)
					for side in [-1,1]:
						g.screw(Vector3(x+.744*side,.36,.598),.044)
						g.screw(Vector3(x+.744*side,.735,.598),.044)
						g.plate(Vector3(x+1.333*side,.146,.478),Vector3(.43,.213,.14),.049,STEEL)
						n.box(Vector3(x+1.33*side,.846,.536),Vector3(.327,.044,.016),ORANGE)
						for r in 3:
							var p:=Vector3(x+(1.02+r*.225)*side,.413,.556)
							n.beam(p,p+Vector3(-.13*side,.36,0),.09,.112,BONE)
			elif what==Track.HIGH:
				g.plate(Vector3(0,2.275,0),Vector3(size,2.26,1.41),.21,BLACK)
				g.plate(Vector3(0,2.15,0),Vector3(size-.094,1.82,1.49),.16,BLUE)
				for side in [-1,1]:
					g.box(Vector3(side*size*.48,1.49,0),Vector3(.144,2.98,.61),STEEL)
					n.box(Vector3(side*size*.48,.86,.29),Vector3(.18,.24,.18),ORANGE)
				for k in span:
					var x:float=(k-(span-1)*.5)*Track.LANE
					g.plate(Vector3(x,2.096,.76),Vector3(2.76,1.55,.16),.14,BLACK)
					for side in [-1,1]:
						g.grille(Vector3(x+1.124*side,2.121,.845),.19,.47,7)
						g.plate(Vector3(x+side*.96,3.135,.725),Vector3(.47,.146,.079),.031,STEEL)
						for h in [-1,1]:
							g.screw(Vector3(x+side*1.193,2.096+.58*h,.843),.057)
					for r in 2:chevron(n,Vector3(x,2.68-.45*r,.875),.935,-1.,WHITE)
				n.box(Vector3(0,1.2,.78),Vector3(size-.23,.16,.07),Color("64feff"))
			elif what==Track.WALL:
				g.plate(Vector3(0,1.93,0),Vector3(3.28,3.86,1.21),.28,STEEL)
				g.plate(Vector3(0,1.91,.11),Vector3(3.09,3.57,1.32),.18,ORANGE)
				g.plate(Vector3(0,1.91,.78),Vector3(2.56,2.91,.26),.23,BLACK)
				for side in [-1,1]:
					n.beam(Vector3(side*.81,1.12,.93),Vector3(-side*.81,2.74,.93),.1,.24,ORANGE)
					g.grille(Vector3(0.,1.912+side*1.176,.915),1.22,.19,4)
					for h in [-1,1]:
						g.screw(Vector3(side*1.07,1.9+h*1.22,.913),.063)
						g.plate(Vector3(side*1.245,1.9+h*1.65,.716),Vector3(.57,.232,.124),.034,STEEL)
					for j in 6:
						n.box(Vector3(side*1.444,.47+.52*j,.791),Vector3(.123,.274,.093),WHITE)
				for j in [0,1]:
					g.box(Vector3(0,j*3.31+.24,0),Vector3(3.29,.24,1.43),BLACK)
			elif what==Track.RAMP:
				g.box(Vector3(0,.05,.22),Vector3(size,.091,5.21),BLACK)
				g.box(Vector3(0,.072,0),Vector3(size-.24,.119,5.),BLUE)
				for j in 3:
					for side in [-1,1]:
						var pt:=Vector3(0,.15,-1.7+j*1.35)
						n.beam(pt,pt+Vector3(side*1.25,0,.97),.33,.038,LIME)
				for side in [-1,1]:
					n.box(Vector3(side*1.57,.14,0),Vector3(.12,.068,5.2),WHITE)
			obstacle_meshes[what*10+span]=[g.mesh(signals),n.mesh(neon)]

func put_obstacle(parent:Node3D,kind:int,span:int,d:float,lane:int):
	var n:=Node3D.new()
	parent.add_child(n)
	n.transform=Transform3D(Track.basis(d),Track.pos(d,lane*Track.LANE))
	for m in obstacle_meshes[kind*10+span]:
		var surface:=MeshInstance3D.new()
		surface.mesh=m
		n.add_child(surface)
	return n

func set_training(continuous:bool):
	if is_instance_valid(finish_banner):write_sign(finish_banner,"W E I T E R" if continuous else "Z I E L")
	for caption in finish_signs:write_sign(caption,"WEITER" if continuous else Track.SIGN[5])

func populate(layout:Array,freerun:=false):
	looping=false
	extended_route=freerun
	if sprint_finish:sprint_finish.visible=not freerun
	if sprint_skyline:sprint_skyline.visible=not freerun
	for caption in finish_signs:write_sign(caption,"BRÜCKE" if freerun else Track.SIGN[5])
	for gate in gate_nodes:gate.visible=not freerun
	district.posters(freerun)
	for node in route_root.get_children():
		node.hide()
		node.queue_free()
	pieces.clear()
	spinners.clear()
	append_layout(layout)

func append_layout(layout:Array):
	for i in layout.size():
		var seg=layout[i]
		if not extended_route:select_gate(i,-1)
		for row in seg.obstacles:
			var group:=Node3D.new()
			route_root.add_child(group)
			var kind:int=row.kind
			if row.has("enemy"):
				group.hide()
			elif kind==Track.WALL or row.get("narrow",false):
				for x in [-1,0,1]:
					if x!=row.lane:put_obstacle(group,Track.WALL,1,row.d,x)
				if kind!=Track.WALL:put_obstacle(group,kind,1,row.d,row.lane)
			else:
				put_obstacle(group,kind,row.width,row.d,0 if row.width==3 else row.lane)
			var state={"d":row.d,"node":group,"section":i,"what":kind,"lane":row.lane,"width":row.width,"done":false}
			if row.get("narrow",false):state.narrow=true
			if row.has("enemy"):
				state.merge({"enemy":row.enemy,"boss":row.boss,"serial":row.serial,"locked":false})
			pieces.append(state)
		for pos in seg.cells:
			var n:=MeshInstance3D.new()
			n.mesh=cell_mesh
			n.position=Track.pos(pos[0],pos[1]*Track.LANE,pos[2])
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			route_root.add_child(n)
			spinners.append([n,pos[0],n.position.y])
			pieces.append({"d":pos[0],"node":n,"section":i,"what":0,"lane":pos[1],"height":pos[2],"done":false})
	pieces.sort_custom(func(a,b):return a.d<b.d)

func tick(delta:float,move:bool):
	if move:city_time+=delta
	season.tick(self,move)
	district.update(current_pos,move)
	for item in trains:
		item[0].position=Vector3((fposmod(city_time*27.+item[2],240.)-120.)*(1 if item[1] else -1),1.27,0)
	for rotor in rotors:
		rotor[0].rotation.z=city_time*.067
		for child in rotor[1]:child.rotation.z=-city_time*.067
	for blade in wind_turbines:blade.rotation.z=city_time*.62
	for v in ballons:v[0].position=v[1]+Vector3(1.6*sin(.21*city_time),sin(.8*city_time+v[1].z)*.68,0)
	for item in spinners:
		var d:float=item[1]-current_pos
		if d< -5. or d>144.:continue
		item[0].scale=Vector3.ONE*maxf(.001,smoothstep(.57,3.8,d))
		item[0].rotation.y=.49*sin(4.2*city_time+item[1]*.24)
		item[0].position.y=item[2]+.086*sin(city_time*4.6+item[1])
