extends RefCounted

## Alternate chassis. Local +Z points towards the runner. Body, articulated
## pods and illuminated markings are batched and cached by attack, so the
## cost of a long run does not depend on the number of waves.
const Fleet=preload("res://flux/flotte.gd")
const L=preload("res://flux/strecken.gd")
const Geo=preload("res://sprint/parts.gd")
const INK=Color("090d1b")
const STEEL=Color("292e44")
const RIM=Color("808699")
const WHITE=Color("fffbee")
const ORANGE=Color("ff5212")
const TEAL=Color("00eaca")
const VIOLET=Color("6024c7")
const YELLOW=Color("ffce0b")
const SIGNAL=[INK,Color("ff2644"),Color("57f7ff"),Color("ffad16"),Color("ff4bcb")]
var cache={}

# A tapered and swept wing. Each station is an airfoil in the YZ plane.
# List its top and leading edge first to get a folded nose and sharp tip.
static func blade(g,side,stations,col,belly):
	var last=[]
	for s in stations:
		var x=s[0]*side
		var h=s[3]
		var y=s[1]
		var z=s[2]
		var depth=s[4]
		var ring=[Vector3(x,y+h,z-.18*depth),Vector3(x,y+.51*h,z),
			Vector3(x,y-.68*h,z),Vector3(x,y-h,z-.23*depth),Vector3(x,y-.26*h,z-depth),Vector3(x,y+.12*h,z-depth)]
		if not last.is_empty():
			for j in 6:
				var k=(j+1)%6
				var tint=col if j==0 or j==5 else (RIM if j==2 else belly)
				if side>0:g.quad(last[k],ring[k],ring[j],last[j],tint)
				else:g.quad(last[j],ring[j],ring[k],last[k],tint)
		last=ring
	for j in range(1,5):
		if side>0:g.tri(last[0],last[j],last[j+1],col)
		else:g.tri(last[0],last[j+1],last[j],col)

static func arrow(led,mid,dir,scale=1.):
	for edge in [-1,1]:
		led.beam(mid+Vector3(.284*edge,-.103*dir,0.)*scale,mid+Vector3(0.,.132*dir,0.)*scale,.101*scale,.043*scale,WHITE,Vector3.BACK)

static func manta(g,n,m,k):
	var low=k==L.RUNNER
	var tone=ORANGE if low else Color("0069ce")
	var glow=SIGNAL[k]
	# Rounded nose, hinged mandibles and a recessed observation slit.
	g.pad(Vector3(0.,.014,-.34),Vector3(1.09,.49,1.52),tone,Basis.IDENTITY,24)
	g.pad(Vector3(0.,-.17,-.11),Vector3(1.01,.31,1.20),WHITE,Basis.IDENTITY,20)
	g.plate(Vector3(0.,.005,.813),Vector3(1.74,.53,.74),.19,INK)
	g.plate(Vector3(0.,.182,.859),Vector3(1.53,.237,.715),.094,tone)
	g.grille(Vector3(0.,-.237,1.148),.43,.107,4)
	n.plate(Vector3(0.,.017,1.213),Vector3(1.37,.137,.049),.055,glow)
	n.plate(Vector3(0.,.027,1.239),Vector3(.68,.043,.013),.018,WHITE)
	for s in [-1,1]:
		var rot=Basis(Vector3.UP,s*.28)*Basis(Vector3.BACK,s*.087)
		g.plate(Vector3(.784*s,.112,.644),Vector3(.42,.371,1.48),.137,WHITE,rot)
		g.plate(Vector3(.927*s,.112,1.227),Vector3(.295,.271,.598),.097,INK,rot)
		g.plate(Vector3(.962*s,.117,1.36),Vector3(.218,.159,.434),.053,tone,rot)
		n.plate(Vector3(1.028*s,.122,1.571),Vector3(.149,.067,.053),.023,glow,rot)
		for j in 4:
			g.plate(Vector3((.74+.057*j)*s,.283,.337+j*.139),Vector3(.297,.055,.067),.019,STEEL,rot)
		g.screw(Vector3(.61*s,.198,1.22),.036)
		g.rod(Vector3(.34*s,.028,-.81),Vector3(.28*s,.38,-3.13),.154,INK,8,.029)
		n.rod(Vector3(.28*s,.38,-3.13),Vector3(.24*s,.48,-3.68),.044,glow,8,.008)
	for j in 4:
		var b=Basis(Vector3.BACK,PI*.5*j)
		m.plate(b*Vector3(0.,.179,.0),Vector3(.135,.021,.014),.009,glow,b)
	return Vector3(0.,.0,1.237)

