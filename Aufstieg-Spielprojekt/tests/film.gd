extends SceneTree
# Deterministic recording harness for the shipped game. Only the test save is used.
# Use --script res://tests/film.gd --fixed-fps 60 --write-movie ... -- --testlauf --stadt
# or replace --stadt with --spiele or --flux. Set --bilder for lossless frame samples.
# Long runs can be split between AVI files using --teil1 and --teil2 --weiter.
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-film-23-"
		prep_plan()
		load_sprint()
		setup_games()
		memory.draw.seed=20911001
		activities.flight.logic.rng.seed=2100
		memory.profile.config.pace=2
		auto=false
		update_music(false)
		go("home")

var g
var args=[]
var r
var fps=60
var actions={}
var next_step=0
var folder=""
var pointer:Polygon2D
func _initialize():
	args=OS.get_cmdline_user_args()
	if "--testlauf" not in args or DisplayServer.get_name()=="headless":
		quit(1)
		return
	call_deferred("start")

func start():
	seed(2091)
	g=Game.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.name="Wien"
	root.add_child(g)
	Engine.max_fps=0
	folder=ProjectSettings.globalize_path("res://../../work/film/")
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	mark("start")
	if "--endlos" in args:
		await run_waves()
	elif "--dauer" in args:
		await run_training()
	elif "--warum" in args:
		await run_why()
	elif "--flux" in args:
		await run_flux()
	elif "--stadt" in args:
		await run_city()
	else:
		await play_games()
	mark("ende")
	await g.stop_audio()
	quit()

func mark(label):
	var n=Engine.get_process_frames()
	print("SCHNITT ",label,"   ",n,"    %.3f"%(float(n)/fps))

func still(label):
	if "--bilder" not in args:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+label+".png")

func hold(seconds):
	for i in roundi(seconds*fps):await process_frame

func key(k):
	for down in [true,false]:
		var ev=InputEventKey.new()
		ev.keycode=k
		ev.physical_keycode=k
		if k>=KEY_0 and k<=KEY_9:ev.unicode=k
		elif k>=KEY_A and k<=KEY_Z:ev.unicode=k+32
		ev.pressed=down
		root.push_input(ev,true)

func mouse(point):
	var move=InputEventMouseMotion.new()
	move.position=point
	move.global_position=point
	root.push_input(move,true)
	pointer.position=point

func mouse_init():
	var hud=CanvasLayer.new()
	hud.layer=55
	root.add_child(hud)
	pointer=Polygon2D.new()
	pointer.polygon=PackedVector2Array([Vector2(0,0),Vector2(24,16),Vector2(14,18),Vector2(22,31),Vector2(16,35),Vector2(9,21),Vector2(2,29)])
	pointer.color=Color("11141e")
	var inset=Polygon2D.new()
	inset.polygon=PackedVector2Array([Vector2(2,4),Vector2(19,15),Vector2(11,17),Vector2(19,30),Vector2(17,32),Vector2(9,18),Vector2(4,24)])
	inset.color=Color.WHITE
	pointer.add_child(inset)
	hud.add_child(pointer)
	pointer.position=Vector2(800,823)

func click(k,duration=.29):
	if not k in g.hooks:
		push_error("Missing scene input "+k+" in "+g.screen)
		quit(1)
		return
	if pointer==null:mouse_init()
	pointer.visible=true
	var start_pt=pointer.position
	var dest=g.hooks[k].get_global_rect().get_center()
	var ticks=roundi(fps*duration)
	for j in ticks:
		var u=(j+1.)/ticks
		mouse(start_pt.lerp(dest,smoothstep(.0,1.,u))+Vector2(12.,-21.)*sin(u*PI))
		await process_frame
	await hold(.077)
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=dest
		ev.global_position=dest
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=down
		root.push_input(ev,true)
		pointer.scale=Vector2.ONE*(.79 if down else 1.)
		await hold(.063)

func drive():
	if r.paused:key(KEY_ESCAPE)
	if r.phase!="run":return
	var obstacle=r.barrier
	next_step-=1
	if not obstacle.is_empty():
		var d=obstacle.d-r.distance
		if d<31. and r.lane!=obstacle.lane and next_step<=0:
			key(KEY_A if r.lane>obstacle.lane else KEY_D)
			next_step=5
		if d<(r.speed*.4+1.) and not actions.has(obstacle.d):
			actions[obstacle.d]=true
			if obstacle.what==g.LOW:key(KEY_SPACE)
			if obstacle.what==g.HIGH:key(KEY_SHIFT)
	if r.charge==6 and r.buff<=0.:key(KEY_CTRL)

