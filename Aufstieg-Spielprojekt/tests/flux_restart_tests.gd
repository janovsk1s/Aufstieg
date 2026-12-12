extends SceneTree

## Relaunch each course with R, in motion and in a focused pause dialog.
## Use --script res://tests/flux_restart_tests.gd -- --testlauf.
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-restart-"
		prep_plan()
		load_sprint()
		setup_games()
		go("home")
		set_process(false)

var g
var failures=0
var checks=0
var durations=[]
var restarts=0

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

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	var original=JSON.stringify(g.s)
	for k in [KEY_F,KEY_L,KEY_U,KEY_X]:key(k)
	var m=g.flux
	var turbo="--vollgas" in OS.get_cmdline_user_args()
	if turbo:key(KEY_V)
	# Progress is a fixture only. No completed runs and no save are needed.
	m.records.unlocked=5
	for stage in 6:
		if stage>0:key(KEY_RIGHT)
		key(KEY_ENTER)
		check(g.screen=="chase" and g.runner.stage_id==stage,"Strecke "+str(stage))
		var count=-1
		for i in 20:
			var route=g.city.route_root
			var first=weakref(route.get_child(0))
			var old=g.runner
			old.run_frame(.12)
			key(KEY_D)
			key(KEY_SHIFT,true)
			check(old.lane==1 and old.slide>0. and old.buff==0.,"Shift und Spur")
			if i%2==1:
				key(KEY_TAB)
				check(old.paused and g.keys.owner()==g.hooks.flux_resume,"Pause mit Tab")
				key(KEY_TAB,true)
				check(g.keys.owner()==g.hooks.flux_exit,"Letzte Schaltfläche")
			var stamp=Time.get_ticks_usec()
			key(KEY_R)
			durations.append((Time.get_ticks_usec()-stamp)*.001)
			restarts+=1
			var r=g.runner
			check(g.screen=="chase" and r!=old and r.stage_id==stage and r.phase=="run","Sofort wieder im Lauf")
			check(not r.paused and r.lives==r.info.armor and r.distance==r.info.start and r.race_time==0.,"Zurück am Anfang")
			check(r.turbo==turbo and (not turbo or r.lives==1),"Tempowahl bleibt bei R")
			check(r.lane==0 and r.slide==0. and r.charge==0 and r.score==0 and r.hits==0,"Unverbrauchter Versuch")
			check(g.keys.owner()==null and not g.sprint_music.stream_paused,"Kein alter Fokus")
			await process_frame
			await process_frame
			check(first.get_ref()==null,"Alte Strecke freigegeben")
			if count<0:count=get_node_count()
			check(get_node_count()==count,"Knotenzahl je Strecke stabil "+str(stage)+" / "+str(i))
		key(KEY_ESCAPE)
		for j in 10:
			if g.keys.owner()==g.hooks.flux_levels:break
			key(KEY_TAB)
		key(KEY_ENTER)
		check(g.screen=="flux" and m.menu=="levels" and m.index==stage,"Levelwahl")
		await process_frame
	key(KEY_ESCAPE)
	check(g.screen=="home" and not g.city.visible and g.runner==null,"Zurück im Lernspiel")
	check(JSON.stringify(g.s)==original,"Lernstand unverändert")
	check(m.records.total()==0 and m.records.boards.all(func(b):return b.is_empty()),"Keine Medaillen und Rekorde für Neustarts")
	await g.stop_audio()
	durations.sort()
	print("RESTART   ",restarts,"   median %.2f ms   p95 %.2f ms   max %.2f ms"%[durations[restarts/2],durations[int(restarts*.95)],durations[-1]])
	print("CHECKS   ",checks,"   FAILURES   ",failures)
	quit(1 if failures>0 else 0)
