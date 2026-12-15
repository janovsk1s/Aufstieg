extends Node3D
## Fuchs flies alongside the route only during a Rush sector. The race ends at
## the flags, upstream of the question. Its clock never includes thinking time.
const Geo=preload("res://sprint/parts.gd")
const Track=preload("res://sprint/kurs.gd")
const BLACK=Color("111521")
const SHELL=Color("f84a12")
const BONE=Color("f4f1d9")
const BLUE=Color("143baa")
const SIGNAL=Color("f88837")
const LIGHT=Color("77ffff")
const CHECK=Track.LENGTH-Track.APPROACH
var flags:Node3D
var rotors=[]
var tails=[]
var time:=0.

func setup(scene):
	hide()
	var g:=Geo.new()
	var lights:=Geo.new()
	var casing=scene.solid.duplicate()
	casing.set_shader_parameter("equipment",1.)
	casing.set_shader_parameter("fill",.19)
	g.plate(Vector3.ZERO,Vector3(1.09,.73,.77),.19,SHELL)
	g.plate(Vector3(0,-.076,.251),Vector3(1.09,.52,.412),.16,BONE)
	g.plate(Vector3(0,.026,.441),Vector3(1.,.345,.136),.121,BLACK)
	g.plate(Vector3(0,-.192,.463),Vector3(.32,.23,.147),.085,BLACK)
	g.plate(Vector3(0,-.305,.43),Vector3(.38,.13,.09),.043,SHELL)
	g.plate(Vector3(0,-.371,0.),Vector3(.74,.18,.61),.065,BLUE)
	g.grille(Vector3(0,-.202,.539),.184,.086,4)
	g.plate(Vector3(0,.239,.388),Vector3(.212,.104,.028),.02,BLACK)
	for j in 3:
		lights.box(Vector3((j-1)*.053,.24,.404),Vector3(.032,.026,.008),SIGNAL if j==0 else BONE)
	lights.box(Vector3(.0,-.366,.318),Vector3(.32,.049,.048),LIGHT)
	for side in [-1,1]:
		var inner:=Vector3(.105*side,.045,.53)
		var outer:=Vector3(.359*side,.102,.53)
		lights.beam(inner,outer,.045,.086,LIGHT)
		var base:=Vector3(.33*side,.28,.11)
		var tip:=Vector3(.574*side,.788,.072)
		g.beam(base,tip,.29,.298,BLACK,Vector3.RIGHT)
		g.beam(base-Vector3.UP*.018,tip-Vector3.UP*.094,.32,.334,SHELL,Vector3.RIGHT)
		g.beam(base+Vector3.BACK*.178,tip+Vector3.BACK*.178-Vector3.UP*.16,.025,.165,BONE,Vector3.RIGHT)
		var p:=Vector3(.86*side,-.036,0.)
		g.beam(Vector3(side*.42,0.,0.),p,.31,.16,BLACK)
		g.hoop(p,Vector3.RIGHT,Vector3.UP,.36,.15,.45,BLACK,36)
		g.hoop(p+Vector3.BACK*.21,Vector3.RIGHT,Vector3.UP,.35,.078,.19,SHELL,36)
		g.hoop(p+Vector3.BACK*.229,Vector3.RIGHT,Vector3.UP,.271,.021,.127,BONE,36)
		lights.hoop(p+Vector3.BACK*.225,Vector3.RIGHT,Vector3.UP,.251,.04,.07,LIGHT,36)
		g.screw(Vector3(side*.374,-.226,.459),.026)
		g.screw(Vector3(side*.419,.112,.512),.02)
		for i in 6:
			var b:=Basis(Vector3.BACK,TAU*i/6.)
			g.screw(p+b.y*.311+Vector3.BACK*.305,.018)
		var rotor:=Geo.new()
		for j in 6:
			var rot:=Basis(Vector3.BACK,TAU*j/6.)
			rotor.plate(rot*Vector3(.033,.126,0.),Vector3(.081,.143,.037),.013,BONE,rot*Basis(Vector3.BACK,.36)*Basis(Vector3.UP,.61))
		rotor.rod(Vector3.FORWARD*.06,Vector3.BACK*.058,.091,BLACK,18,.063)
		rotor.screw(Vector3.BACK*.058,.044)
		var node:=rotor.deploy(self,casing,false)
		node.position=p
		rotors.append(node)
		var tail:=Geo.new()
		tail.rod(Vector3.ZERO,Vector3(.0,-.031,1.08),.105,LIGHT,6,.007)
		var jet:=tail.deploy(self,scene.neon,false)
		jet.position=p+Vector3.BACK*.18
		tails.append(jet)
	g.deploy(self,casing)
	lights.deploy(self,scene.neon,false)
	flags=Node3D.new()
	scene.add_child(flags)
	var line:=Geo.new()
	for side in [-1,1]:
		line.box(Vector3(side*5.88,2.1,0),Vector3(.23,4.2,.26),BLACK)
		for j in 3:
			for k in 6:
				line.box(Vector3((6.17+j*.38)*side,2.22+k*.38,0),Vector3(.38,.38,.091),BONE if (j+k)%2 else BLACK)
		line.box(Vector3(side*6.53,4.46,0),Vector3(1.35,.373,.122),SHELL)
	for i in 12:
		line.box(Vector3((i-5.5)*.873,.011,0.),Vector3(.61,.022,.149),BONE)
	line.deploy(flags,scene.neon,false)
	flags.hide()

func position_flag(section:int):
	var d:=Track.LENGTH*section+CHECK
	flags.transform=Transform3D(Track.basis(d),Track.center(d))

func fly(d:float,section:int,dt:float,motion:bool):
	if motion:time+=dt
	var side:=1. if section%2==0 else -1.
	var oscillation:=cos(time*4.2)*.22
	var height:=3.37+.44*sin(time*2.7)+.21*cos(time*4.4)
	var x:=4.43*side+oscillation
	var rot:=Basis.from_euler(Vector3(.11+.12*oscillation,-side*.225,.16*sin(time*3.1)))
	transform=Transform3D(Track.basis(d)*rot,Track.pos(d,x,height))
	for i in 2:
		rotors[i].rotation.z=time*(22. if i else -22.)
		tails[i].scale.z=.88+.35*sin(time*29.+i)
