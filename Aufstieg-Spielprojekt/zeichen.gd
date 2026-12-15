extends Control

var kind:=""
var ink:=Color.WHITE
var detail:=Color.WHITE
var weight:=2.5
var tick:=0.

func points(v:Array):
	var a:=PackedVector2Array()
	for i in range(0,v.size(),2):
		a.append(Vector2(v[i]*size.x/32.,v[i+1]*size.y/32.))
	return a

func fill(v:Array,col:Color):
	draw_colored_polygon(points(v),col)

func path(v:Array,col:Color):
	draw_polyline(points(v),col,weight,true)

func _draw():
	var c:=size*.5
	var u:=size.x/32.
	match kind:
		"logo":
			fill([10,4,32,4,29.5,10,7.5,10],ink)
			fill([6.5,13,26.5,13,24,19,12,19,8,29,0,29],ink)
			fill([17,22,25,22,22,29,14,29],detail)
		"arrow":
			path([3,16,28,16],ink)
			path([17,5,28,16,17,27],ink)
		"back":
			path([30,16,4,16],ink)
			path([15,5,4,16,15,27],ink)
		"chev":
			path([10,5,21,16,10,27],ink)
		"rush":
			for i in 3:
				var x:=9*i
				fill([x,4,x+6,4,x+14,16,x+6,28,x,28,x+8,16],ink)
		"sound","mute":
			fill([2,12,8,12,16,5,16,27,8,20,2,20],ink)
			if kind=="sound":
				for radius in [7,12]:draw_arc(Vector2(15*u,16*u),radius*u,-.81,.81,12,ink,weight,true)
			else:
				path([20,12,29,21],ink)
				path([20,21,29,12],ink)
		"cog":
			draw_arc(c,9.3*u,0,TAU,24,ink,weight,true)
			draw_arc(c,3.8*u,0,TAU,24,ink,weight,true)
			for i in 8:
				var a:=Vector2.from_angle(PI*.25*i)
				draw_line(c+a*8.9*u,c+a*13.9*u,ink,4*u,true)
		"sliders":
			for i in 3:
				var y:=7+9*i
				var x:int=[11,21,14][i]
				path([3,y,x-3,y],ink)
				path([x+3,y,29,y],ink)
				draw_arc(Vector2(x,y)*u,3.3*u,0,TAU,14,ink,weight,true)
		"pause":
			fill([6,4,13,4,13,28,6,28],ink)
			fill([19,4,26,4,26,28,19,28],ink)
		"play":
			fill([6,3,28,16,6,29],ink)
		"routes":
			path([3,8,12,4,21,8,29,4,29,24,21,28,12,24,3,28,3,8],ink)
			path([12,4,12,24],ink)
			path([21,8,21,28],ink)
		"book":
			path([6,27,6,7,9,4,26,4,26,28,9,28,6,25,9,22,26,22],ink)
			path([12,9,21,9],ink)
			path([12,14,19,14],ink)
		"flag":
			path([6,29,6,4,27,4,23,11,27,18,6,18],ink)
		"bolt":
			fill([14,2,26,2,18,13,26,13,9,31,13,19,6,19],ink)
		"time":
			draw_arc(c,12.3*u,0,TAU,25,ink,weight,true)
			path([16,8,16,16,22,19],ink)
		"eye":
			path([2,16,9,9,16,7,23,9,30,16,23,23,16,25,9,23,2,16],ink)
			draw_circle(c,4.6*u,ink)
		"marker":
			fill([16,0,30,8,30,24,16,32,2,24,2,8],ink)
			fill([16,5,25,10,25,22,16,27,7,22,7,10],detail)
			fill([16,10,22,16,16,22,10,16],ink)
		"check":
			path([3,16,12,25,29,7],ink)
		"cross":
			path([6,6,26,26],ink)
			path([6,26,26,6],ink)
		"enter":
			path([28,6,28,19,4,19],ink)
			path([12,11,4,19,12,27],ink)
		"barcode":
			for j in 35:
				var x:=size.x*j/35.
				var w:=size.x*(.008+.015*absf(sin(j*77.1)))
				draw_rect(Rect2(x,0,w,size.y*(1. if j%7!=2 else .65)),ink)
		"ticks":
			for i in 17:
				var x:=float(i)*size.x/16.
				draw_line(Vector2(x,0.),Vector2(x,size.y if i%4==0 else .44*size.y),ink,weight,true)
		"strips":
			for i in 6:
				var x:=i*4.62
				fill([x,32,x+2.3,32,x+8.66,0,x+6.36,0],ink)
