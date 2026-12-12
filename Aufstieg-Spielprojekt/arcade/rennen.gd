extends "res://arcade/flug.gd"

const Way=preload("res://arcade/rechenweg.gd")
const PANEL=Color("11141df7")
var hud={}
var showing_way=false
var example=preload("res://arcade/alltag.gd").new()
var reviewing_series=false
var timer_chime=-1
var pending=preload("res://tippen.gd").new()
var autosave=0.
var stats_page=0
var group_key=""
var list_offset=0

func setup(game):
	g=game
	logic.setup(g)

func open():
	showing_way=false
	reviewing_series=false
	menu="config"
	paused=false
	world=g.theatre
	world.enter("flug",self)
	display()

func display():
	g.page("run")
	hud={}
	g.gate_mix=menu!="play" or paused or logic.race.get("phase","")=="repair" or logic.race.get("warm",0)>0 or logic.race.has("practice")
	g.music_volume=-18. if g.gate_mix else -10.
	g.weather_volume=-60. if logic.profile.config.focus else (-51. if g.gate_mix else (-21. if logic.race.get("phase","")=="boost" else -35.))
	if showing_way:
		if example.problem.is_empty():
			var primary=g.loc("Nächster Ring    /    Enter    ›") if menu=="record" else next_label()
			Way.show(g,way_row(),hide_way,way_forward,primary,try_example)
		else:example.render(self)
		world.tick(.0)
		return
	match menu:
		"config":setup_view()
		"play":
			if paused:pause_view()
			else:race_view()
		"end":result()
		"series_result":series_result()
		"discard":reset_view()
		"record":review()
		"history":history()
	world.tick(.0)

func action(name):
	# A worked example already freezes the clock. Keep it open when
	# focus moves to a calculator or to notes on another monitor.
	if name=="pause" and showing_way:
		example.pending.cancel()
		return
	showing_way=false
	match name:
		"practice":
			if not logic.practice():return
			menu="play"
			paused=false
			g.update_music(true)
			g.play("launch")
		"stop_practice":
			if not logic.race.has("practice"):return
			logic.discard()
			paused=false
			g.sprint_music.stream_paused=false
			g.wind.stream_paused=false
			g.update_music(false)
			menu="end"
		"finish_series":
			if not logic.close_series():return
			paused=false
			g.sprint_music.stream_paused=false
			g.wind.stream_paused=false
			g.update_music(false)
			g.play("finish")
			menu="series_result"
		"start","series":
			if logic.race.is_empty():logic.start(false,name=="series")
			elif logic.race.phase=="solve" and str(logic.race.draft).is_valid_int() and int(logic.race.draft)==int(logic.race.q.value):
				# Saves from older versions could contain a complete answer
				# awaiting Enter. Use the existing time, exactly once.
				if pending.matches(logic.race.draft):logic.race.age=pending.at
				logic.check()
			pending.cancel()
			menu="play"
			paused=false
			g.update_music(true)
			g.play("launch")
		"continue":
			paused=false
			g.sprint_music.stream_paused=false
			g.wind.stream_paused=false
		"next":
			var count=logic.race.get("series",{}).get("blocks",0)
			logic.advance()
			if logic.race.get("series",{}).get("blocks",0)>count:g.play("full",-5.,1.16)
			if logic.race.is_empty():
				menu="end"
				g.play("finish")
				g.update_music(false)
				if g.moving:g.sparkle=1.65
		"skip":
			logic.skip_warm()
		"pause":
			if menu!="play" or paused:return
			paused=true
			g.sprint_music.stream_paused=true
			g.wind.stream_paused=true
			g.save_game()
		"config":
			g.sprint_music.stream_paused=false
			g.wind.stream_paused=false
			paused=false
			g.save_game()
			g.update_music(false)
			menu="config"
		"reset":
			pending.cancel()
			logic.discard()
			menu="config"
		"exit":
			g.go(g.mode_origin)
			return
		"history":
			menu=name
			stats_page=0
			list_offset=0
			group_key=Math.record_key(logic.profile.config)
		_:menu=name
	display()

func setting(k,v):
	logic.profile.config[k]=v
	g.save_game()
	display()

func view_button(x,y):
	var on=logic.profile.config.focus
	var b=g.btn(g.loc("Himmel zeigen    /    F") if on else g.loc("Fokus    /    F"),x,y,270,62,setting.bind("focus",not on),"teal" if on else "dark",21,null,"focus_view")
	b.tooltip_text=g.loc("Himmel und Flugbewegung ein- oder ausblenden")

