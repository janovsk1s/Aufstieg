extends Control

## Draw a glass navigation display under the nine native keyboard targets.
## The two axes, aim point and animations reveal no part of the solution.
const Search=preload("res://aurora/search.gd")
const GREEN=Color("78ffe2")
const WARM=Color("ff957a")
const PAPER=Color("f7fbff")
const LIME=Color("dbff24")
const ORIGIN=Vector2(224,195)
const SPACE=Vector2(155,146)
const HOT=Vector2(136,126)
var face
var chart
var knobs=[]
var motion=true
var elapsed=0.
var previous=-1
var old_focus=-1
var submitted=-1
var cursor=-1
var contours=[]

static func location(i):
	return ORIGIN+Vector2(i%3,int(i/3))*SPACE

func setup(font,details,buttons,animate,answer):
	face=font
	chart=details
	knobs=buttons
	motion=animate
	submitted=answer
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for n in 17:
		var points=PackedVector2Array()
		for j in 121:
			var x=j*5.45
			var y=58.+n*31.+23.*sin(x*.015+n*.42)+13.*cos(x*.042+n*.56)+5.5*sin(x*.103+n*1.345)
			points.append(Vector2(19.+x,y))
		contours.append(points)
	queue_redraw()

func _process(dt):
	if submitted>=0:return
	var hover=-1
	var focused=-1
	for i in knobs.size():
		if knobs[i].is_hovered():hover=i
		if knobs[i].has_focus():focused=i
	var selected=cursor
	if hover!=previous:selected=hover if hover>=0 else focused
	if old_focus!=focused and focused>=0:selected=focused
	previous=hover
	old_focus=focused
	if selected!=cursor:
		cursor=selected
		queue_redraw()
	if motion:
		elapsed+=dt
		queue_redraw()

func caption(point,text,w,px,color):
	draw_string(face,point-Vector2(w*.5,0),str(text),HORIZONTAL_ALIGNMENT_CENTER,w,px,color)

func _draw():
	if not chart:return
	var centre=location(4)
	for path in contours:draw_polyline(path,Color("3fa8ae20"),1.1,true)
	for j in 14:
		draw_line(Vector2(26.,95.+j*35.),Vector2(663.,95.+j*35.),Color("58bca91c"),1.)
	for j in 18:
		draw_line(Vector2(48.+j*35.,49.),Vector2(48.+j*35.,575.),Color("58bca91c"),1.)
	for i in 4:
		draw_arc(centre,58.*(i+1),0.,TAU,97,Color("62d6e046"),1.25,true)
	var angle=fposmod(elapsed*.87,TAU)
	if submitted<0 and motion:
		for j in 36:
			var d=Vector2.RIGHT.rotated(angle-j*.013)
			var e=Vector2.RIGHT.rotated(angle-(j+1)*.013)
			draw_colored_polygon(PackedVector2Array([centre,centre+d*231.,centre+e*231.]),Color(.3,1.,.83,.13-.0035*j))
		draw_line(centre,centre+Vector2.RIGHT.rotated(angle)*232.,Color("81ffea9d"),1.7,true)
	var key=Search.key(chart) if submitted>=0 else cursor
	if key>=0:
		var p=location(key)
		var hue=GREEN if submitted>=0 else LIME
		draw_line(Vector2(p.x,92),Vector2(p.x,p.y),Color(hue,.56),1.85,true)
		draw_line(Vector2(133,p.y),p,Color(hue,.56),1.85,true)
	for i in 3:
		var pos=location(i)
		var col=key>=0 and key%3==i
		var row=key>=0 and int(key/3)==i
		var hot=GREEN if submitted>=0 else LIME
		draw_rect(Rect2(pos.x-68,41,136,54),Color("17354a"))
		draw_rect(Rect2(18,location(i*3).y-26,120,52),Color("17354a"))
		caption(Vector2(pos.x,75),chart.cols[i],135,23,hot if col else PAPER)
		caption(Vector2(78,location(i*3).y+7),chart.rows[i],118,20,hot if row else PAPER)
	for i in 9:
		var pos=location(i)
		var area=Rect2(pos-HOT*.5,HOT)
		var active=key==i
		var color=GREEN if submitted>=0 and active else (LIME if active else GREEN)
		if submitted==i:color=WARM
		draw_rect(area,Color(color,.12 if active else .027))
		draw_rect(area,Color(color,.95 if active or i==submitted else .28),false,2. if active else 1.)
		var dot=pos-Vector2(0,12)
		var ping=fposmod(elapsed*.64+.37*i,1.)
		draw_circle(dot,17.,Color(color,.09))
		draw_circle(dot,6. if active else 4.5,color,true,-1.,true)
		draw_arc(dot,13.,0.,TAU,36,color,2.,true)
		var alpha=(1.-ping)*.68
		if not motion or submitted>=0:alpha=.32
		draw_arc(dot,18.+16.*ping,0.,TAU,51,Color(color,alpha),1.4,true)
		caption(pos+Vector2(0,38),Search.code(i),129,20,color if active or i==submitted else Color("c3d7e8"))
		if submitted==i:
			draw_line(dot+Vector2(-20,-20),dot+Vector2(20,20),WARM,4.,true)
			draw_line(dot+Vector2(20,-20),dot+Vector2(-20,20),WARM,4.,true)
