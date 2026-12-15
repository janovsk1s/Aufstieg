extends Node3D
## Two forearms, hinged thumbs and four separate chains of finger joints.
## The wrists lead the running stride. Landing, slides and jumps bias the pose.
const Geo=preload("res://sprint/parts.gd")
const Finish=preload("res://art/surface/finish.gd")
const FABRIC=Color("252f39")
const RUBBER=Color("101622")
const GRIP=Color("374451")
const THREAD=Color("8e998e")
const IVORY=Color("f7f3e1")
const ZIP=Color("ff5512")
const COBALT=Color("2246f5")
const PALETTES=[[Color("cefa05"),ZIP],[Color("ff341a"),Color("e2ff23")],[Color("1655ea"),Color("4af3ec")],[Color("cf87ff"),Color("fff745")]]
var sides:=[]
var clock:=0.
var stripe:Color
var trim:Color
var fabric:ShaderMaterial
var leds:StandardMaterial3D

func equip(style:int,mat:ShaderMaterial,light:StandardMaterial3D):
	for child in get_children():
		child.hide()
		child.queue_free()
	sides.clear()
	stripe=PALETTES[style][0]
	trim=PALETTES[style][1]
	fabric=Finish.textile()
	var bounce=mat.get_shader_parameter("bounce")
	if bounce!=null:fabric.set_shader_parameter("bounce",bounce)
	leds=light
	for signum in [-1,1]:
		var arm:=Node3D.new()
		add_child(arm)
		var mirror:=Node3D.new()
		arm.add_child(mirror)
		mirror.scale=Vector3(signum,1,1)
		sleeve(mirror)
		var wrist:=Node3D.new()
		mirror.add_child(wrist)
		palm(wrist)
		var fingers:=[]
		for j in 4:
			fingers.append(finger(wrist,j))
		var thumb:=Node3D.new()
		wrist.add_child(thumb)
		thumb.position=Vector3(-.015,.034,-.025)
		var thumb_geo:=Geo.new()
		var a:=Vector3(-.036,.022,-.043)
		var b:=a+Vector3(-.018,-.003,-.045)
		thumb_geo.rod(Vector3.ZERO,a,.024,FABRIC,16,.019)
		thumb_geo.pad(a,Vector3(.020,.019,.019),RUBBER)
		thumb_geo.rod(a,b,.019,RUBBER,16,.014)
		thumb_geo.rod(a+(b-a)*.16,a+(b-a)*.73,.0195,GRIP,16,.017)
		thumb_geo.pad(b,Vector3(.014,.014,.017),FABRIC,Basis(Vector3.UP,.27))
		thumb_geo.pad(a.lerp(b,.55)+Vector3(-.013,.003,.006),Vector3(.006,.011,.021),RUBBER,Basis(Vector3.UP,.28))
		for i in 4:
			var at:=a.lerp(b,.25+i*.12)+Vector3(-.013,.013,.004)
			thumb_geo.rod(at,at+Vector3(-.001,0,-.003),.00087,THREAD,5)
		thumb_geo.rod(a+(b-a)*.71,a+(b-a)*.748,.0174,trim,16)
		thumb_geo.deploy(thumb,fabric,false)
		sides.append([arm,signum,wrist,fingers,thumb])
	pose(0.,0.,0.,0.,0.,0.,0.,true)

