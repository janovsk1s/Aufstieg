extends SceneTree

## Send keyboard events through the main scene, then sample the actual
## first-person camera at the end of the next simulation frame.
const T=preload("res://sprint/kurs.gd")
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-input-cam-"
		prep_plan()
		load_sprint()
		setup_games()
		go("home")
		set_process(false)

var g
var failures=0
var checks=0
var attempts=0

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:print("FEHLER   ",msg)

func key(code,shift=false):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=code
		e.physical_keycode=code
		e.shift_pressed=shift
		root.push_input(e,true)

func _initialize():
	if not OS.get_cmdline_user_args().has("--testlauf"):
		quit(1)
		return
	call_deferred("run_all")

func pose():
	var track=T.basis(g.runner.distance)
	var base=T.pos(g.runner.distance,0.,1.74)
	return track.inverse()*(g.city.cam.global_position-base)

func try_controls(fps,tips,motion,turbo):
	g.moving=motion
	g.flux.visible_tips=tips
	var dt=1./fps
	key(KEY_R)
	var r=g.runner
	check(r.turbo==turbo and r.option.signals==tips,"Optionen")
	var prev=r.distance
	key(KEY_SPACE)
	check(r.air>0. and r.early_action==0,"Sprung im Ereignis")
	g._process(dt)
	check(r.distance>prev and pose().y>.03,"Sprung in Bild 1")
	key(KEY_SHIFT,true)
	check(r.air<0. and r.slide>0.,"Abtauchen im Sprung")
	g._process(dt)
	check(pose().y<.0,"Kamera taucht ab")
	key(KEY_R)
	r=g.runner
	key(KEY_SHIFT,true)
	check(r.slide>0. and r.buff==0.,"Slide ab der Taste")
	g._process(dt)
	var height=pose().y
	check(height<-.04,"Slide in Bild 1")
	key(KEY_SPACE)
	g._process(dt)
	check(r.air>0. and pose().y>height,"Direkt vom Slide in den Sprung")
	key(KEY_R)
	r=g.runner
	key(KEY_ESCAPE)
	var frozen=r.distance
	g._process(dt)
	check(r.paused and frozen==r.distance,"Pause")
	key(KEY_ESCAPE)
	key(KEY_D)
	g._process(dt)
	var side=pose().x
	check(r.distance>frozen and side>.12,"Weiter und Spurwechsel in Bild 1")
	key(KEY_A)
	g._process(dt)
	check(pose().x<side,"Richtungswechsel in Bild 1")
	key(KEY_A)
	for step in ceili(fps*.16):g._process(dt)
	check(absf(pose().x+T.LANE)<.005,"Linke Spur")
	key(KEY_D)
	key(KEY_D)
	check(r.lane==1,"Doppeltippen")
	for step in ceili(fps*.19):g._process(dt)
	check(absf(T.LANE-pose().x)<1.55,"Beide Spuren durchquert")
	attempts+=1

func counter(seconds,enemy):
	key(KEY_R)
	var r=g.runner
	r.charge=6
	var hearts=r.lives
	key(KEY_CTRL)
	check(r.guard>0. and r.buff>r.guard and r.charge==0,"Konter sofort aktiv")
	for i in roundi(seconds*100):g._process(.01)
	var active=seconds<r.PARRY
	var tile=Node3D.new()
	g.city.route_root.add_child(tile)
	var piece={"what":T.WALL,"lane":0 if enemy else 1,"node":tile,"width":1}
	if enemy:piece.merge({"enemy":g.flux.L.HUNTER,"boss":false})
	r.encounter(piece)
	check((r.lives==hearts)==active and (r.hits==0)==active,"Schutz bei %.2f s"%seconds)
	check(r.counters==int(active and enemy),"Nur Gegner zählen als Konter")
	check((r.phase=="crash")==(not active and hearts==1),"Letztes Leben")
	if active:check(r.buff>0. and r.guard>0.,"Tempo und Schutz laufen")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	var original=JSON.stringify(g.s)
	for k in [KEY_F,KEY_L,KEY_U,KEY_X]:key(k)
	for turbo in [false,true]:
		if turbo:key(KEY_V)
		key(KEY_ENTER)
		for fps in [20,30,60,120]:
			for tips in [false,true]:
				for motion in [false,true]:
					try_controls(fps,tips,motion,turbo)
					await process_frame
		for seconds in [.19,.4,.44,.55]:
			for enemy in [true,false]:
				counter(seconds,enemy)
				await process_frame
		g.flux.show_menu(0)
	check(JSON.stringify(g.s)==original,"Lernstand unverändert")
	await g.stop_audio()
	print("CAMERA   ",attempts," Kombinationen   ",checks," Prüfungen   ",failures," Fehler")
	quit(1 if failures>0 else 0)
