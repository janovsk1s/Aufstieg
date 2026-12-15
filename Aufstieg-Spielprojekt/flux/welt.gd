extends RefCounted

const Geo=preload("res://sprint/geo.gd")
const Track=preload("res://sprint/kurs.gd")
const L=preload("res://flux/strecken.gd")
const MACHINES=preload("res://flux/gegner.gd")
const Fleet=preload("res://flux/flotte.gd")
var hangar=preload("res://flux/maschinen.gd").new()
var fleet=Fleet.new()
var card=-1
const LIME=Color("daff20")
const BLACK=Color("0a1021")
const PALE=Color("fcf9eb")
const PINK=Color("ff2b57")
const LIGHTS=[
	["0b1647","6092dd","285289","ff6535","7795ea","ffc2b3","395e8b",.48,.57,.11,.05],
	["411477","ff9871","df6271","fffd97","ebacda","ffe3ae","f48189",.52,.62,.08,.04],
	["041634","3cded4","317b9c","eaffb2","7aaddb","a5f4ff","236491",.52,.55,.10,.55],
	["200453","b654bd","544dc6","ffda54","a176e2","ffbdea","684da3",.56,.68,.11,.82],
	["3c0d34","ff5f36","e43c4b","ffeb97","ca8da7","ffd195","d85149",.54,.67,.085,.38],
	["050c2d","6179c8","2c4887","ff3a15","8f8dff","a7ddff","404e95",.48,.63,.115,1.]
]
var drones=MACHINES.new()
var active=[]
var live_id=-1
var city
var display=[]
var strip_meshes=[]
var paint=[]
var slot=-1
var highlight=-1
var timer=0.
var marker
var formations={}
var rest_pose=false

func light(scene,index):
	if not city:
		city=scene
		drones.prepare(scene)
		road_marks()
		preload("res://flux/aussenstadt.gd").new().build(scene)
	var tone=LIGHTS[index]
	city.light_mode(2)
	for i in 4:
		city.sky_mat.set_shader_parameter(["zenith","horizon","cumulus","disc"][i],Color(tone[i]))
	city.sky_mat.set_shader_parameter("eclipse",tone[10])
	city.sky_mat.set_shader_parameter("solar_axis",Vector3(.32,.33,-1.))
	city.env.ambient_light_color=Color(tone[4])
	city.sunlight.light_color=Color(tone[5])
	city.env.fog_light_color=Color(tone[6])
	city.env.ambient_light_energy=tone[7]
	city.sunlight.light_energy=tone[8]
	city.sunlight.rotation_degrees=Vector3(-36.,[-42.,33.,-38.,44.,-55.,-40.][index],0.)
	city.solid.set_shader_parameter("fill",tone[9])
	city.surface_light(tone,[.86,.52,.96,.78,.42,.93][index],.96)
	drones.solid.set_shader_parameter("bounce",Color(tone[6]))
	drones.solid.set_shader_parameter("night",.96)

func menu(scene,index:int,move:bool):
	active=[]
	formations.clear()
	live_id=-1
	scene.populate([],true)
	scene.fox.hide()
	scene.fox.flags.hide()
	scene.runner.hide()
	var info=L.LEVELS[index]
	light(scene,info.tone)
	slot=index
	highlight=-1
	display.clear()
	paint.clear()
	exhibit(Fleet.card_for(info.foe),move)

func exhibit(number:int,move:bool):
	for rig in display:
		rig.node.hide()
		rig.node.queue_free()
	display.clear()
	card=posmod(number,Fleet.CARDS.size())
	var data=Fleet.CARDS[card]
	var kind=data[1]
	for j in (2 if kind==L.TWINS else 1):
		display.append(hangar.spawn(drones,city.route_root,data[0],kind,data[2]))
		if kind==L.RUNNER:display.back().core.scale.y=.94
	preview(0.,move)

