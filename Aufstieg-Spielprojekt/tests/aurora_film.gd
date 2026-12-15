extends SceneTree

## Scripted, continuous keyboard playthrough with the real game and audio.
## Capture using --fixed-fps 60 --write-movie and -- --testlauf --english.
## Never read the player profile or give the demonstration lasting credit.
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/learning26/")+"air-recording-"
		prep_plan()
		load_sprint()
		setup_games()
		today.setup(self)
		auto=false
		update_music(false)
		go("home")
	func save_game():wait_save=false

const Search=preload("res://aurora/search.gd")
var g
var a
var frames=0
var failed=false

func _initialize():
	var args=OS.get_cmdline_user_args()
	if not "--testlauf" in args or "--weiter" in args or DisplayServer.get_name()=="headless" or OS.has_feature("template"):
		quit(1)
		return
	start.call_deferred()

func show(label):
	print("SCENE   ",Engine.get_process_frames(),"   ",label,"   ",a.view)

func wait_frames(n):
	for i in n:await process_frame

func key(k,down,text=0):
	var e=InputEventKey.new()
	e.pressed=down
	e.keycode=k
	e.physical_keycode=k
	e.unicode=text
	root.push_input(e,true)

func press(k):
	key(k,true)
	key(k,false)

func require(condition,message):
	if not condition:
		failed=true
		printerr("FAIL  ",message)
	return condition

func start():
	g=Game.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.name="FLUX"
	root.add_child(g)
	Engine.max_fps=0
	a=g.aurora
	await wait_frames(55)
	press(KEY_O)
	show("aurora")
	a.game.rng.seed=1234101
	await wait_frames(94)
	press(KEY_7)
	await wait_frames(66)
	press(KEY_ENTER)
	show("choose")
	await wait_frames(94)
	press(KEY_E)
	show("read")
	if not require(a.view=="scan","scanner"):
		quit(1)
		return
	var card=a.game.card()
	var col=int(card.scan.col)
	var row=int(card.scan.row)
	print("FLIGHT PLAN  ",Search.location(card.scan),"  ",card.id)
	await wait_frames(151)
	if col!=1:press(KEY_LEFT if not col else KEY_RIGHT)
	await wait_frames(117)
	if row!=1:press(KEY_UP if not row else KEY_DOWN)
	await wait_frames(66)
	press(KEY_ENTER)
	show("lock")
	if not require(a.view=="problem","destination"):
		quit(1)
		return
	await wait_frames(104)
	var answer=card.answers[0]
	for ch in answer:
		var physical=ch.to_upper().unicode_at(0)
		key(physical,true,ch.unicode_at(0))
		key(physical,false)
		await wait_frames(6)
	await wait_frames(41)
	press(KEY_ENTER)
	show("reply")
	if not require(a.view=="ready" and a.game.run.clean,"message"):
		quit(1)
		return
	await wait_frames(127)
	press(KEY_ENTER)
	show("launch")
	var turn=0
	var boosting=false
	while a.view=="fly" and frames<1500:
		var m=a.plane
		var required=0
		if m.next<m.orbs.size():
			var d=m.orbs[m.next].x-m.x-.064*m.velocity
			if absf(d)>.53:required=int(signf(d))
		if turn!=required:
			if turn:key(KEY_D if turn>0 else KEY_A,false)
			if required:key(KEY_D if required>0 else KEY_A,true)
			turn=required
		var boost=(frames>=167 and frames<231) or (frames>=459 and frames<507)
		if boost!=boosting:
			boosting=boost
			key(KEY_SPACE,boost)
		frames+=1
		await process_frame
	show("delivery")
	if not require(a.view=="lit","landed"):
		quit(1)
		return
	print("RESULT  ",a.plane.result())
	await wait_frames(200)
	show("end")
	await g.stop_audio()
	quit(1 if failed else 0)
