extends "res://arcade/relay_core.gd"

const PANEL=preload("res://arcade/relay_panel.gdshader")
const GLASS=Color("081525f5")
const AQUA=Color("60f5e2")
var hud={}
var level=0
var inspect=0
var chime=-1
var save_age=0.

func setup(game):
	g=game
	engine.setup(g.s)
	engine.observer=weakref(g)

func open():
	var config=g.activities.flight.logic.profile.config
	level=int(engine.profile.get("level",config.level)) if engine.run.is_empty() else engine.run.level
	state="lobby"
	keys_visible=config.keys
	engine.prior={}
	g.theatre.enter("relay",self)
	display()

func close():
	engine.prior={}
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	g.update_music(false)
	g.save_game()
	g.activities.flight.open()

func start():
	if engine.run.is_empty():
		if state=="result" and engine.profile.last.has("adaptive"):
			engine.profile.adaptive=engine.profile.last.adaptive
		engine.start(level)
	engine.prior={}
	state=engine.run.phase
	chime=-1
	g.update_music(true)
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	g.play("launch")
	g.save_game()
	display()

func pause():
	if state!="solve":return
	engine.prior={}
	state="pause"
	g.sprint_music.stream_paused=true
	g.wind.stream_paused=true
	g.save_game()
	display()

func resume():
	state="solve"
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	display()

func after_miss():
	engine.continue_after_miss()
	if engine.run.is_empty():result()
	else:
		state="solve"
		chime=-1
		g.play("launch",-3.)
		g.save_game()
		display()

func bank():
	if engine.finish():result()

func result():
	state="result"
	inspect=0
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	g.update_music(false)
	g.play("finish")
	g.save_game()
	display()

func select(value):
	if not engine.run.is_empty():return
	level=value
	engine.profile.level=level
	g.delay_save()
	display()

func toggle_pace():
	if not engine.run.is_empty():return
	engine.profile.adaptive=not engine.profile.adaptive
	g.delay_save()
	display()

func toggle_keys():
	keys_visible=not keys_visible
	g.activities.flight.logic.profile.config.keys=keys_visible
	g.delay_save()
	display()

func focus():
	var config=g.activities.flight.logic.profile.config
	config.focus=not config.focus
	g.delay_save()
	display()

func display():
	g.page("run")
	hud={}
	g.activities.flight.paused=state=="pause"
	g.gate_mix=state!="solve"
	g.music_volume=-11. if state=="solve" else -18.
	g.weather_volume=-60.
	var screen=ColorRect.new()
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shade=ShaderMaterial.new()
	shade.shader=PANEL
	shade.set_shader_parameter("focus",g.activities.flight.logic.profile.config.focus)
	screen.material=shade
	g.place(screen,0,0,1600,900)
	match state:
		"lobby":lobby()
		"solve":game_view()
		"pause":pause_view()
		"feedback":review(engine.run.mistakes.back(),false)
		"result":scorecard()
		"review":review(engine.profile.last.mistakes[inspect],true)
	g.theatre.tick(0.)

