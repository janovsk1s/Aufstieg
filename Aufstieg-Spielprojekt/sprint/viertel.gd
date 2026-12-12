extends RefCounted

## Hand-placed landmarks and signage on the viaduct. All scenery stays outside
## the three playable lanes. Reuse the mission portraits in the outdoor prints.
const Geo=preload("res://sprint/geo.gd")
const Track=preload("res://sprint/kurs.gd")
const BLACK=Color("111824")
const STEEL=Color("35435a")
const WHITE=Color("ede9da")
const YELLOW=Color("d4ff19")
const RED=Color("fa4113")
const BLUE=Color("1744c8")
const TURQUOISE=Color("218e8e")
const COPPER=Color("38877c")
const BRASS=Color("db9937")
const GLASS=Color("152f59")
const SKIN=preload("res://art/pulse/team.png")
var city
var prints:StandardMaterial3D
var rng:=RandomNumberGenerator.new()
var trains=[]
var boards=[]
var g
var l

func setup(world):
	city=world
	rng.seed=4014
	prints=StandardMaterial3D.new()
	prints.albedo_texture=SKIN
	prints.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	prints.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func build(part:Node3D,index:int,concrete,lights):
	g=concrete
	l=lights
	var start:=Track.LENGTH*index
	match index:
		0:
			poster(part,47.,1,0,9.3)
			bridge(63.,-1)
			livery(part,120.,1,0)
		1:
			poster(part,start+92.,-1,1,7.8)
			kites(start+35.,1)
			kites(start+112.,-1)
			livery(part,start+143.,-1,1)
		2:
			poster(part,start+134.,1,2,9.8)
			platform(part,start)
		3:
			poster(part,start+53.,1,3,11.3)
			arc(start+91.,-1)
			livery(part,start+136.,-1,3)
		4:
			altstadt(start)
			livery(part,start+125.,1,4)
		5:
			kites(start+63.,1)
			kites(start+71.,-1)
	g=null
	l=null

func poster(part:Node3D,d:float,signum:int,who:int,width:float):
	var centre:=Track.pos(d,signum*(13.3+width*.13),width*.56)
	var b:=Track.basis(d)*Basis(Vector3.UP,-signum*.49)
	var x:=b.x*width*.5
	var y:=b.y*width*.711
	var k:Color=[YELLOW,RED,Color("75d9ff"),Color("c69cff")][who]
	for side in [-1,1]:
		var pillar:Vector3=centre+x*.75*side-b.z*.53
		g.box(pillar-b.y*10.,Vector3(.78,31.,.71),STEEL,b)
		g.beam(pillar-y-b.y*4.,centre-y,1.,.51,WHITE,b.z)
	g.plate(centre-b.z*.48,Vector3(width+.75,width*1.422+.75,.98),.32,BLACK,b)
	g.box(centre+y+b.y*.17,Vector3(width+.33,.22,.33),k,b)
	g.box(centre-y-b.y*.18,Vector3(width+.33,.29,.27),k,b)
	g.box(centre+signum*x+signum*b.x*.53,Vector3(.26,width*1.33,.68),WHITE,b)
	var display:=Geo.new()
	display.uvs=true
	var origin:=Vector2((who%2)*.5,int(who/2)*.5)
	var p:=centre+b.z*.035
	display.quad(p-x-y,p+x-y,p+x+y,p-x+y,Color.WHITE,origin+Vector2(.009,.484),origin+Vector2(.491,.022))
	var portrait=display.deploy(part,prints,false)
	boards.append([portrait,night_sign(part,p,b,width,k,who)])
	# Ribbed cap and bright slashes are visible edge-on in the pass.
	for j in 4:
		var spot:=p+x*signum*.89-y*.98+b.z*.088+Vector3.UP*(.33+j*.23)
		l.box(spot,Vector3(.78,.117,.11),WHITE if j%2 else k,b)
	for j in 6:
		var pt:=p-x*signum*1.049+y*(.69-j*.057)
		l.box(pt,Vector3(.29,.169,.17),k,b)

