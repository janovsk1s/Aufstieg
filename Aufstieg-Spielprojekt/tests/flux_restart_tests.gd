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
	var endless="--endlos" in OS.get_cmdline_user_args()
	if endless:await endless_retries(m,turbo)
	for stage in (0 if endless else 6):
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

func endless_retries(m,turbo):
	key(KEY_I)
	key(KEY_ENTER)
	await process_frame
	var snapshots=[]
	for i in 200:
		# The inspection seed below must not enter the player's history.
		var before=m.records.openings.front()
		var stale=weakref(g.city.route_root.get_child(0))
		g.runner.run_frame(.12)
		if i%2==1:key(KEY_TAB)
		var start=Time.get_ticks_usec()
		key(KEY_R)
		durations.append((Time.get_ticks_usec()-start)*.001)
		restarts+=1
		var r=g.runner
		check(r.endless and r.turbo==turbo and r.race_time==0. and not r.paused,"Sofortstart")
		check(r.waves.opening.moves[0]!=before.moves[0] and r.waves.opening.foe!=before.foe and r.waves.sky!=before.sky,"Neue erste Reaktion "+str(i))
		check(m.records.openings.size()<=r.Waves.HISTORY and m.records.openings.front()==r.waves.opening,"Kurzer Verlauf")
		await process_frame
		await process_frame
		check(stale.get_ref()==null,"Alte Strecke freigegeben")
		if (i+1)%25!=0:continue
		# Compare the same set of meshes after a run of random formations.
		m.start_infinite(44112)
		await process_frame
		await process_frame
		await process_frame
		var snapshot=[get_node_count(),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)]
		print("ENDLESS ",i+1," nodes/resources/orphans ",snapshot,"  static %.2f MiB   textures %.2f MiB"%[OS.get_static_memory_usage()/1048576.,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.])
		if snapshots.size()>=2:
			check(snapshot[0]==snapshots[-1][0] and snapshot[2]==snapshots[-1][2],"Knoten bleiben stabil")
			check(snapshot[1]<=snapshots[1][1]+4,"Begrenzte Ressourcen")
		snapshots.append(snapshot)
	key(KEY_ESCAPE)
	g.hooks.flux_bank.pressed.emit()
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(g.screen=="flux" and m.menu=="levels","Levelwahl aus Endlos")
