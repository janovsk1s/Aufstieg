extends RefCounted

## Coordinates are distances on the viaduct, not elapsed time. The camera, signs,
## pickups and collision tests all use this one description of the course.
const LENGTH := 216.0
const STAGES := 5
const LOOP_START := 6. * LENGTH
const LOOP_END := 19. * LENGTH
const LOOP_SPAN := LOOP_END-LOOP_START
const FINISH := LENGTH*STAGES+84.0
const LANE := 3.5
const STOP := 6.8
const APPROACH := 51.0
const DISTRICTS := ["Donaukanal","Prater","Nordbahnhof","Donau City","Ringstraße","Zielbrücke"]
const SIGN := ["KANAL","PRATER","NORD","CITY","RING","ZIEL"]
const ACCENT := [Color("1356e4"),Color("fc4d12"),Color("02bfa6"),Color("8253ee"),Color("ec302e"),Color("b1ec15")]
const RISE := [0.,3.,1.,7.,6.,14.,21.]
const BEND := [0.,14.,-12.,13.,-16.,9.,0.]
# The extra stretch of road starts after the sprint's finish and run-out.
# Gentle bends keep the entire three-lane surface in view at high speed.
const OUTER_X := [0.,-13.,9.,21.,-9.,-21.,6.,20.,2.,-17.,9.,-4.,-4.,0.,0.]
const OUTER_Y := [20.,17.,11.,10.,15.,12.,6.,6.,9.,14.,21.,24.,24.,20.,19.]
const LOW := 1
const HIGH := 2
const WALL := 3
const RAMP := 4

static func center(d:float) -> Vector3:
	if d>=LOOP_START:
		var z:=-d
		if d>=LOOP_END:d=LOOP_START+fposmod(d-LOOP_START,LOOP_SPAN)
		var k:=clampi(floori(d/LENGTH)-6,0,OUTER_X.size()-2)
		var u:=d-(k+6)*LENGTH
		var t:=smoothstep(4.,197.,u)
		var side:=lerpf(OUTER_X[k],OUTER_X[k+1],t)
		var rise:=lerpf(OUTER_Y[k],OUTER_Y[k+1],smoothstep(19.,195.,u))
		side+=sin(t*TAU)*(3.25 if k%2==0 else -3.25)
		return Vector3(side,rise,z)
	var seg:=clampi(floori(d/LENGTH),0,5)
	var local:=d-LENGTH*seg
	var span:=smoothstep(8.,172.,local)
	var slope:=smoothstep(26.,170.,local)
	var x:=lerpf(BEND[seg],BEND[seg+1],span)
	var y:=lerpf(RISE[seg],RISE[seg+1],slope)
	if seg==5:
		y=RISE[5]+smoothstep(8.,68.,local)*6.0
	else:
		x+=sin(span*TAU)*(4.2 if seg%2==0 else -5.0)
		y+=sin(PI*slope)*(2.2 if seg!=2 else -1.1)
	return Vector3(x,y,-d)

static func basis(d:float) -> Basis:
	return Basis.looking_at(center(d+1.)-center(d-1.0),Vector3.UP)

static func pos(d:float,x:=0.,y:=0.) -> Vector3:
	return center(d)+basis(d)*Vector3(x,y,0.)

## A sequence per section. The middle integer gives the unobstructed lane.
## A ramp is optional. Its high cells can also be caught with a well timed jump.
static func route(number:int,first:bool) -> Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=number
	var parts=[]
	var last_lane:=0
	for section in STAGES:
		var list=[]
		var pickups=[]
		var base:=section*LENGTH
		var variation:=rng.randi_range(0,2)
		var prev:=0.0
		var lane:=0
		for i in 4:
			var d:float=[44.,80.,114.,146.][i]
			var pattern:int=[[LOW,WALL,HIGH,RAMP],[WALL,RAMP,HIGH,LOW],[HIGH,LOW,WALL,HIGH]][variation][i]
			if first and section==0:
				pattern=[LOW,WALL,HIGH,RAMP][i]
			if pattern==WALL:
				var next:=rng.randi_range(-1,1)
				if next==last_lane:next=(next+2)%3-1
				if first and section==0:next=1
				lane=next
			elif not first or section>0:
				lane=rng.randi_range(-1,1)
				if abs(lane-last_lane)>1:lane=0
			last_lane=lane
			var width:int=3 if (pattern!=WALL and pattern!=RAMP and (section==0 or rng.randf()<.52)) else 1
			list.append({"d":base+d,"kind":pattern,"lane":lane,"width":width})
			var from:=prev+12.
			if i==0:from=13.
			for n in range(3):
				var u:=float(n)/2.
				var loc:=lerpf(from,d-7.,u)
				var h:=.97
				if n==2 and pattern==LOW:h=1.48
				if n==2 and pattern==HIGH:h=.54
				pickups.append([base+loc,lane,h])
			match pattern:
				LOW:
					pickups.append([base+d,lane,2.38])
					pickups.append([base+d+5.,lane,1.58])
				HIGH:pickups.append([base+d,lane,.46])
				RAMP:
					for j in 3:pickups.append([base+d+3.+j*4.,lane,[2.1,3.55,3.4][j]])
				WALL:pickups.append([base+d,lane,1.])
			prev=d
			if pattern==RAMP:prev+=6.
		parts.append({"obstacles":list,"cells":pickups})
		last_lane=0
	return parts
