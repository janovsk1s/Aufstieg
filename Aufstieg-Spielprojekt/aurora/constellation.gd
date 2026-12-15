extends Control

## Cockpit chart in logical pixels over the 3D observatory. A local
## generator keeps its stars stable without touching the course RNG.
const Chart=preload("res://aurora/returns.gd")
const ICE=Color("89ffff")
const GOLD=Color("fff581")
const SKY=Color("121f39")
const GLASS=Color("aeebff")
const TARGET=Color("d4ff17")
const PATTERNS=[
	[.56,.16,.68,.39,.61],
	[.26,.68,.46,.74,.19],
	[.73,.47,.23,.70,.50],
	[.48,.65,.22,.52,.33],
	[.27,.39,.73,.22,.57]
]
var stars=[]
var pts=[]
var online=[]
var active=-1
var flash=-1
var seconds=0.
var small=false
var amount=0
var typeface
var moving=true
var pick:Callable

func setup(chart,font,motion,focus=-1,new_star=-1,tiny=false):
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	typeface=font
	active=focus
	flash=new_star
	small=tiny
	moving=motion
	var r=RandomNumberGenerator.new()
	r.seed=int(chart.seed)
	var pattern=PATTERNS[r.randi_range(0,PATTERNS.size()-1)]
	for i in 5:
		var y=pattern[i]
		var x=.094+i*.203+r.randf_range(-.016,.016)
		pts.append(Vector2(x*size.x,(.11+.8*y)*size.y))
		online.append(Chart.lit(chart.stations[i]))
		amount+=int(online[i])
	for i in (27 if small else 132):
		stars.append(Vector3(r.randf_range(3.,size.x-3.),r.randf_range(3.,size.y-3.),r.randf_range(.42,1.67)))
	set_process(motion)
	queue_redraw()

func _process(dt):
	seconds+=dt
	queue_redraw()

func select(i):
	active=i
	queue_redraw()

func enable_selection(action):
	pick=action
	mouse_filter=Control.MOUSE_FILTER_STOP

func _gui_input(event):
	if not pick.is_valid() or not (event is InputEventMouseButton or event is InputEventMouseMotion):return
	for i in pts.size():
		var d=event.position-pts[i]
		if d.length()<31. or (absf(d.x)<25. and d.y>0. and d.y<60.):
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			select(i)
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				accept_event()
				pick.call(i)
			return
	mouse_default_cursor_shape=Control.CURSOR_ARROW

func star(p,r,c):
	var corners=PackedVector2Array()
	for i in 8:
		var scale=r*(1. if i%2==0 else .30)
		var d=Vector2.from_angle(PI*i*.25)
		corners.append(p+scale*d*Vector2(.86,1.05))
	draw_colored_polygon(corners,c)

func _draw():
	if not pts:return
	for d in stars:
		var opacity=.47+.23*sin(d.z*11.+d.x+.93*seconds)
		draw_circle(Vector2(d.x,d.y),d.z,Color(GLASS,opacity),true,-1.,true)
	var blink=.56+.44*sin(3.3*seconds)
	var t=clampf(seconds/1.,0.,1.) if moving else 1.
	for i in 4:
		var a=pts[i]
		var b=pts[i+1]
		var both=online[i] and online[i+1]
		draw_line(a,b,Color(SKY,.57),5.,true)
		if both:
			draw_line(a,b,Color(ICE,.36),6.,true)
			draw_line(a,b,Color(ICE,.90),1.9,true)
			if moving:
				var p=lerp(a,b,fposmod(.73*seconds+i*.2,1.))
				draw_circle(p,3.,Color.WHITE,true,-1.,true)
		else:
			draw_dashed_line(a,b,Color(GLASS,.82),1.65,7.,true,true)
	for i in 5:
		var p=pts[i]
		var on=online[i]
		var highlight=i==active
		var c=GOLD if on else (TARGET if highlight else GLASS)
		var scale=(.68 if small else 1.)*(1.12 if highlight else 1.)
		if on:
			for ring in range(6,0,-1):
				draw_circle(p,scale*(6.+5.4*ring),Color(ICE if ring>2 else GOLD,.06+blink*.023))
			draw_line(p-Vector2(45.,0.)*scale,p+Vector2(45.,0.)*scale,Color(c,.46),1.,true)
			star(p,scale*(18.+1.8*blink),c)
			star(p,scale*9.,Color.WHITE)
			if i==flash and t<1.:
				var radius=scale*(18.+43.*(1.-pow(1.-t,2)))
				draw_arc(p,radius,0.,TAU,48,Color(c,(1.-t)*.85),2.,true)
				for ray in 10:
					var v=Vector2.from_angle(ray*.2*PI)
					draw_line(p+radius*.80*v,p+radius*1.10*v,Color(c,1.-t),2.,true)
		else:
			draw_circle(p,13.*scale,SKY,true,-1.,true)
			draw_arc(p,12.*scale,0.,TAU,42,c,1.75,true)
			star(p,6.*scale,c)
		if highlight:
			for j in 4:
				var off=seconds*.23+PI*.5*j
				draw_arc(p,(24.+2.*blink)*scale,off,off+.85,9,TARGET,2.4,true)
		if not small:
			var spot=p+Vector2(-19.,29.)
			draw_rect(Rect2(spot,Vector2(38.,28.)),Color("071022da"))
			draw_string(typeface,spot+Vector2(0,21),"0"+str(i+1),HORIZONTAL_ALIGNMENT_CENTER,38,19,c)
	# A meteor crosses a completed sky. Its appearance affects no scores.
	if not small and amount==5 and moving:
		var meteor=fposmod(seconds*.26,1.)
		if meteor<.48:
			var u=meteor/.48
			var start=Vector2(size.x*(1.-u*.88),size.y*(.065+.54*u))
			for j in 18:
				var a=start+Vector2(5.5,-1.7)*j
				if a.x>size.x or a.y<0.:break
				draw_line(a,a+Vector2(5.5,-1.7),Color(GOLD,(1.-j/18.)*sin(u*PI)),2.8-j*.09,true)
			star(start,6.,Color(Color.WHITE,sin(u*PI)))
