extends Control

## Draw the same graph-space marks as the offline phone app. Axes and
## strokes stay native resolution, even when the window changes monitors.
const PALETTE = [Color("56dcff"), Color("d4ff36"), Color("f5f8ff"), Color("62758d"), Color("ff896d"), Color("c29aff")]
var spec = {}
var index = 0
var font
var english = false
var area = Rect2()
var bounds
var small = false

func configure(book, n, face, en, compact=false):
	spec = book
	index = n
	font = face
	english = en
	small = compact
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	queue_redraw()

func select(n):
	index = n
	queue_redraw()

func pos(x,y):
	var u = (float(x)-bounds[0])/(bounds[2]-bounds[0])
	var v = (float(y)-bounds[1])/(bounds[3]-bounds[1])
	return area.position + Vector2(u,1.0-v)*area.size

func fmt(n):
	var s = str(n).trim_suffix(".0").replace("-","−")
	return s if english else s.replace(".",",")

func label(at,value,color,px):
	var s = str(value) if english else str(value).replace(".",",")
	var w = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var x = clampf(at.x-w*.5,0,maxf(0,size.x-w))
	var y = clampf(at.y+font.get_ascent(px)*.37,font.get_ascent(px),size.y-font.get_descent(px))
	draw_string(font, Vector2(x,y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw():
	if spec.is_empty(): return
	bounds = spec.bounds
	var ticks = spec.ticks
	var grid = ticks[0].size()+ticks[1].size() > 0
	var left = (41 if grid else 14) if not small else (33 if grid else 10)
	area = Rect2(left,16,size.x-left-24,size.y-(52 if grid else 31))
	if spec.equal:
		var ratio = (bounds[2]-bounds[0])/(bounds[3]-bounds[1])
		var w = minf(area.size.x,area.size.y*ratio)
		var box = Vector2(w,w/ratio)
		area.position += (area.size-box)/2.
		area.size = box
	var px = 15 if small else 18
	if grid:
		for x in ticks[0]:
			var p = pos(x,bounds[1])
			draw_line(p,pos(x,bounds[3]),Color("44566e") if x == 0 else Color("27394e"),1.0,true)
			label(p+Vector2(0,18),fmt(x),Color("b1c1d6"),px)
		for y in ticks[1]:
			var p = pos(bounds[0],y)
			draw_line(p,pos(bounds[2],y),Color("526780") if y == 0 else Color("27394e"),1.2,true)
			label(p+Vector2(-24,0),fmt(y),Color("b1c1d6"),px)
	for mark in spec.base: mark_at(mark)
	for mark in spec.states[index][5]: mark_at(mark)

func mark_at(mark):
	var c = PALETTE[int(mark[1])]
	var start = pos(mark[2],mark[3])
	var thick = 2.8 if small else 3.8
	match mark[0]:
		"dot","ring":
			var radius = 5.3 if small else 7.5
			draw_circle(start,radius+2.5,Color("111e2c"),true,-1,true)
			draw_circle(start,radius,c,mark[0]=="dot",2.5 if mark[0]=="ring" else -1.,true)
		"tag": label(start,mark[4],c,15 if small else 21)
		"arc":
			if is_zero_approx(mark[5]): return
			var radius = mark[4]*area.size.x/(bounds[2]-bounds[0])
			draw_arc(start,radius,deg_to_rad(-mark[6]),deg_to_rad(-mark[5]-mark[6]),92,c,thick,true)
		"bar":
			var end = pos(mark[4],mark[5])
			var box = Rect2(start,end-start).abs()
			if box.has_area():
				draw_rect(box,Color(c,.45))
				draw_rect(box,c,false,1.65,true)
		"path","fill","dash":
			var points = PackedVector2Array()
			for i in range(2,mark.size(),2):
				var pt = pos(mark[i],mark[i+1])
				if points.is_empty() or pt.distance_to(points[-1])>.005: points.append(pt)
			if points.size()<2: return
			if mark[0] == "dash":
				for i in range(1,points.size()):
					draw_dashed_line(points[i-1],points[i],Color(c,.87),2.,6.,true,true)
			elif mark[0] == "fill":
				if points.size()>=3 and not Geometry2D.triangulate_polygon(points).is_empty():
					draw_colored_polygon(points,Color(c,.27))
			else:
				draw_polyline(points,c,thick if mark[1]!=3 else 1.8,true)