func preview(dt,move:bool):
	if move:timer+=dt
	var t=timer if move else .0
	city.env.fog_density=.0095
	city.env.adjustment_saturation=.85
	var d=[14.,203.,412.,755.,907.,1085.][slot]
	var height=[17.,14.,8.,12.,6.5,10.][slot]
	city.look(d,-.45,height,0.,-.068+.012*sin(t*.4),-.108+.018*sin(.65*t),53.)
	for i in display.size():
		var rig=display[i]
		var depth=5.28
		var wide=rig.kind in [L.GLIDER,L.RUNNER]
		if wide:depth=12.4
		if rig.kind==L.TWINS:depth=7.45+i*1.04
		if rig.boss:depth=7.41
		if card==1:depth=4.74
		if card==2:depth=5.75
		var tilt=.084*sin(1.43*t+1.4-i)+(.1 if i==0 else -.12)
		var rot=Basis.from_euler(Vector3(-.085+.08*sin(.9*t),-.47+.16*sin(.77*t+i),tilt))
		var pos=Vector3(depth*(.327 if wide else .353),depth*.089+sin(2.07*t+i)*.086,-depth)
		if rig.kind==L.TWINS:pos+=Vector3(-1.06 if i==0 else 1.61,.71 if i==0 else -.61,0.)
		if card==0:
			rot=Basis.from_euler(Vector3(.56+.045*sin(t),-.32+.09*sin(t*.71),tilt+.044))
			pos.y-=.53
		rig.node.global_transform=city.cam.global_transform*Transform3D(rot.scaled(Vector3.ONE*.45),pos*.45)
		hangar.pose(drones,rig,t,.55,not move)
	city.tick(dt,move)

func road_marks():
	for tone in [PINK,LIME]:
		var g=Geo.new()
		for s in [-1,1]:
			var p=Vector3(1.54*s,0.,0.)
			g.box(p,Vector3(.127,.023,1.96),tone)
			g.beam(p+Vector3(0.,.002,.86),p+Vector3(-.51*s,.002,.21),.155,.024,tone)
			g.beam(p+Vector3(0.,.003,.1),p+Vector3(-.3*s,.003,-.31),.11,.025,tone)
			var a=Vector3(-.46*s,0.,.49)
			var b=Vector3(.46*s,0.,-.49) if tone==PINK else Vector3(0.,0.,-.16)
			g.beam(a,b,.153,.028,tone)
		strip_meshes.append(g.mesh(city.neon))

func dress(scene,r):
	display.clear()
	fleet.reset()
	paint.clear()
	highlight=-1
	light(scene,r.waves.sky if r.endless else r.stage_id)
	city.env.fog_density=.0029
	city.env.adjustment_saturation=1.02
	# Reuse one formation of each kind. An entire level can have 75 attacks
	# but only the active one needs articulated meshes in the scene tree.
	formations.clear()
	active=[]
	live_id=-1
	bind_foes()
	# Only three strips are needed, updated for the active encounter.
	marker=Node3D.new()
	city.route_root.add_child(marker)
	for lane in 3:
		var list=[]
		for j in 11:
			list.append(drones.add_mesh(marker,strip_meshes[0],false))
		paint.append(list)
	marker.hide()
	if not r.endless:arches(r)

func bind_foes():
	Fleet.cast_batch(city.pieces)
	for entry in city.pieces:
		if not entry.has("enemy") or entry.has("rigs"):continue
		var id=entry.enemy+(32 if entry.boss else 0)+entry.shell*8
		if not formations.has(id):
			var rigs=[]
			for j in (2 if entry.enemy==L.TWINS else 1):
				var rig=hangar.spawn(drones,city.route_root,entry.shell,entry.enemy,entry.boss)
				rig.node.hide()
				rigs.append(rig)
			formations[id]=rigs
		entry.rigs=formations[id]

func arches(r):
	var base=city.route_root
	var g=Geo.new()
	var n=Geo.new()
	var end:float=r.info.end
	var origin=Track.center(end)
	var b=Track.basis(end)
	g.plate(origin+b.y*6.86,Vector3(13.45,2.26,1.18),.45,BLACK,b)
	city.lettering(base,"Z I E L",origin+b.y*6.82+b.z*.615,1.45,LIME,b,true)
	for s in [-1,1]:
		var post=origin+b.x*s*6.04+b.y*3.84
		g.plate(post,Vector3(1.13,8.52,1.59),.186,PALE,b)
		for j in 9:n.box(post+b.y*(j*.62-2.55)+b.z*.8,Vector3(.793,.27,.12),PINK,b)
	for j in 14:
		for m in 3:
			var p=origin+b.x*.763*(j-6.5)+b.z*.763*m+b.y*.045
			n.box(p,Vector3(.765,.03,.765),PALE if (j+m)%2==0 else BLACK,b)
	for side in [-1,1]:
		for k in 11:
			var d=end-5.-k*4.68
			var v=Track.basis(d)
			var post=Track.pos(d,6.4*side,2.52)
			g.box(post,Vector3(.138,6.21,.171),BLACK,v)
			var panel=post+v.x*.88*side+v.y*1.25
			g.box(panel,Vector3(1.81,3.98,.094),PALE if k%2 else LIME,v)
			n.box(panel+v.y*1.85+v.z*.053,Vector3(1.81,.22,.07),LIME if k%2 else PINK,v)
	for j in range(1,4):
		var d=lerpf(r.info.start,end,j*.25)
		b=Track.basis(d)
		for side in [-1,1]:
			var p=Track.pos(d,side*6.57,2.91)
			g.plate(p,Vector3(.79,6.,.56),.17,BLACK,b)
			n.box(p+b.z*.33-b.x*.23*side,Vector3(.166,5.78,.084),LIME,b)
			var flag=p+b.y*1.76+b.x*side*1.49
			g.plate(flag,Vector3(3.42,1.69,.562),.16,BLACK,b)
			city.lettering(base,"%d%%"%(j*25),flag+b.z*.32,.94,LIME,b,true)
			for i in 3:
				n.box(p+b.y*(.18+i*.34)+b.z*.327+b.x*.14*side,Vector3(.277,.174,.095),PALE,b)
	g.deploy(base,city.solid)
	n.deploy(base,city.neon,false)

