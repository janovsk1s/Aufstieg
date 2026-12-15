extends RefCounted

## Each sector is a continuous extension of the road, in world coordinates.
## Meshes are built on first entry and reused by every retry and level switch.
const T=preload("res://sprint/kurs.gd")
const Geo=preload("res://sprint/geo.gd")
const Routes=preload("res://flux/strecken.gd")
const INK=Color("111728")
const STEEL=Color("36445c")
const LIGHT=Color("fffae9")
const MILK=Color("dee2dd")
const LIME=Color("d8ff14")
const LAVA=Color("ff4721")
const SKY=Color("51f6ff")
const BLUE=Color("164ae6")
const SECTOR=["WERFT","OSTHAFEN","FREUDENAU","PARK","GÄRTEN","SPEICHER","KAISERKAI","UFER","KRAFTWERK","AUSSENRING","KRONE","HORIZONT","SÜDEN","SÜDEN"]
const PAINT=[1,0,2,5,2,3,1,0,4,0,5,2,0,0]
var rng=RandomNumberGenerator.new()
var city
var part
var g
var n
var glass
var start:float
var index:int
var ink:Color

func build(scene):
	city=scene
	rng.seed=502190
	var count=ceili((Routes.LEVELS.back().end+440.)/T.LENGTH)
	for i in range(city.city_blocks.size(),count):
		index=i-6
		start=i*T.LENGTH
		part=Node3D.new()
		part.name="Flux_%02d"%i
		city.add_child(part)
		city.city_blocks.append(part)
		part.hide()
		ink=T.ACCENT[PAINT[index]]
		city.road(part,i,PAINT[index])
		part=city.landscape.city_group(part)
		g=Geo.new()
		n=Geo.new()
		glass=Geo.new()
		cityscape()
		match index:
			0,1:port()
			2,7:viaduct()
			3,4:garden()
			5,8:plant()
			6,9:skyway()
			_:finale()
		pylon(22.5,-1 if index%2 else 1)
		pylon(157.5,1 if index%2 else -1)
		city.foliage.finish(part)
		g.deploy(part,city.solid)
		n.deploy(part,city.neon,false)
		glass.deploy(part,city.windows_mat,false)
	city.landscape.select(city,city.landscape.index)
	city.season.select(city,city.season.choice)
	g=null
	n=null
	glass=null

func cityscape():
	# A low riverside edge opens the view of a second, taller skyline.
	var river_side=1 if index%2 else -1
	g.box(Vector3(.0,-28.,-start-108.),Vector3(1250.,1.4,216.),Color("23527f"))
	for side in [-1,1]:
		var open=side==river_side and index in [0,1,2,4,7,10]
		for k in 6:
			var d=start+18.+k*36.
			var pos=T.center(d)
			var floor=Vector3(pos.x+side*rng.randf_range(38.,55.),-23.,-d)
			var h=rng.randf_range(53.,121.) if not open else rng.randf_range(21.,41.)
			if k%3==index%3:
				city.rounded_block(g,glass,n,floor,h,ink)
			else:
				city.highrise(g,glass,n,floor,Vector3(rng.randf_range(18.,26.),h,28.),ink,index*2+k)
			# Lower layers and aerials behind the playable set.
			for j in 3:
				var reach=rng.randf_range(90.,236.)
				var p=Vector3(side*reach,-31,-d+rng.randf_range(-18.,18.))
				var a=rng.randf_range(78.,181.) if j==2 else rng.randf_range(50.,110.)
				var w=rng.randf_range(18.,38.)
				var tone:Color=[Color("485779"),Color("94a8c0"),Color("405b74")][j]
				glass.box(p+Vector3.UP*a*.5,Vector3(w,a,31.),tone)
				for m in range(0,int(a),9):g.box(p+Vector3.UP*m,Vector3(w+.6,1.6,31.7),STEEL)
				g.box(p+Vector3.UP*a,Vector3(w+.6,1.66,31.7),MILK)
				g.box(p+Vector3.UP*(a+2.),Vector3(w*.67,3.,18.),STEEL)
				n.box(p+Vector3.UP*(a-2.),Vector3(w+.4,.38,31.4),LIGHT)
				if j==2:
					g.rod(p+Vector3.UP*a,p+Vector3.UP*(a+17.),.41,STEEL,6,.22)
					n.box(p+Vector3.UP*(a+17.),Vector3(.66,.93,.66),LAVA)

