extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Campaign controller. Flight and mission choices use a local RNG, local
## save fields and a temporary 3D scene, separate from the ground game.
const Search=preload("res://aurora/search.gd")
const Game=preload("res://aurora/expedition.gd")
const Flight=preload("res://aurora/flight.gd")
const World=preload("res://aurora/world.gd")
const HUD=preload("res://aurora/hud.gd")
const LV=preload("res://learning/latvian.gd")
const UI=preload("res://aurora/panels.gd")
const Trails=preload("res://aurora/trails.gd")
const Returns=preload("res://aurora/returns.gd")
const REQUIRED=[0,3,8,15]
const COLORS=[Color("ff7456"),Color("7ee6ff"),Color("ffe15a"),Color("8affce"),Color("ffd785")]
const BASE=["Rettung","Gletscher","Sonnenaufgang","Nordlicht","Komet"]
const EN=["Rescue","Glacier","Sunrise","Northern Lights","Comet"]
var g
var game=Game.new()
var world
var sky
var hud
var ui=UI.new()
var post=preload("res://aurora/return_desk.gd").new()
var plane
var view=""
var draft=""
var editor
var tip
var pressed={}
var input_cooldown=0
var burst={}
var armed=false
var last_unlock=-1
var last_card=""
var guide=false
var origin="home"
var return_to_trails=false
var new_trails=[]

func t(de,en):
	return en if g.english else de

func name_of(level):
	return Game.NAMES[int(level)][int(g.english)]

func subject(id):
	if id=="":return t("Mix","Mixed")
	if id==Search.NAME:return t("Suchflug","Beacon hunt")
	return {"ma":t("Mathe","Math"),"de":"Deutsch","en":"English","bw":"BWRW","lv":"Latviešu"}[id]

func channel():
	var slot=int(game.info.focus)
	if slot==Search.CHANNEL:return subject(Search.NAME)
	return subject("" if slot==0 else Game.SUBJECTS[slot-1])

func color():
	return COLORS[int(game.info.paint)]

func open(owner):
	g=owner
	game.setup(g.s,g.english)
	g.studio.setup(g)
	new_trails=Trails.populate(g.s,g.studio.by_id)
	if new_trails:g.save_game()
	world=World.new()
	g.add_child(world)
	if not sky:sky=World.panorama()
	world.setup(g.season_index(),g.moving,sky)
	ui.setup(self)
	post.setup(self)
	guide=bool(game.info.guided)
	last_unlock=-1
	if return_to_trails:
		apply_colors()
		trails()
	else:menu()

func leave():
	post.clear()
	pressed.clear()
	if is_instance_valid(world):
		world.cam.environment=null
		world.cam.clear_current()
		world.hide()
		world.queue_free()
	world=null
	hud=null
	plane=null
	if game.run and game.run.status=="air":
		game.run.status="ready"
		g.save_game()
	g.wind.pitch_scale=1.
	g.update_music(false)

func paint_name(slot):
	return (EN if g.english else BASE)[int(slot)]

func unlocked():
	var index=0
	for i in REQUIRED.size():
		if int(game.info.stars)>=REQUIRED[i]:index=i
	return index

func apply_colors():
	if int(game.info.paint)!=4 or not Returns.has_comet(game.info):game.info.paint=clampi(int(game.info.paint),0,unlocked())
	world.ship.paint(game.info.paint)
	world.set_wake(Trails.color(game.info.wake))

func page(kind,mode="hangar"):
	view=kind
	g.page("run")
	world.mode(mode)

func menu():
	burst={}
	pressed.clear()
	g.wind.pitch_scale=1.
	g.update_music(false)
	if game.run and game.run.status=="air":
		game.run.status="ready"
		g.save_game()
	world.set_level(0,0,false)
	apply_colors()
	page("menu")
	ui.menu()

func logbook():
	page("log")
	ui.logbook()

func trails():
	page("trails","trails")
	ui.trails()

func equip(id):
	if view!="trails":return
	if id!="" and id not in game.info.trails:
		if id=="lv":g.go("latvian")
		elif id=="de":g.go("grammar")
		elif id in ["ma","bw","en"]:
			g.go("drills")
			if id=="ma":g.studio.math.selected="open"
			g.studio.choose(id)
		return
	game.info.wake=id
	new_trails.erase(id)
	apply_colors()
	g.play("unseal",-6.)
	g.save_game()
	trails()

