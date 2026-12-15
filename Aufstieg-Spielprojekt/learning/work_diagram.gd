extends Control

# Diagrams for the paper desk. Only the stimulus is drawn before submission.
# Shape, stroke and labels distinguish the plotted series without relying on hue.
var view
var solved=false
var face
var ink
var accent
var muted
var warm
var grid_color=Color("3e4857")
var extent
var low
var high

func setup(game,source,solution):
	view=source
	solved=solution
	face=game.face.strong
	ink=game.PAPER
	muted=game.MUTED
	accent=game.GREEN
	warm=game.SUN
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func label(at,value,color,px=18,width=96.):
	draw_string(face,at+Vector2(-width*.5,px*.34),str(value),HORIZONTAL_ALIGNMENT_CENTER,width,px,color)

func _draw():
	if not view:return
	draw_rect(Rect2(Vector2.ZERO,size),Color("12171e"))
	match view.style:
		"venn":circles()
		"tree":branches()
		"box":boxplots()
		_:plot()

func xy(x,y):
	return extent.position+Vector2((x-low.x)/(high.x-low.x),(high.y-y)/(high.y-low.y))*extent.size

func graph_line(path,color,dash,arrow=false):
	var prev=null
	for entry in path:
		var at=xy(entry[0],entry[1])
		if prev!=null:
			if dash and path.size()<8:draw_dashed_line(prev,at,color,4.,10.)
			else:draw_line(prev,at,color,3.,true)
			if arrow:
				var dir=(prev-at).normalized()
				for s in [-.5,.5]:draw_line(at,at+dir.rotated(s)*16,color,3.,true)
		if path.size()==1:draw_circle(at,6.,color)
		elif path.size()<8 and view.style!="shape":
			if dash:draw_rect(Rect2(at-Vector2(4,4),Vector2(8,8)),color)
			else:draw_circle(at,4.,color)
		prev=at

func plot():
	var b=view.bounds
	low=Vector2(b[0],b[2])
	high=Vector2(b[1],b[3])
	extent=Rect2(Vector2(62,34),size-Vector2(134,78))
	if view.style!="shape":
		if view.ticks[0]>0:
			var x=low.x
			while x<=high.x+.001:
				var at=xy(x,low.y)
				draw_line(at,xy(x,high.y),grid_color,1.)
				label(at+Vector2(0,20),roundi(x),ink)
				x+=view.ticks[0]
		if view.ticks[1]>0:
			var y=low.y
			while y<=high.y+.001:
				var at=xy(low.x,y)
				draw_line(at,xy(high.x,y),grid_color,1.)
				label(at-Vector2(26,0),roundi(y),ink)
				y+=view.ticks[1]
		var y0=clampf(0,low.y,high.y)
		var x0=clampf(0,low.x,high.x)
		draw_line(xy(low.x,y0),xy(high.x,y0),muted,2.)
		draw_line(xy(x0,low.y),xy(x0,high.y),muted,2.)
		label(xy(high.x,y0)+Vector2(34,0),view.axes[0],ink)
		label(xy(x0,high.y)-Vector2(0,18),view.axes[1],ink)
	for i in view.paths.size():
		graph_line(view.paths[i],ink if i==0 else warm,i>0)
	if solved:
		for i in view.solution.size():
			var path=view.solution[i]
			graph_line(path,accent if i==0 else warm,i>0,view.style=="arrow")
			if i<view.names.size():
				var last=path.back()
				label(xy(last[0],last[1])+Vector2(18,0),view.names[i],ink)
	for entry in view.labels:
		var at=xy(entry[0],entry[1])
		draw_circle(at,4.,ink)
		label(at+Vector2(-18 if at.x<size.x*.45 else 18,-12),entry[2],ink)

func branches():
	var values=view.reveal if solved and view.reveal else view.tags
	var xy0=Vector2(34,size.y/2)
	for i in 2:
		var mid=Vector2(290,size.y*(.25+.5*i))
		draw_line(xy0,mid,ink,2.,true)
		label((xy0+mid)/2-Vector2(0,18),values[i],accent,21,164)
		for j in 2:
			var k=2*i+j
			var end=Vector2(size.x-32,size.y*(.125+.25*k))
			draw_line(mid,end,ink,2.,true)
			label((mid+end)/2-Vector2(0,16),values[2+k],accent,21,180)
		draw_circle(mid,4.,ink)

func boxplots():
	var step=(size.x-112)/view.limit
	var axis=size.y-50
	for i in int(view.limit)+1:
		var x=56+i*step
		draw_line(Vector2(x,26),Vector2(x,axis),grid_color,1.)
		label(Vector2(x,axis+20),i,ink)
	var sets=view.reveal if solved and view.reveal else view.sets
	for i in sets.size():
		var v=sets[i]
		var y=(i+.5)*(axis-26)/sets.size()+26
		var m=56+v[0]*step
		var n=56+v[4]*step
		label(Vector2(30,y),"AB"[i],ink,22)
		draw_line(Vector2(m,y),Vector2(n,y),muted,2.)
		for x in [m,n]:draw_line(Vector2(x,y-14),Vector2(x,y+14),ink,3.)
		if v[1]==null:
			label(Vector2((m+n)*.5,y-23),"Q1  /  ?  /  Q3",accent,21,220)
			continue
		var box=Rect2(Vector2(56+step*v[1],y-26),Vector2((v[3]-v[1])*step,52))
		draw_rect(box,Color("29323d"))
		draw_rect(box,ink,false,2.5)
		var md=56+step*v[2]
		draw_line(Vector2(md,y-26),Vector2(md,y+26),accent,5.)

static func region_ids(data,feedback):
	var masks=data.reveal if feedback and data.reveal else data.shade
	return masks.map(func(code):return int(code))

func circles():
	# Horizontal hatch marks show membership in the shaded set. Boundaries
	# remain legible for the central intersection and the two-way lenses.
	var at=size/2
	var centers=[at+Vector2(-61,-41),at+Vector2(61,-41),at+Vector2(0,53)]
	var spots=[at+Vector2(-236,92),at+Vector2(-110,-53),at+Vector2(110,-53),
		at+Vector2(0,-75),at+Vector2(0,103),at+Vector2(-55,35),at+Vector2(55,35),at]
	var shaded=region_ids(view,solved)
	var radius=101.
	if shaded:
		for y in range(5,int(size.y)-4,6):
			var start=-1
			for x in range(5,int(size.x)-3,2):
				var mask=0
				for i in 3:
					if Vector2(x,y).distance_squared_to(centers[i])<=radius*radius:mask|=1<<i
				if mask in shaded:
					if start<0:start=x
				elif start>=0:
					draw_line(Vector2(start,y),Vector2(x,y),accent,3.)
					start=-1
	for i in 3:
		draw_arc(centers[i],radius,0,TAU,104,ink,2.6,true)
	for i in 3:label(at+[Vector2(-182,-100),Vector2(182,-100),Vector2(114,119)][i],"ABC"[i],ink,23)
	for i in view.names.size():label(spots[i],view.names[i],accent,21)