func pylon(offset,side):
	var d=start+offset
	var p=T.pos(d,8.35*side,4.55)
	var b=T.basis(d)*Basis(Vector3.UP,-.53*side)
	g.box(p-b.y*6.,Vector3(.53,24.,.57),STEEL,b)
	g.plate(p,Vector3(4.72,7.44,.52),.41,INK,b)
	g.plate(p+b.y*1.72+b.z*.28,Vector3(4.2,3.04,.18),.13,ink,b)
	n.box(p-b.y*3.1+b.z*.28,Vector3(4.24,.23,.093),LIME,b)
	city.lettering(part,"%02d"%(index+7),p+b.y*1.71+b.z*.39,1.86,LIGHT,b,true)
	city.lettering(part,SECTOR[index],p-b.y*.66+b.z*.31,.51 if SECTOR[index].length()>8 else .58,LIGHT,b,true)
	for m in 5:
		var q=p+b.x*(m-2)*.71-b.y*1.94+b.z*.32
		n.beam(q-b.x*.21-b.y*.47,q+b.x*.21+b.y*.47,.11,.41,LIME if m>=2 else LIGHT,b.x)

func port():
	# Gantries on the quay and stacks of ribbed freight containers.
	for side in [-1,1]:
		for j in 5:
			var d=start+22.+j*41.
			var o=T.pos(d,side*19.,-3.)
			var b=T.basis(d)
			g.box(o-b.y*12.,Vector3(13.45,24.,39.),STEEL,b)
			for k in 3:
				for h in (1+(j+k+index)%3):
					var q=o+b.y*(1.55+h*3.14)+b.z*(k-1)*12.55
					var tone:Color=[LAVA,INK,BLUE,MILK,Color("128395")][(j+h+k*2+index)%5]
					g.plate(q,Vector3(8.7,3.12,12.16),.14,tone,b)
					for m in 8:g.box(q-b.x*side*4.32+b.z*(m-3.5)*1.48,Vector3(.29,2.77,.25),tone.lightened(.1),b)
					n.box(q-b.x*side*4.51+b.y*1.23,Vector3(.12,.113,11.9),SKY if h==1 else LIGHT,b)
		for j in 2:
			var q=T.pos(start+65.+j*103.,24.*side,2.)
			var o=q+Vector3.UP*(32.+j*6.)
			for s in [-1,1]:
				g.beam(q+Vector3(s*5.,-12.,0.),o+Vector3(s*1.4,0,0),1.57,2.,LAVA)
			g.box(o,Vector3(37.,2.86,3.25),LAVA)
			g.box(o+Vector3.UP*2.,Vector3(37.,1.47,3.77),INK)
			var cabin=o-Vector3.RIGHT*side*9.
			glass.box(cabin+Vector3.DOWN*2.,Vector3(3.55,3.17,4.35),SKY)
			g.box(cabin+Vector3.DOWN*3.55,Vector3(4.11,.42,4.63),MILK)
			for s in [-1,1]:
				var hinge=o-Vector3.RIGHT*(13.*side+s)
				g.rod(hinge,hinge-Vector3.UP*12.,.075,INK,5)
				n.box(o+Vector3.RIGHT*s*17.,Vector3(.91,.67,3.47),LIME)
			g.box(o-Vector3(13.*side,12.,0),Vector3(3.,1.,2.34),LIME)

