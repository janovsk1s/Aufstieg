extends RefCounted

## One sample every two metres: elapsed ms, lateral position, jump height
## and slide/boost. No key logs or wall-clock timestamps. The same bytes feed
## the translucent courier and the live time comparison.
const T=preload("res://sprint/kurs.gd")
const Geo=preload("res://sprint/geo.gd")
const FX=preload("res://flux/echo.gdshader")
const STRIDE=7
const STEP=2.
const AQUA=Color("49f4fe")
const DARK=Color("1298cd")
const WHITE=Color("dcfff9")
var trace=PackedByteArray()
var rival=PackedByteArray()
var leader=""
var count=0
var recorded=0
var length=0.
var lead_time=0.
var position=0.
var ahead=0.
var cursor=0
var enabled=true
var actor
var rig
var body
var limbs=[]
var material
var tag

func init_course(info):
	length=info.end-info.start
	count=ceili(length/STEP)+1
	trace.resize(STRIDE*count)
	trace[4]=128
	recorded=1

func record(r):
	if recorded>=count:return
	var target=minf(length,recorded*STEP)+r.info.start
	if r.distance<target:return
	var offset=recorded*STRIDE
	var seconds=r.race_time-maxf(.0,r.distance-target)/maxf(1.,r.speed)
	trace.encode_u32(offset,roundi(seconds*1000.))
	trace[offset+4]=clampi(roundi(r.x*32.)+128,0,255)
	trace[offset+5]=clampi(roundi(r.altitude*48.),0,255)
	trace[offset+6]=clampi(roundi(r.duck*127.),0,127)+(128 if r.buff>0 else 0)
	recorded+=1

func pack():
	if count==0 or recorded!=count:return ""
	return Marshalls.raw_to_base64(trace)

func read_best(best):
	if best.is_empty():return false
	var data=best.get("trace","")
	if not data is String or data.length()!=ceili(float(count*STRIDE)/3.)*4:return false
	var bytes=Marshalls.base64_to_raw(data)
	if bytes.size()!=count*STRIDE or bytes.decode_u32(0)!=0:return false
	var prev=0
	for i in range(1,count):
		var time=bytes.decode_u32(i*STRIDE)
		if time<=prev or time-prev>2000:return false
		prev=time
	if prev!=best.ms:return false
	rival=bytes
	leader=best.name
	return true

func distance_at(i):return minf(i*STEP,length)
func when(i):return rival.decode_u32(i*STRIDE)*.001

func evaluate(t,own_distance):
	var i=clampi(floori(own_distance/STEP),0,count-2)
	var ratio=clampf(inverse_lerp(distance_at(i),distance_at(i+1),own_distance),0.,1.)
	lead_time=t-lerpf(when(i),when(i+1),ratio)
	while cursor<count-2 and t>when(cursor+1):cursor+=1
	var u=clampf(inverse_lerp(when(cursor),when(cursor+1),t),0.,1.)
	position=lerpf(distance_at(cursor),distance_at(cursor+1),u)
	ahead=position-own_distance
	return u

func joint(parent,at,mesh):
	var piece=MeshInstance3D.new()
	piece.position=at
	piece.mesh=mesh
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func build(city):
	material=ShaderMaterial.new()
	material.shader=FX
	actor=Node3D.new()
	actor.name="Bestzeit"
	city.route_root.add_child(actor)
	actor.hide()
	rig=Node3D.new()
	actor.add_child(rig)
	var g=Geo.new()
	g.rod(Vector3.ZERO,Vector3(0,.502,0),.167,AQUA,8,.239)
	g.plate(Vector3(0,.438,.0),Vector3(.51,.21,.264),.062,DARK)
	g.plate(Vector3(0,.28,.19),Vector3(.343,.444,.232),.071,DARK)
	g.plate(Vector3(0,.28,.308),Vector3(.29,.375,.047),.048,AQUA)
	for j in 3:
		g.box(Vector3(.0,.207+.049*j,.345),Vector3(.237,.018,.023),WHITE)
	g.plate(Vector3(0,.681,-.061),Vector3(.328,.302,.39),.104,WHITE)
	g.plate(Vector3(0,.657,-.082),Vector3(.34,.112,.357),.052,DARK)
	g.box(Vector3(.0,.711,.123),Vector3(.121,.072,.036),AQUA)
	body=joint(rig,Vector3.ZERO,g.mesh(material))
	for is_arm in [false,true]:
		var upper=Geo.new()
		var lower=Geo.new()
		var radius=.065 if is_arm else .091
		var span=.318 if is_arm else .454
		upper.rod(Vector3.ZERO,Vector3.DOWN*span,radius,AQUA if is_arm else DARK,7,radius*.85)
		lower.rod(Vector3.ZERO,Vector3.DOWN*(span-.019),radius*.88,WHITE if is_arm else AQUA,7,radius*.69)
		if is_arm:lower.box(Vector3(0,-span,-.03),Vector3(.118,.15,.142),DARK)
		else:lower.plate(Vector3(0,-span+.016,-.065),Vector3(.15,.128,.291),.042,WHITE)
		var upper_mesh=upper.mesh(material)
		var lower_mesh=lower.mesh(material)
		for s in [-1,1]:
			var base=Vector3(s*.298,.449,.0) if is_arm else Vector3(s*.125,0.,0.)
			var pivot=joint(body if is_arm else rig,base,upper_mesh)
			var elbow=joint(pivot,Vector3.DOWN*span,lower_mesh)
			limbs.append([pivot,elbow])
	tag=city.lettering(actor,leader,Vector3.UP*2.15,.247,AQUA,Basis.IDENTITY,true)
	tag.outline_size=19
	tag.outline_modulate=Color("101c36")

func animate(r):
	if rival.is_empty():return
	var u=evaluate(r.race_time,r.distance-r.info.start)
	actor.visible=enabled and ahead>1.92 and ahead<56. and r.phase=="run" and r.race_time<when(count-1)
	if not actor.visible:return
	var a=cursor*STRIDE
	var b=a+STRIDE
	var x=(lerpf(rival[a+4],rival[b+4],u)-128.)/32.
	var jump=lerpf(rival[a+5],rival[b+5],u)/48.
	var duck=lerpf(rival[a+6]&127,rival[b+6]&127,u)/127.
	var boost=bool(rival[a+6]&128)
	var d=r.info.start+position
	var fade=smoothstep(1.92,4.7,ahead)*(1.-smoothstep(42.,56.,ahead))
	if r.threat():fade*=.42
	if absf(x-r.x)<1.07 and ahead<9.:fade*=.57
	material.set_shader_parameter("strength",fade*(1. if boost else .84))
	tag.visible=fade>.6
	tag.position.y=2.12-.72*duck
	actor.transform=Transform3D(T.basis(d),T.pos(d,x,jump))
	var phase=position*.732
	var stride=sin(phase)
	var flight=clampf(jump*.9,0.,1.)
	var swing=stride*(1.-flight)*(1.-duck)
	rig.position.y=.883+.04*absf(stride)-.515*duck
	body.rotation=Vector3(-.25+.75*duck-.083*flight,.129*swing,.05*swing)
	for j in 2:
		var s=-1. if j==0 else 1.
		limbs[j][0].rotation.x=lerpf(s*swing*.84+.32+flight*(.62+.51*s),1.53+.16*s,duck)
		limbs[j][1].rotation.x=lerpf(-.44-.71*maxf(.0,s*cos(phase))-.54*flight,-.3,duck)
		limbs[j+2][0].rotation.x=-s*swing*.96-.43+flight*s*.86-duck*.75
		limbs[j+2][1].rotation.x=1.38-.63*duck
