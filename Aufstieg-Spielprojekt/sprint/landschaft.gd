extends RefCounted

## Scenery only. Every variant is a sibling of the existing deck, never
## its parent. Physics, camera, attack cues and box tests stay on Track.
const Track=preload("res://sprint/kurs.gd")
const Geo=preload("res://sprint/geo.gd")
const NAMES=["Wien","Caldera","Fjord"]
const PLATES=[null,preload("res://art/horizon/caldera.png"),preload("res://art/horizon/fjord.png")]
const ROUTES=[
	Track.DISTRICTS,
	["Rote Klippen","Salzsee","Sonnenfels","Observatorium","Oase","Passhöhe"],
	["Gletschersee","Eisbruch","Nordlicht","Seilbahn","Schneekamm","Passhöhe"]
]
const CHALK=Color("f7f1df")
const RED=Color("ef4213")
const DARK=Color("233142")
const TEAL=Color("2effec")
const WATER=-14.
var index:=0
var groups:=[[],[],[]]
var stone:=[null,null,null]
var lake:=[null,null,null]
var rng:=RandomNumberGenerator.new()

func city_group(parent):
	var layer=Node3D.new()
	parent.add_child(layer)
	layer.visible=index==0
	groups[0].append(layer)
	return layer

func select(scene,region:int):
	index=clampi(region,0,NAMES.size()-1)
	for i in groups.size():
		for node in groups[i]:node.visible=i==index
	scene.sky_mat.set_shader_parameter("region",index)
	if index==0:return
	scene.sky_mat.set_shader_parameter("vista",PLATES[index])
	if not stone[index]:materials(index)
	# The original six sectors exist before FLUX adds its outer course.
	# Build each visible theme once, then only append any missing sectors.
	for i in range(groups[index].size(),scene.city_blocks.size()):
		var layer:=Node3D.new()
		layer.name=NAMES[index]+"_%02d"%i
		scene.city_blocks[i].add_child(layer)
		groups[index].append(layer)
		build(scene,layer,i,index==2)

func materials(region:int):
	var cold:=region==2
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://sprint/fels.gdshader")
	mat.set_shader_parameter("face",preload("res://art/surface/rock_face_03_diff_2k.jpg") if cold else preload("res://art/surface/cliff_side_diff_2k.jpg"))
	mat.set_shader_parameter("rock_n",preload("res://art/surface/rock_face_03_nor_gl_2k.jpg") if cold else preload("res://art/surface/cliff_side_nor_gl_2k.jpg"))
	mat.set_shader_parameter("ice",cold)
	stone[region]=mat
	var water:=ShaderMaterial.new()
	water.shader=preload("res://sprint/see.gdshader")
	water.set_shader_parameter("ripples",preload("res://art/surface/blue_metal_plate_nor_gl_1k.jpg"))
	water.set_shader_parameter("sky_plate",PLATES[region])
	water.set_shader_parameter("ice",cold)
	lake[region]=water

func light(scene,tone:Array,night:float):
	if index==0:return
	var cold:=index==2
	var mist:=Color("8caacc") if cold else Color("f5b489")
	var tint:=Vector3(.92,.97,1.) if cold else Vector3(1.,.98,.96)
	var hue:=Color(tone[1])
	tint=tint.lerp(Vector3(hue.r,hue.g,hue.b),night*.52)
	tint*=1.-night*.21
	scene.sky_mat.set_shader_parameter("tint",tint)
	scene.env.fog_light_color=mist.lerp(Color(tone[6]),.26+.54*night)
	scene.env.ambient_light_color=Color("bddeff" if cold else "e5bcb4").lerp(Color(tone[4]),.45+.32*night)
	scene.sunlight.light_color=Color("ffccaa" if cold else "ffe0b6").lerp(Color(tone[5]),.6)
	stone[index].set_shader_parameter("mist",scene.env.fog_light_color)
	lake[index].set_shader_parameter("tint",tint)