func lobby():
	var saved=not engine.run.is_empty()
	g.btn("‹   "+g.loc("Ringflug"),61,46,213,62,close,"dark",22,null,"back")
	g.language_button(287,46,202,62)
	if not saved:
		var auto=engine.profile.adaptive
		var toggle=g.btn(Relay.Pace.toggle_label(g.english,auto),721,46,236,62,toggle_pace,"teal" if auto else "ghost",20,null,"relay_pace")
		toggle.tooltip_text=Relay.Pace.explanation(g.english)
		var hint=g.box(970,36,567,82,GLASS,g.CLEAR,4)
		var caption="Fixed reserve and refill by level. Pro starts at maximum complexity." if g.english else "Feste Zeiten nach Stufe. Profi startet mit den schwierigsten Zahlen."
		if auto:
			caption="Faster after 9/10 correct first tries with time to spare. Errors refill the reserve." if g.english else "Kürzer erst ab 9/10 direkt richtig mit Zeitreserve. Bei Fehlern füllt sich die Uhr."
		g.txt(caption,16,5,538,72,20,g.MUTED,"body",hint)
	g.tag(g.loc("Mathematik    /    Rechenkette"),65,161,675,null,AQUA)
	g.txt("RELAY",48,177,765,176,154,g.PAPER,"race")
	g.txt(g.loc("Jedes Ergebnis wird zur nächsten Startzahl."),65,364,748,57,33,g.PAPER,"title")
	var note=g.loc("Jede vierte Aufgabe hat zwei Schritte. Tippe nur das Endergebnis. Treffer füllen die Uhr auf. Bei einem Fehler oder Zeitablauf verlierst du ein Leben.")
	if saved:
		note=g.loc("%d Treffer    /    %d Leben    /    Stufe %02d")%[engine.run.hits,engine.run.lives,engine.stage()]+"\n"+g.loc("Zeit und angefangene Zahl sind gespeichert.")
	g.txt(note,66,432,642,124,25,g.MUTED,"body")
	var best=engine.best(level)
	var record=g.loc("Bestwert    /    %d Treffer")%best.hits if best else g.loc("Drei Leben. Wie weit kommst du?")
	g.tag(record,66,573,697,null,AQUA)
	for j in 3:
		var kind="teal" if j==level else "ghost"
		if saved and j!=level:kind="off"
		g.btn(g.loc(Relay.CALC.LEVELS[j]),66+218*j,615,206,58,select.bind(j),kind,22,null,"relay_level"+str(j))
	g.btn(g.loc("Kette fortsetzen    /    Enter    ›") if saved else g.loc("Kette starten    /    Enter    ›"),66,717,642,81,start,"gold",27,null,"start")
	g.txt(g.loc("Nur Zahlen tippen    ·    K   Ziffernfeld    ·    F   Fokus"),67,808,705,52,21,g.MUTED,"strong")
	if not engine.profile.last.is_empty():
		g.btn(g.loc("Letzte Kette    ›"),1219,782,319,66,previous,"dark",23,null,"relay_last")
	g.btn(g.loc("Fokus    /    F") if not g.activities.flight.logic.profile.config.focus else g.loc("Himmel zeigen    /    F"),502,46,206,62,focus,"dark",20,null,"focus_view")

func previous():
	level=int(engine.profile.last.level)
	state="result"
	inspect=0
	display()

func back_lobby():
	level=int(engine.profile.get("level",g.activities.flight.logic.profile.config.level)) if engine.run.is_empty() else engine.run.level
	state="lobby"
	display()

func pause_view():
	var p=g.panel(360,168,880,559)
	var r=engine.run
	g.txt(g.loc("PAUSE"),42,19,776,97,76,g.SUN,"race",p)
	g.txt(g.loc("%d Treffer    /    %d Leben    /    Stufe %02d")%[r.hits,r.lives,engine.stage()],44,132,783,63,29,g.PAPER,"strong",p)
	g.btn(g.loc("Weiterfliegen     /     Esc"),44,226,792,81,resume,"gold",26,p,"resume")
	g.btn(g.loc("Speichern & Menü"),44,334,792,68,close,"ghost",23,p,"exit_run")
	g.btn(g.loc("Jetzt auswerten"),44,420,792,68,bank,"teal" if r.attempts>0 else "off",23,p,"finish_series")