func night_sign(part,origin,b,width,tone,who):
	# FLUX swaps the course portraits for illuminated race placards.
	var board=Node3D.new()
	part.add_child(board)
	board.transform=Transform3D(b,origin)
	var g1=Geo.new()
	var mark=Geo.new()
	g1.plate(Vector3.ZERO,Vector3(width,width*1.42,.09),.16,BLACK)
	var z=Vector3.BACK*.081
	var color=[YELLOW,RED,Color("53ecff"),Color("fc46bd")][who]
	for i in 12:
		var pos=Vector3(width*(i-5.5)*.069,-.62*width,.083)
		mark.box(pos,Vector3(.048*width,.03*width,.06),tone if i<9 else WHITE)
	for i in 3:
		var start=Vector3(0.,width*(.489-i*.179),.09)
		for dir in [-1,1]:
			mark.beam(start,start+Vector3(dir*.341,-.191,0)*width,.08,width*.082,WHITE if i==0 else color,Vector3.UP)
	mark.box(Vector3(.0,width*.599,.112),Vector3(width*.79,width*.037,.088),color)
	city.lettering(board,"FLUX",z+Vector3.DOWN*width*.265,.295*width,WHITE,Basis.IDENTITY,true)
	city.lettering(board,"W I E N   /   2 0 9 1",z+Vector3.DOWN*width*.455,.069*width,color)
	g1.deploy(board,city.solid,false)
	mark.deploy(board,city.neon,false)
	board.hide()
	return board

func posters(freerun):
	for pair in boards:
		pair[0].visible=not freerun
		pair[1].visible=freerun

func livery(part:Node3D,d:float,side:int,index:int):
	var at:=Track.pos(d,side*12.5,4.7)
	var b:=Track.basis(d)*Basis(Vector3.UP,-side*.87)
	var under:=at-b.y*3.47
	var accent:Color=Track.ACCENT[index]
	for s in [-1,1]:
		g.box(under+b.x*s*6.-b.y*7.,Vector3(.66,19.,1.),STEEL,b)
	g.plate(at,Vector3(17.,6.05,1.08),.41,BLACK,b)
	g.box(at-b.y*2.35+b.z*.55,Vector3(16.74,.81,.1),accent,b)
	g.box(at+b.y*2.74+b.z*.55,Vector3(16.44,.35,.15),WHITE,b)
	for i in 3:
		var base:=at+b.x*(-7.43+i*1.01)+b.y*.31+b.z*.58
		l.beam(base-b.y*1.71,base+b.y*1.71+b.x*1.64,.18,.72,YELLOW if i==2 else accent,b.x)
	city.lettering(part,Track.SIGN[index],at+b.y*.44+b.x*2.29+b.z*.63,2.39,WHITE,b,true)

func bridge(d:float,side:int):
	# A swept, single-sided white pylon on the canal. The deck passes
	# beneath the cantilever and stays free of cables.
	var base:=Track.pos(d,side*9.36,-28.)
	var neck:=Track.pos(d,side*9.36,8.5)
	var top:=Track.pos(d+7.,side*3.16,30.5)
	g.beam(base,neck,2.62,3.8,WHITE)
	g.beam(neck,top,2.56,2.33,WHITE)
	g.beam(neck+Vector3.UP*2.,top+Vector3.UP*.85,1.92,1.65,BLUE)
	for s in [-1,1]:
		for j in 6:
			var u:float=.36+.112*j
			var foot:=Track.pos(d+s*(9.+5.32*j),side*7.27,-1.7)
			var head:=neck.lerp(top,u)
			g.rod(foot,head,.085 if j%2 else .126,WHITE,6)
			g.rod(foot,foot.lerp(head,.11),.19,RED,7)
	g.rod(top,top+Vector3.UP*1.3,.52,BLACK,8)
	l.rod(top+Vector3.UP*1.3,top+Vector3.UP*1.93,.44,RED,8)

func kites(d:float,side:int):
	for row in 2:
		var a:=Track.pos(d+9.*row,side*8.46,10.3+row)
		var b:=Track.pos(d+4.+9.*row,-side*8.46,10.3+row)
		for p in [a,b]:
			g.rod(p-Vector3.UP*17.,p+Vector3.UP*.4,.116,BLACK,7)
			l.rod(p+Vector3.UP*.4,p+Vector3.UP*.71,.23,RED,6)
		for j in 20:
			var u:=float(j)/20.
			var v:=float(j+1)/20.
			var from:=a.lerp(b,u)-Vector3.UP*sin(PI*u)*2.12
			var to:=a.lerp(b,v)-Vector3.UP*sin(PI*v)*2.12
			g.beam(from,to,.034,.043,BLACK)
			var tip:=from.lerp(to,.58)+Vector3(.14,-1.06,-.39)
			var col:Color=[RED,WHITE,BLUE,YELLOW][(j+row*2)%4]
			g.tri(from,to,tip,col)
			g.tri(to,from,tip,col)