func sleeve(parent:Node3D):
	var g:=Geo.new()
	# Angular seam rings with alternating tension and creases.
	var pattern:=[
		[.018,.04,RUBBER],[.064,.047,RUBBER],[.081,.044,FABRIC],[.094,.068,stripe.darkened(.34)],
		[.105,.075,stripe],[.126,.074,stripe],[.146,.089,stripe.darkened(.08)],
		[.168,.085,stripe],[.181,.065,stripe.darkened(.27)],[.188,.086,stripe.darkened(.18)],
		[.227,.091,stripe],[.239,.108,stripe],[.251,.097,stripe.darkened(.16)],
		[.282,.12,stripe],[.303,.086,stripe.darkened(.31)],[.331,.11,stripe],
		[.381,.138,stripe],[.42,.132,stripe.darkened(.17)]
	]
	var prev:=[]
	for i in pattern.size():
		var ring:=[]
		var z:float=pattern[i][0]
		var radius:float=pattern[i][1]
		for j in 22:
			var a:=TAU*j/22.
			var variation:=sin(a*5.0+z*28.)*.06+sin(a*3.0-z*14.)*.035
			var r:=radius*(1.+variation)
			ring.append(Vector3(cos(a)*r,sin(a)*r*.9,z+(sin(a*2.0+i*.76)*.009 if i>3 else 0.)))
		if i>0:
			for j in 22:
				var k:=(j+1)%22
				g.quad(prev[j],prev[k],ring[k],ring[j],pattern[i][2])
		prev=ring
	g.rod(Vector3(0,0,.005),Vector3(0,0,.062),.043,FABRIC,16,.049)
	g.rod(Vector3(0,0,.036),Vector3(0,0,.052),.048,IVORY,16,.05)
	g.rod(Vector3(0,0,.059),Vector3(0,0,.086),.052,RUBBER,16,.056)
	g.rod(Vector3(0,0,.085),Vector3(0,0,.092),.056,trim,16,.058)
	for i in 5:
		var z:=.061+.0042*i
		g.rod(Vector3(0,0,z),Vector3(0,0,z+.0017),.0536+i*.00073,GRIP,24)
	for side in [-1,1]:
		var z:=.028 if side==-1 else .053
		for j in 17:
			var a:=1.06+j*.164
			var cord:=Vector3(cos(a),sin(a),0.)
			var at:=cord*(.047 if side==-1 else .0506)+Vector3.BACK*z
			g.rod(at,at+Vector3(-cord.y,cord.x,0)*.0046,.00083,THREAD if side<0 else GRIP,5)
	# Wrist telemetry and an angled protective plate.
	var display:=Basis(Vector3.BACK,.29)*Basis(Vector3.RIGHT,-1.69)
	g.plate(Vector3(-.015,.046,.054),Vector3(.071,.064,.022),.013,IVORY,display)
	g.plate(Vector3(-.017,.055,.054),Vector3(.06,.053,.012),.009,RUBBER,display)
	for end in [-1,1]:
		for side in [-1,1]:
			g.screw(Vector3(-.017,.055,.054)+display*Vector3(.023*side,.019*end,.0061),.0024,display.z)
	g.grille(Vector3(-.017,.055,.054)+display*Vector3(-.023,0,.0063),.007,.019,4,display)
	g.plate(Vector3(-.017,.055,.054)+display*Vector3(.023,0,.0064),Vector3(.004,.012,.002),.001,trim,display)
	var glows:=Geo.new()
	for i in 4:
		glows.box(Vector3(-.017,.055,.054)+display*Vector3((i-1.5)*.011,0,.006),Vector3(.007,.03,.002),stripe if i!=0 else IVORY,display)
	glows.deploy(parent,leds,false)
	var guard:=Basis(Vector3.UP,-1.37)
	g.plate(Vector3(-.079,0,.168),Vector3(.124,.093,.027),.022,RUBBER,guard)
	g.plate(Vector3(-.092,.002,.166),Vector3(.111,.078,.018),.019,IVORY,guard)
	for a in [-1,1]:
		for b in [-1,1]:
			g.screw(Vector3(-.092,.002,.166)+guard*Vector3(.038*a,.024*b,.0091),.0037,guard.z)
	g.grille(Vector3(-.092,.002,.166)+guard*Vector3(.025,0,.0092),.016,.031,5,guard)
	for j in 3:
		g.box(Vector3(-.097,.005,.169)+guard*Vector3(j*.016-.029,.009,.006),Vector3(.008,.04,.013),COBALT,guard*Basis(Vector3.BACK,-.36))
	for i in 2:
		var z:=.239+i*.013
		g.rod(Vector3(0,0,z),Vector3(0,0,z+.009),.104,FABRIC,16,.112)
	g.deploy(parent,fabric,false)

func palm(wrist):
	var g:=Geo.new()
	g.rod(Vector3(0,0,.006),Vector3(0,0,-.046),.042,RUBBER,12,.052)
	g.pad(Vector3(0.,0.,-.056),Vector3(.042,.061,.067),FABRIC,Basis.IDENTITY,24)
	g.plate(Vector3(.001,0,-.068),Vector3(.067,.108,.075),.021,FABRIC)
	g.pad(Vector3(-.024,.0,-.060),Vector3(.023,.055,.046),RUBBER)
	g.pad(Vector3(-.037,-.014,-.044),Vector3(.011,.033,.031),GRIP)
	g.pad(Vector3(-.036,.025,-.054),Vector3(.011,.021,.035),GRIP,Basis(Vector3.RIGHT,-.23))
	for i in 3:
		var p:=Vector3(-.047,.001-i*.008,-.059)
		g.beam(p,p+Vector3(0,-.006,.022),.0012,.0027,RUBBER)
	for j in 10:
		var angle:=j*.161-.75
		var edge:=Vector3(-cos(angle)*.0466,sin(angle)*.0466,-.021)
		g.rod(edge,edge+Vector3(sin(angle),cos(angle),0.)*.0041,.00085,THREAD,5)
	# Back of the hand and reflective tape.
	var b:=Basis(Vector3.UP,PI*.5)
	g.plate(Vector3(.035,0,-.058),Vector3(.082,.091,.012),.013,GRIP,b)
	g.plate(Vector3(.036,0,-.065),Vector3(.061,.078,.014),.012,IVORY,b)
	g.plate(Vector3(.018,.049,-.061),Vector3(.067,.042,.016),.012,IVORY,Basis(Vector3.RIGHT,-PI*.5)*Basis(Vector3.BACK,PI*.5))
	g.box(Vector3(.015,.056,-.066),Vector3(.035,.006,.017),trim)
	for i in 3:
		g.box(Vector3(.009+i*.005,.0592,-.066),Vector3(.002,.0008,.012),RUBBER)
	for j in 4:
		var a:=Vector3(.02,.041-j*.027,-.095)
		g.rod(a,a+Vector3(.012,0,-.025),.018,GRIP,8,.014)
	g.rod(Vector3(0.,0.,-.012),Vector3(0,0,.003),.045,FABRIC,16,.043)
	g.deploy(wrist,fabric,false)

