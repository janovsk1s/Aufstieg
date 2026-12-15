extends "res://sprint/geo.gd"
## Close-up geometry only. The city still batches distant boxes without bevels.
## All additions stay in the same ArrayMesh as the base component.

# A machined face, narrow chamfer, and rear flange. The outline at the
# widest point stays within the original bounding box.
func plate(pos:Vector3,sz:Vector3,corner:float,col:Color,basis:=Basis.IDENTITY):
	var x:=sz.x*.5
	var y:=sz.y*.5
	var k:=minf(corner,minf(x,y)*.99)
	var bevel:=minf(minf(x,y)*.123,sz.z*.19)
	var z:=basis.z*sz.z*.5
	var fillet:=basis.z*bevel
	var path:=[Vector2(-x+k,-y),Vector2(x-k,-y),Vector2(x,-y+k),Vector2(x,y-k),Vector2(x-k,y),Vector2(-x+k,y),Vector2(-x,y-k),Vector2(-x,-y+k)]
	var face:Color=col.lerp(Color("eff6ff"),.098)
	var side:Color=col.darkened(.11)
	for i in 8:
		var u:Vector2=path[i]
		var v:Vector2=path[(i+1)%8]
		var p:=pos+basis.x*u.x+basis.y*u.y
		var q:=pos+basis.x*v.x+basis.y*v.y
		var a:=p-(basis.x*(u.x/x)+basis.y*(u.y/y))*bevel
		var b:=q-(basis.x*(v.x/x)+basis.y*(v.y/y))*bevel
		tri(pos+z,a+z,b+z,col)
		tri(pos-z,b-z,a-z,col)
		quad(p+z-fillet,q+z-fillet,b+z,a+z,face)
		quad(a-z,b-z,q-z+fillet,p-z+fillet,side)
		quad(p-z+fillet,q-z+fillet,q+z-fillet,p+z-fillet,side)

# Smooth radial normals, hard caps. Used on finger sleeves and turned parts.
func rod(from:Vector3,to:Vector3,radius:float,col:Color,segments:=10,end_radius:=-1.0,caps:=true):
	if end_radius<0.:end_radius=radius
	if segments<8 or end_radius<.0001:
		super.rod(from,to,radius,col,segments,end_radius,caps)
		return
	var n:=(to-from).normalized()
	var axis:=n.cross(Vector3.UP if absf(n.y)<.98 else Vector3.FORWARD).normalized()
	var v:=n.cross(axis)
	var offset:=n*(radius-end_radius)/maxf(from.distance_to(to),.00001)
	var u:=axis
	for i in segments:
		var t:=TAU*float(i+1)/segments
		var w:=axis*cos(t)+v*sin(t)
		var a:=from+u*radius
		var b:=from+w*radius
		var c:=to+w*end_radius
		var d:=to+u*end_radius
		var idx:=points.size()
		quad(a,b,c,d,col)
		normals[idx]=(u+offset).normalized()
		normals[idx+1]=(w+offset).normalized()
		normals[idx+2]=normals[idx+1]
		normals[idx+3]=normals[idx]
		if caps:
			tri(from,b,a,col)
			tri(to,d,c,col)
		u=w

# Soft knuckle and grip pads. Rings share vertex normals across the seam.
func pad(at:Vector3,r:Vector3,col:Color,orient:=Basis.IDENTITY,segments:=12):
	var start:=points.size()
	var rings:=6
	for i in range(rings+1):
		var theta:=PI*(float(i)/rings-.5)
		for j in segments:
			var a:=TAU*j/segments
			var local:=Vector3(cos(theta)*cos(a),cos(theta)*sin(a),sin(theta))
			points.append(at+orient*(r*local))
			normals.append((orient*(local/r)).normalized())
			colours.append(col)
			if i==0:continue
			var k:=start+i*segments+j
			var next:=start+i*segments+(j+1)%segments
			if i>1:
				faces.append(k-segments)
				faces.append(k)
				faces.append(next-segments)
			if i<rings:
				faces.append(next-segments)
				faces.append(k)
				faces.append(next)

# Recess, brushed rim and hex drive share the parent draw call.
func screw(at:Vector3,r:float,dir:=Vector3.BACK):
	rod(at,at+dir*r*.15,r,Color("141a23"),10,r*.93)
	rod(at+dir*r*.14,at+dir*r*.28,r*.76,Color("9ba5ac"),10,r*.64)
	rod(at+dir*r*.275,at+dir*r*.308,r*.31,Color("202636"),6)

func grille(at:Vector3,width:float,height:float,count:int,basis:=Basis.IDENTITY):
	var gap:=height/count
	for i in count:
		var mid:=at+basis.y*(float(i)-float(count-1)*.5)*gap
		box(mid,Vector3(width,gap*.61,gap*.24),Color("0c1220"),basis)
		box(mid+basis.y*gap*.22+basis.z*gap*.079,Vector3(width*.98,gap*.115,gap*.19),Color("6d7886"),basis)
