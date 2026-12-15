extends RefCounted

## A separate alpine lake. All opaque terrain, trees, houses and cables are
## merged into a few meshes when a route is loaded. Heights in local metres.
const Geo=preload("res://sprint/geo.gd")
const Coat=preload("res://art/surface/finish.gd")
const PLATE=preload("res://art/horizon/fjord.png")
const SNOW=Color("dfedff")
const BLUE=Color("2d4561")
const ROCK=Color("414a5e")
const RED=Color("e84420")
const INK=Color("132131")
const LIGHT=Color("fff1a3")
const TINT=Color("ffb451")
const TURQ=Color("49edec")
const WHITE=Color("f4f4e3")
var rng=RandomNumberGenerator.new()
var land=Geo.new()
var built=Geo.new()
var trees=Geo.new()
var lights=Geo.new()
var lamps=Geo.new()
var district=Geo.new()
var lit
var snow_mat
var water
var root
var route_end=500.
var cold=true
var tint=Vector3.ONE
var season=1
var tower_beacons=[]
var emissions={}
var glow_mat
var lamp_mesh={}

static func simple(light=false):
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.85
	if light:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func build(parent,level,end,setting,seed_number,snow_enabled,shade):
	root=parent
	route_end=end
	season=setting
	cold=season==1
	tint=shade
	rng.seed=seed_number
	var surface=Geo.new()
	surface.quad(Vector3(-500,0,120),Vector3(500,0,120),Vector3(500,0,-1030),Vector3(-500,0,-1030),WHITE)
	water=ShaderMaterial.new()
	water.shader=preload("res://aurora/lake.gdshader")
	water.set_shader_parameter("horizon",PLATE)
	water.set_shader_parameter("waves",preload("res://art/surface/blue_metal_plate_nor_gl_1k.jpg"))
	water.set_shader_parameter("tint",tint)
	surface.deploy(root,water,false)
	for side in [-1,1]:
		banks(side)
		for j in 17:
			var z=43-j*48.-rng.randf_range(-6.,6.)
			if absf(z+route_end)<60.:continue
			if (j+int(side>0))%3!=0:
				if rng.randf()<.65:village(side,z)
				else:cluster(side,z)
	for j in 4:
		var z=-131.-j*174.
		if absf(z+route_end)<50.:continue
		if j%2==level%2:traverse(z)
		else:windfarm(z)
	destination(level)
	var stone=ShaderMaterial.new()
	stone.shader=preload("res://aurora/shale.gdshader")
	stone.set_shader_parameter("face",preload("res://art/surface/rock_face_03_diff_2k.jpg"))
	stone.set_shader_parameter("rock_n",preload("res://art/surface/rock_face_03_nor_gl_2k.jpg"))
	stone.set_shader_parameter("ice",cold)
	stone.set_shader_parameter("mist",Color("8caacc"))
	land.deploy(root,stone,true)
	built.deploy(root,Coat.enamel())
	trees.deploy(root,simple())
	glow_mat=simple(true)
	lights.deploy(root,glow_mat,false)
	lamps.deploy(root,glow_mat,false)
	lit=district.deploy(root,glow_mat,false)
	lit.visible=false
	if cold and snow_enabled:flurries()

func illuminate(on):
	lit.visible=on
	for lamp in tower_beacons:lamp.visible=on

func flurries():
	var sprites=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	var quad=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	snow_mat=ShaderMaterial.new()
	snow_mat.shader=preload("res://aurora/fall.gdshader")
	quad.material=snow_mat
	batch.mesh=quad
	batch.instance_count=1720
	for i in batch.instance_count:
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf()*54.,rng.randf()*28.,rng.randf()*47.)))
		batch.set_instance_custom_data(i,Color(rng.randf(),1.,1.))
	batch.custom_aabb=AABB(Vector3(-160,-60,-1140),Vector3(320,135,1380))
	sprites.multimesh=batch
	sprites.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sprites)

