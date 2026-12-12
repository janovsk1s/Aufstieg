extends SceneTree
# Headless exercise of the real substeps and controls at four display rates.
# Mesh and audio calls are stubbed. All distances, pickups and hit tests are live.
const T=preload("res://sprint/kurs.gd")
class Proxy:
	var global_position=Vector3.ZERO
	var visible=true
	func hide():visible=false
class Sim:
	extends "res://sprint/laufwerk.gd"
	func visualize(_dt):pass
	func start_thinking():
		race_result()
		phase="think"
var errors=0
var runs=0
var impacts=0
var shields=0
var touched=0
var pieces=[]
var victories=[0,0]
var totals=[0,0]
var fox={"visible":false,"flags":{"visible":false}}
func play(_what,_db=0.,_tempo=1.):pass
func fly_cell(_center,_points):pass
func fragments(mistake):
	if mistake:impacts+=1
	else:shields+=1
func verify(ok:bool,reason:String):
	if not ok:
		if errors<10:print("FEHLER   ",reason)
		errors+=1

func _initialize():
	for course in 18:
		var seed_number=2091+course*7311
		var route=T.route(seed_number,course==0)
		verify(route==T.route(seed_number,course==0),"Seed reproduzierbar")
		for part in T.STAGES:
			populate(route[part])
			for pace in 3:
				for auto_move in [true,false]:
					var baseline=-1
					for fps in [20,30,60,120]:
						var r=trial(part,pace,auto_move,fps)
						var note="Seed %d Abschnitt %d Tempo %d Hilfe %s FPS %d"%[seed_number,part,pace,str(auto_move),fps]
						verify(r.phase=="think" and not r.racing,"Tor "+note)
						verify(impacts==0,"Treffer "+note+"   "+str(impacts))
						verify(r.next_piece==pieces.size(),"Alle Hindernisse "+note)
						verify(r.perfect>=2,"Ausweichen "+note)
						if baseline<0:baseline=r.cells
						else:verify(abs(baseline-r.cells)<=2,"Bildrate "+note)
						if pace==2:
							var i=int(auto_move)
							victories[i]+=int(r.lap.wins)
							totals[i]+=1
						touched+=shields
						runs+=1
	verify(victories[0]>0 and victories[1]>0,"Rush spielbar")
	print("PHYSIK  ",runs," Abschnitte   ",runs*4," Hindernisse   ",touched," Kontakte mit Schild")
	print("RUSH  Tasten / Hilfe   ",victories," von ",totals)
	print("ENDE  ",errors)
	quit(1 if errors>0 else 0)

func populate(section):
	pieces=[]
	for v in section.obstacles:
		pieces.append({"d":v.d,"node":Proxy.new(),"what":v.kind,"lane":v.lane,"width":v.width,"done":false})
	for v in section.cells:
		pieces.append({"d":v[0],"node":Proxy.new(),"what":0,"lane":v[1],"height":v[2],"done":false})
	pieces.sort_custom(func(a,b):return a.d<b.d)

func trial(part:int,pace:int,assisted:bool,fps:int):
	impacts=0
	shields=0
	var r=Sim.new()
	r.city=self
	r.game=self
	r.lap={"races":0,"wins":0}
	r.assist_on=assisted
	r.option={"pace":pace,"signals":true}
	r.phase="run"
	r.section=part
	r.distance=float(part)*T.LENGTH+(1.6 if part>0 else 0.)
	r.x=T.LANE*(part%3-1) if part>0 else 0.
	r.lane=part%3-1 if part>0 else 0
	r.speed=26. if part>0 else 0.
	r.fox_m=float(part)*T.LENGTH+9.
	r.racing=pace==2
	r.gate_d=(part+1)*T.LENGTH
	r.find_barrier()
	var acted=-1.
	for tick in (fps*18):
		if not assisted and not r.barrier.is_empty():
			var b=r.barrier
			var eta=(b.d-r.distance-1.12)/maxf(1.,r.speed)
			if r.lane!=b.lane:r.move_lane(signi(int(b.lane)-r.lane))
			if b.d!=acted and eta<=.41 and b.what in [T.HIGH,T.LOW]:
				r.try_move(b.what)
				acted=b.d
			if r.charge==6 and r.buff<=0. and r.gate_d-r.distance>82.:r.dash()
		r.run_frame(1./float(fps))
		if r.phase!="run":break
	return r