func run_city():
	await hold(.82)
	await still("menu")
	await hold(.80)
	key(KEY_ENTER)
	r=g.runner
	await hold(.84)
	mark("lauf")
	key(KEY_ENTER)
	var snaps=[19.,23.,26.,29.,39.,67.,108.,151.,238.,272.,323.,455.,518.,695.,765.,898.,967.,1112.]
	while g.screen=="sprint":
		await process_frame
		if g.screen!="sprint":break
		if r.phase=="run":
			drive()
			if snaps.size()>0 and r.distance>=snaps[0]:
				var id=snaps.pop_front()
				await still("sprint-%d"%id)
		if r.phase=="think":
			mark("tor"+str(r.section))
			var q=r.lap.question
			if r.section==0:
				await hold(1.48)
				for ch in str(int(q.number)):
					key(KEY_0+int(ch))
					await hold(.175)
				await hold(1.72)
			else:
				await hold(1.12)
				key(KEY_SPACE)
				await hold(.97)
				key(g.PICK[q.correct])
				await hold(.89)
			key(KEY_SPACE)
			mark("sprung"+str(r.section))
			if r.section==2:
				key(KEY_ESCAPE)
				g.hooks.exit_run.pressed.emit()
				g.hooks.setup.pressed.emit()
				g.hooks.sky2.pressed.emit()
				g.hooks.sprint.pressed.emit()
				r=g.runner
				mark("nacht")
		if Engine.get_process_frames()>4900:
			push_error("Unerwarteter Halt bei "+r.phase)
			break
	mark("ziel")
	await hold(2.1)

func play_games():
	g.go("games")
	await hold(.76)
	mark("spiele")
	await still("halle")
	await hold(1.13)
	key(KEY_Q)
	var a=g.activities.flight
	var m=a.logic
	g.hooks.timer3.pressed.emit()
	g.hooks.warm.pressed.emit()
	await hold(1.43)
	key(KEY_ENTER)
	mark("flug")
	await hold(1.92)
	for i in 10:
		var lap=m.race
		var q=lap.q
		mark("ring"+str(i+1))
		await hold([1.51,1.08,1.03,1.28,1.03,1.12,.93,1.03,.96,1.25][i])
		var num=int(q.value)
		if i==3:num+=1
		for ch in str(num):
			key(KEY_MINUS if ch=="-" else KEY_0+int(ch))
			await hold(.114)
		if i in [0,5,7]:await still("flug-%d"%i)
		await hold(.145)
		if i==3:
			key(KEY_ENTER)
			await hold(1.81)
			key(KEY_ENTER)
		else:await hold(.764)
		if not lap.last.ok and i!=3:push_error("Flight input "+str(i))
	mark("flugende")
	await hold(1.34)
	g.hooks.back.pressed.emit()
	await hold(.44)
	key(KEY_W)
	var press=g.activities.press
	mark("druck")
	await hold(.75)
	for j in 3:
		await click("word"+str(press.targets[j]))
		await hold(.21)
		await click("choice"+str(press.order.find(0)))
		await hold(.28)
	await click("publish")
	pointer.hide()
	await hold(1.51)
	g.hooks.back.pressed.emit()
	await hold(.36)
	key(KEY_E)
	mark("funk")
	var f=g.activities.radio
	await hold(1.35)
	for j in 2:
		await click("reply"+str(f.call.order.find(0)),.38)
		await hold(1.17)
	pointer.hide()
	for j in 4:
		key(g.FRAGMENTS[f.call.parts.find(j)])
		await hold(.372)
	key(KEY_ENTER)
	await hold(1.36)
	g.hooks.back.pressed.emit()
	await hold(.34)
	key(KEY_R)
	mark("markt")
	await hold(.84)
	await click("sign")
	await hold(.27)
	await click("price0")
	await click("max")
	pointer.hide()
	await hold(.58)
	key(KEY_P)
	await hold(.8)
	key(KEY_ENTER)
	await hold(1.64)
	mark("kasse")
	await hold(.58)