func tick(time,vel,cam,pos):
	water.set_shader_parameter("player",pos)
	water.set_shader_parameter("local_time",time)
	water.set_shader_parameter("current",vel)
	if snow_mat:
		snow_mat.set_shader_parameter("drift_time",time)
		snow_mat.set_shader_parameter("velocity",vel)
		snow_mat.set_shader_parameter("camera_pos",cam)

func banks(side):
	var prev=[]
	var phase=rng.randf_range(.2,7.)
	for i in 145:
		var z=85.-i*6.7
		var base=36.+9.*sin(.037*z+phase)+6.*cos(.018*z+3.*phase)
		var summit=24.+14.*cos(.017*z+phase)+7.*sin(.0124*z+.3*phase)
		var row=[]
		for j in 12:
			var y=-4.
			var x=base+5.25*j+pow(j*.33,2)*1.9+rng.randf_range(-1.,1.)
			if j>0:
				y=(.6+1.22*sin(z*.061)+j*2.35)+smoothstep(3.,9.,float(j))*summit+rng.randf_range(-1.6,2.4)
				y*=.83+.24*sin(j*1.5+phase+z*.035)
				y-=7.*smoothstep(9.,11.,float(j))
			var pt=Vector3(x*side,y,z+rng.randf_range(-1.85,1.85))
			row.append(pt)
			if j>1 and j<6 and rng.randf()<.76:fir(pt-Vector3.UP*.74,rng.randf_range(3.2,9.1))
			if i and j:
				var col=Color("394359").lerp(Color("74859b"),rng.randf_range(.09,.69))
				if not cold and j<4:col=col.lerp(Color("3a5944"),.57)
				if side>0:
					land.tri(prev[j-1],prev[j],pt,col)
					land.tri(pt,row[j-1],prev[j-1],col)
				else:
					land.tri(prev[j],prev[j-1],pt,col)
					land.tri(row[j-1],pt,prev[j-1],col)
		prev=row

func outcrop(center,radius,height):
	var n=11
	var last=[]
	for layer in 4:
		var row=[]
		for i in n:
			var a=TAU*i/n
			var size=radius*[1.16,1.06,.87,.62][layer]*rng.randf_range(.88,1.1)
			var pos=center+Vector3(cos(a)*size,[-2.,height*.21,height*.83,height][layer],sin(a)*size*.87)
			row.append(pos)
		for i in n:
			var j=(i+1)%n
			if layer>0:
				var col=ROCK.lerp(BLUE,rng.randf())
				land.tri(last[j],last[i],row[i],col)
				land.tri(row[i],row[j],last[j],col.lightened(.025))
			if layer==3:land.tri(row[j],row[i],center+Vector3.UP*height,Color("3b594d"))
		last=row
	return center+Vector3.UP*height

func fir(base,h,decorated=false):
	var branch=Color("0f3437").lerp(Color("24514f"),rng.randf())
	if season==4:branch=branch.lerp(Color("ce5321"),rng.randf()*.7)
	trees.rod(base,base+Vector3.UP*h*.41,h*.047,Color("513934"),5,h*.032,false)
	var rings=6 if decorated else 5
	var sides=12 if decorated else 8
	for i in rings:
		var ratio=float(i)/rings
		var f=.135+.74*ratio
		var r=h*(.239-.172*ratio)
		var pt=base+Vector3.UP*h*f
		var peak=base+Vector3.UP*h*minf(1.02,f+.347)
		var middle=pt.lerp(peak,.52)
		for j in sides:
			var angle=TAU*(j+.45*i)/sides
			var a2=angle+TAU/sides
			var a=Vector3(cos(angle),0,sin(angle))
			var b=Vector3(cos(a2),0,sin(a2))
			var tip=(a+b).normalized()
			var ridge=pt+tip*r*(1.15+.09*sin(i+j*3.1))-Vector3.UP*h*.047
			var p=pt+a*r*.77
			var q=pt+b*r*.77
			var c=branch.lightened(.022*i) if j%2==0 else branch
			trees.tri(p,ridge,middle,c)
			trees.tri(ridge,q,middle,c.lightened(.04))
			var snow=Color("82a5c1").lerp(Color("dcedf5"),.43+.16*sin(i+j)) if cold else c
			var cap=ridge+Vector3.UP*h*.035
			var height=Vector3.UP*h*.065
			trees.tri(peak,cap,p+height,snow.darkened(.095))
			trees.tri(peak,q+height,cap,snow)
			trees.tri(p+height,cap,p,c)
			trees.tri(q,cap,q+height,c)
			if decorated:lights.box(ridge,Vector3.ONE*.15,LIGHT if j%3 else RED)
	if decorated:
		var star=base+Vector3.UP*h*1.038
		for i in 4:lights.box(star,Vector3(.155,.89,.155),LIGHT,Basis(Vector3.BACK,PI*i*.25))