static func manta_wing(g,n,side,k):
	var low=k==L.RUNNER
	var dir=1 if low else -1
	var tone=ORANGE if low else Color("0054f3")
	var glow=SIGNAL[k]
	blade(g,side,[[-.42,.0,.27,.39,1.42],[.67,.022,.67,.475,2.4],[2.12,.025,.5,.443,2.02],[3.58,.086,-.19,.326,1.48],[4.54,.547,-1.34,.057,.21]],tone,INK)
	# Overlapping upper vanes, then a short second row of control surfaces.
	for i in 4:
		var offset=i*.787
		var base=.095+.028*i
		blade(g,side,[[offset,.17,.27-offset*.144,.256,1.22],[offset+.709,.182,.34-offset*.169,.196,1.74],[offset+1.186,.045,-1.96-offset*.201,.035,.15]],WHITE if i in [0,3] else tone,STEEL)
		var rot=Basis(Vector3.UP,side*(.04+maxi(0,i-1)*.201))
		var mid=Vector3((offset+.536)*side,.0,.722-maxi(0,i-1)*.252)
		g.plate(mid,Vector3(.795,.564,.235),.127,tone,rot)
		g.plate(mid+rot.z*.091,Vector3(.748,.445,.151),.101,INK,rot)
		arrow(n,mid+rot.z*.303,dir,.85)
		for sign_y in [-1,1]:
			var rail=mid+rot.z*.112+Vector3.UP*.316*sign_y
			n.plate(rail,Vector3(.682,.049,.043),.02,glow,rot)
			g.screw(rail+rot.x*.366,.029,rot.z)
		var comb=Vector3((offset+.443)*side,-base,-1.46-offset*.18)
		g.rod(comb,comb+Vector3(side*.374,.15,-1.24),.135,INK,6,.02)
		n.rod(comb+Vector3.UP*.17,comb+Vector3(side*.36,.32,-1.13),.044,glow,6,.009)
	g.beam(Vector3(3.21*side,.0,.1),Vector3(4.493*side,.547,-1.311),.131,.186,tone)
	n.beam(Vector3(3.2*side,.029,.225),Vector3(4.548*side,.567,-1.287),.075,.09,glow)
	n.rod(Vector3(4.49*side,.532,-1.32),Vector3(4.75*side,.701,-2.16),.087,glow,5,.008)
	return Vector3(side*.795,0.,.029)

static func jewel(g,at,r:Vector3,orient,tone):
	# A brilliant-cut solid, with alternating crown and pavilion facets.
	var tip=at+orient.z*r.z
	var back=at-orient.z*r.z*.72
	var girdle=[]
	var table=[]
	for i in 8:
		var a=TAU*i/8.
		var dir=orient*Vector3(cos(a)*r.x,sin(a)*r.y,.0)
		girdle.append(at+dir)
		table.append(tip+dir*.432-orient.z*r.z*.23)
	for i in 8:
		var j=(i+1)%8
		g.tri(girdle[j],girdle[i],back,STEEL)
		g.tri(girdle[i],girdle[j],table[j],tone if i%2 else tone.lightened(.18))
		g.tri(girdle[i],table[j],table[i],tone.darkened(.24))
		g.tri(table[i],table[j],tip,tone.lightened(.12) if i%2 else tone.darkened(.12))

static func prism(g,n,m,k):
	var glow=SIGNAL[k]
	var tone=Color("af37fd") if k==L.TWINS else Color("d6134b")
	var axis=Basis(Vector3.BACK,PI*.25)
	jewel(g,Vector3.ZERO,Vector3(.88,1.08,.82),Basis.IDENTITY,VIOLET)
	g.hoop(Vector3.BACK*.269,Vector3.RIGHT,Vector3.UP,1.084,.238,.48,INK,4)
	g.hoop(Vector3.BACK*.468,Vector3.RIGHT,Vector3.UP,1.014,.117,.13,tone,4)
	n.hoop(Vector3.BACK*.548,Vector3.RIGHT,Vector3.UP,.963,.058,.042,glow,4)
	g.plate(Vector3.BACK*.654,Vector3(.786,.786,.339),.083,STEEL,axis)
	g.plate(Vector3.BACK*.833,Vector3(.675,.675,.088),.045,INK,axis)
	n.hoop(Vector3.BACK*.892,Vector3.RIGHT,Vector3.UP,.398,.045,.054,glow,4)
	jewel(n,Vector3.BACK*.892,Vector3(.328,.155,.104),Basis.IDENTITY,glow)
	n.rod(Vector3.BACK*.95,Vector3.BACK*1.013,.09,WHITE,4,.065)
	for i in 4:
		var b=Basis(Vector3.BACK,PI*.5*i)
		g.plate(b*Vector3(0.,.852,.542),Vector3(.338,.33,.13),.068,WHITE,b*axis)
		g.screw(b*Vector3(.0,.852,.614),.061)
		for j in 4:
			m.plate(b*Vector3(.055*j-.083,.57,.0),Vector3(.025,.081,.017),.008,WHITE if j%2==0 else glow,b)
		m.hoop(Vector3.ZERO,Vector3.RIGHT,Vector3.UP,.593,.02,.023,glow,10,PI*.5*i+.18,1.213)
	return Vector3.BACK*.806