func arc(d:float,side:int):
	var b:=Track.basis(d)
	# A freestanding orbital sculpture hung outside the city crossing.
	var middle:=Track.pos(d,side*17.,6.)
	var iron:Color=Color("4425ad")
	for i in 4:
		var r:=12.5-i*.92
		var place:=middle+Vector3.BACK*float(i)*.67
		var t:=b*Basis(Vector3.UP,.27-i*.23)*Basis(Vector3.RIGHT,-.21+i*.13)
		g.hoop(place,t.x,t.y,r,.63,.77,iron if i%2 else RED,48)
		l.hoop(place+t.z*.42,t.x,t.y,r-.16,.22,.074,WHITE if i%2 else RED,48)
	for s in [-1,1]:
		g.rod(middle+Vector3(s*2.2,-28.,0),middle+Vector3(s*2.2,0.,0),.87,STEEL,8)
	g.rod(middle-b.z*1.7,middle+b.z*1.7,3.63,BLACK,24)
	g.rod(middle+b.z*1.7,middle+b.z*2.,3.31,WHITE,24)
	l.hoop(middle+b.z*2.,b.x,b.y,2.95,.62,.3,RED,32)

func platform(part:Node3D,start:float):
	var colour:=Color("d62323")
	for k in range(-12,64):
		var d:=start+3*k
		var p:=Track.pos(d,-10.42,-.25)
		var q:=Track.pos(d+3.,-10.42,-.25)
		g.beam(p-Vector3.UP*.38,q-Vector3.UP*.38,5.6,.81,STEEL)
		for s in [-1,1]:
			var a:=Track.pos(d,-10.42+.85*s,.04)
			var b:=Track.pos(d+3,-10.42+.85*s,.04)
			g.beam(a,b,.129,.15,WHITE)
		if k%6==0:
			g.box(p-Vector3.UP*18.,Vector3(2.1,35.,3.),WHITE)
			g.beam(p-Vector3.RIGHT*2.67,p-Vector3.RIGHT*2.67+Vector3.UP*6.,.32,.37,BLACK)
	# Station clock with recessed enamel face.
	for k in 2:
		var d:=start+39.+k*42.
		var at:=Track.pos(d,5.72,5.06)
		var b:=Track.basis(d)
		g.beam(at+b.y,at+b.y*3.1,.19,.3,STEEL)
		g.rod(at-b.z*.39,at+b.z*.42,1.34,BLACK,32)
		l.rod(at+b.z*.42,at+b.z*.44,1.19,WHITE,32)
		for j in 12:
			var u:=float(j)*PI/6.
			var axis:Vector3=b.y*cos(u)+b.x*sin(u)
			g.beam(at+b.z*.482+axis*.91,at+b.z*.482+axis*1.11,.092,.053,BLACK,b.z)
		var o:=at+b.z*.511
		g.beam(o,o+b.y*.69-b.x*.25,.138,.14,BLACK,b.z)
		g.beam(o,o+b.x*.83+b.y*.14,.128,.08,RED,b.z)
	var cars:=Geo.new()
	var lit:=Geo.new()
	cars.plate(Vector3(0,1.66,0),Vector3(3.47,3.04,11.56),.59,WHITE)
	cars.plate(Vector3(0,2.035,0),Vector3(3.57,1.73,11.59),.34,BLACK)
	cars.plate(Vector3(0,.71,0),Vector3(3.47,.74,11.64),.25,colour)
	cars.plate(Vector3(0,2.,5.828),Vector3(2.97,1.35,.17),.25,GLASS)
	cars.plate(Vector3(0,2.65,5.93),Vector3(1.37,.35,.08),.09,BLACK)
	lit.box(Vector3(0,2.68,5.98),Vector3(.88,.16,.03),YELLOW)
	cars.box(Vector3(0,3.285,0),Vector3(2.66,.47,7.26),STEEL)
	for s in [-1,1]:
		lit.box(Vector3(s*1.15,.88,5.86),Vector3(.65,.227,.157),WHITE)
		cars.box(Vector3(0,.13,s*4.),Vector3(2.22,.44,2.6),BLACK)
		for j in 6:
			var z:float=(float(j)-2.5)*1.78
			if j==1 or j==4:
				cars.box(Vector3(s*1.79,1.66,z),Vector3(.16,2.57,1.75),colour)
				for k in [-1,1]:
					cars.box(Vector3(s*1.882,2.05,z+k*.367),Vector3(.052,1.17,.54),GLASS)
			else:
				cars.box(Vector3(s*1.79,2.04,z),Vector3(.12,1.33,1.58),GLASS)
				lit.box(Vector3(s*1.86,2.52,z),Vector3(.05,.091,1.55),Color("ffb454"))
	var hull=cars.mesh(city.solid)
	var lamps=lit.mesh(city.neon)
	for j in 4:
		var car:=Node3D.new()
		part.add_child(car)
		for mesh in [hull,lamps]:
			var m:=MeshInstance3D.new()
			m.mesh=mesh
			car.add_child(m)
		trains.append(car)