func finger(wrist:Node3D,i:int) -> Array:
	var joints:=[]
	var n:=wrist
	var r:float=[.0165,.0163,.015,.0137][i]
	var length:=1.0-i*.044
	var previous_length:=0.
	for j in 3:
		var part:=Node3D.new()
		n.add_child(part)
		part.position=Vector3(.004,.044-i*.029,-.094+i*.003) if j==0 else Vector3(0,0,-previous_length)
		var geo:=Geo.new()
		var seg:float=[.047,.031,.023][j]*length
		geo.rod(Vector3.BACK*r*.61,Vector3(0,0,-seg),r,FABRIC,16,r*.89)
		geo.pad(Vector3.FORWARD*seg,Vector3(r*.907,r*.907,r*.86),FABRIC if j==2 else RUBBER)
		geo.rod(Vector3.FORWARD*.004,Vector3.FORWARD*seg*.67,r*1.04,GRIP if j==0 else RUBBER,16,r)
		geo.pad(Vector3(-r*.72,0.,-seg*.5),Vector3(r*.47,r*.84,seg*.45),GRIP)
		for s in [-1,1]:
			var seam:=Vector3(-.26*r,s*r*.954,-seg*.16)
			geo.rod(seam,seam+Vector3.FORWARD*seg*.49,r*.056,THREAD if j==0 else FABRIC,6)
		if j!=2:
			for k in 2:
				var start:=Vector3.FORWARD*seg*(.703+.109*k)
				geo.rod(start,start+Vector3.FORWARD*.00183,r*.996,RUBBER,16)
		if j==0:
			geo.pad(Vector3(r*.86,0,-seg*.51),Vector3(r*.51,r*.91,seg*.42),IVORY if i<2 else GRIP)
		geo.deploy(part,fabric,false)
		n=part
		previous_length=seg
		r*=.93
		joints.append(n)
	return joints

func pose(dt:float,speed:float,leap:float,crouch:float,lean:float,dash:float,impact:float,motion:bool):
	var pace:=clampf(speed/18.,0.,1.)
	if motion:clock+=dt*(6.3+speed*.25)*pace
	for pair in sides:
		var arm:Node3D=pair[0]
		var signum:float=pair[1]
		var stride:=sin(clock)*signum*pace if motion else .07
		var forward:=stride*.5+.5
		var active:=maxf(leap,crouch)
		var extension:=lerpf(forward,.88,active)
		var x:=.336-extension*.089+leap*.106+crouch*.031
		var y:=-.322+extension*.146-.035*leap-.071*crouch-.042*dash
		var z:=-.31-.179*extension-.077*leap
		if not motion:
			x=.296
			y=-.267
			z=-.427
		arm.position=Vector3(signum*x+lean*.024,y-impact*.054,z)
		var pitch:=.39+extension*.21-.45*crouch-.26*leap
		arm.rotation=Vector3(pitch,signum*(.45-.18*leap),-signum*(.19+.23*extension+.85*active))
		var wrist:Node3D=pair[2]
		wrist.rotation=Vector3(-.18+leap*.12,.16-.19*leap,.14)
		var opened:=maxf(leap*.89,crouch*.92) if motion else .0
		pair[4].rotation.y=opened*.6
		for i in 4:
			var finger_joints=pair[3][i]
			finger_joints[0].rotation.x=(1.5-i)*opened*.117
			for j in 3:
				finger_joints[j].rotation.y=lerpf([.94,1.52,1.1][j]+i*.028,.13+j*.033,opened)