func game_view():
	g.txt("RELAY",56,31,264,98,76,g.PAPER,"race")
	hud.stage=g.tag("",283,69,219,null,AQUA)
	g.box(1141,48,294,67,GLASS,g.CLEAR,4)
	hud.score=g.txt("",1155,47,257,66,43,g.PAPER,"race",null,2)
	var pause_button=g.btn("",1453,48,80,67,pause,"dark",22,null,"pause_run")
	g.glyph("pause",24,18,32,31,g.PAPER,pause_button)
	g.txt(g.loc("Reserve"),64,161,280,45,24,g.MUTED,"strong")
	hud.time=g.txt("",350,145,412,62,43,g.PAPER,"title",null,2)
	g.box(66,218,696,15,Color("25384d"),g.CLEAR,1)
	hud.bar=g.box(66,218,696,15,Color.WHITE,g.CLEAR,1)
	hud.pace=g.txt("",67,240,694,37,20,g.MUTED,"strong")
	var r=engine.run
	for j in Relay.LIVES:
		var c=g.ORANGE if j<r.lives else g.BORDER
		g.box(583+62*j,75,53,18,c,g.CLEAR,1)
	hud.title=g.tag("",67,290,766,null,AQUA)
	hud.formula=g.txt("",59,317,771,152,125,g.PAPER,"title")
	hud.formula.autowrap_mode=TextServer.AUTOWRAP_OFF
	g.txt("=",67,465,90,116,82,g.MUTED,"title")
	hud.number=g.txt("",161,455,612,126,97,g.SUN,"title")
	hud.links=[]
	for i in Relay.LENGTH:hud.links.append(g.box(67+i*175,633,164,9,Color.WHITE,g.CLEAR,1))
	hud.hits=g.txt("",66,655,465,67,28,g.PAPER,"strong")
	hud.refill=g.txt("",550,655,212,67,32,AQUA,"title",null,2)
	g.btn(g.loc("Ziffernfeld     /     K"),65,786,216,62,toggle_keys,"dark",21,null,"keypad")
	g.btn(g.loc("Fokus    /    F") if not g.activities.flight.logic.profile.config.focus else g.loc("Himmel zeigen    /    F"),293,786,219,62,focus,"dark",21,null,"focus_view")
	g.btn(g.loc("Prüfen    /    Enter"),524,786,239,62,submit,"glass",21,null,"submit")
	if keys_visible:
		var p=g.box(1001,202,441,509,GLASS,g.CLEAR,3)
		var values=["7","8","9","4","5","6","1","2","3","−","0","⌫"]
		for i in 12:
			g.btn(values[i],21+(i%3)*137,21+int(i/3)*99,125,88,write.bind(values[i]),"ghost",35,p,"digit"+str(i))
		g.btn(g.loc("Bestätigen"),21,417,399,72,submit,"gold",23,p,"send")
	elif not g.activities.flight.logic.profile.config.focus:
		var readout=g.box(977,783,475,65,GLASS,g.CLEAR,4)
		hud.power=g.txt("",22,0,237,64,23,g.PAPER,"strong",readout)
		hud.charge=g.txt("",255,0,196,64,25,AQUA,"title",readout,2)
	change_problem()

func change_problem():
	# Keep the current controls and 3D scene alive between answers.
	var r=engine.run
	var current=r.hits%Relay.LENGTH
	var double=r.q.steps.size()>1
	var title=g.loc("Doppelschritt    /    Nur das Endergebnis") if double else g.loc("Kette    /    Aufgabe %02d")%(r.hits+1)
	hud.title.text=title.to_upper()
	hud.title.add_theme_color_override("font_color",g.SUN if double else AQUA)
	hud.stage.text=(g.loc("Stufe %02d")%engine.stage()).to_upper()
	var label=Relay.expression(r.q)
	var width=g.face.title.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,125).x
	var size=clampi(floori(125.*728./maxf(1.,width)),54,125)
	while size>54 and g.face.title.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>734.:size-=2
	hud.formula.add_theme_font_size_override("font_size",size)
	hud.formula.text=label
	for i in Relay.LENGTH:
		hud.links[i].self_modulate=AQUA if i<current else (g.PAPER if i==current else Color("374659"))
	hud.hits.text=g.loc("%d Treffer    /    Serie ×%d")%[r.hits,r.combo]
	hud.refill.text=g.decimal("+%.1f s"%engine.refill())
	var mode="AUTO" if r.get("adaptive",false) else ("FIXED" if g.english else "FEST")
	hud.pace.text=mode+"    ·    MAX "+g.decimal("%.1f s"%engine.capacity())
	if r.get("adaptive",false):
		hud.pace.text+=("    ·    Refill    " if g.english else "    ·    Zeitbonus    ")+Relay.Pace.clock_label(g.english,engine.refill_step())
	if hud.has("power"):hud.power.text=g.loc("Ladung    %d / 4")%current
	refresh()