func paint(i=-1):
	var upper=unlocked()
	if i<0:i=(int(game.info.paint)+1)%(upper+1)
	if i>upper and not (i==4 and Returns.has_comet(game.info)):return
	game.info.paint=i
	apply_colors()
	g.play("unseal",-5.)
	g.save_game()
	logbook()

func focus(i):
	if game.run or i<0 or i>Search.CHANNEL:return
	game.info.focus=i
	g.save_game()
	menu()

func toggle_guide():
	guide=not guide
	game.info.guided=guide
	g.save_game()
	if view=="menu":menu()
	elif view=="failed":arrival()
	elif view=="ready":ready()

func start():
	if view!="menu":return
	if not game.run:
		game.start()
		g.save_game()
	present()

func present():
	var run=game.run
	if not run:
		menu()
		return
	world.set_level(run.leg,run.seed,run.choice==1)
	match run.status:
		"route":routes()
		"scan","scan_retry":radar()
		"problem":problem()
		"repair":repair()
		"ready","air":ready()
		"failed":
			if not plane or not plane.done or plane.rank!=run.leg:
				run.status="ready"
				ready()
			else:arrival()
		"lit":arrival()

func routes():
	page("route")
	ui.routes()

func choose(i):
	if not game.choose(i):return
	draft=""
	g.play("radio",-4.)
	g.save_game()
	world.set_level(game.run.leg,game.run.seed,i==1)
	if game.run.status=="scan":radar()
	else:problem()

func radar():
	if game.run.status=="scan":Trace.begin(g,"scan/"+game.card().id)
	page(game.run.status)
	ui.radar()

func pin(index):
	if view!="scan":return
	var locked=game.locate(index)
	var m=game.card()
	var elapsed=g.answer_log.seconds("scan/"+m.id) if "answer_log" in g else null
	var helped=game.run.scan_help or game.run.scan_misses>int(not locked)
	var origin="report/"+m.id+"/"+str(int(m.scan.get("report",-1)))
	Trace.mark(g,origin,index%3==int(m.scan.col),elapsed,helped,{"part":0})
	var gauge=Trace.instance_id("generator/beacon/"+str(int(m.scan.family)),m.scan.reading)
	Trace.mark(g,gauge,int(index/3)==int(m.scan.row),elapsed,helped,{"part":1})
	if "answer_log" in g:g.answer_log.clear()
	g.save_game()
	g.play("unseal" if locked else "think",-5.)
	if locked:problem()
	else:radar()

func retry_pin():
	if view!="scan_retry":return
	game.relocate()
	g.save_game()
	radar()

func aurora_id(m):
	if m.kind=="number":return Trace.instance_id("generator/numbers/"+m.id,m.prompt+" "+m.ask)
	return ("contacts/" if m.has("scan") else "comms/")+m.id

func problem():
	Trace.begin(g,aurora_id(game.card()))
	var task=game.card()
	if last_card!=task.id:draft=""
	last_card=task.id
	page("problem")
	ui.problem()

func reveal():
	if view=="scan":
		if game.run.scan_help:return
		game.hint()
		g.save_game()
		radar()
		return
	if view!="problem" or game.run.help:return
	game.hint()
	g.save_game()
	problem()

func changed(value):
	if view!="problem":return
	draft=value
	var m=game.card()
	if m.kind=="number" and value.right(1).is_valid_int() and game.matches(value):
		# Advance immediately. If a digit belongs to the same number,
		# roll back this one provisional hit including its practice record.
		burst={"entry":value,"id":m.id,"attempted":game.run.tried,"clean":game.run.clean,
			"previous":game.info.skills.get(m.id,{}).duplicate(true),"start":Time.get_ticks_msec()}
		submit()

func extend_number(e):
	if not burst:return false
	if Time.get_ticks_msec()-int(burst.start)>115 or burst.id!=game.card().id:
		burst={}
		return false
	var k=e.keycode
	var ch=char(e.unicode) if e.unicode>0 else ""
	if k>=KEY_0 and k<=KEY_9:ch=str(k-KEY_0)
	elif k>=KEY_KP_0 and k<=KEY_KP_9:ch=str(k-KEY_KP_0)
	elif k in [KEY_KP_PERIOD,KEY_PERIOD,KEY_COMMA]:ch=","
	if ch not in [".",","] and not ch.is_valid_int():return false
	Trace.retract(g)
	if burst.previous:game.info.skills[burst.id]=burst.previous
	else:game.info.skills.erase(burst.id)
	game.run.tried=burst.attempted
	game.run.clean=burst.clean
	game.run.status="problem"
	draft=burst.entry+ch
	burst={}
	input_cooldown=0
	g.save_game()
	problem()
	if game.matches(draft):changed(draft)
	return true