func build(scene,layer:Node3D,i:int,cold:bool):
	rng.seed=50221+i*2371+(703914 if cold else 0)
	var rock:=Geo.new()
	var frame:=Geo.new()
	var leds:=Geo.new()
	var open_side:=-1 if (i%6 in [0,3,4]) else 1
	var start:=i*Track.LENGTH
	# A low water plane below the viaduct. All shores and individual
	# features are outside the guard rails, even on the tightest bends.
	var surface:=Geo.new()
	var z:=36. if i==0 else -start
	var end:=-start-Track.LENGTH
	surface.quad(Vector3(-680.,WATER,z),Vector3(680.,WATER,z),Vector3(680.,WATER,end),Vector3(-680.,WATER,end),Color.WHITE)
	surface.deploy(layer,lake[index],false)
	for side in [-1,1]:
		var open:bool=side==open_side
		# Distinct horizons: mesas with eroded ledges or steep glaciated
		# ridges. Vary their spacing, not just the colour of the material.
		for j in 4:
			var d:=start+26.+j*53.+rng.randf_range(-10.,10.)
			var offset:=rng.randf_range(92.,184.)
			var h:=rng.randf_range(35.,96.)+(21. if cold else 0.)
			if open:h*=.29
			var base:=Vector3(offset*side,WATER-6.,-d)
			outcrop(rock,base,Vector2(rng.randf_range(30.,54.),rng.randf_range(32.,58.)),h,cold,0)
		for j in 6:
			var d:=start+j*36.+rng.randf_range(12.,24.)
			var dist:=rng.randf_range(40.,68.)+(34. if open else 0.)
			var base:=Track.center(d)
			var radius:=rng.randf_range(11.,21.)
			var height:=rng.randf_range(10.,31.)+base.y*.68
			if not open:height+=rng.randf_range(5.,29.)
			if cold:height*=1.19
			if open and j in [1,2,3]:height*=.45
			base.x+=dist*side
			base.y=WATER-4.
			outcrop(rock,base,Vector2(radius,rng.randf_range(14.,25.)),height,cold,1)
			if not open and j%2==0:
				outcrop(rock,base+Vector3(-side*9.,0.,10.),Vector2(radius*.74,13.),height*.72,cold,1)
		for j in 9:
			var d:=start+11.+j*24.+rng.randf_range(-7.,7.)
			var base:=Track.center(d)
			var s:=rng.randf_range(2.,6.1)
			var height:=rng.randf_range(4.,15.)
			if not open and j%3!=1:
				height+=base.y+12.
				s+=2.
			base+=Vector3(side*(s+rng.randf_range(12.,21.)),0.,0.)
			base.y=WATER-2.
			outcrop(rock,base,Vector2(s,s*1.35),height,cold,2)
			if cold and height>=19.:
				for k in 8:
					var v:=Vector3(rng.randf_range(-.41,.41)*s,height*.76,rng.randf_range(-.45,.45)*s)
					pine(frame,base+v,rng.randf_range(4.5,9.)+height*.195)
	# Long vistas alternate with close landmarks. Nothing sweeps through
	# an approaching obstacle or occupies a lane when a camera is airborne.
	if cold:
		if i%5 in [0,2]:cableway(frame,leds,start+(121. if i%2==0 else 78.),open_side)
		elif i%5==1:receiver(frame,leds,start+128.,open_side,1.3)
		else:wind_farm(scene,layer,frame,start,open_side)
	else:
		if i%5 in [0,3]:receiver(frame,leds,start+(104. if i%2==0 else 151.),open_side,1.)
		elif i%5 in [1,4]:arch(rock,start+98.,open_side)
		else:wind_farm(scene,layer,frame,start,open_side)
	for k in 2:
		var s:=open_side if k%2==0 else -open_side
		beacon(frame,leds,start+38.+k*129.,s,cold)
	rock.deploy(layer,stone[index])
	frame.deploy(layer,scene.solid)
	leds.deploy(layer,scene.neon,false)

func wind_farm(scene,layer,g,start:float,side:int):
	for j in 3:
		var point:=Track.pos(start+50.+53.*j,(32.+11.*j)*side,11.+rng.randf_range(1.,9.))
		g.rod(point-Vector3.UP*78.,point-Vector3.UP*45.9,1.52,CHALK,12,1.11)
		scene.turbine(layer,g,point)