func refresh():
	if state!="solve":return
	var r=engine.run
	var color=g.RED if r.time<=2.4 else AQUA
	hud.score.text=g.loc("%05d PKT")%r.score
	hud.number.text="?" if r.draft=="" else r.draft.replace("-","−")
	hud.time.text=g.decimal("%.1f s"%r.time)
	hud.time.add_theme_color_override("font_color",color)
	hud.bar.size.x=696.*clampf(r.time/engine.capacity(),0.,1.)
	hud.bar.self_modulate=color
	if hud.has("charge"):
		if engine.elapsed<.75 and not r.tail.is_empty() and r.tail.back().ok:
			hud.charge.text=g.loc("+%d PKT")%r.tail.back().points
		else:hud.charge.text=(g.loc("Stufe %02d")%engine.stage()).to_upper()

func review(row,archive):
	var p=g.box(76,115,937,669,GLASS,g.CLEAR,3)
	g.box(0,0,937,8,g.RED,g.CLEAR,0,p)
	g.tag(g.loc("Kette    /    Aufgabe %02d")%row.position,49,33,803,p,AQUA)
	var title=g.loc("ZEIT VORBEI") if row.timeout else g.loc("KURZ NACHRECHNEN")
	g.txt(title,46,80,844,93,61,g.RED,"race",p)
	var answer=row.typed.replace("-","−") if row.typed!="" else "–"
	g.txt(Relay.expression(row.q)+"   =   "+Relay.n(row.q.value),49,180,839,79,51,g.PAPER,"title",p)
	g.txt(g.loc("Deine Eingabe    ")+answer,49,266,827,41,23,g.MUTED,"strong",p)
	g.line(50,324,832,p)
	var steps=Relay.workings(row.q)
	for j in steps.size():
		g.txt("%02d"%(j+1),52,343+69*j,59,63,27,AQUA,"strong",p)
		g.txt(steps[j],114,341+69*j,757,68,37,g.PAPER,"title",p)
	if archive:
		var total=engine.profile.last.mistakes.size()
		g.btn(g.loc("Zurück"),48,542,310,78,return_result,"ghost",24,p,"back")
		g.btn(g.loc("Nächster   ›")+"     "+str(inspect+1)+" / "+str(total),380,542,501,78,move_review.bind(1),"gold" if total>1 else "off",24,p,"next")
	else:
		var over=engine.run.lives==0
		var text=g.loc("Kein Leben übrig.") if over else g.loc("Noch %d Leben. Gleiche Startzahl, neue Aufgabe.")%engine.run.lives
		if not over and engine.run.get("adaptive",false):
			text+=("   ·   Full reserve   " if g.english else "   ·   Volle Reserve   ")+g.decimal("%.1f s"%engine.capacity())
		g.txt(text,50,478,837,53,22,g.MUTED,"body",p)
		g.btn(g.loc("Auswertung    /    Enter    ›") if over else g.loc("Weiter    /    Enter    ›"),49,551,834,72,after_miss,"gold",25,p,"next")

func move_review(dir):
	inspect=posmod(inspect+dir,engine.profile.last.mistakes.size())
	display()

func return_result():
	state="result"
	display()

func open_review():
	if engine.profile.last.mistakes.is_empty():return
	state="review"
	inspect=0
	display()