func type_symbol(index,upper=false):
	if not is_instance_valid(editor):return
	var symbol=(LV.LETTERS if game.route()=="lv" else "äöüß")[index]
	if upper or Input.is_key_pressed(KEY_SHIFT):symbol="ẞ" if symbol=="ß" else symbol.to_upper()
	editor.grab_focus()
	editor.insert_text_at_caret(symbol)

func tile(i):
	if view!="problem" or not game.add_tile(i):return
	g.play("cell",-9.,.88+.09*game.run.tiles.size())
	if game.run.tiles.size()==4:
		submit()
		return
	g.save_game()
	problem()

func undo():
	if view!="problem" or not game.run.tiles:return
	game.backspace()
	g.save_game()
	problem()

func submit(_text=""):
	if view!="problem":return
	var raw="" if game.card().kind=="tiles" else editor.text.strip_edges()
	if not raw and game.card().kind!="tiles":
		tip.text=t("Antworte zuerst. F1 zeigt einen Hinweis.","Give an answer first. F1 reveals a hint.")
		editor.grab_focus()
		return
	var first=not game.run.tried
	var good=game.submit(raw)
	Trace.mark(g,aurora_id(game.card()),good,null,game.run.help or game.from_scan() or not first,
		{"first":first,"automatic":not burst.is_empty(),"instant_mode":game.card().kind=="number"})
	draft=""
	g.save_game()
	# A final digit or tile is enough. An immediately following Enter
	# must not unexpectedly launch the ship or dismiss the correction.
	input_cooldown=Time.get_ticks_msec()+305 if not g.auto else 0
	if good:
		g.play("full" if game.run.clean else "good",-4.)
		ready()
	else:
		g.play("think",-4.)
		repair()

func repair():
	page("repair")
	ui.repair()

func redo():
	if view!="repair":return
	game.fix()
	g.save_game()
	problem()

func ready():
	page("ready")
	ui.ready()

func launch():
	if view not in ["ready","failed"]:return
	burst={}
	plane=game.launch(guide)
	if not plane:return
	# The stored checkpoint is the launch pad. A restart cannot give
	# another first attempt, redraw the route, or award a second arrival.
	g.save_game()
	world.flight(plane)
	g.play("launch",-4.)
	flight_view()

func flight_view():
	view="fly"
	pressed.clear()
	g.page("run")
	g.music_volume=-14.
	g.weather_volume=-27.
	g.gate_mix=false
	g.update_music(true)
	hud=HUD.new()
	g.stage.add_child(hud)
	hud.setup(g,world,plane,name_of(game.run.leg),g.GREEN if not game.run.choice else g.RED)
	if game.card().has("scan"):hud.beacon=Search.location(game.card().scan)
	var pause_button=g.btn("",1476,36,67,99,pause,"dark",24,null,"aur_pause")
	g.glyph("pause",18,30,32,37,g.PAPER,pause_button)
	g.keys.refresh()
	armed=false

func pause():
	if view!="fly":return
	pressed.clear()
	plane.stopped=true
	g.update_music(false)
	view="pause"
	g.page("run")
	ui.pause_panel()

func resume():
	if view!="pause":return
	plane.stopped=false
	flight_view()
	hud.seconds=plane.clock

func tick(dt):
	if not is_instance_valid(world) or view=="pause":return
	if view!="fly":
		if view=="post_task":post.tick()
		world.render(dt)
		return
	if not armed:
		# Do not spend distance compiling shaders or opening a new flight.
		armed=true
		return
	var axis=int(pressed.has(KEY_RIGHT) or pressed.has(KEY_D))-int(pressed.has(KEY_LEFT) or pressed.has(KEY_A))
	plane.update(dt,axis,pressed.has(KEY_SPACE))
	for event in plane.events:
		var kind=event[0]
		match kind:
			"take":g.play("cell",-4.,.91+mini(plane.combo,9)*.055)
			"storm":g.play("hit",-6.)
			"block":g.play("repel",-4.)
		hud.burst(kind,event[2])
		world.effects(kind)
	g.weather_volume=-26.-4.*(1.-plane.throttle)
	g.wind.pitch_scale=.95+plane.throttle*.25
	world.render(dt)
	hud.refresh(dt)
	if plane.done:land()

