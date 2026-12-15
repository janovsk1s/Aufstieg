extends RefCounted

# Change the route of an input event, never movement rules or question data.
# Each column of DEFAULTS is a separate context. Text entry and navigation
# keep their native keys even when a game uses the same letters.
const ANSWER_KEYS="Q W E I J L M N O U V X Y Z"
const GROUPS=["run","pick","signal","pause"]
const DEFAULTS=[[KEY_A,KEY_D,KEY_SPACE,KEY_SHIFT,KEY_CTRL],[KEY_Q,KEY_W,KEY_E],[KEY_D,KEY_F,KEY_J,KEY_K],[KEY_F8]]
const GAMES=["flight","sprint","chase","aurora","press","radio","blitz","shop","market","grammar","latvian","dispatch","decisions","signals","route","post"]
const LABELS=[
	[["Links","Left"],["Rechts","Right"],["Sprung / Flug","Jump / flight"],["Rutschen","Slide"],["Boost / Konter","Boost / counter"]],
	[["Antwort 1","Answer 1"],["Antwort 2","Answer 2"],["Antwort 3","Answer 3"]],
	[["Signal 1","Signal 1"],["Signal 2","Signal 2"],["Signal 3","Signal 3"],["Signal 4","Signal 4"]],
	[["Pause","Pause"]]]
var codes=DEFAULTS.duplicate(true)
var awaiting=[]
var origin="options"
var warning=""
var cover
var previous
var custom=false

static func allowed(group,k):
	if group==3:return k in [KEY_F8,KEY_F9,KEY_F10,KEY_F12]
	if group==0 and k in [KEY_SPACE,KEY_SHIFT,KEY_CTRL]:return true
	if k<KEY_A or k>KEY_Z:return false
	if group==0:return k not in [KEY_F,KEY_G,KEY_P,KEY_R]
	# Leave hint (H), price, cursor and word-tile shortcuts accessible.
	if group==1:return ANSWER_KEYS.contains(String.chr(k))
	return true

func setup(game):
	codes=DEFAULTS.duplicate(true)
	var saved=game.s.get("action_keys",{})
	if saved is Dictionary:
		for i in GROUPS.size():
			var values=saved.get(GROUPS[i])
			if not values is Array or values.size()!=DEFAULTS[i].size():continue
			var row=[]
			for k in values:
				if typeof(k) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(k) or k!=int(k) or not allowed(i,int(k)) or int(k) in row:break
				row.append(int(k))
			if row.size()==values.size():codes[i]=row
	custom=codes!=DEFAULTS

func save(game):
	var mapping={}
	for i in GROUPS.size():mapping[GROUPS[i]]=codes[i].duplicate()
	game.s["action_keys"]=mapping
	custom=codes!=DEFAULTS
	game.save_game()

func label(group,slot):
	return OS.get_keycode_string(codes[group][slot])

func pick(slot):
	return label(1,slot) if slot<3 else ("A" if slot==3 else "S")

func labels(group,glue="  "):
	var names=PackedStringArray()
	for i in codes[group].size():names.append(label(group,i))
	return glue.join(names)

func signal_layout(game,fixed=false):
	if fixed:
		var records=game.s.get("checks",{}).get("reaction",{}).get("sessions",[])
		if records:
			var first=records[0].get("layout","DFJK")
			if first is String and first.length()==4:
				var seen=[]
				for i in 4:
					var k=first.unicode_at(i)
					if not allowed(2,k) or k in seen:return "DFJK"
					seen.append(k)
				return first
	return labels(2,"")

# Translate prompt keycaps only. A second "A" in a double lane change
# must still be a second press after a left/right swap.
func cue(text):
	if codes[0]==DEFAULTS[0]:return text
	var words=text.split(" ")
	for i in words.size():
		match words[i]:
			"A":words[i]=label(0,0)
			"D":words[i]=label(0,1)
			"LEER","SPACE":words[i]=label(0,2).to_upper()
			"SHIFT":words[i]=label(0,3).to_upper()
			"STRG","CTRL":words[i]=label(0,4).to_upper()
	return " ".join(words)

func advice(text):
	if codes[0]==DEFAULTS[0]:return text
	return text.replace("A oder D",label(0,0)+" oder "+label(0,1)).replace("A or D",label(0,0)+" or "+label(0,1)).replace("der Leertaste","{J}").replace("Leertaste","{J}").replace("Space","{J}").replace("Shift",label(0,3)).replace("{J}",label(0,2))