func viaduct():
	# A single-sided cable bridge with an open centre and clear sightlines.
	var side=1 if index==2 else -1
	for j in 3:
		var d=start+38.+j*72.
		var p=T.pos(d,9.5*side)
		var crown=p+Vector3(10.*side,48.-j*4.,0)
		g.beam(p+Vector3.DOWN*42.,crown,2.4,2.1,MILK)
		g.beam(crown-Vector3.UP*7.,crown,2.57,2.3,ink)
		n.box(crown,Vector3(2.67,.67,2.48),LIME)
		for k in range(-4,5):
			if k==0:continue
			var anchor=T.pos(d+k*8.15,7.44*side,.61)
			var from=crown-Vector3.UP*(4.+(4-abs(k))*3.)
			g.rod(anchor,from,.121,LIGHT,5)
			n.rod(anchor,anchor.lerp(from,.155),.164,SKY,5)
		city.turbine(part,g,T.pos(d+3.,-26.*side,20.+5.*j))
	for j in 18:
		var d=start+6.+j*12.
		var b=T.basis(d)
		var p=T.pos(d,7.33*side)
		g.box(p,Vector3(2.36,1.52,12.41),INK,b)
		n.box(p+b.y*.76,Vector3(2.11,.18,12.25),SKY,b)
		g.rod(p-Vector3.UP*41.,p,.76,STEEL,8)

func garden():
	for side in [-1,1]:
		for j in 5:
			var d=start+21.+j*42.
			var p=T.pos(d,16.9*side,-6.8)
			city.terrace(g,glass,n,p,side,(index+j)%5)
			if j%2==0:
				var b=T.basis(d)
				var q=p+b.y*16.8
				g.box(q-b.y*10.,Vector3(1.,23.,1.),MILK,b)
				for k in 6:
					var roof=b*Basis(Vector3.BACK,side*(.04+k*.081))
					var a=q+roof.x*side*(k-2.5)*2.
					g.box(a,Vector3(1.95,.49,19.),STEEL,roof)
					n.box(a-roof.y*.256,Vector3(.4,.055,18.3),LIME,roof)
		if index==3:city.balloon(part,T.pos(start+115.,25.*side,18.),2 if side<0 else 4)
	# The grove gives way to suspended gardens, above the jump envelope.
	for k in 2:
		var d=start+42.+k*107.
		var p=T.pos(d,0.,13.4)
		var b=T.basis(d)
		g.plate(p,Vector3(46.,2.76,8.4),.84,MILK,b)
		n.box(p-b.y*1.41,Vector3(35.,.114,7.44),SKY,b)
		for j in 12:
			var o=p+b.x*(j-5.5)*3.65
			var h=rng.randf_range(3.,6.)
			g.rod(o,o+b.y*h,.23,INK,7)
			city.grove(g,o+b.y*h,rng.randf_range(1.51,2.63),Color("70b238") if j%4 else Color("ff7626"))

func plant():
	# Staggered storage towers and asymmetric light fins alongside the deck.
	for side in [-1,1]:
		for j in 7:
			var d=start+14.+j*30.
			var p=T.pos(d,side*21.,-26.)
			var top=p+Vector3.UP*(30.+(j*13+index)%21)
			g.rod(p,top,9.,STEEL if j%2 else MILK,14)
			g.rod(top,top+Vector3.UP*4.,9.,ink,14,6.)
			g.rod(top+Vector3.UP*4.,top+Vector3.UP*5.7,6.,INK,14)
			for k in 4:
				var z=top-Vector3.UP*(k*3.1)
				g.rod(z,z+Vector3.UP*1.,9.67,INK,14)
				n.rod(z+Vector3.UP*.21,z+Vector3.UP*.61,9.76,SKY if index==5 else LAVA,14,-1.,false)
			for k in [-1,1]:
				var z=top+Vector3(-7.*side,0.,5.*k)
				g.rod(z-Vector3.UP*31.,z,.85,ink,8)
		if index==8:city.turbine(part,g,T.pos(start+165.,24.*side,35.))
	for j in 23:
		var d=start+10.+j*9.
		var s=-1 if j%2 else 1
		var a=T.pos(d,s*8.,.0)
		var b=T.pos(d+4.,s*7.7,8.6)
		g.beam(a-Vector3.UP*8.,b,.81,1.33,INK)
		n.beam(a+Vector3(-.74*s,.2,.3),b+Vector3(-.74*s,.0,.3),.25,.285,SKY if index==5 else LAVA)