func setup_view():
	var p=logic.profile
	var c=p.config
	var busy=not logic.race.is_empty()
	g.btn("‹   "+g.nav_title(g.mode_origin),50,39,216,62,action.bind("exit"),"dark",22,null,"back")
	g.language_button(278,39,164,62)
	view_button(454,39)
	var nameplate=g.box(49,135,675,220,PANEL,g.CLEAR,0)
	g.tag(g.loc("Mathematik    /    Kopfrechnen"),28,16,612,nameplate,g.SUN)
	g.txt(g.loc("RINGFLUG"),19,35,643,121,99,g.PAPER,"race",nameplate)
	var target=g.loc("Rechne schneller als Fuchs. Hol dir acht von zehn Ringen.")
	if c.timer==0:target=g.loc("Ziel    /    Zehn Aufgaben im eigenen Tempo.")
	if c.timer==Math.MINUTE:target=g.loc("Hol dir acht von zehn Ringen in höchstens 60 s Rechenzeit.")
	var best=p.best.get(Math.record_key(c),{})
	if not best.is_empty() and not busy and c.timer>0:
		var hits=int(best.correct)
		target=g.loc("Bestwert   %d/10     ·     Nächstes Ziel   %d/10")%[hits,maxi(8,hits+1)] if hits<10 else g.loc("Ziel   10/10 halten und den Median von ")+seconds(best.median)+g.loc(" schlagen.")
	elif busy:target=g.loc("Setze deinen Flug an der gespeicherten Stelle fort.")
	g.txt(target,28,150,625,61,24,g.PAPER,"strong",nameplate)
	var options=g.box(756,38,790,819,PANEL,g.CLEAR,1)
	g.box(0,0,9,819,g.SUN,g.CLEAR,0,options)
	if busy:
		var r=logic.race
		g.txt(g.loc("NACHTRAINING") if r.has("practice") else (g.loc("DAUERFLUG") if r.has("series") else g.loc("FLUG GESPEICHERT")),44,32,710,90,62,g.SUN,"race",options)
		g.txt(g.loc(Math.TRACKS[r.track])+"   /   "+g.loc(Math.LEVELS[r.level])+"   /   "+g.loc(Math.MODES[r.timer]),44,135,700,59,28,g.PAPER,"strong",options)
		g.txt((g.loc("%d Ringe zum Nachrechnen.")%r.practice.size()) if r.has("practice") else (g.loc("%d Ringe    /    %d richtig")%[r.series.n,r.series.hits] if r.has("series") else g.loc("%d von 10 Ringen entschieden.")%r.log.size()),45,224,688,66,33,g.PAPER,"title",options)
		g.txt(g.loc("Gleicher Rechenweg, neue Zahlen. Übe ohne Uhr. Das ursprüngliche Ergebnis bleibt erhalten.") if r.has("practice") else g.loc("Deine Eingabe, die bisherige Zeit und deine Punkte bleiben erhalten."),45,314,680,119,25,g.MUTED,"body",options)
		if r.has("practice"):g.btn(g.loc("Zurück zum Ergebnis"),43,588,704,67,action.bind("stop_practice"),"ghost",23,options,"reset")
		else:g.btn(g.loc("Neue Runde einrichten"),43,588,704,67,action.bind("discard"),"ghost",23,options,"reset")
	else:
		g.txt(g.loc("WAS TRAINIERST DU?"),37,14,700,76,51,g.PAPER,"race",options)
		for i in Math.TRACKS.size():
			g.btn(g.loc(Math.TRACKS[i]),42+int(i%2)*360,105+int(i/2)*63,347,55,setting.bind("track",i),"gold" if c.track==i else "ghost",22,options,"topic"+str(i))
		for j in 2:
			var key=["level","timer"][j]
			var values=[Math.LEVELS,Math.MODES][j]
			g.tag(g.loc("Schwierigkeit") if j==0 else g.loc("Zeitdruck"),42,363+106*j,697,options,g.MUTED)
			var slot=720./values.size()
			for i in values.size():
				g.btn(g.loc(values[i]),42+slot*i,400+106*j,slot-12,55,setting.bind(key,i),"gold" if c[key]==i else "ghost",22,options,key+str(i))
		var note=g.loc("Du gibst das Tempo vor. Miss deine Zeit ohne Countdown.")
		var factor=float(p.factor.get(Math.record_key(c),1.)) if c.timer==1 else .66
		if c.timer==Math.MINUTE:
			note=g.loc("6 s pro Ring. Nur Treffer sparen Restzeit. Bis zu 6 s davon kannst du pro Ring zusätzlich nutzen.")
		elif c.timer!=0:
			var low=Math.time_budget(c.track if c.track>0 else 1,c.level,factor)
			var high=Math.time_budget(c.track if c.track>0 else 7,c.level,factor)
			var duration=Math.number(low)+("–"+Math.number(high) if low!=high else "")
			if g.english:duration=duration.replace(",",".")
			note=duration+g.loc(" s pro Ring. ")+(g.loc("Passt sich nach der Runde an.") if c.timer==1 else g.loc("Kürzere, feste Zeiten."))
		g.txt(note,43,564,712,58,22,g.PAPER,"body",options)
		g.btn(g.loc("Aufwärmen   ·   ")+(g.loc("Ein") if c.warm else g.loc("Aus")),42,635,347,55,setting.bind("warm",not c.warm),("teal" if c.warm else "ghost") if c.timer>0 else "off",21,options,"warm")
		g.btn(g.loc("Ziffernfeld   ·   ")+(g.loc("Ein") if c.keys else g.loc("Aus")),402,635,347,55,setting.bind("keys",not c.keys),"teal" if c.keys else "ghost",21,options,"keys")
	g.btn(g.loc("Weiterfliegen   ›") if busy else g.loc("10 Ringe starten   ›"),42,714,707 if busy else 367,78,action.bind("start"),"gold",26,options,"start")
	if not busy:
		var long_button=g.btn(g.loc("Dauerflug    /    I"),422,714,327,78,action.bind("series"),"teal",24,options,"series")
		long_button.tooltip_text=g.loc("Immer neue Ringe. Esc zum Speichern oder Auswerten.")
	if not p.last_series.is_empty() and not busy:
		g.btn(g.loc("Letzter Dauerflug   ›"),49,379,322,61,action.bind("series_result"),"dark",22,null,"series_last")
	var bottom=g.box(49,540,675,317,PANEL,g.CLEAR,1)
	g.txt(g.loc("Richtige Zahlen zählen automatisch."),29,16,622,63,29,g.PAPER,"strong",bottom)
	var guide=g.loc("Jede richtige Zahl zählt 1 000 Punkte. Schnelle Antworten bringen bis zu 60 extra. W erklärt dir Fehler Schritt für Schritt.")
	if c.timer==0:guide=g.loc("W zeigt dir die Lösung mit Bild und Rechenweg. Im Dauerflug rechnest du bis zur Pause. Mit Esc kannst du auswerten.")
	elif c.warm:guide=g.loc("Starte mit zwei richtigen Antworten ohne Zeitlimit. Dann beginnt das Rennen. Pro Treffer gibt es 1 000 Punkte, für Tempo bis zu 60 extra.")
	if c.timer==Math.MINUTE and not busy:
		guide=(g.loc("Zwei Treffer zum Aufwärmen. ") if c.warm else "")+g.loc("Du hast eine Minute für zehn Rechnungen. Bei Erklärungen und in Pausen steht die Uhr.")
	if logic.race.has("series"):guide=g.loc("Übe, solange du magst. Esc pausiert den Flug. W erklärt dir jeden Fehler. Die letzten zehn Ringe findest du in der Auswertung.")
	g.txt(guide,30,81,616,115,23,g.MUTED,"body",bottom)
	g.btn(g.loc("Werkstatt   ›"),29,220,272,63,g.go.bind("blitz"),"ghost",21,bottom,"workshop")
	g.btn(g.loc("Meine Zeiten   ›"),318,220,326,63,action.bind("history"),"ghost" if p.rounds>0 else "off",21,bottom,"history")