func run_flux():
	await hold(.62)
	for code in g.flux.CODE:
		key(code)
		await hold(.115)
	mark("flux")
	await hold(.81)
	var start_at=0
	if "--teil2" in args:
		start_at=3
		if "--weiter" not in args or g.flux.records.unlocked<start_at or g.flux.records.turbo!=("--vollgas" in args):
			push_error("Aufnahme braucht Teil 1 und --weiter")
			return
		# An older profile can already have opened later stages.
		for j in range(g.flux.index-start_at):key(KEY_LEFT)
	else:
		await still("flux-menu")
		await hold(1.36)
		key(KEY_N)
		for code in [KEY_N,KEY_O,KEY_V,KEY_A]:
			await hold(.12)
			key(code)
		await hold(.44)
		key(KEY_ENTER)
		await hold(.62)
		if "--vollgas" in args:
			key(KEY_V)
			mark("vollgas")
			await hold(.52)
			await still("flux-vollgas")
			await hold(1.27)
	key(KEY_ENTER)
	for i in range(start_at,6):
		await stage_trial(i)
		if not r.won:
			push_error("Aufnahme angehalten. Fehlversuch in "+str(i))
			return
		await hold(1.49 if i!=5 else 2.43)
		if i==2 and "--teil1" in args:return
		if i==5:await still("flux-ende")
		key(KEY_ENTER)
	await hold(.43)
	key(KEY_N)
	for code in [KEY_F,KEY_A,KEY_L,KEY_K,KEY_E]:
		await hold(.106)
		key(code)
	await hold(.4)
	key(KEY_ENTER)
	await hold(.93)
	mark("geist")
	key(KEY_ENTER)
	await stage_trial(0,true)
	await hold(1.62)
	key(KEY_ESCAPE)
	await hold(.66)
	key(KEY_T)
	mark("rekorde")
	await hold(2.24)
	key(KEY_ESCAPE)
	key(KEY_RIGHT)
	for i in 4:
		key(KEY_RIGHT)
		await hold(.64)
	await still("flux-krone")
	await hold(1.54)
	mark("titelende")

func stage_trial(i,ghost=false):
	r=g.runner
	var since=0.
	var old={}
	var snaps={}
	var special=0
	var num=0
	var label="geist" if ghost else "level"+str(i+1)
	mark(label+"start")
	while g.screen=="chase":
		await process_frame
		if g.screen!="chase":break
		if r.paused:key(KEY_ESCAPE)
		if r.phase!="run":continue
		var b=r.barrier
		if b!=old:
			old=b
			since=0.
			special=0
			num+=1
		if not b.is_empty():
			var arrive=(b.d-r.distance-1.12)/maxf(1.,r.speed)
			var active=b.has("enemy")
			if not active or b.locked:since+=1./fps
			if since>=.292:
				if active and b.enemy==g.flux.L.HUNTER:
					if b.lane==r.lane:key(KEY_A if r.lane>=0 else KEY_D)
				elif b.lane!=r.lane and (not active or b.enemy==g.flux.L.TWINS):
					key(KEY_D if b.lane>r.lane else KEY_A)
				if arrive<=.39 and arrive>.08:
					if b.what==g.LOW and r.altitude<=0.:key(KEY_SPACE)
					if b.what==g.HIGH and r.slide<=0.:key(KEY_SHIFT)
			if not ghost and r.charge==6 and r.buff<=0.:
				if not r.turbo or r.counters>=g.flux.L.COUNTERS[i] or (r.threat() and arrive<.24):key(KEY_CTRL)
			if b.get("narrow",false) and special==0:
				mark(label+"-eng-"+str(num))
				special=1
			if b.get("narrow",false) and arrive<.405 and special==1:
				special=2
				await still("flux-"+label+"-eng"+str(num))
			if r.threat() and special==0:
				mark(label+"-"+str(num)+"-"+("krone" if b.boss else str(b.enemy)))
				special=1
			if r.threat() and arrive<.53 and special==1:
				special=2
				var name="boss"+str(b.enemy) if b.boss else "bot"+str(b.enemy)
				if not ghost and not snaps.has(name):
					snaps[name]=true
					await still("flux-"+label+"-"+name)
			if r.threat() and arrive<.294 and special==2:
				special=3
				var name="detail"+str(b.enemy)
				if not ghost and not snaps.has(name):
					snaps[name]=true
					await still("flux-"+label+"-"+name)
		if not ghost and i==0 and r.distance>=22. and not snaps.has("start"):
			snaps.start=true
			await still("flux-kanal")
		if ghost and r.distance>=112. and not snaps.has("echo"):
			snaps.echo=true
			await still("flux-echo")
		if not ghost and r.surge and not snaps.has("spurt"):
			snaps.spurt=true
			mark(label+"-endspurt")
			await still("flux-"+label+"-spurt")
		if not ghost and r.distance>1260.:
			var spot="stadt"+str(int(r.distance/175.))
			if not snaps.has(spot):
				snaps[spot]=true
				mark(label+"-"+spot)
				await still("flux-"+label+"-"+spot)
		if Engine.get_process_frames()>36000:
			push_error("Unerwarteter Halt bei "+r.phase)
			break
	mark(label+"ziel")
	print("ZIEL ",label,"   ",r.result_ms," ms   ",r.hits," Treffer   ",r.counters," Konter")

