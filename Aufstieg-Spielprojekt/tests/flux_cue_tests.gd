extends SceneTree

## Only the visible HUD tells this player which buttons to press. No
## inspection of geometry, positions, collision times or upcoming enemies.
## Taps follow lit prompts with a delay and a separate second tap for A A / D D.
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-hinweis-"
		prep_plan()
		load_sprint()
		setup_games()
		go("home")
		set_process(false)

var g
var failures=0
var checks=0
var taps=0
var fps=30
var wait=.255
var use_boost=false
var seen={}
var schedule=[]

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:print("FEHLER   ",msg)

func key(code,shift=false):
	taps+=1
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

func tap_after(code:int,delay:float,now:float,twice=false):
	if code not in seen:
		schedule.append([now+delay,code])
		if twice:schedule.append([now+delay+.105,code])
	seen[code]=true

func follow(now:float):
	var panel=g.dash_ui
	for code in seen.keys():
		if not seen[code]:seen.erase(code)
		else:seen[code]=false
	if panel.instruction.visible and panel.hot.self_modulate==Color.WHITE:
		var button=panel.hint_key.text
		var text=panel.hint.text
		if button.begins_with("A"):tap_after(KEY_A,wait,now,button=="A A")
		if button.begins_with("D"):tap_after(KEY_D,wait,now,button=="D D")
		if button.contains("SPACE" if g.english else "LEER") or text==("AND JUMP" if g.english else "UND SPRINGEN"):tap_after(KEY_SPACE,wait,now)
		if button.contains("SHIFT") or text==("AND SLIDE" if g.english else "UND RUTSCHEN"):tap_after(KEY_SHIFT,wait,now)
	if use_boost and panel.boost.text==("COUNTER!" if g.english else "KONTER!"):tap_after(KEY_CTRL,wait,now)
	for action in schedule.duplicate():
		if now+.00001>=action[0]:
			key(action[1])
			schedule.erase(action)

func run_all():
	var args=OS.get_cmdline_user_args()
	if "--120" in args:fps=120
	if "--60" in args:fps=60
	if "--20" in args:fps=20
	if "--spaet" in args:wait=.325
	if "--schnell" in args:wait=.185
	use_boost="--konter" in args
	g=Game.new()
	root.add_child(g)
	await process_frame
	for c in [KEY_F,KEY_L,KEY_U,KEY_X]:key(c)
	var endless="--endlos" in args
	for turbo in [false,true]:
		if turbo:key(KEY_V)
		for index in (3 if endless else 6):
			# Select unlocked levels directly so later levels are tested
			# even if an earlier test failed.
			g.flux.records.unlocked=5
			if endless:g.flux.start_infinite(234500+index)
			else:g.flux.start(index)
			var r=g.runner
			var hits=0
			schedule=[]
			seen={}
			var history=[]
			for step in fps*(295 if endless else 122):
				if r.phase!="run":break
				var now=float(step)/fps
				follow(now)
				var stamp="%d   %s  %s"%[int(now*1000),g.dash_ui.hint_key.text,g.dash_ui.hint.text]
				history.append(stamp)
				if history.size()>16:history.pop_front()
				r.run_frame(1./fps)
				if r.hits>hits:
					print("TREFFER ",index+1,"  ",r.last_hit," x=",r.x," y=",r.altitude," ",history.slice(-9))
					hits=r.hits
				g.update_hud()
				if step%180==0:await process_frame
			print("HINWEISE ",index+1,"   ",r.turbo,"   ",r.result_ms," ms   ",r.hits," Treffer   ",r.counters," Konter")
			check(r.turbo==turbo,"Tempostufe")
			if endless:
				print("ENDLOS   ",r.wave,"   ",r.total_metres()," m   ",r.reaction.median," ms   ",r.reaction.correct,"/",r.reaction.trials,"   ",r.reaction.excluded," Konter")
				check(r.wave>30 and r.hits==0,"Über 30 Wellen mit sichtbaren Hinweisen "+str(index+1))
			else:check(r.won and r.hits==0,"Nur mit sichtbaren Hinweisen "+str(index+1))
			if use_boost:check(r.counters>0,"Konter auf Zuruf")
			await process_frame
		g.flux.show_menu(0)
	await g.stop_audio()
	print("TASTEN   ",taps,"   FPS   ",fps,"   Reaktion   ",wait,"   Fehler   ",failures)
	quit(1 if failures>0 else 0)
