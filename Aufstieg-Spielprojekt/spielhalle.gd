extends "res://lauf.gd"
const STAGE=preload("res://arcade/buehne.gd")
const STILLS=["flug","druck","funk","handel"]
var theatre
var activities={}

func setup_games():
	art.relay=preload("res://art/horizon/fjord.png")
	for key in STILLS:
		art[key]=art.fest if key=="handel" else load("res://art/pulse/"+key+".png")
	activities.flight=preload("res://arcade/rennen.gd").new()
	activities.press=preload("res://arcade/druck.gd").new()
	activities.radio=preload("res://arcade/funk.gd").new()
	activities.market=preload("res://arcade/markt.gd").new()
	for kind in activities:activities[kind].setup(self)

func games_view():
	page("flat")
	var b=btn("",49,37,70,62,go.bind("home"),"ghost",20,null,"back")
	glyph("back",19,15,32,32,GOLD,b)
	txt(loc("FACHSPIELE"),145,14,866,102,76,PAPER,"race")
	btn("O    /    AURORA   ›",1029,37,366,69,go.bind("aurora"),"blue",25,null,"aurora")
	txt(loc("Wähle mit Q, W, E oder R. Mit Tab und den Pfeiltasten erreichst du alle Spiele."),151,115,884,44,23,MUTED,"body")
	glyph("logo",1463,39,74,74,SUN)
	var how=[loc("Rechne auf Zeit. Hol dir acht von zehn Ringen vor Fuchs."),loc("Entdecke Fehler im Text und bring die Zeitung in den Druck."),loc("Übernimm den Funk und löse ein Problem auf Englisch."),loc("Drucke Hefte, setze Preise und fülle die Kasse in fünf Tagen.")]
	for i in 4:
		var col=ACC[CODES[i]]
		var c=btn("",49+378*i,184,365,573,go.bind(FIELDS[i]),"blank",25,null,FIELDS[i])
		c.clip_contents=true
		var artbox=image_at(STILLS[i],0,0,365,337,c)
		artbox.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var cap=box(0,320,365,254,Color("20242c"),CLEAR,0,c)
		box(0,0,365,7,col,CLEAR,0,cap)
		var num=box(18,18,53,51,INK,CLEAR,0,c)
		txt(OS.get_keycode_string(GAME_KEYS[i]),0,-1,53,50,31,col,"race",num,1)
		var heading=subject_name(CODES[i])
		if english and i>0:heading+="   /   "+("EN + DE" if i==2 else "DE")
		tag(heading,20,18,319,cap,col)
		txt(loc(GAMES[i]).to_upper(),17,50,330,68,46,PAPER,"race",cap)
		txt(how[i],20,122,326,81,22,MUTED,"body",cap)
		var action=loc("Spielen")
		if i==0 and not activities.flight.logic.race.is_empty():action=loc("Weiterfliegen")
		txt(action,21,202,248,39,21,col,"strong",cap)
		glyph("arrow",304,207,31,31,col,cap,3.)
		c.mouse_entered.connect(game_hover.bind(artbox,cap,true))
		c.mouse_exited.connect(game_hover.bind(artbox,cap,false))
		c.focus_entered.connect(game_hover.bind(artbox,cap,true))
		c.focus_exited.connect(game_hover.bind(artbox,cap,false))
	var extras=[[loc("Rechenwerkstatt"),"blitz"],[loc("Stadtpost"),"post"],[loc("Stadtplan   /   77 Fälle"),"map"],[loc("Lernen & Forschung"),"science"]]
	for i in 4:btn(extras[i][0]+"     ›",49+378*i,791,365,65,go.bind(extras[i][1]),"ghost",21,null,extras[i][1])

func game_hover(artbox,c,on):
	if on:play("hoover",-8.)
	artbox.modulate=Color.WHITE if on else Color(.94,.96,1.)
	c.self_modulate=Color(1.33,1.33,1.33) if on else Color.WHITE
	if not moving or auto:return
	var tw=c.create_tween()
	tw.tween_property(c,"position:y",310. if on else 320.,.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func games_transition(target):
	if screen!=target:
		if target in ["blitz","post","shop","science"]:
			play_origin=screen if screen in ["games","flight","study","history","timing","later","today"] else "map"
		if target in ["book","exam"] or (target in PLAN_VIEWS and screen not in PLAN_VIEWS and screen not in ["praxis","academy"]):
			hub_origin=screen if screen in ["home","study","options","today"] else "map"
		if target in FIELDS and screen not in FIELDS:
			if screen=="blitz":
				if play_origin!="flight":mode_origin=play_origin
			else:mode_origin=screen if screen in ["district","setup","map","timing","later","today"] else "games"
	if screen in FIELDS and screen!=target:
		if screen=="flight":
			sprint_music.stream_paused=false
			wind.stream_paused=false
			update_music(false)
		if screen in activities and activities[screen].has_method("leave"):activities[screen].leave()
		if is_instance_valid(theatre):theatre.leave()

func open_activity():
	if not is_instance_valid(theatre):
		theatre=STAGE.new()
		add_child(theatre)
		theatre.setup(self)
	activities[screen].open()

func _process(delta):
	super(delta)
	if not screen in activities or not is_instance_valid(theatre):return
	var controller=activities[screen]
	controller.tick(delta)
	if screen in activities and not controller.paused:theatre.tick(delta)

func games_input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	if screen in ["home","study"] and e.keycode==KEY_T:
		keys.keyboard=true
		go("today")
		return true
	if screen in ["home","study"] and e.keycode==KEY_P:
		keys.keyboard=true
		quick_practice()
		return true
	if screen=="course" and e.keycode in GAME_KEYS:
		keys.keyboard=true
		pf=CODES[GAME_KEYS.find(e.keycode)]
		quick_practice()
		return true
	if screen=="games" and e.keycode==KEY_O:
		go("aurora")
		return true
	if screen in ["games","home"] and e.keycode in GAME_KEYS:
		go(FIELDS[GAME_KEYS.find(e.keycode)])
		return true
	if screen in activities:return activities[screen].handle(e.keycode)
	return false
