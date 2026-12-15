extends Control

## Camera-external flight instruments. World positions drive the guidance
## pip. Timing and contacts belong to the simulation, never this drawing.
var g
var world
var flight
var rank
var beacon=""
var zone
var accent
var popup=""
var pulse=0.
var caution=false
var started=false
var seconds=0.
const PLATE=Color("07101ff0")
const LIGHT=Color("d9ff29")
const ICE=Color("83fff1")
const WARM=Color("ff8c73")
const WHITE=Color("fffefa")

func t(de,en):
	return en if g.english else de

func setup(game,scene,model,destination,col):
	g=game
	world=scene
	flight=model
	rank=flight.rank+1
	zone=destination
	accent=col
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1600,900)
	queue_redraw()

func burst(kind,points):
	if kind=="miss":return
	caution=kind=="storm"
	if kind=="take":popup="+%d"%points
	elif kind=="block":popup=t("SCHILD","SHIELD")
	else:popup=t("STURM","STORM")
	pulse=1.

func refresh(dt):
	seconds+=dt
	pulse=maxf(0.,pulse-dt*1.95)
	queue_redraw()

func label(text,x,y,w,font,pt,col,align=0):
	draw_string(g.face[font],Vector2(x,y),str(text),align,w,pt,col)

func bar(x,y,w,h,share,color):
	draw_rect(Rect2(x,y,w,h),Color("354053"))
	if share>0:draw_rect(Rect2(x,y,w*minf(1.,share),h),color)

func _draw():
	if not flight:return
	var m=flight
	var lit=m.energy()
	var ready=m.success()
	draw_rect(Rect2(41,36,365,99),PLATE)
	draw_rect(Rect2(41,36,6,99),accent)
	label("AURORA    /    %02d   –   05"%rank,66,69,312,"strong",18,accent)
	label(zone.to_upper(),64,113,332,"race",34,WHITE)
	draw_rect(Rect2(526,36,548,85),PLATE)
	label(t("LICHT","LIGHT"),550,82,120,"strong",20,WHITE)
	label("%02d / %02d"%[lit,m.goal],672,83,225,"race",36,LIGHT if not ready else ICE,1)
	var n=m.orbs.size()-m.next
	label(t("NOCH %d","%d LEFT")%n,906,82,143,"strong",19,WHITE,2)
	bar(548,99,503,7,float(lit)/m.goal,ICE if ready else LIGHT)
	draw_rect(Rect2(1195,36,271,99),PLATE)
	label("%05d"%m.points,1212,98,137,"race",45,WHITE)
	label("×%02d"%m.combo,1351,99,93,"race",43,accent,2)
	bar(41,157,1500,3,m.distance/m.total,WHITE)
	if m.next<m.orbs.size():
		var marker=m.orbs[m.next]
		var diff=marker.x-m.x
		var distance=marker.at-m.distance
		var projected=world.cam.unproject_position(Vector3(marker.x,3.45,-marker.at))
		var rect=world.get_viewport().get_visible_rect().size
		var tx=clampf(projected.x*1600./maxf(rect.x,1.),70.,1530.)
		var ty=clampf(projected.y*900./maxf(rect.y,1.)-maxf(47.,3400./(distance+9.)),193.,650.)
		if distance>4.:
			var p=Vector2(tx,ty)
			var line=PackedVector2Array([p+Vector2(-13,-6),p+Vector2(0,4),p+Vector2(13,-6)])
			draw_polyline(line,PLATE,9.,true)
			draw_polyline(line,LIGHT if absf(diff)>2.65 else ICE,4.,true)
	# Top-down alignment strip. The next cell and gust retain their world X
	# even as the pilot banks and the camera follows the craft.
	var scale_x=12.4
	draw_rect(Rect2(553,772,494,84),PLATE)
	draw_line(Vector2(598,813),Vector2(1002,813),Color("7d92ac"),2.)
	for coord in [-15.,-7.5,0.,7.5,15.]:
		var px=800.+coord*scale_x
		draw_line(Vector2(px,804),Vector2(px,822),Color("abc1d2"),2.)
	if m.next<m.orbs.size():
		var pos=800.+m.orbs[m.next].x*scale_x
		var radius=scale_x*lerpf(2.65,4.6,m.throttle)
		draw_rect(Rect2(pos-radius,801,radius*2.,24),Color("caff3752"))
		draw_rect(Rect2(pos-4,804,8,18),LIGHT)
	if m.next_gust<m.gusts.size() and m.gusts[m.next_gust].at-m.distance<39.:
		var hazard=800.+m.gusts[m.next_gust].x*scale_x
		draw_rect(Rect2(hazard-27.,803,54.,20.),Color("ff5239d0"))
		# A solid cross remains distinct from the collectible's vertical bar.
		draw_line(Vector2(hazard-9,804),Vector2(hazard+9,822),WHITE,4.)
		draw_line(Vector2(hazard+9,804),Vector2(hazard-9,822),WHITE,4.)
	var ship_x=800.+m.x*scale_x
	draw_colored_polygon(PackedVector2Array([Vector2(ship_x,811),Vector2(ship_x-12,837),Vector2(ship_x,832),Vector2(ship_x+12,837)]),WHITE)
	draw_rect(Rect2(41,761,411,95),PLATE)
	label(t("SCHUB + SCHILD","BOOST + SHIELD"),65,799,252,"strong",20,ICE)
	label(g.bindings.label(0,2).to_upper(),292,800,134,"strong",20,WHITE,2)
	bar(65,818,361,12,m.fuel,ICE)
	draw_rect(Rect2(1148,761,395,95),PLATE)
	label(t("LENKEN","STEER") if not m.assist else t("FLUGHILFE","GUIDANCE"),1172,800,220,"strong",20,WHITE)
	label(g.bindings.cue("A   /   D"),1377,802,141,"strong",24,accent,2)
	label(t("Strich sammeln. Kreuz meiden.","Collect bars. Dodge crosses."),1172,832,343,"body",19,WHITE)
	if pulse>0:
		var ink=WARM if caution else ICE
		ink.a=minf(1.,pulse*2.7)
		var dy=18.*(1.-pulse) if g.moving else 0.
		var y=571.-dy
		label(popup,804,y+3.,370,"race",43,Color(0,0,0,ink.a),1)
		label(popup,801,y,370,"race",43,ink,1)
	if beacon and (seconds<3.6 or m.total-m.distance<82.):
		draw_rect(Rect2(41,181,365,48),PLATE)
		label(beacon,62,212,324,"strong",20,ICE)
	if seconds<1.6:
		var intro=t("SCHUB BEREIT","BOOST READY") if not m.first else t("+1 LICHT    /    VOLLER SCHUB","+1 LIGHT    /    BOOST CHARGED")
		if m.assist:intro=t("FLUGHILFE AN","GUIDANCE ON")
		draw_rect(Rect2(554,176,492,56),PLATE)
		label(intro,567,213,466,"strong",23,ICE,1)