func altstadt(start:float):
	var plaster:=Color("ddc6a9")
	var brick:=Color("87342d")
	for i in 4:
		var d:=start+17.+i*43.
		var original:=Track.center(d)+Vector3(-22.,0.,0.)
		var h:float=[7.2,11.7,6.6,10.5][i]
		var at:=original+Vector3.UP*h
		var tint:=plaster if i%2 else WHITE
		g.box(at-Vector3.UP*12.3,Vector3(14.,25.,39.),tint)
		var cornice:=at+Vector3.UP*.46
		g.box(cornice,Vector3(15.,.69,39.82),WHITE)
		for j in 7:
			var x:Vector3=at+Vector3(7.23,0,(j-3)*5.31)
			g.box(x-Vector3.UP*8.15,Vector3(.64,16.,.48),WHITE)
			for k in 4:
				var p:Vector3=x-Vector3.UP*(2.5+4.*k)+Vector3.BACK*2.52
				g.box(p,Vector3(.24,2.31,1.78),GLASS)
				g.box(p+Vector3.RIGHT*.16,Vector3(.126,2.37,.17),WHITE)
				g.box(p+Vector3.UP*.42+Vector3.RIGHT*.16,Vector3(.129,.13,1.86),WHITE)
				g.box(p+Vector3.UP*1.22,Vector3(.72,.24,2.25),WHITE)
		for j in [-1,1]:
			g.box(cornice+Vector3(j*3.71,2.05,0),Vector3(8.63,.65,39.91),COPPER if i%2 else brick,Basis(Vector3.BACK,-j*.47))
		if i in [1,3]:
			for side in [-1,1]:
				var p:Vector3=at+Vector3(2.43,0,side*15.51)
				cupola(p,3.2,tint)
		else:
			var tip:=at+Vector3.UP*5.7
			g.box(at,Vector3(9.4,11.4,8.5),tint)
			cupola(tip,5.1,tint)
	# Sunlit spire over the turn, set back from the rail.
	var base:=Track.center(start+130.)+Vector3(28.,-20.,0.)
	g.box(base+Vector3.UP*21.,Vector3(7.6,42.,7.6),plaster)
	for s in [-1,1]:
		for z in [-1,1]:
			var o:=base+Vector3(3.83*s,0.,3.83*z)
			g.rod(o,o+Vector3.UP*47.,.95,WHITE,6,.47)
			g.rod(o+Vector3.UP*47.,o+Vector3.UP*51.7,.89,BRASS,6,.01)
	for k in 4:
		var q:Vector3=base+Vector3(-3.85,36.57,(k-1.5)*1.45)
		g.box(q,Vector3(.36,6.12,.97),BLACK)
		g.box(base+Vector3((k-1.5)*1.45,36.57,3.85),Vector3(.97,6.12,.36),BLACK)
	var top:=base+Vector3.UP*42.
	g.rod(top,top+Vector3.UP*25.,5.7,COPPER,8,.01)
	for k in 13:
		var place:=top+Vector3.UP*float(k)*1.78
		g.rod(place,place+Vector3.UP*.42,5.9-float(k)*.407,WHITE,8)
	g.rod(top+Vector3.UP*23.,top+Vector3.UP*29.,.35,BRASS,6,.05)

func cupola(pos:Vector3,r:float,tint:Color):
	var o:=pos+Vector3.UP*r
	g.rod(pos-Vector3.UP*.59,o,r,tint,16)
	g.rod(o-Vector3.UP*.4,o+Vector3.UP*.1,r*1.1,WHITE,20)
	for i in 6:
		var a:=i*1.45/6.
		var b:=(i+1)*1.45/6.
		g.rod(o+Vector3.UP*sin(a)*r,o+Vector3.UP*sin(b)*r,r*cos(a),COPPER,20,r*cos(b))
	for k in 12:
		var v:=Vector3(cos(k*PI/6.),0.,sin(k*PI/6.))
		g.rod(pos+v*r,o+v*r,r*.041,WHITE,6)
		for i in 4:
			var a:=i*PI/8.
			var b:=(i+1)*PI/8.
			g.beam(o+(Vector3.UP*sin(a)+v*cos(a))*r,o+(Vector3.UP*sin(b)+v*cos(b))*r,.11,.11,BRASS)
	o+=Vector3.UP*r
	g.rod(o,o+Vector3.UP*1.31,r*.21,WHITE,10)
	g.rod(o+Vector3.UP*1.31,o+Vector3.UP*3.14,r*.25,BRASS,10,.031)

func update(distance:float,move:bool):
	var start:=Track.LENGTH*2.
	if distance<start-215. or distance>start+191.:return
	for j in trains.size():
		var car:Node3D=trains[j]
		var u:float=(clampf(132.-1.17*(distance-start),-35.,152.) if move else 57.)+j*11.97
		var d:=start+u
		car.transform=Transform3D(Track.basis(d),Track.pos(d,-10.42,.19))