func mark_road(r,b):
	var active=b.enemy in [L.HUNTER,L.TWINS] and b.locked
	marker.visible=active
	if not active:return
	if highlight!=b.serial:
		highlight=b.serial
		for i in 3:
			var safe=i-1==b.lane if b.enemy==L.TWINS else i-1!=b.lane
			for mesh in paint[i]:
				mesh.visible=not safe or b.enemy==L.TWINS
				mesh.mesh=strip_meshes[1 if safe else 0]
	for k in 11:
		var d:float=r.distance+3.46+k*1.99
		var basis=Track.basis(d)
		var center=Track.center(d)+basis.y*.086
		for i in 3:
			var mesh=paint[i][k]
			if not mesh.visible:continue
			mesh.transform=Transform3D(basis,center+basis.x*(i-1)*Track.LANE)
			mesh.scale=Vector3.ONE*maxf(.001,1.-smoothstep(b.d+1.,b.d+5.,d))

func animate(r,dt):
	fleet.observe(r)
	var move=r.game.moving
	if move:timer+=dt
	var t=timer if move else .0
	var b=r.barrier
	if live_id>=0 and (b.get("serial",-1)!=live_id or b.get("done",true) or r.phase!="run"):
		for rig in active:rig.node.hide()
		active=[]
		live_id=-1
	if not b.has("enemy") or b.done or r.phase!="run" or (r.endless and not b.locked):
		marker.hide()
		return
	var gap:float=maxf(.0,b.d-r.distance-1.12)
	var view=clampf(1.-gap/65.,.0,1.)
	if view<=0.:return
	if live_id!=b.serial:
		live_id=b.serial
		active=b.rigs
		for rig in active:rig.node.show()
	mark_road(r,b)
	var u=clampf(1.-gap/r.lock_distance,0.,1.) if b.locked else .0
	var attack=smoothstep(.0,.56,u)
	var drop=smoothstep(.0,.81,u)
	var drifting=.15*sin(t*4.4+b.serial)
	var d=b.d-.43*gap*(1.-u)
	var hit_lanes=[b.lane]
	if b.enemy==L.TWINS:
		hit_lanes=[-1,0,1]
		hit_lanes.erase(b.lane)
	for j in b.rigs.size():
		var rig=b.rigs[j]
		var flank=1. if int(b.serial+j)%2==0 else -1.
		var ready=flank*(2.85+.9*cos(t*2.6))+drifting
		if b.enemy==L.TWINS:ready=(-1. if j==0 else 1.)*3.3
		var across=hit_lanes[j]*Track.LANE if b.enemy in [L.HUNTER,L.TWINS] else .0
		var x=lerpf(ready,across,attack)
		var y=1.55
		if b.enemy==L.GLIDER:y=2.166
		if b.enemy==L.RUNNER:y=.552
		var high=5.24+drifting+1.51*(1.-view)
		y=lerpf(high,y,drop)
		var orient=Basis.from_euler(Vector3(-.19*(1.-drop),-.14*x*(1.-attack),flank*(.28+drifting)*(1.-drop)))
		rig.node.transform=Transform3D(Track.basis(d)*orient,Track.pos(d,x,y))
		hangar.pose(drones,rig,t,smoothstep(.05,.73,u),not move)