func directions(en,flight=false):
	var names=[label(0,0),label(0,1),label(0,2)]
	if flight:return ("%s / %s   steer     ·     %s   boost + shield" if en else "%s / %s   lenken     ·     %s   Schub + Schild")%names
	return ("%s / %s  lane    ·    %s  jump    ·    %s  slide    ·    %s  boost" if en else "%s / %s  Spur    ·    %s  Sprung    ·    %s  Slide    ·    %s  Boost")%(names+[label(0,3),label(0,4)])

func open(game):
	origin=game.screen
	awaiting=[]
	warning=""
	game.go("bindings")

func close(game):
	awaiting=[]
	game.go(origin)

func reset(game):
	codes=DEFAULTS.duplicate(true)
	awaiting=[]
	warning=""
	save(game)
	panel(game)

func listen(game,i,j):
	warning=""
	awaiting=[i,j]
	panel(game)

func panel(game):
	var en=game.english
	game.no_anim=true
	game.layout_header("GAME KEYS" if en else "SPIELTASTEN","Choose an action and press its new key. Esc cancels. Text fields keep the usual keyboard." if en else "Aktion wählen und neue Taste drücken. Esc bricht ab. Beim Tippen bleibt alles wie gewohnt.",origin)
	for side in 2:
		var b=game.box(54+side*756,195,733,513,game.DARK,game.CLEAR,0)
		game.tag(("Run, Sprint & AURORA" if side==0 else ("Answers & signals" if en else "Antworten & Signale")),26,19,667,b,game.GREEN)
		var n=0
		for i in ([0,3] if side==0 else [1,2]):
			for j in codes[i].size():
				var hot=awaiting==[i,j]
				var pos=56+64*n
				game.txt(LABELS[i][j][int(en)],28,pos,355,56,24,game.PAPER,"strong",b)
				game.btn(("Press a key" if en else "Taste drücken") if hot else label(i,j),388,pos,315,54,listen.bind(game,i,j),"gold" if hot else "ghost",23,b,"bind%d_%d"%[i,j])
				n+=1
		if side==0:game.txt("F8 always pauses. Use F8, F9, F10 or F12 here." if en else "F8 pausiert immer. Hier gehen F8, F9, F10 oder F12.",29,444,674,56,21,game.MUTED,"body",b)
	var hint=("A–Z for signals. Running also accepts Space, Shift and Ctrl. A key used in the same group swaps places." if en else "A–Z für Signale. Beim Lauf auch Leertaste, Shift und Strg. Belegte Tasten der Gruppe tauschen ihren Platz.")
	if awaiting and int(awaiting[0])==1:hint=("Available keys   " if en else "Freie Belegung   ")+ANSWER_KEYS
	game.txt(warning if warning else hint,57,730,798,104,23,game.ORANGE if warning else game.MUTED,"body")
	game.btn("Reset keys" if en else "Tasten zurücksetzen",879,750,326,73,reset.bind(game),"ghost",22,null,"bindings_reset")
	game.btn("Done    ›" if en else "Fertig    ›",1218,750,323,73,close.bind(game),"gold",23,null,"bindings_done")

func capture(game,e):
	if not e is InputEventKey or not e.pressed or e.echo:return false
	if awaiting.is_empty():
		if e.keycode!=KEY_ESCAPE:return false
		close(game)
		return true
	var i=int(awaiting[0])
	var slot=int(awaiting[1])
	var k=int(e.keycode)
	warning=""
	if k==KEY_ESCAPE:awaiting=[]
	elif not allowed(i,k):
		var help=["A–Z (− F, G, P, R)  ·  Space  ·  Shift  ·  Ctrl",ANSWER_KEYS,"A–Z","F8, F9, F10, F12"]
		warning=("Choose another key    /    " if game.english else "Andere Taste wählen    /    ")+help[i]
	else:
		var at=codes[i].find(k)
		if at>=0:codes[i][at]=codes[i][slot]
		codes[i][slot]=k
		awaiting=[]
		save(game)
	panel(game)
	if not awaiting:game.keys.select(game.hooks["bind%d_%d"%[i,slot]])
	return true