func scorecard():
	var r=engine.profile.last
	g.tag("RELAY     /     "+g.loc(Relay.CALC.LEVELS[int(r.level)]),66,74,696,null,AQUA)
	g.txt(g.loc("NEUER REKORD") if r.record else g.loc("KETTENENDE"),56,108,856,132,95,g.PAPER,"race")
	g.txt(g.loc("%d TREFFER")%r.hits,57,225,807,131,101,g.SUN,"race")
	var percent=roundi(r.hits*100./r.attempts)
	var med=g.decimal("%.2f s"%r.median) if r.median>=0. else "–"
	var rows=[[g.loc("Genauigkeit"),"%d / %d    ·    %d %%"%[r.hits,r.attempts,percent]],
		[g.loc("Beste Serie"),"×"+str(int(r.longest))],[g.loc("Median der letzten 101 Treffer"),med],[g.loc("Zeit vorbei"),str(int(r.timeouts))]]
	for j in rows.size():
		var y=376+j*56
		g.txt(rows[j][0],66,y,426,55,23,g.MUTED,"strong")
		g.txt(rows[j][1],490,y,285,55,30,g.PAPER,"title",null,2)
		g.line(66,y+54,712)
	if r.get("first_n",0)>0:
		var mode="AUTO" if r.adaptive else ("FIXED" if g.english else "FEST")
		var first=("First tries   %d/%d" if g.english else "Erstversuche   %d/%d")%[r.first_correct,r.first_n]
		g.txt(mode+"     ·     "+first,66,601,712,41,20,AQUA,"strong")
	g.btn(g.loc("Fehler ansehen    /    W"),66,646,714,69,open_review,"teal" if r.mistakes else "off",24,null,"relay_review")
	g.btn(g.loc("Zurück"),66,746,275,78,back_lobby,"ghost",24,null,"back")
	if engine.run.is_empty():g.btn(g.loc("Noch einmal   /   R"),360,746,420,78,start,"gold",25,null,"start")
	else:g.btn(g.loc("Weiter   ›"),360,746,420,78,back_lobby,"gold",25,null,"start")
	g.rim(g.txt(g.loc("%05d PKT")%r.score,1000,733,523,98,77,g.PAPER,"race",null,2),5)

func miss():
	state="feedback"
	g.play("think")
	g.save_game()
	display()

func write(ch):
	if state!="solve":return
	match engine.type_key(ch):
		"miss":miss()
		"hit":
			var charged=engine.run.hits%4==0
			g.play("full" if charged else "dash",-3.,1.+.09*(engine.run.hits%4))
			chime=-1
			g.delay_save()
			change_problem()
		"edit":
			g.play("hoover",-12.,1.4)
			g.delay_save()
			if hud.formula.text!=Relay.expression(engine.run.q):change_problem()
			else:refresh()

func submit():
	if state!="solve":return
	if not engine.submit():return
	if engine.run.phase=="feedback":miss()
	else:
		g.delay_save()
		change_problem()

func tick(dt):
	if state!="solve":return
	var t=minf(dt,.25)
	if engine.tick(t):
		miss()
		return
	var second=ceili(engine.run.time)
	if second<=2 and second!=chime:
		chime=second
		g.play("clock",-3.)
	save_age+=t
	if save_age>1.5 and engine.prior.is_empty():
		save_age=0.
		g.delay_save()
	refresh()

func handle(code):
	var enter=code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if code==KEY_ESCAPE:
		match state:
			"solve":pause()
			"pause":resume()
			"feedback","lobby":close()
			"result":back_lobby()
			"review":return_result()
		return true
	if code==KEY_F and state in ["solve","lobby"]:
		focus()
		return true
	match state:
		"lobby":
			if enter or code==KEY_C:start()
			elif code==KEY_A:toggle_pace()
			elif code==KEY_K:toggle_keys()
			else:return false
		"solve":
			if code>=KEY_0 and code<=KEY_9:write(str(code-KEY_0))
			elif code>=KEY_KP_0 and code<=KEY_KP_9:write(str(code-KEY_KP_0))
			elif code in [KEY_MINUS,KEY_KP_SUBTRACT]:write("-")
			elif code in [KEY_DELETE,KEY_BACKSPACE]:write("⌫")
			elif code==KEY_K:toggle_keys()
			elif code==KEY_P:pause()
			elif enter:submit()
			else:return false
		"pause":
			if enter or code==KEY_P:resume()
			else:return false
		"feedback":
			if enter:after_miss()
			else:return false
		"result":
			if code==KEY_W:open_review()
			elif (code==KEY_R or enter) and engine.run.is_empty():start()
			elif enter:back_lobby()
			else:return false
		"review":
			if code==KEY_W:return_result()
			elif code==KEY_LEFT:move_review(-1)
			elif enter or code==KEY_RIGHT:move_review(1)
			else:return false
	return true