func run_waves():
	await hold(1.25)
	for k in g.flux.CODE:
		key(k)
		await hold(.125)
	mark("titel")
	await hold(1.55)
	key(KEY_V)
	await hold(1.10)
	key(KEY_I)
	mark("infinite")
	await hold(.92)
	await still("welle-start")
	await hold(1.94)
	g.flux.start_infinite(630027)
	r=g.runner
	mark("welle1")
	var prev={}
	var moved=false
	var start_time=0.
	var wave=1
	var next_swap=0.
	var sample=0
	for j in 3980:
		await process_frame
		if g.screen!="chase" or r.phase!="run":break
		if r.wave!=wave:
			wave=r.wave
			mark("welle"+str(wave))
		if r.wave>=5:break
		var b=r.barrier
		if b!=prev:
			prev=b
			moved=false
			start_time=r.race_time
		if b.has("enemy"):
			if r.threat() and not moved and r.race_time-r.reaction.onset>.195+.018*(b.serial%6):
				if b.enemy==g.flux.L.RUNNER:key(KEY_SPACE)
				elif b.enemy==g.flux.L.GLIDER:key(KEY_SHIFT)
				elif b.enemy==g.flux.L.HUNTER:key(KEY_A if r.lane>0 else KEY_D)
				else:key(KEY_D if b.lane>r.lane else KEY_A)
				moved=true
				if r.charge==6 and r.buff<=0.:key(KEY_CTRL)
				sample+=1
				mark("signal"+str(sample))
				if sample%3==0 or b.boss:await still("welle-"+str(sample))
		else:
			if r.race_time-start_time>=.156 and r.race_time>=next_swap and (b.what==g.WALL or b.get("narrow",false)) and r.lane!=b.lane:
				key(KEY_A if b.lane<r.lane else KEY_D)
				next_swap=r.race_time+.10
			if not moved and b.what!=g.WALL and b.d-r.distance-1.12<r.speed*.31:
				key(KEY_SPACE if b.what==g.LOW else KEY_SHIFT)
				moved=true
		if not r.threat() and r.charge==6 and r.buff<=0. and not b.has("enemy"):key(KEY_CTRL)
	mark("halten")
	if r.phase!="run" or r.wave<5:
		push_error("Endlos beendet   "+str(r.wave)+"  "+r.last_hit)
		return
	key(KEY_ESCAPE)
	await hold(.82)
	g.hooks.flux_bank.pressed.emit()
	mark("reaktion")
	await hold(.64)
	await still("welle-ende")
	await hold(2.94)
	key(KEY_T)
	await hold(1.45)

func run_training():
	await hold(1.)
	key(KEY_I)
	mark("training")
	await hold(.74)
	await still("trainer")
	await hold(1.62)
	key(KEY_ENTER)
	r=g.runner
	mark("abschnitt")
	var previous=r
	var count=0
	var last_gate=0
	for frame in 5900:
		await process_frame
		if g.screen!="sprint":break
		r=g.runner
		if r!=previous:
			actions={}
			previous=r
			mark("neu")
		if r.phase=="run":
			drive()
			if r.lap.blocks>0 and r.distance>52.:
				await still("zweite-runde")
				break
		if r.phase=="think":
			count+=1
			var q=r.lap.question
			mark("frage"+str(count))
			await hold(.93)
			key(KEY_SPACE)
			await hold(1.34)
			await still("frage"+str(count))
			key(g.PICK[(int(q.correct)+int(count==1))%3])
			if count==2:
				await hold(.72)
				key(KEY_G)
			await hold(.86)
			await still("antwort"+str(count))
			await hold(1.32)
			key(KEY_SPACE)
			mark("tor"+str(count))
	if r.lap.blocks==0:push_error("Runde fehlt")
	key(KEY_ESCAPE)
	await hold(.95)
	g.hooks.exit_run.pressed.emit()
	await hold(1.)
	g.hooks.train_finish.pressed.emit()
	await hold(1.)
	g.hooks.train_end.pressed.emit()
	mark("auswertung")
	await hold(2.15)

func run_why():
	await hold(.82)
	key(KEY_Q)
	g.hooks.timer0.pressed.emit()
	g.hooks.topic7.pressed.emit()
	await hold(1.32)
	key(KEY_ENTER)
	var a=g.activities.flight
	var m=a.logic
	for i in 2000:
		m.race.q=m.make_problem(7,0,1)
		if m.race.q.form=="Δy = -3    Δx = 3":break
	key(KEY_SPACE)
	mark("aufgabe")
	await hold(1.31)
	key(KEY_1)
	await hold(.56)
	key(KEY_ENTER)
	mark("falsch")
	await hold(1.83)
	key(KEY_W)
	mark("dreieck")
	await hold(2.)
	await still("steigung")
	await hold(3.14)
	a.example.random.seed=81231
	key(KEY_A)
	mark("anwenden")
	await hold(3.88)
	for ch in str(a.example.problem.answer):
		key(KEY_0+int(ch))
		await hold(.27)
	mark("verstanden")
	await hold(3.78)
	key(KEY_ENTER)
	mark("weiter")
	await hold(1.24)
	for ch in str(m.race.q.value):
		key(KEY_MINUS if ch=="-" else KEY_0+int(ch))
		await hold(.21)
	await hold(.99)