func reset_view():
	var p=g.panel(378,259,844,386)
	g.txt(g.loc("FLUG ABBRECHEN?"),35,20,775,78,55,g.PAPER,"race",p)
	g.txt(g.loc("Der aktuelle Flug zählt dann nicht für deine Bestzeit. Bisherige Übungseinträge bleiben erhalten."),37,122,760,111,25,g.MUTED,"body",p)
	g.btn(g.loc("Zurück"),35,273,331,67,action.bind("config"),"ghost",23,p,"cancel")
	g.btn(g.loc("Flug abbrechen"),386,273,421,67,action.bind("reset"),"gold",23,p,"confirm")

func pause_view():
	g.box(0,0,1600,900,Color("08091982"),g.CLEAR,0)
	var p=g.panel(410,178,780,548)
	g.txt(g.loc("PAUSE"),38,29,701,98,78,g.SUN,"race",p)
	var series=logic.race.get("series",{})
	var caption=g.loc("Der Countdown steht. Du kannst im Menü jederzeit zu deinem Flug zurückkehren.")
	if not series.is_empty():caption=g.loc("Dauerflug    /    %d Ringe    /    %d richtig. Auswerten beendet den Lauf. Die offene Eingabe zählt nicht.")%[series.n,series.hits]
	g.txt(caption,39,146,682,86,24,g.PAPER,"body",p)
	g.btn(g.loc("Ziffernfeld    /    ")+(g.loc("Ein") if logic.profile.config.keys else g.loc("Aus")),40,257,696,67,setting.bind("keys",not logic.profile.config.keys),"ghost",23,p,"keys")
	g.btn(g.loc("Weiterfliegen     /     Esc"),40,355,696,71,action.bind("continue"),"gold",24,p,"resume")
	if logic.race.has("practice"):g.btn(g.loc("Nachtraining beenden"),40,442,696,65,action.bind("stop_practice"),"ghost",23,p,"exit_run")
	elif not series.is_empty() and series.n>0:
		g.btn(g.loc("Speichern & Menü"),40,442,336,65,action.bind("config"),"ghost",22,p,"exit_run")
		g.btn(g.loc("Jetzt auswerten"),390,442,346,65,action.bind("finish_series"),"teal",22,p,"finish_series")
	else:g.btn(g.loc("Flug speichern und zum Menü"),40,442,696,65,action.bind("config"),"ghost",23,p,"exit_run")

func race_view():
	var r=logic.race
	var practice=r.has("practice")
	var warm=r.warm>0 or (r.phase in ["boost","repair"] and r.was_warm)
	var p=g.box(36,34,355,92,g.CLEAR,g.CLEAR,0)
	g.box(0,0,9,92,g.SUN,g.CLEAR,0,p)
	var race_label=g.loc("Ringflug    /    ")+(g.loc("Nachtraining") if practice else (g.loc("Training") if warm else g.loc(Math.MODES[r.timer])))
	if r.has("series") and not warm:race_label=g.loc("Dauerflug    /    Ring %02d")%(r.series.n+int(r.phase in ["solve","count"]))
	g.tag(race_label,28,7,310,p,g.SUN)
	g.txt(g.loc(Math.TRACKS[r.q.type]),27,34,310,52,32,g.PAPER,"title",p)
	var info=g.box(487,34,623,78,g.CLEAR,g.CLEAR,0)
	var steps=int(r.get("size_at_start",10))
	var space=580./float(steps)
	for i in steps:
		var col=g.BORDER
		if i<r.log.size():col=g.SUN if r.log[i].ok else g.RED
		elif i==r.log.size() and not warm:col=g.PAPER
		g.box(22+space*i,15,space-7.,10,col,g.CLEAR,0,info)
	var own=0
	for entry in r.log:
		if entry.ok:own+=1
	var title=g.loc("DU   %02d         /         %02d   FUCHS")%[own,r.log.size()-own]
	if practice:title=g.loc("NEUE ZAHLEN    /    %d VON %d GELÖST")%[own,steps]
	elif warm:title=g.loc("AUFWÄRMEN     /     NOCH %d RICHTIG")%r.warm
	elif r.timer==0:title=g.loc("%02d / 10     •     %02d RICHTIG")%[r.log.size(),own]
	if r.has("series") and not warm:title=g.loc("%d / %d RICHTIG    /    RUNDE %02d")%[r.series.hits,r.series.n,r.series.blocks+1]
	if not warm and r.timer==Math.MINUTE:
		hud.total_time=g.txt("",20,29,572,40,22,g.PAPER,"strong",info,1)
		hud.own=own
	else:g.txt(title,19,30,576,38,21,g.PAPER,"strong",info,1)
	var score=g.txt(g.loc("OHNE UHR") if practice else g.loc("%05d PKT")%r.score,1152,28,291,70,51,g.PAPER,"race",null,2)
	g.rim(score,3)
	if r.streak>=2:g.rim(g.txt(g.loc("SERIE   ×%d")%r.streak,1133,87,312,51,32,g.SUN,"race",null,2),3)
	var pause=g.btn("",1493,34,67,61,action.bind("pause"),"dark",22,null,"pause_run")
	g.glyph("pause",18,16,30,30,g.PAPER,pause)
	match r.phase:
		"count":
			lens(false)
			var count=g.box(530,244,540,315,g.CLEAR,g.CLEAR,1)
			g.tag(g.loc("Dauerflug    /    ")+g.loc(Math.MODES[r.timer]) if r.has("series") else (g.loc("10 Ringe    /    60 s aktiv") if r.timer==Math.MINUTE else g.loc("Acht Ringe zum Sieg")),18,27,493,count,g.SUN).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			hud.start=g.txt("3",0,46,540,159,151,g.PAPER,"race",count,1)
			g.txt(g.loc("Richtig getippt? Automatisch weiter."),20,216,500,49,26,g.PAPER,"strong",count,1)
			g.txt(g.loc("Leertaste für Sofortstart"),20,265,500,39,19,g.MUTED,"body",count,1)
		"solve":problem(r)
		"boost":
			var b=g.box(480,310,640,153,g.SUN,g.CLEAR,0)
			g.txt(g.loc("RICHTIG") if warm or practice else g.loc("+%d PKT")%int(r.last.points),20,2,602,82,60,g.INK,"race",b,1)
			g.txt(Way.formula(r.last,g.lang)+"    ›    "+str(int(r.last.value)),17,84,603,51,31,g.INK,"strong",b,1)
			if r.timer==Math.MINUTE and not warm and r.log.size()<10 and r.bank>0.:
				var credit=g.box(539,474,522,62,PANEL,g.CLEAR,0)
				g.txt(g.loc("Nächster Ring    +")+seconds(minf(Math.SHARE,r.bank)),12,0,498,61,27,g.GREEN,"strong",credit,1)
		"repair":correction(r)
	refresh()

