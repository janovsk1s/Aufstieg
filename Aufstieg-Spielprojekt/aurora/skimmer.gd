extends Node3D
## AURORA / SK-07. Local +Z is aft. The pilot owns this node's transform.
## Enamel, glass, lettering and lighting share one indexed skin surface.
## Both fan instances and both swivelling ducts use shared meshes.
const WHITE=Color("f9efdc")
const CREAM=Color("e5dcc9")
const ALLOY=Color("95a5ad")
const SILVER=Color("c5cecb")
const GRAPHITE=Color("303840")
const CARBON=Color("161d29")
const BLACK=Color("0a1019")
const ORANGE=Color("f84b1e")
const VERMILION=Color("cf2e12")
const TANGERINE=Color("ff781c")
const SAFETY=Color("ffb938")
const SEA=Color("1dafaa")
const CYAN=Color("5af9ff")
const BLUE=Color("1eb4fe")
const ICE=Color("ddffff")
const RED=Color("ff3720")
const Z=Vector3.BACK
const Y=Vector3.UP
const X=Vector3.RIGHT

enum {PAINT,METAL,RUBBER,GLASS,LAMP,HOT,BEACON,BOOST,OPTIC,TURBINE}
# Mesh channels stay stable when paint changes. Channel zero is the
# permanent hardware, rubber, glass, safety lamps and engine liner.
const ZONES={WHITE:1,CREAM:2,ORANGE:3,VERMILION:4,TANGERINE:5,SEA:6,SAFETY:7,GRAPHITE:8}
const SWATCHES=[
	[], # Rescue uses the paint baked into vertex colours.
	["29ddfc","f1faff","1649bd","10245c","d5fbff","0d2f7b","ffffff","0b1936","65ecff"],
	["ffca14","ff9318","1a2028","282633","ff7c13","ff7716","ffc603","181921","ffcc69"],
	["11976e","1ec596","7945e2","4f2398","51ffbe","72ffbc","8bffca","a2ffde","77ffcf"],
	["11244c","301e68","ffc86b","fc7943","ffedb9","73fffa","ff8844","121531","ffe996"]
]
const SKIN_SHADER="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 flight = vec3(0.0,0.5,0.0);
uniform int livery=0;
uniform vec3 paints[9];
varying vec3 point;
varying vec3 object_normal;
void vertex() {
	point=VERTEX;
	object_normal=NORMAL;
	int channel=int(mod(UV.y,16.0)+0.5);
	if(livery>0&&channel>0)COLOR.rgb=paints[channel-1];
}
float fleck(vec3 v){
	v=fract(v*vec3(0.1127,0.0973,0.1131));
	v+=dot(v,v.zxy+31.71);
	return fract((v.x+v.z)*v.y);
}
void fragment() {
	float kind=UV.x;
	vec3 tint=COLOR.rgb;
	vec3 n=normalize(NORMAL);
	float edge=1.0-clamp(dot(n,VIEW),0.0,1.0);
	float rim=edge*edge*edge;
	vec3 refl=reflect(-VIEW,n);
	float sky=smoothstep(-0.2,0.6,refl.y);
	float line=1.0-smoothstep(0.0,0.2,abs(refl.y-0.18+0.18*refl.x));
	vec3 cold=vec3(0.34,0.75,1.0);
	vec3 dusk=mix(vec3(0.04,0.05,0.09),vec3(0.5,0.72,0.89),sky);
	float coat=0.28;
	float shine=0.24;
	vec3 light=tint*0.084;
	float ao=1.0;
	if(UV.y<15.5){
		// Darken the nacelles under the swept wings and the shoulder joints.
		float x=abs(point.x);
		float side=smoothstep(0.39,0.87,x)*(1.0-smoothstep(1.43,1.72,x));
		float span=smoothstep(-1.04,-0.43,point.z)*(1.0-smoothstep(0.86,1.32,point.z));
		float wing=side*span*(1.0-smoothstep(0.20,0.41,point.y));
		float root=span*(1.0-smoothstep(0.06,0.21,abs(x-0.64)))*(1.0-smoothstep(0.26,0.54,point.y));
		ao=1.0-0.41*wing-0.22*root;
	}
	if(kind<0.5){
		// Microscopic mottling and a few lengthwise scuffs under the clear coat.
		float close=1.0-smoothstep(3.0,12.0,length(VERTEX));
		float grain=fleck(floor(point*144.0))-0.5;
		float scuff=smoothstep(0.963,1.0,fleck(floor(point*vec3(101.0,106.0,14.0))))*close;
		tint*=1.0+grain*0.05*close-scuff*0.21;
		tint*=1.0-0.155*smoothstep(0.55,0.93,min(tint.r,min(tint.g,tint.b)));
		coat+=0.08*grain+0.26*scuff;
		light+=dusk*(rim*0.28+0.08*line);
		if(livery==3&&mod(UV.y,16.0)>4.5)light+=tint*0.34;
		// Comet. The night sky is baked into the dark wing panels.
		// A strip of reflected light rolls across them with the engines.
		if(livery==4){
			float zone=mod(UV.y,16.0);
			if(zone>0.5&&zone<2.5){
				float lane=abs(point.x)*0.57+point.z*0.65+point.y*0.32;
				float arc=0.5+0.5*cos(6.4*lane+flight.x*0.8);
				vec3 skycoat=mix(vec3(0.13,0.06,0.54),vec3(0.04,0.71,0.92),arc);
				float stars=smoothstep(0.989,0.999,fleck(floor(point*31.0)));
				tint=mix(tint,skycoat,0.24+0.19*rim);
				light+=skycoat*(0.14*arc+0.24*rim)+vec3(1.0,0.85,0.46)*stars*(0.43+0.48*arc);
				coat=0.23;
			}else if(zone>2.5&&zone<7.5){
				light+=tint*(0.17+0.18*rim);
			}
		}
	}else if(kind<1.5){
		coat=0.29;
		shine=0.78;
		light+=dusk*(rim*0.34+0.12*sky+0.12*line);
	}else if(kind<2.5){
		coat=0.62;
		shine=0.09;
		light+=cold*rim*0.05;
	}else if(kind>8.5){
		// Moving reflection over the curved intake blades.
		float r=length(point.xy);
		float a=atan(point.x,point.y)-r*1.5;
		float flute=pow(0.5+0.5*cos(11.0*a-1.38),2.0);
		float band=0.52+0.48*sin(r*18.0+flight.x*4.0);
		light+=vec3(0.0,0.46,0.48)*flute*(0.39+0.61*band);
		light+=vec3(0.015,0.06,0.08);
		coat=0.3;
		shine=0.58;
	}else if(kind<3.5||kind>7.5){
		// The glacier and sky bands move with the eye across the glass.
		coat=0.105;
		shine=0.42;
		vec3 r=mat3(INV_VIEW_MATRIX)*refl;
		float peak=0.04*sin(8.7*r.x)+0.029*sin(22.0*r.x)+0.016*sin(77.0*r.x);
		float h=r.y-peak;
		float reflected=1.0-smoothstep(0.01,0.46,abs(h-0.075));
		float glint=1.0-smoothstep(0.002,0.019,abs(0.36*r.x+0.9*r.z-0.52));
		light+=mix(vec3(0.025,0.06,0.1),vec3(0.012,0.082,0.148),smoothstep(0.0,0.24,h));
		light+=mix(vec3(0.09,0.18,0.25),vec3(0.49,0.73,0.84),smoothstep(-0.02,0.0,h))*reflected;
		light+=vec3(0.54,0.77,0.82)*(glint*0.38+rim*0.61);
		if(kind>7.5){
			vec2 local=(point.xy+vec2(0.0,0.062))*4.86;
			float radius=length(local);
			float rail=1.0-smoothstep(0.008,0.028,abs(radius-0.618));
			float iris=smoothstep(0.38,0.44,radius)*(1.0-smoothstep(0.6,0.89,radius));
			light*=0.3+0.52*radius;
			light+=vec3(0.01,0.42,0.41)*(iris*(0.6-0.67*local.y)+rail*0.56);
			vec2 spot=local-vec2(0.46,0.38);
			light+=vec3(0.9,0.94,1.0)*(1.0-smoothstep(0.02,0.12,length(spot)));
			light+=vec3(0.89,0.67,0.58)*(1.0-smoothstep(0.018,0.06,length(spot-vec2(-0.17,0.073))));
		}else{
			light+=vec3(0.0,0.09,0.1)*pow(abs(object_normal.x),1.2);
		}
	}else{
		float gain=1.12;
		if(kind>4.5)gain=0.62+flight.y*0.74+flight.z*0.35+0.10*sin(flight.x*39.0+point.x*20.0);
		if(kind>5.5)gain=0.45+1.6*smoothstep(0.84,0.99,sin(flight.x*5.7));
		if(kind>6.5)gain=0.22+1.4*flight.z;
		light=tint*gain;
		tint*=0.12;
		shine=0.0;
	}
	ALBEDO=tint*ao;
	ROUGHNESS=coat;
	METALLIC=shine;
	EMISSION=light*ao;
}
"""
const PLUME_SHADER="""
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 flight=vec3(0.0,0.5,0.0);
uniform float helm=0.0;
uniform vec4 spectrum=vec4(0.0);
varying float layer;
varying vec3 axial;
void vertex() {
	float z=UV.x;
	float hot=flight.z;
	float throttle=flight.y;
	float t=flight.x;
	layer=COLOR.r;
	axial=mat3(MODELVIEW_MATRIX)*vec3(0.0,0.0,1.0);
	if(layer<0.7){
		float wave=sin(z*33.0-t*16.0)+0.4*sin(z*31.0-t*20.0+UV.y*12.566);
		float stretch=0.51+throttle*2.15+hot*1.22+spectrum.a*0.78;
		float radius=0.22+throttle*0.045;
		float fade=1.0-smoothstep(0.0,0.65,z);
		if(layer<0.1){
			radius*=0.11+0.69*fade*fade;
		}else{
			radius*=0.28+0.97*fade*fade;
		}
		radius*=1.0+0.073*wave;
		VERTEX.xy*=radius;
		VERTEX.x+=z*z*(helm*0.76+0.049*sin(t*4.3-z*6.0));
		VERTEX.y+=z*z*(0.09+0.039*sin(t*6.1-z*7.0));
		VERTEX.z+=z*stretch;
	}
}
void fragment() {
	float z=UV.x;
	float f=flight.x;
	float pulse=0.86+0.14*sin(z*38.0-f*29.0+sin(UV.y*12.56637));
	float spark=0.27+0.5*flight.y+0.23*flight.z;
	if(layer>0.7){
		float dist=length(UV);
		float halo=1.0-smoothstep(0.23,1.0,dist);
		float face=smoothstep(0.0,0.6,dot(axial,VIEW));
		float ring=exp(-19.0*abs(UV.y))*(1.0-smoothstep(0.02,0.86,abs(UV.x)));
		ALBEDO=mix(vec3(0.8,1.0,1.0),vec3(0.0,0.64,1.0),smoothstep(0.14,0.63,dist));
		ALBEDO=mix(ALBEDO,mix(vec3(1.0),spectrum.rgb,smoothstep(0.0,0.42,dist)),spectrum.a);
		ALPHA=spark*face*(0.33*halo*halo+0.55*ring);
	}else{
		float stripe=pow(abs(cos(UV.y*12.56637+0.4*sin(f*2.0-z*13.0))),6.0);
		float strength=(1.0-smoothstep(0.44,1.0,z))*spark;
		if(layer<0.1){
			ALBEDO=mix(vec3(0.91,1.0,1.0),vec3(0.02,0.82,1.0),smoothstep(0.11,0.74,z));
			float zone=smoothstep(0.015,0.34,z);
			ALBEDO=mix(ALBEDO,mix(vec3(1.0),spectrum.rgb,zone),spectrum.a);
			ALPHA=strength*pulse*0.91;
		}else{
			ALBEDO=mix(vec3(0.04,0.54,1.0),vec3(0.03,0.81,1.0),0.66*flight.z);
			float glint=spectrum.a*pow(0.5+0.5*cos(z*24.0-8.0*f),12.0);
			ALBEDO=mix(ALBEDO,spectrum.rgb,spectrum.a)+0.40*glint;
			ALPHA=strength*pulse*(0.19+0.26*stripe+0.18*spectrum.a+0.27*glint);
		}
	}
}
"""

# Each station gives its longitudinal position, half-beam, crown and keel.
const SPINE=[
	[-2.125,0.335,0.225,-0.36],[-1.97,0.46,0.335,-0.455],
	[-1.70,0.555,0.435,-0.51],[-1.21,0.635,0.56,-0.535],
	[-0.65,0.704,0.595,-0.53],[-0.18,0.724,0.57,-0.512],
	[0.29,0.71,0.548,-0.486],[0.84,0.656,0.467,-0.44],
	[1.26,0.555,0.364,-0.347],[1.66,0.437,0.263,-0.30],
	[1.91,0.365,0.182,-0.218],[2.04,0.305,0.14,-0.145]
]
var _vertices=PackedVector3Array()
var _normals=PackedVector3Array()
var _colors=PackedColorArray()
var _groups=PackedVector2Array()
var _indices=PackedInt32Array()
static var _cache={}
var _skin:ShaderMaterial
var _jet:ShaderMaterial
var _fans:Array[MeshInstance3D]=[]
var _nozzles:Array[MeshInstance3D]=[]
var _stage=0.
var _livery=0
var _applied=-1
var _time=0.
var _spin=0.

func _point(v:Vector3,n:Vector3,col:Color,kind:int):
	_vertices.append(v)
	_normals.append(n)
	_colors.append(col)
	var zone=ZONES.get(col,0) if kind==PAINT else 0
	if kind in [LAMP,HOT,BOOST] and (col==SEA or col==CYAN):zone=9
	_groups.append(Vector2(float(kind),_stage*16.+zone))

func _connect(k:int):
	_indices.append(k)
	_indices.append(k+1)
	_indices.append(k+2)
	_indices.append(k)
	_indices.append(k+2)
	_indices.append(k+3)

func _panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,out:Vector3,col:Color,kind:int=PAINT):
	# A front face winds clockwise, independently of mirrored port geometry.
	var n=(d-b).cross(c-a).normalized()
	if n.dot(out)<0.:
		n=-n
		var tmp=b
		b=d
		d=tmp
	_connect(_vertices.size())
	_point(a,n,col,kind)
	_point(b,n,col,kind)
	_point(c,n,col,kind)
	_point(d,n,col,kind)

func _collect() -> ArrayMesh:
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_vertices
	data[Mesh.ARRAY_NORMAL]=_normals
	data[Mesh.ARRAY_COLOR]=_colors
	data[Mesh.ARRAY_TEX_UV]=_groups
	data[Mesh.ARRAY_INDEX]=_indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_vertices=PackedVector3Array()
	_normals=PackedVector3Array()
	_colors=PackedColorArray()
	_groups=PackedVector2Array()
	_indices=PackedInt32Array()
	return mesh

func _piece(parent:Node3D,label:String,mesh:ArrayMesh,mat:ShaderMaterial,at:Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=mat
	node.position=at
	parent.add_child(node)
	return node

func _shader(code:String) -> Shader:
	var shader=Shader.new()
	shader.code=code
	return shader

func _dir(degrees:float) -> Vector3:
	var rad=deg_to_rad(degrees)
	return Vector3(sin(rad),cos(rad),0.0)

# Lathed rings use continuous radial normals and hard changes of slope.
func _ring(center:Vector3,z0:float,r0:float,z1:float,r1:float,col:Color,kind:int=METAL,lo:float=0.,hi:float=360.,segments:int=40):
	var steps=maxi(1,ceili(segments*(hi-lo)/360.0))
	var v=_dir(lo)
	var normal=(v*(z1-z0)-Z*(r1-r0)).normalized()
	for i in steps:
		var w=_dir(lerpf(lo,hi,float(i+1)/steps))
		var next=(w*(z1-z0)-Z*(r1-r0)).normalized()
		_connect(_vertices.size())
		_point(center+v*r0+Z*z0,normal,col,kind)
		_point(center+w*r0+Z*z0,next,col,kind)
		_point(center+w*r1+Z*z1,next,col,kind)
		_point(center+v*r1+Z*z1,normal,col,kind)
		v=w
		normal=next

func _beam(a:Vector3,b:Vector3,w:float,h:float,col:Color,kind:int=PAINT,up:Vector3=Y):
	var axis=(b-a).normalized()
	var r=up.cross(axis).normalized()*w*0.5
	if r.length_squared()<0.0000001:r=X*w*0.5
	var u=axis.cross(r).normalized()*h*0.5
	_panel(a-r+u,a+r+u,b+r+u,b-r+u,u,col,kind)
	_panel(a-r-u,a+r-u,b+r-u,b-r-u,-u,col,kind)
	_panel(a-r+u,a-r-u,b-r-u,b-r+u,-r,col,kind)
	_panel(a+r+u,a+r-u,b+r-u,b+r+u,r,col,kind)
	_panel(a-r+u,a+r+u,a+r-u,a-r-u,-axis,col,kind)
	_panel(b-r+u,b+r+u,b+r-u,b-r-u,axis,col,kind)

func _profile(z:float) -> Vector3:
	var i=1
	while i<SPINE.size()-1 and z>SPINE[i][0]:i+=1
	var a=SPINE[i-1]
	var b=SPINE[i]
	var k=inverse_lerp(a[0],b[0],z)
	return Vector3(lerpf(a[1],b[1],k),lerpf(a[2],b[2],k),lerpf(a[3],b[3],k))

func _round(v:float) -> float:
	return signf(v)*pow(absf(v),0.8)

func _body_at(z:float,angle:float,gap:float=0.) -> Vector3:
	var p=_profile(z)
	var v=_dir(angle)
	return Vector3(_round(v.x)*(p.x+gap),(p.y+p.z)*0.5+_round(v.y)*((p.y-p.z)*0.5+gap),z)

func _skin_normal(z:float,angle:float) -> Vector3:
	var across=_body_at(z,angle+0.6)-_body_at(z,angle-0.6)
	var along=_body_at(z+0.044,angle)-_body_at(z-0.044,angle)
	return along.cross(across).normalized()

func _shell(a:float,b:float,lo:float,hi:float,gap:float,col:Color,kind:int=PAINT):
	var z0=a
	var left=minf(lo,hi)
	var right=maxf(lo,hi)
	var steps=maxi(1,ceili((right-left)/8.))
	for s in SPINE:
		if s[0]<=a:continue
		var z1=minf(s[0],b)
		var prev=left
		var n0=_skin_normal(z0,left)
		var n1=_skin_normal(z1,left)
		for j in steps:
			var v=lerpf(left,right,float(j+1)/steps)
			var n2=_skin_normal(z0,v)
			var n3=_skin_normal(z1,v)
			_connect(_vertices.size())
			_point(_body_at(z0,prev,gap),n0,col,kind)
			_point(_body_at(z0,v,gap),n2,col,kind)
			_point(_body_at(z1,v,gap),n3,col,kind)
			_point(_body_at(z1,prev,gap),n1,col,kind)
			n0=n2
			n1=n3
			prev=v
		z0=z1
		if b<=z1:break

func _fuselage():
	_shell(-2.125,2.04,-180,180,0.,CARBON,RUBBER)
	for edge in [-2.125,2.04]:
		var origin=Z*edge
		for i in 32:
			_panel(_body_at(edge,i*11.25),_body_at(edge,(i+1)*11.25),origin,origin,origin,GRAPHITE,METAL)
	# Search optic, rubber shroud, raised glass and a protective cream lip.
	var eye=Vector3(0,-0.062,0)
	_ring(eye,-2.152,0.323,-1.89,0.407,ORANGE,PAINT)
	_ring(eye,-2.19,0.296,-2.152,0.323,TANGERINE,PAINT)
	_ring(eye,-2.19,0.266,-2.19,0.296,BLACK,RUBBER)
	_ring(eye,-2.17,0.224,-2.19,0.266,ALLOY)
	_ring(eye,-2.17,0.209,-2.17,0.224,CARBON,RUBBER)
	_ring(eye,-2.172,0.206,-2.172,0.212,CYAN,LAMP)
	_ring(eye,-2.219,0.158,-2.17,0.206,Color("093345"),OPTIC)
	_ring(eye,-2.237,0.103,-2.219,0.158,Color("0c1a29"),OPTIC)
	_ring(eye,-2.25,0.,-2.237,0.103,BLACK,OPTIC)
	_ring(eye,-2.192,0.266,-2.192,0.301,WHITE,PAINT,-58,58)
	for i in 10:
		var a=i*36.+1.0
		_ring(eye,-2.195,0.274,-2.195,0.295,GRAPHITE,METAL,a,a+3.1)
		_ring(eye,-2.198,0.277,-2.198,0.287,SILVER,METAL,a+0.8,a+2.2)
	_shell(-2.125,-1.72,-81,81,0.024,WHITE)
	_shell(-2.062,-1.888,-9.,9.,0.035,ORANGE)
	_shell(-1.875,-1.817,-9.,9.,0.035,GRAPHITE)
	_shell(-1.865,-1.825,-6.,6.,0.042,ICE,LAMP)
	_shell(-1.72,-1.68,-81,81,0.024,TANGERINE)
	_shell(-1.67,-0.445,-45,45,0.016,BLACK,RUBBER)
	_shell(-1.62,-0.51,-41,41,0.031,Color("08283a"),GLASS)
	_shell(-1.552,-1.53,-42,42,0.043,GRAPHITE,METAL)
	_shell(-0.49,-0.445,-45,45,0.038,ALLOY)
	_shell(-0.435,-0.282,-67,67,0.029,ORANGE)
	_shell(-0.267,0.554,-65,65,0.023,WHITE)
	_shell(0.567,1.20,-67,67,0.024,CREAM)
	_shell(1.217,1.49,-67,67,0.023,ORANGE)
	_shell(1.506,1.875,-67,67,0.021,VERMILION)
	_shell(1.88,2.035,-76,76,0.018,GRAPHITE,METAL)
	for side in [-1,1]:
		_shell(-1.68,-0.454,45*side,72*side,0.026,WHITE)
		_shell(-1.53,-0.69,57*side,58.8*side,0.031,SEA)
		_shell(-0.823,-0.757,61*side,69*side,0.033,CARBON,RUBBER)
		_shell(-0.813,-0.774,62*side,67*side,0.04,ALLOY,METAL)
		for z in [-1.57,-1.371,-0.69,-0.523]:
			_shell(z,z+0.022,49*side,51.25*side,0.036,GRAPHITE,METAL)
		for a in [30.,54.]:
			_shell(-1.806,-1.776,a*side,(a+3.8)*side,0.039,GRAPHITE,METAL)
		# A recessed latch just behind the canopy and its painted witness marks.
		_shell(-0.174,-0.016,25*side,35*side,0.031,GRAPHITE,RUBBER)
		_shell(-0.159,-0.034,26*side,34*side,0.036,ALLOY,METAL)
		_shell(-0.132,-0.053,28*side,32*side,0.041,CARBON,METAL)
		for z in [0.067,0.126,0.185]:
			_shell(z,z+0.032,28*side,32*side,0.037,VERMILION)
		_shell(0.398,0.441,19*side,37*side,0.035,GRAPHITE)
		_shell(0.453,0.47,19*side,31*side,0.035,ALLOY)
		_shell(-1.95,-0.29,72*side,84*side,0.029,ORANGE)
		_shell(-0.27,0.51,67*side,84*side,0.03,ORANGE)
		_shell(-1.82,-0.41,86*side,107*side,0.018,BLACK,RUBBER)
		for j in 4:
			var z=-1.52+j*0.184
			_panel(_body_at(z,88*side,0.032),_body_at(z+0.057,88*side,0.032),_body_at(z+0.129,104*side,0.032),_body_at(z+0.072,104*side,0.032),X*side,SAFETY)
		_shell(-1.895,0.16,109*side,146*side,0.025,ORANGE)
		_shell(0.186,0.99,109*side,146*side,0.025,VERMILION)
		_shell(1.02,1.54,104*side,140*side,0.022,ALLOY,METAL)
		_shell(0.65,1.13,43*side,52*side,0.034,SEA)
		_shell(-1.25,1.26,151*side,165*side,0.032,BLACK,RUBBER)
		# Belly runners, the two forward supports and the exposed rear stays.
		_beam(Vector3(0.37*side,-0.41,-1.39),Vector3(0.41*side,-0.55,-0.97),0.125,0.095,ALLOY,METAL)
		_beam(Vector3(0.41*side,-0.55,-0.97),Vector3(0.36*side,-0.51,1.19),0.13,0.098,GRAPHITE,METAL)
		_beam(Vector3(0.41*side,-0.604,-0.97),Vector3(0.36*side,-0.563,1.19),0.12,0.014,SEA)
		_beam(Vector3(0.47*side,-0.04,-0.856),Vector3(1.11*side,-0.065,-0.557),0.266,0.204,VERMILION)
		_beam(Vector3(0.5*side,-0.105,-0.62),Vector3(1.14*side,-0.08,-0.342),0.145,0.135,ALLOY,METAL)
		_beam(Vector3(0.47*side,-0.153,1.04),Vector3(1.04*side,-0.14,0.68),0.32,0.236,CARBON,METAL)
		_beam(Vector3(0.407*side,-0.112,1.42),Vector3(0.93*side,-0.04,0.99),0.093,0.107,TANGERINE)
		_beam(Vector3(0.401*side,-0.171,1.32),Vector3(0.867*side,-0.152,0.93),0.084,0.08,ALLOY,METAL)
		_beam(Vector3(0.29*side,0.43,0.75),Vector3(0.196*side,0.289,1.51),0.07,0.08,CARBON,METAL)
		_beam(Vector3(0.29*side,0.47,0.78),Vector3(0.196*side,0.335,1.49),0.034,0.021,CYAN,BOOST)
		# The cheek nav lights lie under the orange camera surround.
		_beam(Vector3(0.05*side,-0.414,-1.995),Vector3(0.319*side,-0.328,-1.96),0.047,0.046,CYAN,LAMP)
	# Raised dorsal intake, separated vanes, metal lip and an identification lamp.
	_beam(Vector3(0,0.575,-0.18),Vector3(0,0.47,0.824),0.416,0.098,BLACK,RUBBER)
	for side in [-1,1]:
		_beam(Vector3(0.227*side,0.598,-0.221),Vector3(0.215*side,0.588,0.207),0.067,0.119,WHITE)
		_beam(Vector3(0.215*side,0.588,0.207),Vector3(0.172*side,0.451,0.93),0.068,0.127,WHITE)
	_beam(Vector3(-0.251,0.62,-0.224),Vector3(0.251,0.62,-0.224),0.092,0.072,TANGERINE)
	for k in 9:
		var v=k/8.
		var at=Vector3(0,0.637-0.090*v,-0.13+0.098*k)
		var w=0.195-0.017*v
		_beam(at-X*w,at+X*w,0.048,0.03,GRAPHITE if k%3 else ALLOY,METAL)
	_beam(Vector3(-0.109,0.537,0.76),Vector3(0.109,0.537,0.76),0.062,0.038,TANGERINE,BEACON)
	# Narrow stern. The inverted arrow remains visible at chase distance.
	for side in [-1,1]:
		var a=Vector3(0.315*side,0.066,2.022)
		var b=Vector3(0.032*side,0.006,2.108)
		_beam(a,b,0.114,0.154,BLACK,RUBBER)
		_beam(a+Z*0.063,b+Z*0.063,0.021,0.063,RED,LAMP)
		_beam(a+Z*0.077,b+Z*0.077,0.011,0.019,Color("ffd6a4"),LAMP)
	for i in 5:
		var x=(i-2)*0.111
		_beam(Vector3(x,-0.128,2.027),Vector3(x,-0.166,2.131),0.038,0.126,ALLOY,METAL)

func _nacelle(side:float):
	var c=Vector3(1.113*side,-0.026,0)
	_ring(c,-1.01,0.386,-1.266,0.405,GRAPHITE,METAL)
	_ring(c,-1.266,0.405,-1.28,0.441,SILVER)
	_ring(c,-1.28,0.441,-1.22,0.496,WHITE,PAINT)
	_ring(c,-1.22,0.496,-1.036,0.52,ORANGE,PAINT)
	_ring(c,-1.036,0.52,-0.859,0.522,WHITE,PAINT)
	_ring(c,-0.859,0.522,-0.827,0.501,VERMILION,PAINT)
	_ring(c,-0.827,0.501,-0.795,0.5,CARBON,RUBBER)
	_ring(c,-0.795,0.5,-0.769,0.515,CREAM,PAINT)
	_ring(c,-0.769,0.515,-0.036,0.486,WHITE,PAINT)
	_ring(c,-0.034,0.479,0.065,0.465,GRAPHITE,METAL)
	_ring(c,0.065,0.478,0.385,0.462,ORANGE,PAINT)
	_ring(c,0.385,0.462,0.415,0.446,TANGERINE,PAINT)
	_ring(c,0.415,0.446,0.757,0.416,CARBON,RUBBER)
	_ring(c,0.757,0.416,0.8,0.379,ALLOY)
	_ring(c,0.8,0.379,0.8,0.,GRAPHITE)
	_ring(c,-1.181,0.399,-1.218,0.401,CYAN,HOT)
	_ring(c,-1.05,0.387,-1.07,0.392,SEA,HOT)
	_ring(c,-0.98,0.0,-0.98,0.403,CARBON,RUBBER)
	for j in 12:
		var a=j*30.
		_ring(c,-1.034,0.523,-0.889,0.525,GRAPHITE,RUBBER,a+2,a+3)
		_ring(c,0.432,0.449,0.719,0.426,GRAPHITE if j%2 else ALLOY,METAL,a+5,a+17)
		_ring(c,0.503,0.446,0.59,0.437,SEA,BOOST,a+18,a+25)
	for k in 3:
		var z=-0.68+0.148*k
		var r=0.52-0.006*k
		_ring(c,z,r,z+0.081,r-0.001,BLACK,RUBBER,44 if side>0 else 244,116 if side>0 else 316,56)
		_ring(c,z,r+0.002,z+0.021,r+0.002,ALLOY,METAL,44 if side>0 else 244,116 if side>0 else 316,56)

func _fan_mesh() -> ArrayMesh:
	var c=Vector3.ZERO
	for i in 11:
		var a=i*360./11
		var root_a=_dir(a)*0.094-Z*0.012
		var root_b=_dir(a+22)*0.094
		var elbow_a=_dir(a+12)*0.254-Z*0.025
		var elbow_b=_dir(a+35)*0.254+Z*0.016
		var tip_a=_dir(a+19)*0.379-Z*0.036
		var tip_b=_dir(a+43)*0.379+Z*0.006
		_panel(root_a,root_b,elbow_b,elbow_a,-Z,Color("17606a"),TURBINE)
		_panel(elbow_a,elbow_b,tip_b,tip_a,-Z,Color("1c7982"),TURBINE)
		var tip=Z*0.003
		_panel(root_a-tip,root_a.lerp(root_b,0.10)-tip,elbow_a.lerp(elbow_b,0.12)-tip,elbow_a-tip,-Z,SEA,HOT)
		_panel(elbow_a-tip,elbow_a.lerp(elbow_b,0.12)-tip,tip_a.lerp(tip_b,0.061)-tip,tip_a-tip,-Z,SEA,HOT)
	_ring(c,-0.074,0.075,0.05,0.12,ALLOY)
	_ring(c,-0.077,0.057,-0.074,0.075,CYAN,HOT)
	_ring(c,-0.085,0.,-0.077,0.057,GRAPHITE)
	return _collect()

func _duct_mesh() -> ArrayMesh:
	var c=Vector3.ZERO
	_ring(c,-0.086,0.409,0.057,0.438,ALLOY)
	_ring(c,0.057,0.438,0.149,0.444,ORANGE,PAINT)
	_ring(c,0.149,0.444,0.20,0.411,VERMILION,PAINT)
	_ring(c,0.20,0.411,0.474,0.387,BLACK,RUBBER)
	_ring(c,0.474,0.387,0.534,0.415,GRAPHITE)
	_ring(c,0.534,0.415,0.652,0.446,WHITE,PAINT)
	_ring(c,0.652,0.446,0.704,0.435,ORANGE,PAINT)
	_ring(c,0.704,0.435,0.737,0.41,SILVER)
	_ring(c,0.737,0.41,0.737,0.356,GRAPHITE)
	_ring(c,0.737,0.356,0.718,0.33,BLUE,HOT)
	_ring(c,0.718,0.33,0.641,0.326,CARBON,RUBBER)
	_ring(c,0.641,0.326,0.637,0.286,ALLOY)
	_ring(c,0.637,0.286,0.61,0.245,CYAN,HOT)
	_ring(c,0.61,0.245,0.587,0.181,Color("1597ff"),HOT)
	_ring(c,0.587,0.181,0.587,0.,ICE,HOT)
	for i in 16:
		var a=i*22.5
		_ring(c,0.224,0.421,0.485,0.401,ALLOY if i%2 else GRAPHITE,METAL,a+1,a+17,80)
		_ring(c,0.738,0.397,0.738,0.373,ICE if i%4==0 else SEA,HOT,a+3,a+15,80)
		_ring(c,0.714,0.325,0.652,0.318,SILVER,METAL,a+17,a+20,80)
	return _collect()

# Wing panels follow the actual upper surface. Coordinates are span in
# metres and fraction of the root-to-tip varying chord.
const FOIL=[
	[0.43,0.225,-1.265,0.832,0.172],
	[0.715,0.412,-0.913,0.983,0.163],
	[0.925,0.527,-0.803,1.023,0.117],
	[1.352,0.534,-0.590,1.14,0.1],
	[1.629,0.433,-0.286,1.228,0.085],
	[1.792,0.456,-0.062,1.275,0.064],
	[2.0,0.686,0.383,1.207,0.042]
]
func _wing_at(s:float,x:float,v:float,gap:float=0.) -> Vector3:
	var j=1
	while j<FOIL.size()-1 and x>FOIL[j][0]:j+=1
	var a=FOIL[j-1]
	var b=FOIL[j]
	var t=inverse_lerp(a[0],b[0],x)
	var y=lerpf(a[1],b[1],t)
	var z=lerpf(lerpf(a[2],a[3],v),lerpf(b[2],b[3],v),t)
	return Vector3(s*x,y+gap-0.037*v,z)

func _mark(s:float,a:float,b:float,u:float,v:float,col:Color,kind:int=PAINT,h:float=0.005,sweep:float=0.):
	var left=a
	for station in FOIL:
		if station[0]<=a:continue
		var right=minf(station[0],b)
		var dy=(left-a)*sweep
		var dz=(right-a)*sweep
		_panel(_wing_at(s,left,u+dy,h),_wing_at(s,right,u+dz,h),_wing_at(s,right,v+dz,h),_wing_at(s,left,v+dy,h),Y,col,kind)
		left=right
		if right>=b:break

func _wing(side:float):
	for j in range(1,FOIL.size()):
		var a=FOIL[j-1]
		var b=FOIL[j]
		var lo=a[0]
		var hi=b[0]
		var main=ORANGE if lo>=1.629 else WHITE
		var c=_wing_at(side,lo,0)
		var d=_wing_at(side,hi,0)
		var e=_wing_at(side,hi,1)
		var f=_wing_at(side,lo,1)
		var sa=Y*a[4]
		var sb=Y*b[4]
		_mark(side,lo,hi,0.034,0.946,main,PAINT,0.)
		_panel(c-sa,d-sb,e-sb,f-sa,-Y,VERMILION if lo>=1.629 else GRAPHITE,METAL)
		_panel(c-sa*0.52,d-sb*0.52,_wing_at(side,hi,0.034),_wing_at(side,lo,0.034),Y,SAFETY if lo>=1.629 else SILVER,METAL)
		_panel(c-sa*0.52,d-sb*0.52,d-sb,c-sa,-Z,main)
		_panel(f-sa*0.5,e-sb*0.5,_wing_at(side,hi,0.946),_wing_at(side,lo,0.946),Z,ORANGE)
		_panel(f-sa*0.5,e-sb*0.5,e-sb,f-sa,Z,BLACK,RUBBER)
		if j==FOIL.size()-1:_panel(d-sb,d,e,e-sb,X*side,TANGERINE)
	# Grey moving-surface outlines and emergency striping.
	_mark(side,0.68,1.62,0.71,0.939,GRAPHITE,RUBBER,0.006)
	_mark(side,0.70,1.307,0.721,0.922,CREAM,PAINT,0.012)
	_mark(side,1.324,1.603,0.722,0.923,WHITE,PAINT,0.012)
	_mark(side,0.672,1.88,0.072,0.118,ORANGE)
	_mark(side,0.725,1.875,0.132,0.145,GRAPHITE)
	_mark(side,1.49,1.603,0.15,0.704,SEA,PAINT,0.008)
	_mark(side,1.607,1.656,0.15,0.704,CARBON,RUBBER,0.010)
	_mark(side,1.676,1.724,0.13,0.932,WHITE,PAINT,0.01)
	_mark(side,1.816,1.959,0.76,0.923,BLACK,RUBBER,0.011)
	_mark(side,1.816,1.959,0.81,0.885,CYAN if side>0. else RED,LAMP,0.015)
	for i in 4:
		var x=0.781+i*0.104
		_mark(side,x,x+0.073,0.819,0.865,GRAPHITE,RUBBER,0.018,0.17)
	_mark(side,0.742,0.759,0.19,0.704,ALLOY)
	_mark(side,0.771,0.867,0.19,0.704,ORANGE)
	for i in 3:
		_mark(side,0.791,0.857,0.478+i*0.073,0.508+i*0.073,BLACK,RUBBER,0.012,0.31)
	if side>0.:
		# Two offset alpine peaks, inlaid in the starboard wing.
		for i in 2:
			var u=0.231+i*0.163
			_mark(side,0.998,1.172,u+0.127,u+0.2,GRAPHITE,PAINT,0.008,-0.729)
			_mark(side,1.172,1.346,u,u+0.073,GRAPHITE,PAINT,0.008,0.729)
		_mark(side,1.13,1.213,0.58,0.63,TANGERINE)
	else:
		# Stencilled airframe number 07. The completed surface is a mesh.
		_mark(side,1.138,1.34,0.253,0.302,GRAPHITE)
		_mark(side,1.138,1.34,0.546,0.595,GRAPHITE)
		_mark(side,1.138,1.192,0.302,0.546,GRAPHITE)
		_mark(side,1.286,1.34,0.302,0.546,GRAPHITE)
		_mark(side,0.932,1.10,0.253,0.302,GRAPHITE)
		_mark(side,0.932,0.991,0.302,0.45,GRAPHITE)
		_mark(side,0.932,0.994,0.468,0.595,GRAPHITE)
	for x in [0.904,1.406,1.759]:
		for t in [0.2,0.663]:
			_mark(side,x-0.011,x+0.011,t-0.007,t+0.007,GRAPHITE,RUBBER,0.01)

func _fin_at(side:float,h:float,chord:float,skin:float) -> Vector3:
	var leading=0.594+h*1.092
	var trailing=1.838+h*0.412
	return Vector3(side*(0.353+h*0.332+skin*(0.073-0.045*h)),0.136+0.888*h,lerpf(leading,trailing,chord))

func _fin(side:float):
	for section in [[0.,0.22,VERMILION],[0.22,0.44,WHITE],[0.44,0.54,CARBON],[0.54,0.594,SAFETY],[0.594,0.715,WHITE],[0.715,1.,ORANGE]]:
		var lo=float(section[0])
		var hi=float(section[1])
		for skin in [-1.,1.]:
			_panel(_fin_at(side,lo,0,skin),_fin_at(side,hi,0,skin),_fin_at(side,hi,1,skin),_fin_at(side,lo,1,skin),X*side*skin,section[2])
		for aft in [0.,1.]:
			var col=section[2] if aft==0. else GRAPHITE
			var kind=PAINT if aft==0. else METAL
			if aft==1. and lo>=0.594:
				col=RED
				kind=LAMP
			_panel(_fin_at(side,lo,aft,-1),_fin_at(side,hi,aft,-1),_fin_at(side,hi,aft,1),_fin_at(side,lo,aft,1),Z*(2*aft-1),col,kind)
	_panel(_fin_at(side,1.,0.,1.),_fin_at(side,1.,1.,1.),_fin_at(side,1.,1.,-1.),_fin_at(side,1.,0.,-1.),Y,TANGERINE)
	for skin in [-1.092,1.092]:
		# Rudder seam, maintenance tab and a pair of white recognition bars.
		_panel(_fin_at(side,0.275,0.84,skin),_fin_at(side,0.936,0.785,skin),_fin_at(side,0.936,0.809,skin),_fin_at(side,0.275,0.866,skin),X*side*skin,GRAPHITE)
		for h in [0.47,0.815,0.876]:
			var u=0.22 if h>0.5 else 0.435
			var w=0.324 if h>0.5 else 0.125
			_panel(_fin_at(side,h,u,skin),_fin_at(side,h+0.037,u,skin),_fin_at(side,h+0.037,u+w,skin),_fin_at(side,h,u+w,skin),X*side*skin,WHITE)
	_beam(Vector3(0.407*side,0.16,0.742),Vector3(0.387*side,0.172,1.803),0.179,0.166,ORANGE)

func _trail_mesh() -> ArrayMesh:
	# Two nested, tapering streams plus the soft glow around the outlet.
	# All three layers share one translucent surface per nozzle.
	var corners=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	for layer in [0.,0.5]:
		for j in 28:
			for i in 12:
				_connect(_vertices.size())
				for corner in corners:
					var u=(j+corner.y)/28.
					var a=(i+corner.x)/12.
					var radial=_dir(360*a)
					_point(radial,radial,Color(layer,0,0),0)
					_groups[_groups.size()-1]=Vector2(u,a)
	_connect(_vertices.size())
	for corner in corners:
		var uv=corner*2.-Vector2.ONE
		_point(Vector3(uv.x*0.749,uv.y*0.749,0.107),Z,WHITE,0)
		_groups[_groups.size()-1]=uv
	var result=_collect()
	result.custom_aabb=AABB(Vector3(-1.6,-0.8,-0.1),Vector3(3.2,1.6,5.3))
	return result

func build() -> void:
	if _skin:return
	# All immutable geometry is shared between the hangar and flight.
	# Each craft still has its own material uniforms and rotor transforms.
	if _cache.is_empty():
		_fuselage()
		for side in [-1.,1.]:
			_nacelle(side)
			_wing(side)
			_fin(side)
		_cache.hull=_collect()
		_stage=1.
		_cache.rotor=_fan_mesh()
		_cache.duct=_duct_mesh()
		_cache.trail=_trail_mesh()
		_cache.paint=_shader(SKIN_SHADER)
		_cache.plume=_shader(PLUME_SHADER)
	_skin=ShaderMaterial.new()
	_skin.shader=_cache.paint
	_jet=ShaderMaterial.new()
	_jet.shader=_cache.plume
	_piece(self,"SK07",_cache.hull,_skin)
	var rotor=_cache.rotor
	var duct=_cache.duct
	var trail=_cache.trail
	for i in 2:
		var x=1.113*(2*i-1)
		var fan=_piece(self,"Fan"+str(i),rotor,_skin,Vector3(x,-0.026,-1.105))
		_fans.append(fan)
		var pivot=_piece(self,"Vector"+str(i),duct,_skin,Vector3(x,-0.026,0.77))
		_nozzles.append(pivot)
		var effect=_piece(pivot,"Ion",trail,_jet,Z*0.693)
		effect.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint(_livery)
	animate(0.0,0.45,0.,0.)

## 0 rescue, 1 glacier, 2 sunrise, 3 aurora, 4 comet. Safe before build().
func paint(index:int) -> void:
	_livery=clampi(index,0,SWATCHES.size()-1)
	if not _skin or _applied==_livery:return
	_applied=_livery
	if _livery>0:
		var swatches=PackedVector3Array()
		for value in SWATCHES[_livery]:
			var col=Color(value)
			swatches.append(Vector3(col.r,col.g,col.b))
		_skin.set_shader_parameter("paints",swatches)
	_skin.set_shader_parameter("livery",_livery)

func wake(hue:Color) -> void:
	_jet.set_shader_parameter("spectrum",Vector4(hue.r,hue.g,hue.b,hue.a))

func animate(delta:float,throttle:float,steer:float,charge:float) -> void:
	if not _skin:return
	var thrust=clampf(throttle,0.0,1.0)
	var rudder=clampf(steer,-1.0,1.0)
	var level=clampf(charge,0.0,1.0)
	_time=fposmod(_time+delta,TAU*10.)
	_spin=fposmod(_spin+delta*(1.9+thrust*6.6+level*1.9),TAU)
	var values=Vector3(_time,thrust,level)
	_skin.set_shader_parameter("flight",values)
	_jet.set_shader_parameter("flight",values)
	_jet.set_shader_parameter("helm",rudder)
	for i in 2:
		var dir=2*i-1
		_fans[i].rotation.z=dir*_spin
		_nozzles[i].rotation=Vector3(0.032+0.143*(1.-thrust)+0.054*dir*rudder,-0.12*rudder+0.043*dir,0.)
