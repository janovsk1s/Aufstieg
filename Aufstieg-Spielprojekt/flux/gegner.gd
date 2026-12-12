extends RefCounted

## Modular, articulated machines. Meshes are shared by every formation.
## The two wing pivots deploy independently of the face and its spinning iris.
const Geo=preload("res://sprint/geo.gd")
const L=preload("res://flux/strecken.gd")
const BLACK=Color("090e1b")
const STEEL=Color("30354b")
const EDGE=Color("777f92")
const WHITE=Color("f4f4e3")
const GOLD=Color("ffb620")
const ENAMEL=[BLACK,Color("f62b29"),Color("164bfa"),Color("ff4911"),Color("a449fa"),GOLD]
const LED=[BLACK,Color("ff334d"),Color("53f3ff"),Color("ff9c14"),Color("ff448e"),Color("ffee54")]
var cache={}
var solid
var light

func prepare(city):
	solid=city.solid.duplicate()
	solid.set_shader_parameter("fill",.35)
	solid.set_shader_parameter("gloss",.67)
	light=city.neon

func add_mesh(root,m,cast=true):
	var mesh=MeshInstance3D.new()
	mesh.mesh=m
	if not cast:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	return mesh

func body(k,boss):
	var g=Geo.new()
	var n=Geo.new()
	var tint=ENAMEL[L.CROWN if boss else k]
	var glow=LED[L.CROWN if boss else k]
	var sweep=k in [L.GLIDER,L.RUNNER]
	var low=k==L.RUNNER
	# Octagonal ceramic fairings, recessed black visor and exposed neck.
	g.plate(Vector3(0,.01,-.21),Vector3(1.46,1.14,1.32),.34,STEEL)
	g.plate(Vector3(.0,.02,-.64),Vector3(1.24,1.04,.89),.24,BLACK)
	g.plate(Vector3(.0,-.17,.03),Vector3(1.32,.96,1.07),.27,WHITE)
	g.plate(Vector3(.0,.12,.19),Vector3(1.63,1.06,1.07),.29,tint)
	g.plate(Vector3(.0,.06,.52),Vector3(1.7,.83,.62),.306,BLACK)
	g.plate(Vector3(.0,-.375,.49),Vector3(.92,.47,.47),.13,BLACK)
	g.plate(Vector3(.0,-.462,.513),Vector3(.64,.289,.51),.112,tint)
	g.plate(Vector3(0,-.556,.582),Vector3(.39,.21,.418),.078,STEEL)
	n.box(Vector3(.0,-.56,.799),Vector3(.23,.044,.023),glow)
	for side in [-1,1]:
		var tilt=Basis(Vector3.BACK,side*.26)
		g.plate(Vector3(.487*side,.39,.721),Vector3(.93,.22,.33),.09,WHITE if not boss else GOLD,tilt)
		g.plate(Vector3(.59*side,-.23,.618),Vector3(.606,.227,.4),.065,STEEL,tilt)
		n.plate(Vector3(.501*side,.08,.844),Vector3(.505,.126,.063),.05,glow,tilt)
		n.box(Vector3(.538*side,.102,.882),Vector3(.363,.036,.014),WHITE,tilt)
		g.plate(Vector3(.84*side,.076,.163),Vector3(.35,.746,.742),.12,tint,tilt)
		for j in 3:
			g.plate(Vector3((.83+.027*j)*side,.0-.083*j,.557),Vector3(.23,.043,.15),.012,BLACK,tilt)
		for j in 2:
			n.box(Vector3((.68+.107*j)*side,.46+.03*j,.898),Vector3(.064,.12,.02),glow,tilt)
		g.plate(Vector3(.44*side,.516,-.057),Vector3(.54,.36,.95),.12,tint)
		var spike=Vector3(1.08*side,1.15,-.5) if not sweep else Vector3(1.46*side,.76,-.22)
		if low:spike=Vector3(1.51*side,.53,.2)
		if boss:spike=Vector3(1.49*side,1.54,-.58)
		var base=Vector3(.5*side,.44,-.13)
		g.beam(base,spike,.27,.25,BLACK,Vector3.BACK)
		g.beam(base+Vector3.BACK*.06,base.lerp(spike,.83)+Vector3.BACK*.08,.31,.29,tint,Vector3.BACK)
		n.beam(base+Vector3.BACK*.23,base.lerp(spike,.8)+Vector3.BACK*.23,.078,.036,glow,Vector3.BACK)
		if not sweep:
			var joint=Vector3(side*.826,-.52,-.08)
			var elbow=Vector3(side*1.013,-.814,.34)
			var end=Vector3(side*.80,-1.14,.91)
			g.beam(Vector3(side*.493,-.243,-.13),joint,.27,.25,BLACK)
			g.plate(joint,Vector3(.32,.33,.31),.094,EDGE,tilt)
			g.beam(joint,elbow,.19,.23,STEEL)
			g.plate(elbow,Vector3(.35,.42,.29),.076,tint,tilt)
			g.rod(elbow,end,.15,BLACK,6,.019)
			n.beam(elbow+Vector3.UP*.058,elbow.lerp(end,.91)+Vector3.UP*.048,.056,.042,glow)
		if low:
			for z in [-.48,.29]:
				g.rod(Vector3(side*.56,-.52,z),Vector3(side*.99,-.52,z),.4,BLACK,14)
				g.rod(Vector3(side*.96,-.52,z),Vector3(side*1.04,-.52,z),.22,EDGE,10)
	# Iris: three real rings over a luminous core. Front faces look down +Z.
	var eye=Vector3(.0,.039,.84)
	g.hoop(eye,Vector3.RIGHT,Vector3.UP,.411,.13,.174,STEEL,12)
	g.hoop(eye+Vector3.BACK*.07,Vector3.RIGHT,Vector3.UP,.35,.13,.11,BLACK,24)
	n.hoop(eye+Vector3.BACK*.133,Vector3.RIGHT,Vector3.UP,.283,.046,.026,glow,30)
	g.rod(eye,eye+Vector3.BACK*.139,.241,BLACK,24)
	n.rod(eye+Vector3.BACK*.14,eye+Vector3.BACK*.204,.18,Color("ff1642") if boss else glow,16,.129)
	n.rod(eye+Vector3.BACK*.207,eye+Vector3.BACK*.218,.094,WHITE,16,.081)
	if boss:
		g.plate(Vector3(0,.64,-.25),Vector3(1.62,.35,.59),.105,GOLD)
		for j in range(-2,3):
			var h=1.1+.63*float(2-abs(j))*.5
			var base=Vector3(j*.297,.71,-.25)
			var end=Vector3(j*.402,h,-.415)
			g.rod(base,end,.183,GOLD,5,.028)
			n.rod(end,end+Vector3.UP*.12,.063,WHITE,6,.004)
		var halo=Vector3(0,.114,-.99)
		n.hoop(halo,Vector3.RIGHT,Vector3.UP,1.68,.041,.046,Color("ff9b27"),48)
		for i in 12:
			n.hoop(halo,Vector3.RIGHT,Vector3.UP,1.76,.112,.05,glow,4,TAU*i/12.,TAU*.068)
	var spin=Geo.new()
	for i in 8:
		spin.hoop(Vector3.ZERO,Vector3.RIGHT,Vector3.UP,.392,.071,.036,WHITE if i%2==0 else glow,3,TAU*i/8.,.338)
	return [g.mesh(solid),n.mesh(light),spin.mesh(light)]