func outcrop(g,base:Vector3,radius:Vector2,h:float,cold:bool,detail:int):
	var count:int=[24,28,12][detail]
	var shift:=rng.randf_range(-.39,.39)
	var tilt:=Vector3(shift*radius.x,0.,rng.randf_range(-.4,.4)*radius.y)
	var hue:Color
	if cold:hue=Color("202f4a").lerp(Color("456078"),rng.randf())
	else:hue=Color("893822").lerp(Color("c6784b"),rng.randf())
	var shear:=rng.randf_range(-.64,.64)
	var crags:=rng.randf_range(.27,.69)
	var edge:=PackedVector3Array()
	var crest:=PackedFloat32Array()
	for j in count:
		var angle:=j*TAU/count
		var cell:=rng.randf_range(.84,1.08)+.119*sin(angle*3.+shift*8.)+.079*cos(angle*5.+shear)
		edge.append(Vector3((cos(angle)+sin(angle)*shear)*radius.x*cell,0.,sin(angle)*radius.y*cell))
		crest.append(rng.randf_range(-.105,.075)+.08*sin(angle*3.) if cold else rng.randf_range(-.017,.02)+.047*cos(angle*2.))
	var profile=[[0.,1.16],[.27,1.03],[.41,.84],[.45,.82],[.52,.62],[.815,.58],[.868,.53],[.9,.56],[.978,.51],[1.,.45]]
	if cold:profile=[[0.,1.19],[.12,1.08],[.26,.94],[.37,.83],[.46,.78],[.54,.742],[.61,.655],[.76,.47],[.82,.39],[.90,.32],[.975,.19],[1.,.09]]
	if detail==2:profile=[[0.,1.1],[.48,1.],[.86,.73],[.99,.53]] if not cold else [[0.,1.1],[.46,1.],[.75,.71],[1.,.37]]
	var rings:=[]
	for level in profile:
		var ring:=PackedVector3Array()
		var t:float=level[0]
		for j in count:
			var y:=h*t*(1.+crest[j])
			var offset:=edge[j]*(float(level[1])+rng.randf_range(-.044,.044))
			# Break the revolved silhouette into uneven, slanting ridges.
			if cold:
				var ridge:=sin(TAU*j/count)
				offset.z+=ridge*radius.y*crags*t
				y-=h*t*t*absf(ridge)*crags*.54
			else:
				y+=h*t*shear*.157*sin(TAU*j/count)
				offset.x+=radius.x*.054*sin(t*7.+shift)
			var point:Vector3=base+tilt*t+Vector3.UP*y+offset
			ring.append(point)
		rings.append(ring)
	# Shared vertices give the slope mask and lighting continuous normals.
	var first:int=g.points.size()
	var last:=rings.size()-1
	for r in rings.size():
		var ring:PackedVector3Array=rings[r]
		var col:=hue.lerp(Color("523536" if not cold else "273752"),(1.-float(profile[r][0]))*.45)
		for j in count:
			var k:=(j+1)%count
			var climb:Vector3=rings[mini(last,r+1)][j]-rings[maxi(0,r-1)][j]
			var normal:=climb.cross(ring[k]-ring[j-1]).normalized()
			if r==last:normal=normal.lerp(Vector3.UP,.64).normalized()
			g.points.append(ring[j])
			g.normals.append(normal)
			g.colours.append(col)
			if r==last:continue
			var a:int=first+r*count+j
			var b:int=first+r*count+k
			g.faces.append_array(PackedInt32Array([a,b+count,a+count,a,b,b+count]))
	var tip:=base+tilt+Vector3.UP*h*(1.018 if cold else 1.004)
	for j in count:g.tri(rings[last][j],tip,rings[last][(j+1)%count],hue)

func pine(g,p:Vector3,h:float):
	var width:=h*rng.randf_range(.105,.18)
	var ink:=Color("112935").lerp(Color("28545c"),rng.randf())
	var frost:=Color("8da5a9").lerp(Color("d4e5e9"),rng.randf())
	var branches:=RandomNumberGenerator.new()
	branches.seed=hash(p)
	g.rod(p-Vector3.UP*7.,p+Vector3.UP*h*.96,width*.061,DARK,5,width*.017)
	g.rod(p,p+Vector3.UP*h,width*.62,ink,7,0.,false)
	# Individual drooping boughs and broken caps of snow. The separate
	# seed keeps the nearby mountain silhouettes independent of detail.
	for j in 59:
		var t:=float(j)/59.
		var a:=j*2.39996+branches.randf_range(-.44,.44)
		var axis:=Vector3(cos(a),0.,sin(a))
		var span:=width*pow(1.-t,.73)*branches.randf_range(.78,1.24)
		var root:=p+Vector3.UP*h*(.16+.84*t)
		var tip:=root+axis*span-Vector3.UP*(.063*h+span*branches.randf_range(.18,.65))
		var side:=axis.cross(Vector3.UP)*span*.34
		var branch:=root.lerp(tip,.63)
		var col:=frost if branches.randf()<.44 else ink
		g.tri(root,branch+side,tip,col)
		g.tri(root,tip,branch-side,col)
		g.tri(root,tip,root-Vector3.UP*span*.67,ink)
		g.tri(root,root-Vector3.UP*span*.67,tip,ink)

func beacon(g,n,d:float,side:int,cold:bool):
	var b:=Track.basis(d)
	var p:=Track.pos(d,side*10.6)
	var arm:=p+b.x*side*1.7+b.y*6.8
	var hue:=RED if cold else TEAL
	g.beam(p-b.y*41.,p,.76,.76,DARK)
	g.beam(p,arm,.55,.49,CHALK)
	g.beam(p+b.x*side*.17,arm+b.x*side*2.,.19,.25,DARK)
	g.box(arm+b.x*side*1.,Vector3(2.64,.35,.64),DARK,b)
	g.box(arm-b.y*.795,Vector3(.45,1.54,.71),RED,b)
	n.box(arm+b.y*.2,Vector3(.4,.25,.35),CHALK,b)
	n.beam(p+b.z*.27+b.y,arm+b.z*.27-b.y*1.65,.16,.12,hue)

