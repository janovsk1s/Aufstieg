extends SceneTree

## Input to simulation timing. Includes all the early-tap windows, with
## and without hints, and a wall-clearing lateral movement at the course's opening speed.
const T=preload("res://sprint/kurs.gd")
class Trial:
	extends "res://flux/jagd.gd"
	func visualize(_dt):pass

var pieces=[]
var count=0
var failures=0
var baseline=false

func play(_name,_volume=0.,_pitch=1.):pass

func check(ok,msg):
	count+=1
	if not ok:
		failures+=1
		if failures<=4:print("FEHLER   ",msg)

func trial(k,eta,hints):
	pieces=[{"d":43.,"what":k,"width":3,"lane":0,"done":false}]
	var r=Trial.new()
	r.configure(self,self,0,hints,"--vollgas" in OS.get_cmdline_user_args())
	r.speed=r.target_speed()
	pieces[0].d=r.distance+1.12+r.speed*eta
	return r

func _initialize():
	baseline="--basis" in OS.get_cmdline_user_args()
	var step=1./120.
	for hints in [true,false]:
		for kind in [T.LOW,T.HIGH]:
			var slowest=0
			for i in range(24,128):
				var r=trial(kind,float(i)*.01,hints)
				r.try_move(kind)
				var frames=0
				while r.air==0. and r.slide==0. and frames<110:
					r.run_frame(step)
					frames+=1
				slowest=maxi(slowest,frames)
				if not baseline:check(frames==0 and r.early_action==0,"Verzögerte Aktion "+str(i))
				r.run_frame(step)
				if not baseline:check(r.altitude>.04 if kind==T.LOW else r.duck>.04,"Erste Bewegung")
			print("HINWEISE ",hints,"   ",("SPRUNG" if kind==T.LOW else "SLIDE"),"   max %.2f ms"%(slowest*step*1000.))
	var lane=trial(T.WALL,1.4,true)
	lane.move_lane(1)
	var frames=0
	var safe=0
	while lane.x!=T.LANE and frames<60:
		lane.run_frame(step)
		frames+=1
		if safe==0 and absf(lane.x-T.LANE)<1.55:safe=frames
	print("SPUR   Lücke %.2f ms    Mitte %.2f ms"%[safe*step*1000.,frames*step*1000.])
	if not baseline:
		check(safe>0 and safe*step<=.075 and frames*step<=.135,"Spurwechsel")
		lane.move_lane(-1)
		lane.run_frame(step)
		var prev=lane.x
		lane.move_lane(1)
		lane.run_frame(step)
		check(lane.x>prev,"Richtungswechsel ohne Sperre")
		var r=trial(T.HIGH,1.3,true)
		r.try_move(T.HIGH)
		r.run_frame(.12)
		r.try_move(T.LOW)
		check(r.air>0. and r.slide==0.,"Sprung unterbricht Slide")
		r.run_frame(.16)
		r.try_move(T.HIGH)
		check(r.air<0. and r.slide>0.,"Slide wechselt in den Sturzflug")
		r.run_frame(.2)
		check(r.altitude==0. and r.duck>.82,"Am Boden")
		var prev_slide=r.slide
		r.try_move(T.HIGH)
		check(r.slide>prev_slide,"Rutschen erneut auslösen")
		r.paused=true
		var distance=r.distance
		r.try_move(T.LOW)
		r.move_lane(-1)
		r.run_frame(.1)
		check(r.air==0. and r.distance==distance and r.lane==0,"Pause hält")
	print("INPUT   ",count," Prüfungen   ",failures," Fehler")
	quit(1 if failures>0 else 0)