static func prism_shards(g,n,side,k):
	var glow=SIGNAL[k]
	# Two independent pairs orbit the core. At lock-on they open up.
	for sign_x in [-1,1]:
		var a=Basis(Vector3.BACK,(PI if sign_x==1 else 0.)+PI*.5*float(side>0))
		var p=a*Vector3(1.1,0.,.028)
		jewel(g,p,Vector3(.367,.449,.391),a,WHITE if side==1 else VIOLET)
		jewel(g,p+a.z*.212,Vector3(.285,.328,.307),a,INK)
		jewel(n,p+a.z*.449,Vector3(.157,.237,.131),a,glow)
		g.hoop(p+Vector3.BACK*.09,a.x,a.y,.397,.036,.055,STEEL,4)
		for j in [-1,1]:
			var tip=p+a.y*.258*j
			var root_pos=p-a.x*.235+a.y*.597*j
			g.rod(tip,root_pos,.122,INK,5,.022)
			n.rod(tip+a.z*.138,root_pos+a.z*.074,.04,glow,5,.007)
	return Vector3.ZERO

static func switch_core(g,n,m,k):
	var glow=SIGNAL[k]
	# Split spool with a pair of opposed lightning marks.
	g.rod(Vector3.FORWARD*.947,Vector3.BACK*.34,.778,INK,16,.838)
	g.hoop(Vector3.BACK*.246,Vector3.RIGHT,Vector3.UP,.832,.178,.683,YELLOW,12)
	g.hoop(Vector3.BACK*.604,Vector3.RIGHT,Vector3.UP,.762,.165,.096,STEEL,24)
	g.hoop(Vector3.BACK*.64,Vector3.RIGHT,Vector3.UP,.633,.169,.153,INK,24)
	n.hoop(Vector3.BACK*.664,Vector3.RIGHT,Vector3.UP,.544,.047,.135,glow,32)
	g.plate(Vector3.BACK*.694,Vector3(.719,.674,.197),.16,INK)
	for s in [-1,1]:
		var offset=Vector3(.118*s,0.,.808)
		var a=offset+Vector3(.113,.281,0.)
		var b=offset+Vector3(-.061,.0,0.)
		var c=offset+Vector3(.061,.0,0.)
		var d=offset+Vector3(-.113,-.281,0.)
		n.rod(a,b,.021,WHITE,6,.067)
		n.beam(b,c,.096,.037,WHITE,Vector3.BACK)
		n.rod(c,d,.067,WHITE,6,.021)
		g.plate(Vector3(.0,.782*s,.017),Vector3(.852,.287,.924),.068,YELLOW)
		g.grille(Vector3(.0,.813*s,.489),.459,.14,4)
	for i in 12:
		var b=Basis(Vector3.BACK,TAU*i/12.)
		m.plate(b*Vector3(.0,.686,.0),Vector3(.264,.085,.043),.028,glow if i%3 else WHITE,b)
		g.screw(b*Vector3(.0,.757,.605),.042)
	return Vector3.BACK*.707