func land():
	if view!="fly":return
	pressed.clear()
	g.update_music(false)
	g.wind.pitch_scale=1.
	var old=unlocked()
	var ok=game.land(plane,g.day)
	last_unlock=unlocked() if unlocked()>old else -1
	g.save_game()
	g.play("finish" if ok else "out",-3.)
	input_cooldown=Time.get_ticks_msec()+430 if not g.auto else 0
	arrival()

func arrival():
	var good=game.run.status=="lit"
	page("lit" if good else "failed","land" if good else "fail")
	ui.arrival(good)

func advance():
	if view!="lit":return
	last_unlock=-1
	var completed=game.advance()
	g.save_game()
	if completed:
		page("win","win")
		g.play("frost",-3.)
		ui.win()
	else:present()

func restart():
	if view!="win":return
	draft=""
	last_card=""
	menu()
	start()

func abandon():
	if view!="menu" or not game.run:return
	page("confirm")
	ui.confirm()

func reset():
	if view!="confirm":return
	game.reset()
	plane=null
	last_card=""
	draft=""
	g.save_game()
	menu()

func input(e):
	if not e is InputEventKey:return false
	var k=e.keycode
	if view=="fly":
		if k in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_SPACE]:
			if e.pressed:pressed[k]=true
			else:pressed.erase(k)
			return true
		if e.pressed and not e.echo and k in [KEY_ESCAPE,KEY_TAB,KEY_P]:pause()
		return true
	if not e.pressed:return false
	if view.begins_with("post_"):return post.input(e)
	if e.echo:
		if view=="problem" and game.card().kind!="tiles":return k in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]
		return true
	if k==KEY_ESCAPE:
		if view=="menu":g.go(origin)
		elif view=="pause":resume()
		else:menu()
		return true
	if view=="ready" and extend_number(e):return true
	if view=="scan" and k==KEY_F1:
		reveal()
		return true
	if view=="problem":
		if k==KEY_F1:
			reveal()
			return true
		if game.card().kind=="tiles":
			if k in g.GAME_KEYS:
				tile(g.GAME_KEYS.find(k))
				return true
			if k==KEY_BACKSPACE:
				undo()
				return true
		elif g.keys.owner()==editor:
			if e.alt_pressed and not e.ctrl_pressed and game.route() in ["de","lv"] and k>=KEY_A and k<=KEY_Z:
				var pos=(LV.BASE if game.route()=="lv" else "AOUS").find(char(k))
				if pos>=0:
					type_symbol(pos,e.shift_pressed)
					return true
			if k in [KEY_ENTER,KEY_KP_ENTER]:
				submit()
				return true
		return false
	if k==KEY_F and view in ["menu","ready","failed"]:
		toggle_guide()
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and Time.get_ticks_msec()<input_cooldown:return true
	if view in ["menu","log","win"] and k==KEY_R and Returns.available(game.info):
		post.open()
		return true
	if view in ["menu","log"] and k==KEY_B:
		trails()
		return true
	if view=="trails" and k>=KEY_0 and k<=KEY_5:
		equip("" if k==KEY_0 else Trails.IDS[k-KEY_1])
		return true
	if view=="menu":
		if k==KEY_L:logbook()
		elif k==KEY_X:abandon()
		elif k>=KEY_1 and k<=KEY_7:focus(k-KEY_1)
		else:return enter_if_open(k)
		return true
	if view=="route" and k in [KEY_Q,KEY_E]:
		choose(int(k==KEY_E))
		return true
	if view=="log" and k>=KEY_1 and k<=KEY_5:
		paint(k-KEY_1)
		return true
	return enter_if_open(k)

func enter_if_open(k):
	if not (k in [KEY_ENTER,KEY_KP_ENTER] and not g.keys.owner()):return false
	match view:
		"menu":start()
		"ready","failed":launch()
		"lit":advance()
		"pause":resume()
		"repair":redo()
		"scan_retry":retry_pin()
		"win":restart()
		"confirm","log","trails":menu()
		_:return false
	return true
