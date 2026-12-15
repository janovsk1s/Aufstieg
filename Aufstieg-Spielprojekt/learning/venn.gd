extends Control

## U is the rectangle. Bits 1, 2 and 4 mean membership in A, B and C.
## Region 8 is the complement of the three circles. There is no region zero.
signal region_pressed(number)
const CENTRES=[Vector2(299,170),Vector2(455,170),Vector2(377,298)]
const LABELS=[Vector2(134,106),Vector2(620,106),Vector2(535,365)]
const SPOTS=[Vector2(218,160),Vector2(536,160),Vector2(377,106),Vector2(377,373),
	Vector2(295,268),Vector2(459,268),Vector2(377,212),Vector2(637,366)]
const RADIUS=132.
const BOARD=Vector2(754,450)
var face
var ink
var accent
var muted
var dark
var placement
var values=[]
var solution=false

func setup(game,place,initial,solved):
	face=game.face.strong
	ink=game.PAPER
	accent=game.GREEN
	muted=game.MUTED
	dark=game.INK
	placement=place
	solution=solved
	values=initial.map(func(value):return int(value)) if solved else initial
	size=BOARD
	mouse_filter=Control.MOUSE_FILTER_IGNORE if solved else Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

static func region(pos):
	if not Rect2(Vector2.ZERO,BOARD).has_point(pos):return 0
	var mask=0
	for i in 3:
		if pos.distance_squared_to(CENTRES[i])<=RADIUS*RADIUS:mask|=1<<i
	return 8 if mask==0 else mask

static func digit(key):
	if key>=KEY_1 and key<=KEY_8:return key-KEY_1+1
	if key>=KEY_KP_1 and key<=KEY_KP_8:return key-KEY_KP_1+1
	return 0

func _gui_input(event):
	if solution or not (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):return
	var n=region(event.position)
	if n>0:
		region_pressed.emit(n)
		accept_event()

func label(pos,text,color,font_size):
	draw_string(face,pos+Vector2(-68,font_size*0.34),text,HORIZONTAL_ALIGNMENT_CENTER,136,font_size,color)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,BOARD),Color("141921"))
	if values:
		# Each horizontal span lies within one exact set, including the exterior.
		for y in range(2,int(BOARD.y),4):
			var splits=[0.,BOARD.x]
			for centre in CENTRES:
				var d=RADIUS*RADIUS-(y-centre.y)*(y-centre.y)
				if d>=0:
					splits.append(centre.x-sqrt(d))
					splits.append(centre.x+sqrt(d))
			splits.sort()
			for i in splits.size()-1:
				var a=splits[i]
				var b=splits[i+1]
				if b>a and region(Vector2((a+b)*.5,y)) in values:
					draw_line(Vector2(a,y),Vector2(b,y),Color(accent,.48),2.)
	draw_rect(Rect2(Vector2.ZERO,BOARD),muted,false,1.8,true)
	label(Vector2(33,28),"U",ink,25)
	for i in 3:
		draw_arc(CENTRES[i],RADIUS,0,TAU,144,ink,2.8,true)
		label(LABELS[i],"ABC"[i],ink,31)
	for i in SPOTS.size():
		var used=i+1 in values
		var letters=""
		if placement:
			for j in values.size():
				if int(values[j])==i+1:letters+="PQRS"[j]
		var at=SPOTS[i]
		draw_circle(at,20.,accent if used else Color("27323f"))
		label(at,str(i+1),dark if used else ink,25)
		if letters:
			draw_rect(Rect2(at+Vector2(-37,22),Vector2(74,25)),dark)
			label(at+Vector2(0,34),letters,accent,21)