func lodge(base,w,powered=false):
	var normal=Color("ac4832").lerp(Color("53383d"),rng.randf())
	var h=w*.59
	var glow=district if powered else lights
	built.box(base+Vector3.UP*h*.5,Vector3(w,h,w*.78),normal)
	built.box(base+Vector3.UP*h*.07,Vector3(w*1.04,h*.16,w*.82),ROCK)
	for side in [-1,1]:
		var roof=base+Vector3(side*w*.276,h+w*.116,0)
		built.box(roof,Vector3(w*.69,w*.098,w*.96),SNOW if cold else BLUE,Basis(Vector3.BACK,-side*.54))
		for j in 3:
			var win=base+Vector3((j-1)*w*.276,h*.53,side*w*.394)
			built.box(win,Vector3(w*.17,h*.526,.085),INK)
			glow.box(win+Vector3.BACK*side*.051,Vector3(w*.13,h*.445,.052),TINT if j%2 else LIGHT)
			built.box(win+Vector3.BACK*side*.095,Vector3(.077,h*.48,.04),normal)
		for k in [-1,1]:
			var win=base+Vector3(side*w*.505,h*.52,k*w*.166)
			built.box(win,Vector3(.085,h*.52,w*.16),INK)
			glow.box(win+Vector3.RIGHT*side*.051,Vector3(.052,h*.422,w*.119),LIGHT)
		var ridge=base+Vector3(side*w*.55,h-w*.059,0.)
		built.box(ridge,Vector3(w*.078,.131,w*.97),RED)
		glow.box(ridge-Vector3.UP*.09,Vector3(w*.065,.078,w*.96),TINT)
	built.box(base+Vector3(w*.265,w*.756,-.17*w),Vector3(.48,h*.81,.49),BLUE)
	built.box(base+Vector3(w*.265,w*.996,-.17*w),Vector3(.59,.16,.61),SNOW)

func village(side,z):
	var home=outcrop(Vector3(side*33.,0,z),11.4,rng.randf_range(1.7,3.8))
	lodge(home,6.)
	lodge(home+Vector3(-side*2.,0,4.6),3.35)
	fir(home+Vector3(-side*3.1,0,-4.5),6.2,cold and rng.randf()<.36)
	fir(home+Vector3(-side*5.,0,-1.),4.6)
	var dock=Vector3(side*22.2,.81,z-2.)
	built.box(dock,Vector3(8.,.48,2.3),Color("443c40"))
	for i in [-1,1]:
		lamp(dock+Vector3(-side*3.,.22,i*1.),1.8)
		built.rod(dock+Vector3(-side*3.,-1.6,i*1.),dock+Vector3(-side*3.,.3,i*1.),.14,ROCK,7)

func cluster(side,z):
	for i in 5:
		var pos=Vector3(rng.randf_range(24.,38.)*side,0,z+rng.randf_range(-13.,13.))
		var p=outcrop(pos,rng.randf_range(2.,6.4),rng.randf_range(.9,3.2))
		if i<2:fir(p,rng.randf_range(3.2,6.8))