func wing(k,side,boss):
	var g=Geo.new()
	var n=Geo.new()
	var rotor=Geo.new()
	var col=ENAMEL[L.CROWN if boss else k]
	var glow=LED[L.CROWN if boss else k]
	var span=k in [L.GLIDER,L.RUNNER]
	var at=Vector3(.495*side,.05,-.135)
	var joint=Vector3(-.25*side,0,0)
	var hub=at+Vector3(.09*side,.05,-.002)
	g.beam(joint,at,.32,.28,BLACK)
	g.rod(at-Vector3.BACK*.29,at+Vector3.BACK*.21,.495,STEEL,12)
	g.hoop(hub,Vector3.RIGHT,Vector3.UP,.58,.187,.671,BLACK,12)
	g.hoop(hub+Vector3.BACK*.25,Vector3.RIGHT,Vector3.UP,.56,.14,.26,col,12)
	g.hoop(hub+Vector3.BACK*.33,Vector3.RIGHT,Vector3.UP,.471,.055,.12,WHITE,16)
	n.hoop(hub+Vector3.BACK*.36,Vector3.RIGHT,Vector3.UP,.422,.056,.07,glow,24)
	for i in 6:
		var r=Basis(Vector3.BACK,TAU*float(i)/6.)
		rotor.plate(r*Vector3(.06,.232,0),Vector3(.139,.246,.076),.038,EDGE,r*Basis(Vector3.BACK,.36))
	rotor.rod(Vector3.FORWARD*.02,Vector3.BACK*.07,.139,BLACK,8,.117)
	if not span:
		var fin=hub+Vector3(.53*side,.821,-.28)
		g.beam(hub+Vector3(.22*side,.25,0),fin,.227,.185,col,Vector3.FORWARD)
		n.beam(fin,fin+Vector3(.061*side,.162,0),.142,.092,glow)
		var tip=hub+Vector3(.379*side,-.716,-.31)
		g.beam(hub+Vector3(.074*side,-.19,0),tip,.26,.23,WHITE)
		g.box(tip,Vector3(.264,.21,.32),col)
	else:
		var dir=1. if k==L.RUNNER else -1.
		var basic=Vector3(side*2.12,.071,-.178)
		var tilt=Basis(Vector3.BACK,side*.056)
		g.plate(basic,Vector3(4.37,1.09,1.01),.206,BLACK,tilt)
		g.plate(basic+Vector3.BACK*.141,Vector3(4.19,.963,1.038),.192,col,tilt)
		for i in 3:
			var pos=Vector3((1.57+i*1.022)*side,.044+.064*i,.436)
			g.plate(pos,Vector3(.98,.755,.219),.083,BLACK,tilt)
			for h in [-1,1]:
				var p=pos+Vector3(h*.322,-.123*dir,.12)
				n.beam(p,pos+Vector3(0,.142*dir,.12),.071,.133,WHITE)
		var cap=Vector3(4.12*side,.17,-.038)
		g.plate(cap,Vector3(.393,1.26,1.27),.133,WHITE,tilt)
		n.plate(cap+Vector3.BACK*.658,Vector3(.269,.884,.04),.059,glow,tilt)
		n.box(Vector3(side*2.5,.082+dir*.55,.421),Vector3(3.21,.085,.084),glow,tilt)
	return [g.mesh(solid),n.mesh(light),rotor.mesh(solid),hub+Vector3.BACK*.281]

