extends RefCounted

## A compact surface per city block. All lengths are in metres.
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()
var tex := PackedVector2Array()
var faces := PackedInt32Array()
var uvs := false

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,uv0:=Vector2.ZERO,uv1:=Vector2.ONE):
	var idx := points.size()
	var n := (b-a).cross(c-a).normalized()
	points.append(a)
	points.append(b)
	points.append(c)
	points.append(d)
	for j in 4:
		normals.append(n)
		colours.append(col)
	if uvs:
		tex.append(uv0)
		tex.append(Vector2(uv1.x,uv0.y))
		tex.append(uv1)
		tex.append(Vector2(uv0.x,uv1.y))
	faces.append(idx)
	faces.append(idx+2)
	faces.append(idx+1)
	faces.append(idx)
	faces.append(idx+3)
	faces.append(idx+2)

func tri(p:Vector3,q:Vector3,r:Vector3,col:Color):
	var idx := points.size()
	var n := (q-p).cross(r-p).normalized()
	points.append(p)
	points.append(q)
	points.append(r)
	for j in 3:
		normals.append(n)
		colours.append(col)
	faces.append(idx)
	faces.append(idx+2)
	faces.append(idx+1)

func box(pos:Vector3,sz:Vector3,col:Color,basis:=Basis.IDENTITY):
	var x:=basis.x*(sz.x*.5)
	var y:=basis.y*(sz.y*.5)
	var z:=basis.z*(sz.z*.5)
	var a:=pos-x-y-z
	var b:=pos+x-y-z
	var c:=pos+x+y-z
	var d:=pos-x+y-z
	var e:=pos-x-y+z
	var f:=pos+x-y+z
	var g:=pos+x+y+z
	var h:=pos-x+y+z
	quad(e,f,g,h,col)
	quad(b,a,d,c,col)
	quad(f,b,c,g,col)
	quad(a,e,h,d,col)
	quad(h,g,c,d,col)
	quad(a,b,f,e,col)

## Oriented along local -Z. The projected up vector sets the roll.
func beam(a:Vector3,b:Vector3,width:float,height:float,col:Color,up:=Vector3.UP):
	var dir:=b-a
	var norm:=dir.normalized()
	if absf(norm.dot(up))>.999:
		up=Vector3.RIGHT if absf(norm.x)<.99 else Vector3.FORWARD
	box((a+b)*.5,Vector3(width,height,dir.length()),col,Basis.looking_at(norm,up))

func rod(from:Vector3,to:Vector3,radius:float,col:Color,segments:=10,end_radius:=-1.0,caps:=true):
	var n:=(to-from).normalized()
	var axis:=n.cross(Vector3.UP if absf(n.y)<.98 else Vector3.FORWARD).normalized()
	var v:=n.cross(axis)
	if end_radius<0.0:end_radius=radius
	var a:=from+axis*radius
	var d:=to+axis*end_radius
	for j in segments:
		var theta:=TAU*float(j+1)/segments
		var point:=axis*cos(theta)+v*sin(theta)
		var b:=from+point*radius
		var c:=to+point*end_radius
		if end_radius>0.0001:quad(a,b,c,d,col)
		else:tri(a,b,to,col)
		if caps:
			tri(from,b,a,col)
			if end_radius>0.0001:tri(to,d,c,col)
		a=b
		d=c

func hoop(origin:Vector3,across:Vector3,up:Vector3,radius:float,thick:float,depth:float,col:Color,num:=24,start:=0.0,span:=TAU):
	var z:=across.cross(up).normalized()*depth*.5
	var v:=across*cos(start)+up*sin(start)
	for j in num:
		var a:=start+span*float(j+1)/num
		var next:=across*cos(a)+up*sin(a)
		var p:=origin+v*radius
		var q:=origin+next*radius
		var r:=origin+next*(radius-thick)
		var s:=origin+v*(radius-thick)
		quad(p+z,q+z,r+z,s+z,col)
		quad(q-z,p-z,s-z,r-z,col)
		quad(p-z,q-z,q+z,p+z,col)
		quad(r-z,s-z,s+z,r+z,col)
		if span<TAU:
			if j==0:quad(s+z,s-z,p-z,p+z,col)
			if j==num-1:quad(q+z,q-z,r-z,r+z,col)
		v=next

## Cut corners on an extruded rectangle in the XY plane.
func plate(pos:Vector3,sz:Vector3,corner:float,col:Color,basis:=Basis.IDENTITY):
	var x:=sz.x*.5
	var y:=sz.y*.5
	var k:=minf(corner,minf(x,y)*.99)
	var z:=basis.z*sz.z*.5
	var path:=[Vector2(-x+k,-y),Vector2(x-k,-y),Vector2(x,-y+k),Vector2(x,y-k),Vector2(x-k,y),Vector2(-x+k,y),Vector2(-x,y-k),Vector2(-x,-y+k)]
	for i in 8:
		var p:Vector3=pos+basis.x*path[i].x+basis.y*path[i].y
		var q:Vector3=pos+basis.x*path[(i+1)%8].x+basis.y*path[(i+1)%8].y
		tri(pos+z,p+z,q+z,col)
		tri(pos-z,q-z,p-z,col)
		quad(p-z,q-z,q+z,p+z,col)

func mesh(mat:Material=null) -> ArrayMesh:
	var result:=ArrayMesh.new()
	if points.is_empty():return result
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=points
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=colours
	arr[Mesh.ARRAY_INDEX]=faces
	if uvs:arr[Mesh.ARRAY_TEX_UV]=tex
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	if mat:result.surface_set_material(0,mat)
	return result

func deploy(parent:Node3D,mat:Material=null,shadows:=true) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh(mat)
	if not shadows:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