func lamp(p,h,on=true):
	built.rod(p,p+Vector3.UP*h,.088,BLUE,7,.065)
	var top=p+Vector3.UP*h
	built.box(top,Vector3(.37,.84,.37),INK)
	var light=lamps if on else district
	light.box(top,Vector3(.39,.61,.39),LIGHT)
	built.box(top+Vector3.UP*.45,Vector3(.53,.131,.53),SNOW)

func traverse(z):
	var y=24.
	for side in [-1,1]:
		var pos=outcrop(Vector3(side*33.,0,z),6.7,2.)
		for i in [-1,1]:
			built.rod(pos+Vector3.RIGHT*i*1.8,Vector3(pos.x+i*.5,y,z),.4,BLUE,8,.27)
		for k in 6:
			var at=Vector3(pos.x,2.+k*3.4,z)
			built.box(at,Vector3(3.7-k*.39,.18,.38),WHITE)
		built.box(Vector3(pos.x,y+.6,z),Vector3(2.8,.52,6.4),RED)
		lamps.box(Vector3(pos.x,y+1.14,z),Vector3(1.,.51,1.25),LIGHT)
		var at=Vector3(side*16.,y-6.,z+side*2.)
		built.box(at,Vector3(3.1,2.5,2.4),RED)
		built.box(at+Vector3.UP*1.23,Vector3(3.33,.25,2.6),WHITE)
		built.box(at+Vector3.UP*.19,Vector3(3.17,1.29,2.48),INK)
		lamps.box(at+Vector3.UP*.65,Vector3(3.2,.095,2.52),TINT)
		built.box(at+Vector3.UP*2.29,Vector3(.22,2.1,.22),INK)
	for s in [-1,1]:
		for i in 10:
			var x=-33.+i*6.6
			var p=Vector3(x,y-3.5+3.5*pow(x/33.,2),z+s*2.)
			var b=x+6.6
			built.rod(p,Vector3(b,y-3.5+3.5*pow(b/33.,2),z+s*2.),.051,INK,5,.051,false)

func windfarm(z):
	for j in 3:
		var base=outcrop(Vector3((-1. if j%2 else 1.)*(33.+j*6.),0,z+j*16.),7.8,5.)
		var hub=base+Vector3.UP*29.
		built.rod(base,hub,.75,WHITE,9,.36)
		for k in 3:
			var a=TAU*k/3.+j*.23
			var tip=hub+Vector3(cos(a),sin(a),0)*13.
			built.beam(hub+Vector3.BACK,tip+Vector3.BACK,.68,.26,WHITE,Vector3.BACK)
		built.rod(hub-Vector3.BACK*2.,hub+Vector3.BACK*1.6,1.06,RED,12,.76)