static func switch_pod(g,n,side,k):
	var glow=SIGNAL[k]
	var vertical=not Fleet.lane_attack(k)
	var dir=1 if k==L.RUNNER else -1
	var joint=Vector3(.418*side,.0,-.076)
	g.rod(Vector3(-.413*side,0.,-.087),joint,.322,STEEL,12)
	g.plate(joint,Vector3(.628,1.477,1.06),.136,INK)
	g.plate(joint+Vector3.BACK*.27,Vector3(.501,1.42,.716),.117,YELLOW)
	for s in [-1,1]:
		var hub=joint+Vector3(0.,.409*s,.681)
		g.rod(hub-Vector3.BACK*.125,hub+Vector3.BACK*.08,.209,INK,12)
		g.hoop(hub+Vector3.BACK*.082,Vector3.RIGHT,Vector3.UP,.186,.052,.045,RIM,20)
		n.rod(hub+Vector3.BACK*.091,hub+Vector3.BACK*.12,.127,glow,16,.09)
		if not vertical:
			var elbow=Vector3(.615*side,.76*s,-.376)
			var tip=Vector3(.275*side,1.144*s,.913)
			g.beam(joint,elbow,.218,.314,STEEL)
			g.plate(elbow,Vector3(.372,.395,.446),.099,YELLOW)
			g.rod(elbow,tip,.174,INK,6,.055)
			n.rod(elbow+Vector3(.01*side,.152*s,.04),tip+Vector3(0.,.071*s,.026),.059,glow,6,.008)
			g.rod(tip,tip+Vector3(-.245*side,.066*s,.477),.093,WHITE,5,.008)
	if vertical:
		g.beam(joint-Vector3.RIGHT*side*.17,Vector3(4.64*side,0.,.0),.571,.316,STEEL)
		for i in 4:
			var pos=Vector3((1.231+i*.952)*side,.143*dir*(1 if i%2 else -1),.115)
			var b=Basis(Vector3.BACK,.177*side*dir*(1 if i%2 else -1))
			g.plate(pos,Vector3(.927,1.021,.651),.172,YELLOW,b)
			g.plate(pos+Vector3.BACK*.247,Vector3(.799,.81,.288),.157,INK,b)
			arrow(n,pos+Vector3.BACK*.418,dir,1.08)
			for s in [-1,1]:
				n.plate(pos+Vector3(0.,.343*s,.411),Vector3(.626,.092,.047),.021,glow)
				g.screw(pos+b*Vector3(.352*s,.362*s,.328),.033)
	return Vector3(.622*side,0.,-.063)

func build(drones,shell,k):
	var g=Geo.new()
	var n=Geo.new()
	var rotor=Geo.new()
	var pivot
	match shell:
		Fleet.MANTA:pivot=manta(g,n,rotor,k)
		Fleet.PRISM:pivot=prism(g,n,rotor,k)
		Fleet.SWITCH:pivot=switch_core(g,n,rotor,k)
	var parts=[g.mesh(drones.solid),n.mesh(drones.light),rotor.mesh(drones.light),pivot]
	for s in [-1,1]:
		g=Geo.new()
		n=Geo.new()
		match shell:
			Fleet.MANTA:pivot=manta_wing(g,n,s,k)
			Fleet.PRISM:pivot=prism_shards(g,n,s,k)
			Fleet.SWITCH:pivot=switch_pod(g,n,s,k)
		parts.append([g.mesh(drones.solid),n.mesh(drones.light),pivot])
	return parts

func spawn(drones,parent,shell,kind,boss=false):
	if shell==Fleet.CLASSIC:return drones.spawn(parent,kind,boss)
	var id=shell*8+kind
	if not cache.has(id):cache[id]=build(drones,shell,kind)
	var parts=cache[id]
	var node=Node3D.new()
	parent.add_child(node)
	var core=Node3D.new()
	node.add_child(core)
	drones.add_mesh(core,parts[0])
	drones.add_mesh(core,parts[1],false)
	var rotor=drones.add_mesh(core,parts[2],false)
	rotor.position=parts[3]
	var arms=[]
	for j in 2:
		var arm=Node3D.new()
		core.add_child(arm)
		var part=parts[4+j]
		arm.position=part[2]
		drones.add_mesh(arm,part[0])
		drones.add_mesh(arm,part[1],false)
		arms.append(arm)
	if shell==Fleet.SWITCH:
		if kind==L.RUNNER:core.scale.y=.5
		elif kind==L.GLIDER:core.scale.y=.92
		else:core.scale=Vector3(.89,.99,.95)
	elif shell==Fleet.MANTA:
		core.scale.y=.667 if kind==L.RUNNER else 1.21
	return {"node":node,"core":core,"eye":rotor,"arms":arms,"kind":kind,"boss":false,"shell":shell}

func pose(drones,rig,t,deploy,quiet):
	if not rig.has("shell"):
		drones.pose(rig,t,deploy,quiet)
		return
	var angle=0. if quiet else t
	var closed=1.-deploy
	rig.eye.rotation.z=angle*(1.9+3.1*deploy)
	for j in 2:
		var s=-1. if j==0 else 1.
		var arm=rig.arms[j]
		match rig.shell:
			Fleet.MANTA:
				arm.rotation.y=s*closed*.66
				arm.rotation.z=s*(closed*(.221+.14*sin(angle*4.2))+.017*sin(angle*5.2))
			Fleet.PRISM:
				var radius=.654+.346*deploy
				arm.scale=Vector3.ONE*radius
				arm.rotation.z=angle*.946+closed*1.64+.132*s*sin(angle*2.18)
				arm.position.z=closed*.42+.099*s*sin(angle*3.67)
			Fleet.SWITCH:
				arm.rotation.y=s*closed*(.531 if Fleet.lane_attack(rig.kind) else .904)
				arm.rotation.z=s*closed*.219
				arm.rotation.x=s*closed*1.84