func translate(game,e):
	if not custom or not e is InputEventKey or e.alt_pressed or e.meta_pressed:return e
	var group=-1
	var width=3
	match game.screen:
		"chase","sprint":
			if not game.runner or game.runner.paused:return e
			if game.runner.phase=="run":
				group=0
				width=5
			elif game.runner.phase=="choice":group=1
		"aurora":
			if game.aurora.view=="fly":group=0
			elif game.aurora.view=="route":group=1
		"flight":
			if game.activities.flight.showing_way and not game.activities.flight.example.problem.is_empty():group=1
		"route":
			if game.routes.view=="puzzle" and game.routes.pass_id<2:group=1
		"decisions":
			if game.decisions.view=="choose":group=1
		"shop","market","press","post","radio":group=1
	if group<0 or codes[group]==DEFAULTS[group]:return e
	if group==1 and (game.keys.owner() is LineEdit or game.keys.owner() is TextEdit):return e
	var index=codes[group].find(int(e.keycode))
	var original=DEFAULTS[group].find(int(e.keycode))
	if index>=width or index<0:
		if original<0 or original>=width:return e
		index=-1
	var routed=e.duplicate()
	routed.keycode=DEFAULTS[group][index] if index>=0 else KEY_NONE
	return routed

func handle(game,e):
	if game.screen=="bindings":return capture(game,e)
	if is_instance_valid(cover):
		if e is InputEventKey:
			if e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_SPACE,KEY_F8,codes[3][0]]:uncover(game)
			return true
		return false
	if game.screen not in GAMES or not e is InputEventKey or e.keycode not in [KEY_F8,codes[3][0]]:return false
	if e.pressed and not e.echo:toggle(game)
	return true

func toggle(game):
	game.answer_log.interrupt()
	if game.timing.paused:
		game.timing.resume()
		return
	if game.timing.item:
		game.timing.pause()
		return
	match game.screen:
		"chase","sprint":
			if game.runner and game.runner.paused:
				game.resume_sprint()
				return
			game.pause_sprint()
			if game.runner and game.runner.paused:return
		"aurora":
			if game.aurora.view=="pause":
				game.aurora.resume()
				return
			if game.aurora.view=="fly":
				game.aurora.pause()
				return
		"flight":
			var f=game.activities.flight
			if f.menu=="relay" and f.relay.state in ["solve","pause"]:
				if f.relay.state=="pause":f.relay.resume()
				else:f.relay.pause()
				return
			if f.menu=="play" and not f.showing_way:
				f.action("continue" if f.paused else "pause")
				return
		"dispatch":
			if game.dispatch.view=="pause":
				game.dispatch.resume()
				return
			if game.dispatch.view in ["read","change","recall"]:
				game.dispatch.pause()
				return
		"route":
			if game.routes.view=="paused":
				game.routes.render()
				return
			if game.routes.view=="puzzle":
				game.routes.pause()
				return
		"signals":
			if game.signals.task.state in ["paused","break"]:
				game.signals.resume()
				return
			if game.signals.task.state in game.signals.LIVE:
				game.signals.pause()
				return
	# Untimed pages have no native pause. Mask the complete stage without
	# rebuilding editors or running their pending submissions.
	game.answer_log.hold()
	previous=game.keys.owner()
	if is_instance_valid(previous):previous.release_focus()
	game.stage.hide()
	cover=ColorRect.new()
	cover.color=game.INK
	cover.size=Vector2(1600,900)
	cover.mouse_filter=Control.MOUSE_FILTER_STOP
	game.add_child(cover)
	var resume=Button.new()
	resume.text="PAUSED     ·     Continue   /   Enter" if game.english else "PAUSE     ·     Weiter   /   Enter"
	resume.add_theme_font_override("font",game.face.strong)
	resume.add_theme_font_size_override("font_size",34)
	resume.size=Vector2(794,118)
	resume.position=Vector2(403,391)
	resume.pressed.connect(uncover.bind(game))
	cover.add_child(resume)
	resume.grab_focus()
	if game.tts_id!="":DisplayServer.tts_pause()

func uncover(game):
	if not is_instance_valid(cover):return
	game.answer_log.resume()
	cover.hide()
	cover.queue_free()
	cover=null
	if is_instance_valid(game.stage):game.stage.show()
	if is_instance_valid(previous) and previous.is_visible_in_tree():previous.grab_focus()
	if game.tts_id!="":DisplayServer.tts_resume()
