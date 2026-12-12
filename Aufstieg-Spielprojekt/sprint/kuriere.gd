extends Node3D
## Two forearms, hinged thumbs and four separate chains of finger joints.
## The wrists lead the running stride. Landing, slides and jumps bias the pose.
const Geo=preload("res://sprint/geo.gd")
const FABRIC=Color("202331")
const RUBBER=Color("10141e")
const GRIP=Color("363c47")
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
	fabric=mat.duplicate()
	fabric.set_shader_parameter("gloss",.24)
	fabric.set_shader_parameter("grit",2.0)
	fabric.set_shader_parameter("fill",.086)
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
		thumb_geo.rod(Vector3.ZERO,a,.024,FABRIC,10,.019)
		thumb_geo.rod(a,b,.019,RUBBER,10,.014)
		thumb_geo.rod(a+(b-a)*.16,a+(b-a)*.73,.0195,GRIP,10,.017)
		thumb_geo.rod(b,b+Vector3(0,0,-.011),.014,FABRIC,10,.009)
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
	# Wrist telemetry and an angled protective plate.
	var display:=Basis(Vector3.BACK,.29)*Basis(Vector3.RIGHT,-1.69)
	g.plate(Vector3(-.015,.046,.054),Vector3(.071,.064,.022),.013,IVORY,display)
	g.plate(Vector3(-.017,.055,.054),Vector3(.06,.053,.012),.009,RUBBER,display)
	var glows:=Geo.new()
	for i in 4:
		glows.box(Vector3(-.017,.055,.054)+display*Vector3((i-1.5)*.011,0,.006),Vector3(.007,.03,.002),stripe if i!=0 else IVORY,display)
	glows.deploy(parent,leds,false)
	var guard:=Basis(Vector3.UP,-1.37)
	g.plate(Vector3(-.079,0,.168),Vector3(.124,.093,.027),.022,RUBBER,guard)
	g.plate(Vector3(-.092,.002,.166),Vector3(.111,.078,.018),.019,IVORY,guard)
	for j in 3:
		g.box(Vector3(-.097,.005,.169)+guard*Vector3(j*.016-.029,.009,.006),Vector3(.008,.04,.013),COBALT,guard*Basis(Vector3.BACK,-.36))
	for i in 2:
		var z:=.239+i*.013
		g.rod(Vector3(0,0,z),Vector3(0,0,z+.009),.104,FABRIC,16,.112)
	g.deploy(parent,fabric,false)

func palm(wrist):
	var g:=Geo.new()
	g.rod(Vector3(0,0,.006),Vector3(0,0,-.046),.042,RUBBER,12,.052)
	g.plate(Vector3(.001,0,-.065),Vector3(.067,.117,.086),.022,FABRIC)
	g.plate(Vector3(-.012,0,-.07),Vector3(.061,.108,.069),.022,RUBBER)
	# Back of the hand and reflective tape.
	var b:=Basis(Vector3.UP,PI*.5)
	g.plate(Vector3(.035,0,-.058),Vector3(.082,.091,.012),.013,GRIP,b)
	g.plate(Vector3(.036,0,-.065),Vector3(.061,.078,.014),.012,IVORY,b)
	g.plate(Vector3(.018,.049,-.061),Vector3(.067,.042,.016),.012,IVORY,Basis(Vector3.RIGHT,-PI*.5)*Basis(Vector3.BACK,PI*.5))
	g.box(Vector3(.015,.056,-.066),Vector3(.035,.006,.017),trim)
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
		geo.rod(Vector3.BACK*r*.61,Vector3(0,0,-seg),r,FABRIC,10,r*.89)
		geo.rod(Vector3.FORWARD*.004,Vector3.FORWARD*seg*.67,r*1.04,GRIP if j==0 else RUBBER,9,r)
		if j==0:
			geo.rod(Vector3(.006,0,-.014),Vector3(.006,0,-seg*.86),r*.92,IVORY if i<2 else GRIP,9,r*.83)
		elif j==2:
			geo.rod(Vector3.FORWARD*seg*.78,Vector3.FORWARD*(seg+.005),r*.93,FABRIC,9,r*.53)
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