func receiver(g,n,d:float,side:int,m:float):
	# A segmented ceramic radio dish looking towards the open sky.
	var p:=Track.pos(d,side*39.,12.)
	var b:=Basis.from_euler(Vector3(-.57,-.72*side,.0))
	var stem:=p-b.z*1.4
	g.rod(stem-Vector3.UP*63.,stem,2.1*m,CHALK,10,1.26*m)
	g.rod(stem-Vector3.UP*7.,stem,1.57*m,RED,12)
	var r:=12.5*m
	for s in [-1,1]:g.beam(stem-Vector3.UP*6.,p+b.x*s*6.,.76,.91,DARK)
	for j in 32:
		var a:=TAU*j/32.
		var v:=b.x*cos(a)+b.y*sin(a)
		var w:=b.x*cos(a+TAU/32.)+b.y*sin(a+TAU/32.)
		for k in 4:
			var u:float=.1+.225*k
			var h1:=p+b.z*r*.27*u*u
			var h2:=p+b.z*r*.27*pow(u+.225,2.)
			var hue:=RED if k==3 and j%8==0 else (CHALK if j%2 else Color("cccac3"))
			g.quad(h1+v*r*u,h2+v*r*(u+.225),h2+w*r*(u+.225),h1+w*r*u,hue)
			g.beam(h1+v*r*u,h2+v*r*(u+.225),.066,.084,DARK)
		if j%8==0:g.beam(p+v*r*.85+b.z*r*.19,p+b.z*r*.78,.18,.18,DARK)
		g.beam(p+v*r+b.z*r*.27,p+w*r+b.z*r*.27,.26,.38,RED)
	g.rod(p,p+b.z*r*.12,r*.14,DARK,24)
	g.rod(p+b.z*r*.68,p+b.z*r*.81,r*.067,RED,12)
	n.rod(p+b.z*r*.81,p+b.z*r*.86,r*.04,TEAL,12)

func arch(g,d:float,side:int):
	# Wind-eroded natural window parallel to the course.
	var base:=Track.pos(d,side*35.,5.)
	var b:=Basis(Vector3.UP,-.5*side)
	var prev:=PackedVector3Array()
	for j in 25:
		var angle:=PI*j/24.
		var center:=base+b.z*(cos(angle)*21.)+Vector3.UP*sin(angle)*26.
		var radius:=rng.randf_range(3.9,6.1)+pow(absf(cos(angle)),5.)*6.
		var ring:=PackedVector3Array()
		for k in 12:
			var v:=TAU*k/12.
			var along:=b.z*cos(angle)+Vector3.UP*sin(angle)
			ring.append(center+(b.x*cos(v)+along*sin(v))*radius*rng.randf_range(.81,1.09))
		if j>0:
			for k in 12:
				var q:=(k+1)%12
				g.quad(prev[k],ring[k],ring[q],prev[q],Color("c35e37"))
		prev=ring
	for s in [-1,1]:
		var foot:Vector3=base+b.z*(s*21.)
		outcrop(g,foot-Vector3.UP*(foot.y+19.),Vector2(12.,15.),foot.y+29.,false,1)

func cableway(g,n,d:float,side:int):
	var b:=Basis(Vector3.UP,.27*side)
	var p:=Track.center(d)+Vector3.UP*23.
	for s in [-1,1]:
		var mast:Vector3=p+b.x*48.*s
		for k in [-1,1]:
			g.beam(mast+b.x*k*4.-Vector3.UP*75.,mast+b.x*k,.76,.73,CHALK)
			g.beam(mast+b.x*k,mast-b.x*k*1.29-Vector3.UP*12.,.41,.38,RED)
		g.box(mast,Vector3(7.,1.4,2.),RED,b)
	for k in [-1,1]:
		var a:Vector3=p+b.z*2.7*k
		g.beam(a-b.x*175.,a+b.x*175.,.108,.104,DARK)
		for m in 3:
			var at:Vector3=a+b.x*(11.7*k+(m-1)*35.)-Vector3.UP*4.9
			g.beam(at,at+Vector3.UP*4.9,.21,.23,DARK)
			g.plate(at,Vector3(4.4,3.8,3.56),.52,RED,b)
			g.plate(at+Vector3.UP*.29,Vector3(4.52,2.,3.64),.25,Color("163d58"),b)
			g.box(at+Vector3.UP*1.91,Vector3(3.47,.33,2.98),CHALK,b)
			for j in [-1,1]:
				g.box(at+b.x*j,Vector3(.12,3.63,3.67),DARK,b)
				n.box(at+b.x*j*1.68-Vector3.UP*1.19,Vector3(.47,.16,3.58),CHALK,b)