func lens(active):
	var plate=Control.new()
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.place(plate,0,0,1600,900)
	plate.draw.connect(draw_lens.bind(plate,active))
	hud.glass=plate

func draw_lens(plate,active):
	var r=logic.race
	if r.is_empty() or menu!="play" or paused:return
	var focus=logic.profile.config.focus
	var shade=Color("0a192bea") if not focus else Color("111622")
	plate.draw_circle(CENTER,RADIUS,shade,true,-1.,true)
	if active and r.limit>0.:
		var ratio=clampf(1.-r.age/r.limit,0.,1.)
		var color=g.RED if r.limit-r.age<=minf(2.4,r.limit*.37) else g.SUN
		plate.draw_arc(CENTER,RADIUS-4.,-PI/2.,PI*1.5,220,Color("58616b"),7.,true)
		if ratio>0.:plate.draw_arc(CENTER,RADIUS-4.,-PI/2.,-PI/2.+ratio*TAU,220,color,7.,true)

func problem(r):
	lens(true)
	g.txt(Way.prompt(r.q,g.lang).to_upper(),593,205,414,51,25,g.SUN,"strong",null,1)
	var size=108
	var expression=Way.formula(r.q,g.lang)
	while size>40 and g.face.title.get_string_size(expression,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>463.:size-=2
	var formula=g.txt(expression,562,253,476,136,size,g.PAPER,"title",null,1)
	formula.autowrap_mode=TextServer.AUTOWRAP_OFF
	hud.formula=formula
	hud.input=g.txt("",601,386,398,99,70,g.SUN,"title",null,1)
	g.box(663,483,274,2,Color("8597a8"),g.CLEAR,1)
	g.btn(g.loc("Prüfen    /    Enter"),660,511,280,72,submit,"gold",24,null,"submit")
	if r.limit>0.:
		hud.time=g.txt("",612,592,376,59,35,g.PAPER,"title",null,1)
		if r.timer==Math.MINUTE and r.limit>Math.SHARE:
			g.txt(g.loc("inkl. ")+seconds(r.limit-Math.SHARE)+" extra",662,646,276,37,19,g.MUTED,"strong",null,1)
	else:
		g.btn(g.loc("Lösung zeigen   /   W"),660,605,280,55,reveal,"ghost",20,null,"show")
	var hint=g.box(514,790,572,62,Color("12202edb"),g.CLEAR,2)
	g.txt(g.loc("Automatisch weiter    /    Rücktaste korrigiert"),9,0,554,60,21,g.PAPER,"strong",hint,1)
	view_button(1263,790)
	if r.has("practice"):
		g.btn(g.loc("Zurück zum Ergebnis"),36,147,355,63,action.bind("stop_practice"),"dark",21,null,"stop_practice")
		var label_box=g.box(36,222,355,126,PANEL,g.CLEAR,0)
		g.txt(g.loc("Fehler aus Ring %02d. Übe den gleichen Rechenweg mit neuen Zahlen.")%(int(r.practice.front())+1),22,9,306,106,22,g.PAPER,"strong",label_box)
	elif r.warm>0:g.btn(g.loc("Direkt ins Rennen  ›"),36,147,355,63,action.bind("skip"),"dark",21,null,"skip")
	g.btn(g.loc("Ziffernfeld     /     K"),37,790,290,61,setting.bind("keys",not logic.profile.config.keys),"dark",20,null,"keypad")
	if logic.profile.config.keys:
		var b=g.box(1199,318,360,447,PANEL,g.CLEAR,0)
		var values=["7","8","9","4","5","6","1","2","3","−","0","⌫"]
		for i in 12:
			g.btn(values[i],16+(i%3)*112,16+int(i/3)*86,103,77,write.bind(values[i]),"ghost",32,b,"digit"+str(i))
		g.btn(g.loc("Bestätigen"),16,361,327,68,submit,"gold",24,b,"send")

func correction(r):
	var row=r.last
	var p=g.box(283,166,1034,557,PANEL,g.CLEAR,1)
	g.box(0,0,1034,8,g.RED,g.CLEAR,0,p)
	var title=g.loc("ZEIT VORBEI") if row.timeout else (g.loc("RECHENWEG") if row.given else g.loc("KURZ NACHRECHNEN"))
	g.txt(title,39,25,951,83,56,g.RED,"race",p)
	g.txt(Way.prompt(row,g.lang)+"    /    "+Way.formula(row,g.lang),39,111,957,77,37,g.PAPER,"strong",p)
	var note=g.loc("Deine Zahl   ")+row.typed.replace("-","−") if row.typed!="" else g.loc("Keine Zahl eingegeben")
	if row.timeout and row.typed!="":note=g.loc("Deine Eingabe    ")+row.typed
	g.txt(g.loc("Richtig    ")+str(int(row.value)).replace("-","−"),40,197,440,59,39,g.SUN,"title",p)
	g.txt(note,450,201,540,54,24,g.MUTED,"body",p,2)
	g.line(40,273,951,p)
	g.txt(Way.quick(row,g.lang),40,287,956,122,27,g.PAPER,"body",p)
	g.btn(g.loc("Warum?     /     W"),38,441,328,76,show_way,"teal",24,p,"why")
	g.btn(next_label(),385,441,607,76,action.bind("next"),"gold",24,p,"next")

func next_label():
	var r=logic.race
	if r.has("practice"):return g.loc("Neu versuchen    /    Enter    ›")
	if r.has("series"):return g.loc("Weiterfliegen    /    Enter    ›")
	return g.loc("Auswertung    /    Enter    ›") if r.log.size()==10 else g.loc("Weiterfliegen    /    Enter    ›")

func way_row():
	return review_rows()[stats_page] if menu=="record" else logic.race.last

func way_forward():
	example.close()
	if menu=="record":inspect_problem((stats_page+1)%review_rows().size())
	else:action("next")

func try_example():
	example.open(way_row(),g.lang)
	display()

func back_to_way():
	example.close()
	display()

func show_way():
	if menu!="record" and (menu!="play" or logic.race.get("phase","")!="repair"):return
	example.close()
	showing_way=true
	display()

func hide_way():
	showing_way=false
	display()

func refresh():
	var r=logic.race
	if menu!="play" or paused or r.is_empty():return
	if hud.has("total_time"):
		var active=r.used+(r.age if r.phase=="solve" else 0.)
		hud.total_time.text=g.decimal((g.loc("DU   %02d    /    %02d   FUCHS          %.1f / 60 s aktiv")%[hud.own,r.log.size()-hud.own,active]))
		if r.has("series"):hud.total_time.text=g.decimal((g.loc("%d / %d RICHTIG      /      %.1f / 60 s aktiv")%[r.series.hits,r.series.n,active]))
	if r.phase=="count":
		if hud.has("start"):hud.start.text=str(maxi(1,3-int(r.phase_time/.62)))
	if r.phase!="solve" or not hud.has("input"):return
	hud.input.text="?" if r.draft=="" else r.draft.replace("-","−")
	if hud.has("time"):
		var left=maxf(0.,r.limit-r.age)
		hud.time.text=g.decimal(("%.1f s"%left))
		hud.glass.queue_redraw()
		var warning=left<=minf(2.4,r.limit*.37)
		hud.time.add_theme_color_override("font_color",g.RED if warning else g.PAPER)

func write(character):
	var r=logic.race
	if menu!="play" or paused or r.phase!="solve":return
	var before=r.draft
	if character=="⌫":r.draft=r.draft.left(maxi(0,r.draft.length()-1))
	elif character in ["-","−"]:
		r.draft=r.draft.trim_prefix("-") if r.draft.begins_with("-") else "-"+r.draft
	elif r.draft.length()<7:r.draft+=character
	if before==r.draft:return
	pending.arm(r.draft,str(r.draft).is_valid_int() and int(r.draft)==int(r.q.value),r.age)
	g.play("hoover",-12.,1.5)
	g.delay_save()
	refresh()

func submit(expired=false,show=false):
	if menu!="play" or paused:return
	var r=logic.race
	var lead=0.
	if not expired and not show and r.phase=="solve" and pending.matches(r.draft):
		# Count the delay as part of the flight through the ring, never
		# as solving time. The next question still arrives at the same pace.
		lead=clampf(r.age-pending.at,0.,pending.FAST)
		r.age=pending.at
	pending.cancel()
	if not logic.check(expired,show):
		if hud.has("input"):g.play("move",-4.)
		return
	if r.phase=="boost":r.phase_time=lead
	g.play("dash" if logic.race.last.ok else "think",-3.)
	display()

func reveal():
	submit(false,true)
	show_way()

func tick(dt):
	if showing_way:
		if not example.problem.is_empty():example.tick(self,dt)
		return
	if menu!="play" or paused:return
	var r=logic.race
	var t=minf(dt,.25)
	r.phase_time+=t
	match r.phase:
		"count":
			if r.phase_time>=1.86:
				logic.start_clock()
				g.play("launch")
				display()
			else:
				var count=int(r.phase_time/.62)
				if timer_chime!=count:
					timer_chime=count
					g.play("cell",-3.,1.+.22*count)
		"solve":
			r.age+=t
			if pending.at>=0. and pending.ready(r.draft,t,r.limit>0. and r.age+.00001>=r.limit):
				submit()
				return
			if r.limit>0.:
				var left=r.limit-r.age
				if left<=.00001:
					r.age=r.limit
					submit(true)
					return
				var chime=ceili(left)
				if chime<=2 and chime!=timer_chime:
					g.play("clock",-3.,1. if chime==2 else 1.23)
					timer_chime=chime
				if chime>2:timer_chime=4
			autosave+=t
			if autosave>1.5:
				autosave=0.
				g.save_game()
		"boost":
			if r.phase_time>=SWOOP:action("next")
	refresh()

func handle(code):
	var enter=code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if showing_way:
		if not example.problem.is_empty():return example.handle(self,code)
		if code in [KEY_W,KEY_ESCAPE]:hide_way()
		elif code==KEY_A:try_example()
		elif enter:way_forward()
		else:return false
		return true
	if code==KEY_I and menu=="config" and logic.race.is_empty():
		action("series")
		return true
	if code==KEY_W and not paused:
		if menu=="record" or (menu=="play" and logic.race.phase=="repair"):show_way()
		elif menu=="play" and logic.race.phase=="solve" and logic.race.limit==0.:reveal()
		else:return false
		return true
	if code==KEY_F and menu in ["config","play"]:
		setting("focus",not logic.profile.config.focus)
		return true
	if code==KEY_ESCAPE or (code==KEY_P and menu=="play"):
		match menu:
			"play":action("continue" if paused else "pause")
			"config":action("exit")
			"record":action("series_result" if reviewing_series else "end")
			_:action("config")
		return true
	if menu=="config" or menu=="end":
		if enter and not is_instance_valid(g.get_viewport().gui_get_focus_owner()):
			action("start")
			return true
		return false
	if menu!="play" or paused:return false
	var r=logic.race
	match r.phase:
		"count":
			if enter:
				logic.start_clock()
				g.play("launch")
				display()
		"solve":
			if code>=KEY_0 and code<=KEY_9:write(str(code-KEY_0))
			elif code>=KEY_KP_0 and code<=KEY_KP_9:write(str(code-KEY_KP_0))
			elif code in [KEY_MINUS,KEY_KP_SUBTRACT]:write("-")
			elif code in [KEY_BACKSPACE,KEY_DELETE]:write("⌫")
			elif code in [KEY_ENTER,KEY_KP_ENTER]:submit()
			elif code==KEY_K:setting("keys",not logic.profile.config.keys)
			else:return false
		"repair":
			if enter:action("next")
		_:return false
	return true

func seconds(v):
	return g.decimal("%.2f s"%v) if v>=0. else "–"

func result():
	var r=logic.profile.last
	var p=g.box(94,57,1412,792,PANEL,g.CLEAR,0)
	g.tag(g.loc("Ringflug    /    ")+g.loc(Math.TRACKS[int(r.track)])+"    /    "+g.loc(Math.LEVELS[int(r.level)])+"    /    "+g.loc(Math.MODES[int(r.timer)]),43,28,1098,p,g.SUN)
	var title=g.loc("RENNEN GEWONNEN") if r.won and r.timer>0 else g.loc("FLUG BEENDET")
	if int(r.correct)==10 and r.timer>0:title=g.loc("PERFEKTER FLUG")
	g.txt(title,37,67,1031,106,82,g.PAPER,"race",p)
	g.txt(g.loc("%05d PKT")%int(r.score),998,61,367,101,60,g.SUN,"race",p,2)
	var items=[[g.loc("Treffer"),str(int(r.correct))+" / 10"],[g.loc("Fehler"),str(int(r.misses))],[g.loc("Zeit abgelaufen") if r.timer>0 else g.loc("Lösung gezeigt"),str(int(r.timeouts+r.shown))],[g.loc("Median richtig"),seconds(r.median)]]
	for i in 4:
		var b=g.box(41+i*337,193,319,141,Color("282d37"),g.CLEAR,1,p)
		g.txt(items[i][0],18,9,287,42,22,g.MUTED,"strong",b)
		g.txt(items[i][1],17,45,282,81,57,g.SUN if i==0 else g.PAPER,"race",b)
	var desc=g.loc("Der Median ist die mittlere Zeit deiner richtigen Antworten. Bei Rekorden zählt zuerst die Trefferzahl.")
	if r.new:desc=g.loc("Persönlicher Rekord in diesem Modus. Die Trefferzahl entscheidet zuerst, dann die mittlere Zeit (Median).")
	if not r.previous.is_empty() and r.correct>0:
		var old=r.previous
		desc=(g.loc("Neuer Rekord!    ") if r.new else "")+g.loc("Bisheriger Rekord    %d / 10    ·    Median    %s")%[old.correct,seconds(old.median)]
		if r.correct==old.correct and absf(r.median-old.median)>=.01:
			desc+=g.loc("    /    Heute ")+seconds(absf(r.median-old.median))+(g.loc(" schneller.") if r.median<old.median else g.loc(" langsamer."))
	if r.correct==0:desc=g.loc("Probier eine Runde ohne Uhr und schau dir die Rechenwege in Ruhe an.")
	g.txt(desc,44,345,918,83,22,g.PAPER,"body",p)
	var rate=g.decimal(("%.1f"%float(r.get("rate",0.))))
	var pace_text=rate+g.loc(" richtig / aktive Min.")
	if int(r.timer)==Math.MINUTE:pace_text=seconds(r.seconds)+g.loc(" / 60 s aktiv\n")+pace_text
	g.txt(pace_text,967,345,398,82,26,g.GREEN,"strong",p,2)
	for i in 10:
		var item=r.log[i]
		var b=g.btn("",41+i*135,447,121,99,inspect_problem.bind(i),"teal" if item.ok else "bad",20,p,"round"+str(i))
		g.txt("%02d"%(i+1),2,7,116,41,33,g.PAPER,"title",b,1)
		g.txt(seconds(item.seconds) if not item.timeout else g.loc("Zeit"),1,54,118,32,18,g.PAPER,"strong",b,1)
	var line=g.loc("Wähle einen Ring für den Rechenweg.")
	if not r.get("corrected",[]).is_empty():line=g.loc("Nachtraining   %d von %d Fehlern mit neuen Zahlen gelöst.")%[r.corrected.size(),10-int(r.correct)]
	if r.next_factor>r.factor:line+=g.loc(" Beim nächsten Rennen hast du etwas mehr Zeit.")
	if r.next_factor<r.factor:line+=g.loc(" Im nächsten Rennen wird die Zeit etwas kürzer.")
	g.txt(line,43,563,1316,68,22,g.MUTED,"body",p)
	g.btn(g.nav_title(g.mode_origin),41,678,257,72,action.bind("exit"),"ghost",23,p,"back")
	g.btn(g.loc("Anpassen"),314,678,239,72,action.bind("config"),"ghost",23,p,"config")
	g.btn(g.loc("Meine Zeiten"),569,678,275,72,action.bind("history"),"ghost",23,p,"history")
	var pending=logic.pending().size()
	if pending>0:
		g.btn(g.loc("Fehler üben   ·   ")+str(pending),862,678,238,72,action.bind("practice"),"teal",22,p,"practice")
		g.btn(g.loc("Noch einmal   ›"),1117,678,253,72,action.bind("start"),"gold",24,p,"again")
	else:g.btn(g.loc("Noch einmal   ›"),863,678,507,72,action.bind("start"),"gold",27,p,"again")

func review_rows():
	return logic.profile.last_series.tail if reviewing_series else logic.profile.last.log

func inspect_problem(index):
	if menu!="record":reviewing_series=menu=="series_result"
	showing_way=false
	stats_page=index
	menu="record"
	display()

func review():
	var items=review_rows()
	var v=items[stats_page]
	var n=int(logic.profile.last_series.n)-items.size() if reviewing_series else 0
	var p=g.panel(240,152,1120,596)
	g.tag("Ring %02d    /    "%(n+stats_page+1)+g.loc(Math.TRACKS[int(v.type)])+"    /    "+seconds(v.seconds),41,30,1021,p)
	g.txt(Way.prompt(v,g.lang)+"    /    "+Way.formula(v,g.lang),40,78,1040,108,49,g.PAPER,"title",p)
	g.txt(g.loc("Lösung    ")+str(int(v.value)),40,197,494,55,33,g.SUN,"strong",p)
	var request=g.loc("Zeit abgelaufen") if v.timeout else (g.loc("Rechenweg gezeigt") if v.given else g.loc("Deine Zahl    ")+v.typed)
	g.txt(request,530,197,546,55,27,g.GREEN if v.ok else g.RED,"strong",p,2)
	g.line(40,281,1033,p)
	g.txt(Way.quick(v,g.lang),40,302,1036,136,28,g.PAPER,"body",p)
	g.btn(g.loc("Zurück"),40,482,192,68,action.bind("series_result" if reviewing_series else "end"),"ghost",23,p,"back")
	g.btn(g.loc("Warum?    /    W"),245,482,272,68,show_way,"teal",23,p,"why")
	g.btn(g.loc("‹   Vorheriger"),530,482,259,68,inspect_problem.bind(posmod(stats_page-1,items.size())),"ghost",23,p,"prev")
	g.btn(g.loc("Nächster   ›"),802,482,274,68,inspect_problem.bind((stats_page+1)%items.size()),"gold",23,p,"next")

## Always compare the same topic, level and clock. The chart shows real
## attempts only. Reducing the number of hits never yields a "faster" callout.
func compare_group(key,scroll):
	group_key=key
	list_offset=scroll.scroll_vertical
	display()

func race_again(reference):
	if not logic.race.is_empty():return
	for k in ["track","level","timer"]:logic.profile.config[k]=int(reference[k])
	action("config")

func comparable():
	var h=logic.profile.history
	var results=h.filter(func(r):return Math.record_key(r)==group_key)
	if results.is_empty() and not h.is_empty():
		group_key=Math.record_key(h.back())
		results=h.filter(func(r):return Math.record_key(r)==group_key)
	return results.slice(maxi(0,results.size()-6))

func comparison_note(results):
	if results.is_empty():return ""
	var latest=results.back()
	if results.size()==1:return g.loc("Fliege noch einmal mit diesen Einstellungen für deinen ersten Vergleich.")
	var prior=results[-2]
	var change=int(latest.correct)-int(prior.correct)
	if change!=0 and g.english:
		var count="%d %s %s"%[absi(change),"more" if change>0 else "fewer","hit" if absi(change)==1 else "hits"]
		return count+g.loc(" als im vorigen Flug mit diesen Einstellungen.")
	if change!=0:return g.loc("%d Treffer ")%absi(change)+("mehr" if change>0 else "weniger")+g.loc(" als im vorigen Flug mit diesen Einstellungen.")
	if latest.correct==0:return g.loc("Noch keine Treffer. Übe den Rechenweg zuerst ohne Uhr.")
	var saved=float(prior.median)-float(latest.median)
	if absf(saved)<.01:return g.loc("Gleich viele Treffer, praktisch die gleiche mittlere Zeit.")
	return g.loc("%d Treffer wie zuvor. Im Median ")%latest.correct+seconds(absf(saved))+(g.loc(" schneller.") if saved>0 else g.loc(" langsamer."))

func history():
	var p=g.panel(95,54,1412,791)
	g.txt(g.loc("MEINE ZEITEN"),41,19,676,95,71,g.SUN,"race",p)
	if logic.race.is_empty() and not logic.profile.last.is_empty():g.btn(g.loc("Letzter Flug   ›"),762,34,286,68,action.bind("end"),"ghost",22,p,"last")
	g.btn(g.loc("‹   Ringflug"),1068,34,296,68,action.bind("config"),"ghost",23,p,"back")
	var h=logic.profile.history
	var same=comparable()
	if same.is_empty():return
	var latest=same.back()
	var track=g.loc(Math.TRACKS[int(latest.track)])
	var level=g.loc(Math.LEVELS[int(latest.level)])
	var mode=g.loc(Math.MODES[int(latest.timer)])
	var board=g.box(42,128,1326,239,Color("202733"),g.CLEAR,0,p)
	g.tag(track+"    /    "+level+"    /    "+mode,23,17,505,board,g.SUN)
	g.txt(comparison_note(same),22,51,491,93,26,g.PAPER,"strong",board)
	if logic.race.is_empty():
		g.btn(g.loc("Mit diesen Einstellungen fliegen   ›"),23,158,453,57,race_again.bind(latest),"teal",20,board,"compare_start")
	else:
		g.txt(g.loc("Flug gespeichert. Du kannst im Menü fortsetzen."),23,153,486,68,20,g.MUTED,"body",board)
	g.box(521,18,2,202,g.BORDER,g.CLEAR,0,board)
	var n=same.size()
	g.tag(g.loc("Treffer von zehn    /    Median der richtigen Antworten"),549,13,742,board,g.MUTED)
	var slot=124.
	for i in n:
		var record=same[i]
		var count=int(record.correct)
		var x=547+i*slot
		var tint=g.SUN if i==n-1 else g.PAPER
		g.txt(str(count)+" / 10",x,47,114,36,23,tint,"strong",board,1)
		for j in 10:
			g.box(x+13+j*9,93,7,30,tint if j<count else g.BORDER,g.CLEAR,0,board)
		g.txt(seconds(record.median),x,128,114,48,31,tint,"title",board,1)
		g.txt(g.nice(record.day).left(6),x,179,114,34,18,g.MUTED,"strong",board,1)
	if n<6:
		for i in range(n,6):
			var x=547+i*slot
			for j in 10:g.box(x+13+j*9,93,7,30,Color("343c48"),g.CLEAR,0,board)
	g.txt(g.loc("Wähle unten einen Flug. Oben siehst du die letzten sechs mit gleichem Thema, gleicher Stufe und gleichem Modus."),43,371,1310,50,21,g.MUTED,"body",p)
	var headings=[g.loc("Datum"),g.loc("Thema"),g.loc("Stufe"),g.loc("Modus"),g.loc("Treffer"),"Median",g.loc("Zeit aus")]
	var offsets=[20,212,470,673,874,1019,1168,1290]
	for j in 7:g.tag(headings[j],42+offsets[j],427,offsets[j+1]-offsets[j],p,g.MUTED)
	var sc=g.scrollarea(42,468,1332,285,maxi(275,h.size()*71),p)
	for i in h.size():
		var r=h[h.size()-1-i]
		var key=Math.record_key(r)
		var row=g.btn("",1,i*71+1,1297,63,compare_group.bind(key,sc.get_parent()),"teal" if key==group_key else "ghost",21,sc,"compare"+str(i))
		var values=[g.nice(r.day),g.loc(Math.TRACKS[int(r.track)]),g.loc(Math.LEVELS[int(r.level)]),g.loc(Math.MODES[int(r.timer)]),str(int(r.correct))+" / 10",seconds(r.median),str(int(r.timeouts))]
		for j in 7:g.txt(values[j],offsets[j],3,offsets[j+1]-offsets[j]-6,56,22,g.SUN if j==4 else g.PAPER,"strong",row)
	sc.get_parent().set_deferred("scroll_vertical",list_offset)

func series_result():
	var s=logic.profile.last_series
	var p=g.panel(157,84,1286,732)
	g.tag(g.loc("Dauerflug    /    ")+g.loc(Math.TRACKS[int(s.track)])+"    /    "+g.loc(Math.LEVELS[int(s.level)])+"    /    "+g.loc(Math.MODES[int(s.timer)]),39,28,1155,p)
	g.txt(g.loc("%d VON %d RICHTIG")%[s.hits,s.n],35,71,855,119,84,g.PAPER,"race",p)
	g.txt("%d %%"%roundi(100.*s.hits/maxf(1.,s.n)),884,69,362,119,80,g.SUN,"race",p,2)
	var items=[[g.loc("Ø pro Treffer"),seconds(s.right_seconds/s.hits) if s.hits else "–"],[g.loc("Zeit abgelaufen"),str(int(s.timeouts))],[g.loc("Lösung gezeigt"),str(int(s.shown))],[g.loc("Beste Serie"),str(int(s.chain))]]
	for i in 4:
		var b=g.box(40+i*304,211,290,122,Color("282d37"),g.CLEAR,1,p)
		g.txt(items[i][0],18,8,256,38,21,g.MUTED,"strong",b)
		g.txt(items[i][1],17,45,256,63,46,g.PAPER,"race",b)
	g.txt(g.loc("Wähle einen der letzten zehn Ringe. Mit W öffnest du den Rechenweg."),42,354,1197,52,24,g.PAPER,"strong",p)
	for i in s.tail.size():
		var item=s.tail[i]
		var b=g.btn("",40+i*121,425,110,93,inspect_problem.bind(i),"teal" if item.ok else "bad",20,p,"series_ring"+str(i))
		g.txt("%02d"%(s.n-s.tail.size()+i+1),1,4,108,43,32,g.PAPER,"title",b,1)
		g.txt(seconds(item.seconds) if not item.timeout else g.loc("Zeit"),1,49,108,34,18,g.PAPER,"strong",b,1)
	g.txt(g.loc("Rechenzeit    ")+g.timing.clock(s.seconds)+g.loc("     /     %d Punkte     /     Eigene Wertung für Dauerflüge")%s.score,42,536,1176,53,22,g.MUTED,"body",p)
	g.btn(g.loc("Ringflug    /    Esc"),40,621,545,72,action.bind("config"),"ghost",24,p,"config")
	g.btn(g.loc("Neuer Dauerflug    ›"),604,621,642,72,action.bind("series"),"gold",26,p,"series_again")