func spawn(parent,kind:int,boss:=false):
	var code=kind+(16 if boss else 0)
	if not cache.has(code):
		cache[code]=[body(kind,boss),wing(kind,-1,boss),wing(kind,1,boss)]
	var parts=cache[code]
	var node=Node3D.new()
	parent.add_child(node)
	var core=Node3D.new()
	node.add_child(core)
	add_mesh(core,parts[0][0])
	add_mesh(core,parts[0][1],false)
	var eye=add_mesh(core,parts[0][2],false)
	eye.position=Vector3(.0,.039,.953)
	var arms=[]
	for j in 2:
		var w=Node3D.new()
		core.add_child(w)
		var part=parts[1+j]
		w.position=Vector3(-.93 if j==0 else .93,-.016,-.195)
		add_mesh(w,part[0])
		add_mesh(w,part[1],false)
		var rotor=add_mesh(w,part[2],false)
		rotor.position=part[3]
		arms.append([w,rotor])
	if kind==L.RUNNER:core.scale=Vector3(1.,.57,1.)
	elif kind==L.GLIDER:core.scale=Vector3(1.,1.15,1.)
	elif boss:core.scale=Vector3(.98,1.14,1.)
	else:core.scale=Vector3(.875,.89,.92)
	return {"node":node,"core":core,"eye":eye,"arms":arms,"kind":kind,"boss":boss}

func pose(rig,t,deploy,quiet):
	var roll=0. if quiet else .064*sin(t*4.9)
	var sweep=rig.kind==L.RUNNER or rig.kind==L.GLIDER
	rig.eye.rotation.z=-t*3.64
	for j in 2:
		var s=-1. if j==0 else 1.
		var pair=rig.arms[j]
		pair[1].rotation.z=s*t*24.1
		pair[0].rotation.z=s*(roll*(.15 if sweep else 1.)+(.03 if sweep else .12)+(1.-deploy)*.36)
		pair[0].rotation.y=s*(1.-deploy)*(1.08 if sweep else .72)