func skyway():
	# Glazed overhead walkways, open slots and a bank of overhead lights.
	for side in [-1,1]:
		for j in 5:
			var d=start+21.+j*42.
			var b=T.basis(d)
			var q=T.pos(d,19.5*side,-5.)
			g.box(q,Vector3(15.,26.,36.),MILK,b)
			for k in 4:
				var floor=q+b.y*(k*3.9-3.)
				glass.box(floor,Vector3(15.3,2.78,36.31),Color("367199"),b)
				n.box(floor-b.y*1.495,Vector3(15.54,.12,36.44),SKY,b)
	for j in 24:
		var d=start+j*9.
		var b=T.basis(d)
		var o=T.pos(d,0.,8.78)
		for side in [-1,1]:
			var top=o+b.x*side*8.4
			g.box(top-b.y*8.,Vector3(1.3,16.,1.4),STEEL,b)
			g.plate(top-b.y*3.65,Vector3(2.,6.,1.64),.33,ink,b)
			n.box(top-b.y*3.65-b.x*side*1.04,Vector3(.14,5.25,.83),LIGHT,b)
		if j%6<4:
			g.box(o,Vector3(18.,1.17,8.87),INK,b)
			n.box(o-b.y*.62,Vector3(12.,.11,.51),SKY if j%4 else LIGHT,b)
		if j in [0,12,18]:
			glass.box(o+b.y*3.8,Vector3(34.,6.5,8.8),Color("628291"),b)
			g.box(o+b.y*7.,Vector3(35.,.79,9.),MILK,b)
			g.plate(o+b.y*1.23+b.z*4.65,Vector3(12.,3.,.84),.5,ink,b)
			city.lettering(part,SECTOR[index],o+b.y*1.31+b.z*5.09,1.23,LIGHT,b,true)

func finale():
	for side in [-1,1]:
		for j in 7:
			var d=start+12.+j*30.
			var b=T.basis(d)
			var p=T.pos(d,side*14.,1.)
			var h=6.+j*2.7
			g.plate(p-b.y*13.8,Vector3(11.,25.,27.),1.4,STEEL,b)
			g.box(p-b.y*1.52,Vector3(11.04,.42,26.8),LIGHT,b)
			n.box(p-b.y*2.15,Vector3(11.15,.42,26.8),LIME,b)
			for k in 6:
				var q=p+b.z*(k-2.5)*4.4-b.x*side*4.78
				var pole=q+b.y*(2.5+(k%2)*1.13)
				g.beam(q-b.y*2.,pole,.2,.26,INK,b.z)
				var flag=pole+b.x*side*1.46
				g.plate(flag,Vector3(2.94,1.77,.1),.124,LIME if k%2 else BLUE,b)
				for c in 3:
					var base=flag+b.x*(c-1)*.52+b.z*.081
					n.beam(base-b.y*.53-b.x*.21,base+b.y*.53+b.x*.21,.074,.29,INK if k%2 else LIGHT,b.x)
			for k in range(3):
				var a=p+b.z*(k-1)*7.5
				var tip=a+b.x*side*5.+b.y*(h+2.7*k)
				g.beam(a,tip,3.8,2.2,STEEL,b.z)
				n.beam(a-b.x*side*1.23,tip-b.x*side*1.23,1.31,.45,LIME if k==1 else LIGHT,b.z)
				g.plate(tip,Vector3(5.,3.,4.5),.44,ink,b)
		if index==10:city.turbine(part,g,T.pos(start+116.,28.*side,34.))