func destination(level):
	# Tall beacons frame the final approach. Each district gets a distinct
	# silhouette, with its windows and landing lamps on their own circuit.
	var center=outcrop(Vector3(0,0,-route_end-51),32.,3.)
	for j in 8:
		var theta=PI*.18+j*PI*.29
		var point=center+Vector3(cos(theta)*18.,0,sin(theta)*14.)
		if j%2==0:lodge(point,4.6)
		else:fir(point,7.+j*.3,cold)
	for side in [-1,1]:
		var town=outcrop(Vector3(side*25.,0,-route_end-9.),12.,2.)
		for j in [-1,1]:
			lodge(town+Vector3(0,0,4.1*j),6.1,true)
			fir(town+Vector3(-side*4.,0,4.1*j),8.+j,cold)
		for j in 8:
			var p=Vector3(6.6*side,0.,-route_end+2.-j*4.)
			built.rod(p-Vector3.UP*.3,p+Vector3.UP*.4,.47,INK,7,.32)
			lamp(p+Vector3.UP*.4,1.31,false)
		var mast=Vector3(side*19.,1.,-route_end-18.)
		built.rod(mast-Vector3.UP*1.1,mast+Vector3.UP*18.,.53,BLUE,10,.26)
		district.rod(mast+Vector3.UP*16.1,mast+Vector3.UP*18.6,.395,LIGHT,9)
		tower_beacons.append(glint(root,mast+Vector3.UP*17.84,8.,TINT))
	built.box(Vector3(0.,.71,-route_end-26.),Vector3(21.,1.61,18.),BLUE)
	for i in 12:
		var p=Vector3(0.,1.56,-route_end-18.2-i*1.43)
		built.box(p,Vector3(21.,.07,1.29),WHITE)
		district.box(p+Vector3.UP*.055,Vector3(1.,.04,.94),TURQ)
	match level:
		0:
			# Striped harbour beacon and keeper's quarters.
			var axis=center+Vector3(0.,0.,6.)
			for j in 6:
				built.rod(axis+Vector3.UP*j*3.6,axis+Vector3.UP*(j+1)*3.6,3.-.22*j,RED if j%2 else WHITE,14,2.78-.22*j)
			var top=axis+Vector3.UP*21.6
			built.rod(top,top+Vector3.UP*.54,3.,BLUE,16)
			district.rod(top+Vector3.UP*.52,top+Vector3.UP*3.7,1.81,LIGHT,16)
			built.rod(top+Vector3.UP*3.7,top+Vector3.UP*5.6,2.85,RED,16,.21)
			tower_beacons.append(glint(root,top+Vector3.UP*2.,16.,TINT))
			lodge(center+Vector3(-7.,0.,6.),7.1,true)
		1:
			traverse(center.z)
			lodge(center+Vector3(1.,0.,7.),15.,true)
		2:
			built.box(center+Vector3.UP*6.,Vector3(23.,12.,16.),WHITE)
			for i in 3:
				var pos=center+Vector3(0.,2.+i*3.65,0.)
				built.box(pos,Vector3(23.1,2.4,16.3),BLUE)
				for j in 10:district.box(pos+Vector3(-10.+2.2*j,0.,8.21),Vector3(1.6,1.49,.18),LIGHT)
			var sign_pos=center+Vector3(0.,13.3,8.48)
			built.box(sign_pos,Vector3(6.8,6.8,.51),BLUE)
			district.box(sign_pos+Vector3.BACK*.3,Vector3(5.,1.48,.41),TURQ)
			district.box(sign_pos+Vector3.BACK*.33,Vector3(1.48,5.,.41),TURQ)
		3:
			for i in 3:lodge(center+Vector3((i-1)*11.,0.,3.2*i),11.2 if i!=1 else 14.8,true)
			fir(center+Vector3(6.,0.,12.),15.,true)
		_:
			built.rod(center,center+Vector3.UP*14.,10.,WHITE,32,8.65)
			for j in 3:
				var p=center+Vector3.UP*(2.5+j*4.4)
				district.rod(p,p+Vector3.UP*.78,9.94-j*.39,TURQ,32,9.8-j*.39)
			var top=center+Vector3.UP*14.
			for i in 9:
				var angle=PI*.5*i/9.
				var a2=PI*.5*(i+1)/9.
				built.rod(top+Vector3.UP*10.*sin(angle),top+Vector3.UP*10.*sin(a2),10.*cos(angle),SNOW if i<8 else BLUE,32,maxf(.11,10.*cos(a2)))
			built.rod(top+Vector3(0.,5.,4.),top+Vector3(5.,13.,12.),2.46,BLUE,16,2.06)
			district.rod(top+Vector3(5.,13.,12.),top+Vector3(5.15,13.2,12.25),2.18,TURQ,16)
	illuminate_soon(false)

func illuminate_soon(on):
	for item in tower_beacons:item.visible=on

func glint(parent,p,size,col):
	var id=col.to_html(false)+"_"+str(size)
	if not lamp_mesh.has(id):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://aurora/shine.gdshader")
		mat.set_shader_parameter("ink",col)
		var quad=QuadMesh.new()
		quad.size=Vector2.ONE*size
		quad.material=mat
		lamp_mesh[id]=quad
	var glow=MeshInstance3D.new()
	glow.mesh=lamp_mesh[id]
	glow.position=p
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(glow)
	return glow
