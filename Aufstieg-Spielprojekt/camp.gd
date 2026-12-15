extends "res://state.gd"

var list_sc=0
var rec_ids=[]
var home_hint=""
var selected_log=""
var bookmode="Übersicht"

func lanterns():
	var c=0
	for f in CODES:
		if count_mark("seal",f)>=3 and count_mark("held",f)>0:c+=1
	return c

func map_view():
	page("flat")
	glyph("logo",42,22,56,56,SUN)
	txt(loc("STADTPLAN"),118,15,344,66,54,PAPER,"race")
	btn(loc("‹   Start"),45,100,144,43,go.bind("home"),"ghost",20,null,"home")
	txt(loc("WIEN   /   ")+str(count_mark("seal"))+loc(" VON ")+str(cards.size())+loc(" SIEGELN"),218,98,474,48,20,MUTED,"strong")
	var nav=[["Journal","book"],[loc("Lernplan"),"plan"],[loc("Prüfsaal"),"exam"],[loc("Menü"),"options"]]
	for i in nav.size():
		btn(nav[i][0],830+i*183,35,173,57,go.bind(nav[i][1]),"ghost",22,null,nav[i][1])
	var sorted=candidates()
	if not sorted:return
	rec_ids=[sorted[0]]
	for k in sorted:
		if rec_ids.size()==3:break
		if rec_ids.any(func(z):return cards[z].f==cards[k].f):continue
		rec_ids.append(k)
	if not rec in rec_ids:rec=rec_ids[0]
	var next_deadline=999
	var next_type=""
	for k in s.deadlines:
		var distance=dnum(s.deadlines[k])-stamp
		if distance>=0 and distance<next_deadline:
			next_type=k
			next_deadline=distance
	if next_deadline<=21 or s.exam.keys().any(func(k):return k!="draft"):
		btn(loc("Prüfung läuft   ›") if s.exam.keys().any(func(k):return k!="draft") else loc("Prüfungsmodus   ·   ")+str(next_deadline)+loc(" Tage"),512,35,303,57,go.bind("exam"),"teal",18)
		if next_type!="":exam_id=next_type
	for i in 4:
		var f=CODES[i]
		var count=count_mark("seal",f)
		lamp_counts[i]=count
		var bn=btn("",45+i*380,166,369,407,open_district.bind(f),"blank",22,null,"pin"+f)
		hooks["house"+f]=bn
		bn.clip_contents=true
		var portrait=image_at(f,0,0,369,476,bn)
		portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var band=box(0,304,369,103,Color("11141af4"),CLEAR,0,bn)
		txt(subject_name(f).to_upper(),17,8,303,49,41,PAPER,"race",band)
		txt(PEOPLE[f]+"    /    "+loc(SPOTS[f]),19,55,257,36,19,ACC[f],"strong",band)
		txt("%02d / %02d"%[count,bank[f].size()],255,55,95,36,19,PAPER,"strong",band,2)
		box(0,0,369,5,ACC[f],CLEAR,0,band)
		glyph("arrow",315,23,30,30,ACC[f],band,3.)
		var mark_button=box(16,16,51,39,INK,CLEAR,0,bn)
		txt("0"+str(i+1),0,-2,51,41,26,ACC[f],"race",mark_button,1)
		bn.mouse_entered.connect(func():band.self_modulate=Color(.74,.85,1.);portrait.modulate=Color(1.11,1.11,1.11))
		bn.mouse_exited.connect(func():band.self_modulate=Color.WHITE;portrait.modulate=Color.WHITE)
		bn.focus_entered.connect(func():mark_button.modulate=Color(1.6,1.6,1.6))
		bn.focus_exited.connect(func():mark_button.modulate=Color.WHITE)
		var game_btn=btn("",45+i*380,589,369,68,go.bind(FIELDS[i]),"ghost",21,null,FIELDS[i])
		glyph("bolt",16,18,31,31,ACC[f],game_btn)
		txt(loc(GAMES[i]),57,0,254,64,27,PAPER,"strong",game_btn)
		glyph("arrow",318,19,29,29,ACC[f],game_btn,3.)
		game_btn.tooltip_text=loc(GAME_TASKS[i])
	var extras=[[loc("Rechenwerkstatt"),"blitz"],[loc("Stadtpost"),"post"],[loc("Mein Laden"),"shop"],[loc("Lichterfest    ·    ")+str(lanterns())+" / 4","festival"]]
	if s.has("shop") and s.shop.phase!="end" and not s.shop.history.is_empty():extras[2][0]+=loc("    ·    Tag ")+str(int(s.shop.index)+1)
	if s.has("post") and not s.post.stamps.is_empty():extras[1][0]+="    ·    "+str(s.post.stamps.size())+" / 6"
	for j in 4:
		var o=extras[j]
		btn(o[0],511+j*263,103,253,43,go.bind(o[1]),"ghost",18,null,o[1])
	var h=box(45,679,1509,179,Color("20242c"),CLEAR,0)
	var current=cards[rec]
	box(0,0,7,179,ACC[current.f],CLEAR,0,h)
	tag(loc("Empfohlen    /    ")+subject_name(current.f),33,19,620,h,ACC[current.f])
	txt(current.title,31,49,640,58,43,PAPER,"title",h)
	txt(reason(rec),33,105,642,62,20,MUTED,"body",h)
	for i in rec_ids.size():
		var k=rec_ids[i]
		var f=cards[k].f
		btn(subject_name(f),708+152*i,29,143,53,choose_rec.bind(k),"teal" if k==rec else "ghost",19,h,"rec"+str(i))
	btn((loc("Kurzrunde  ·  5–8 Min.") if short_mode() else loc("Ganze Runde  ·  15–25 Min."))+"    ⇄",708,94,447,52,toggle_short,"ghost",19,h,"kurz")
	btn(loc("Weiter   ›") if s.sessions.has(rec) else (loc("Abrufen   ›") if due(rec) else loc("Fall starten   ›")),1185,29,294,117,enter.bind(rec),"gold",28,h,"start")
	if restored:home_hint=loc("Sicherung geladen. Der letzte Spielstand war nicht lesbar.")
	show_hint()

func show_hint():
	if home_hint=="" or auto:return
	var toast=panel(397,28,806,81)
	txt(home_hint,20,7,766,66,21,PAPER,"strong",toast,1)
	home_hint=""
	var tw=toast.create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(toast,"modulate:a",0,.45)
	tw.tween_callback(toast.queue_free)

func choose_rec(k):
	rec=k
	no_anim=true
	go("map")

func short_mode():
	return s.sessions[rec].short if rec in s.sessions and screen=="map" else s.short

func toggle_short():
	s.short=not short_mode()
	if rec in s.sessions and screen=="map":s.sessions[rec].short=s.short
	save_game()
	no_anim=true
	go(screen)

func open_district(f):
	active=f
	go("district")

func top(label):
	var dest="map"
	if screen in ["post","blitz","shop"]:dest=play_origin
	if screen in ["book","exam"] or screen in PLAN_VIEWS:dest=hub_origin
	btn("‹   "+nav_title(dest),36,31,190,57,go.bind(dest),"dark",22,null,"back")
	if label!="":
		var b=box(245,31,415,57,DARK,Color("454955"),11,null,3)
		txt(label,12,0,391,56,22,GOLD,"strong",b,1)

func person():
	var b=panel(44,666,557,182)
	tag(PEOPLE[active]+"   /   "+loc(SPOTS[active]),28,18,492,b,ACC[active])
	txt({"ma":loc("„Willst du wissen, wann sich das rechnet? Dann probier es am Regler aus.“"),"en":"“Take your time. Speak out loud, and make sure we both mean the same thing.”","de":loc("„Was soll deine Leserin nach dem letzten Satz anders sehen?“"),"bw":loc("„Ein gutes Geschäft muss sich rechnen. Und morgen müssen wir immer noch zahlen können.“")}[active],28,55,495,102,24,PAPER,"title",b)

func district_view():
	page(active,.14)
	top(subject_name(active)+"   /   "+loc(SPOTS[active]))
	person()
	var subject_index=CODES.find(active)
	var button=btn("",44,576,557,74,go.bind(FIELDS[subject_index]),"dark",22,null,"subjectgame")
	glyph("bolt",22,20,31,31,ACC[active],button)
	txt(loc(GAMES[subject_index]),61,0,192,72,29,ACC[active],"strong",button)
	txt(loc(GAME_TASKS[subject_index]),248,0,265,72,21,PAPER,"strong",button,2)
	glyph("arrow",515,25,24,24,ACC[active],button)
	var p=panel(651,39,900,821)
	var n=count_mark("seal",active)
	tag(loc("Stadtviertel    /    ")+str(n)+loc(" von ")+str(bank[active].size())+loc(" Siegeln"),39,28,769,p,ACC[active])
	txt({"ma":loc("Angewandte Mathematik"),"de":loc("Redaktion am Kanal"),"en":loc("Internationaler Bahnhof"),"bw":loc("Betriebswirtschaft & Rechnungswesen")}[active],39,62,825,62,39,PAPER,"title",p)
	txt(loc("Drei Fälle sind sofort offen. Auch Fehler am Tor öffnen passende Fälle. Mit einer selbstständigen Anwendung schaltest du den nächsten frei."),39,129,811,65,21,MUTED,"body",p)
	var holder=scrollarea(33,210,835,510,bank[active].size()*89,p)
	var first=-1
	for i in bank[active].size():
		var k=bank[active][i]
		var m=cards[k]
		var available=open_case(k) or due(k)
		if first<0 and available and (k in s.sessions or not mark(k).get("seal",false)):first=i
		var b=btn("",2,i*89+2,801,78,enter.bind(k),("ghost" if not due(k) else "teal") if available else "off",20,holder,"case"+str(i))
		txt("%02d"%(i+1),14,11,65,50,27,ACC[active] if available else MUTED,"title",b,1)
		txt(m.title,87,5,493,38,24,PAPER if available else MUTED,"strong",b)
		txt(m.skill,87,40,515,30,17,MUTED,"body",b)
		txt(medal(k)+("   ›" if available else ""),590,8,198,62,19,GOLD if available else MUTED,"strong",b,1)
	if first>4:holder.get_parent().set_deferred("scroll_vertical",first*89)
	btn(loc("Spielzeit   ·   ")+(loc("Kurzrunde") if s.short else loc("Ganze Runde"))+"   ⇄",38,744,390,53,toggle_short,"ghost",20,p,"kurz")
	btn(loc("Sinnvoller nächster Fall   ›"),451,744,404,53,enter.bind(candidates(active)[0]),"gold",21,p,"next")

func book_view():
	page("map",.55)
	top(loc("Spielstand   /   Dein Journal"))
	for i in ["Übersicht","Versuche","Rivalen","Notizen"].size():
		var key=["Übersicht","Versuche","Rivalen","Notizen"][i]
		btn(loc(key),717+i*213,31,197,56,switch_book.bind(key),"gold" if bookmode==key else "dark",21,null,"tab"+str(i))
	var p=panel(62,117,1476,738)
	if bookmode=="Übersicht":
		txt(loc("Was bleibt hängen?"),39,22,780,65,41,PAPER,"title",p)
		txt(loc("Siegel zeigen deinen Übungsstand. Du prüfst freie Antworten und Begründungen selbst. Einen späteren Abruf bestätigst du nach dem Vergleich mit der Lösung."),41,91,1370,66,23,MUTED,"body",p)
		for i in 4:
			var f=CODES[i]
			var y=181+101*i
			var n=bank[f].size()
			btn(subject_name(f),36,y,245,80,open_district.bind(f),"ghost",24,p)
			for j in 3:
				var count=count_mark(["seen","seal","held"][j],f)
				var x=322+j*370
				txt([loc("Bearbeitet"),loc("Siegel"),loc("Später bestätigt")][j]+"    "+str(count)+" / "+str(n),x,y+3,321,42,22,ACC[f],"strong",p)
				gauge(x,y+55,331,float(count)/max(n,1),ACC[f],p)
		line(36,598,1380,p)
		txt(loc("Automatisch geprüft werden die Auswahl und geforderte Zahlen. Für deine Prüfungsreife zählen ganze Aufgaben, die du mit Lösungsschlüssel oder einer zweiten Person prüfst."),41,610,997,90,20,MUTED,"body",p)
		btn(loc("Zum Lernplan   ›"),1105,631,320,58,go.bind("plan"),"gold",21,p)
	elif bookmode=="Versuche":
		txt(loc("Versuche & Wiederholungen"),39,22,1010,62,38,PAPER,"title",p)
		var a=scrollarea(36,105,1408,587,max(100,s.log.size()*154),p)
		if s.log.is_empty():txt(loc("Deine Entscheidungen erscheinen nach dem ersten Versuch hier."),18,6,1300,65,23,MUTED,"body",a)
		for i in s.log.size():
			var r=s.log[s.log.size()-1-i]
			var b=btn("",1,i*154,1360,142,log_detail.bind(r),"ghost",20,a,"log"+str(i))
			tag(nice(r.datum)+"   "+r.zeit+"  ·  "+subject_name(cards[r.id].f)+"    /    "+loc(r.phase),21,6,1250,b)
			txt(cards[r.id].skill+"     ·     "+loc(str(r.ergebnis)),21,38,1308,49,22,PAPER,"strong",b)
			txt((loc("Mit Hilfe") if r.hilfe else loc("Ohne Hilfe"))+("    ·    "+loc(r.muster) if r.muster!="" else "")+(loc("    ·    Abruf ab ")+nice(dt(r.wiederholung)) if r.wiederholung!=0 else "")+loc("      ·     Einzelheiten  ›"),21,91,1303,38,19,MUTED,"body",b)
	elif bookmode=="Rivalen":
		txt(loc("Wer kommt wieder?"),39,25,1050,54,38,PAPER,"title",p)
		txt(loc("Zwei ähnliche Fehler wecken einen Rivalen. Du besiegst ihn frühestens am nächsten Tag mit einem neuen, passenden Fall ohne Hilfe. Dein erster Versuch zählt."),40,88,1350,68,22,MUTED,"body",p)
		var q=scrollarea(37,177,1390,508,max(140,s.rivals.size()*106),p)
		var row=0
		for rival in s.rivals:
			var r=s.rivals[rival]
			var b=btn("",3,row*106,1356,95,enter.bind(r.id),"ghost",20,q)
			txt(loc(rival),23,10,482,70,26,PAPER,"title",b)
			txt(loc("Besiegt") if r.win else (loc("Aktiv") if r.n>=2 else loc("Erste Spur")),522,12,207,69,22,GREEN if r.win else GOLD,"strong",b)
			txt(cards[r.id].title+"  ·  "+(loc("Abruf fällig") if due(r.id) else str(int(r.n))+(" mistake" if english and int(r.n)==1 else loc(" Fehler")))+"  ›",718,11,622,71,20,MUTED,"strong",b)
			row+=1
		if row==0:txt(loc("Die Stadt ist ruhig. Bis jetzt hat sich kein Fehlermuster gezeigt."),5,0,1300,60,24,GREEN,"strong",q)
	else:
		txt(loc("Meine Denkwege"),38,25,1400,66,40,PAPER,"title",p)
		txt(loc("Was hast du verstanden? Wo möchtest du bei der nächsten Runde genauer hinschauen?"),40,105,1380,50,22,MUTED,"body",p)
		var n=field(40,187,1390,440,loc("Deine Notizen bleiben auf diesem PC."),s.notes.get("free",""),p,true)
		n.text_changed.connect(func():s.notes.free=n.text;delay_save())
		txt(loc("Wird lokal gespeichert."),41,647,750,46,21,GREEN,"strong",p)
		btn(loc("Rundenfeedback"),1016,644,407,58,go.bind("feedback"),"teal",22,p,"feedback")

func switch_book(mode):
	bookmode=mode
	go("book")

func log_detail(r):
	page("map",.6)
	var p=panel(192,96,1216,708)
	tag(nice(r.datum)+"   /   "+loc(r.phase),42,30,1050,p)
	txt(cards[r.id].title,42,72,1098,68,40,PAPER,"title",p)
	txt(cards[r.id].skill+"   ·   "+loc(r.ergebnis),42,148,1098,67,22,GREEN,"strong",p)
	var a=field(42,233,1131,336,loc("Keine Texteingabe"),lang.journal_answer(r),p,true)
	a.editable=false
	btn(loc("‹   Alle Versuche"),42,600,378,68,go.bind("book"),"ghost",21,p)
	btn(loc("Zum Fall   ›"),790,600,385,68,enter.bind(r.id),"gold",22,p)

const Seasons=preload("res://sprint/jahreszeit.gd")

func season_index():
	return Seasons.resolve(int(s.get("season",Seasons.AUTO)),int(day.substr(5,2)))

func season_name():
	var name=loc(Seasons.NAMES[season_index()])
	return ("Auto   ·   "+name) if int(s.get("season",-1))==Seasons.AUTO else name

func cycle_season():
	var choice=int(s.get("season",Seasons.AUTO))
	# Manual winter, spring, summer, autumn, off, then automatic.
	s.season=1 if choice==Seasons.AUTO else (Seasons.AUTO if choice==0 else (choice+1)%5)
	save_game()
	if season_index()==Seasons.WINTER:play("frost",-4.)
	else:play("hoover",-3.,1.16)
	no_anim=true
	go(screen)
	if keys.keyboard and hooks.has("season"):keys.select(hooks.season)

func options_view():
	page("map",.42)
	btn(loc("‹   Zurück"),36,31,190,57,go.bind(home_return),"dark",22,null,"back")
	var p=panel(391,103,818,746)
	txt(loc("Dein Spiel"),42,30,454,58,39,PAPER,"title",p)
	language_button(550,31,215,56,p)
	var groups=[[loc("Toneffekte & Sprachausgabe"),sound],[loc("Musik  ·  Kurierfunk"),show_music],[loc("Kamerabewegung"),moving],[loc("Vollbild  ·  F11"),DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN]]
	for i in 4:
		var o=groups[i]
		txt(o[0],42,109+i*77,461,62,25,PAPER,"strong",p)
		btn(loc("Ein") if o[1] else loc("Aus"),550,110+i*77,215,56,setting.bind(i),"teal" if o[1] else "ghost",23,p,"opt"+str(i))
	btn(loc("Bild & Auflösung    ›"),44,419,353,61,go.bind("display"),"teal",22,p,"display")
	btn("Updates    /    GitHub    ›",420,419,350,61,go.bind("updates"),"ghost",21,p,"updates")
	btn(loc("Jahreszeit    /    ")+season_name(),44,493,353,61,cycle_season,"ghost",21,p,"season")
	btn(loc("Tasten    /    F1"),420,493,350,61,go.bind("guide"),"ghost",21,p,"shortcuts")
	btn(loc("Quellen & Mitwirkende"),44,568,353,56,go.bind("sources"),"ghost",20,p)
	btn(loc("Spielstand anzeigen"),420,568,350,56,show_folder,"ghost",20,p)
	btn("Game keys   ›" if english else "Spieltasten   ›",44,649,353,60,bindings.open.bind(self),"teal",22,p,"keymap")
	btn(loc("Speichern und beenden"),420,649,350,60,stop_game,"gold",22,p,"quit")

func show_folder():
	if not auto:OS.shell_open(OS.get_user_data_dir())

var stopping=false
func stop_game():
	if stopping:return
	stopping=true
	if screen=="updates":updater.cancel()
	if screen=="academy":academy.leave()
	mentor.clear()
	if wait_save or screen not in ["flux","chase"]:save_game()
	set_process(false)
	set_process_input(false)
	await stop_audio()
	get_tree().quit()

func setting(i):
	match i:
		0:sound=not sound
		1:
			show_music=not show_music
			if show_music:music.play()
			else:music.stop()
		2:
			moving=not moving
			fx.queue_redraw()
		3:cycle_window()
	save_game()
	go("options")

func reflection_view():
	page("map",.36)
	top(loc("Spielgefühl"))
	var p=panel(220,115,1160,722)
	txt(loc("Noch eine Runde?"),38,19,1080,73,43,PAPER,"title",p)
	txt(loc("Was hat dir Lust aufs Weiterspielen gemacht?"),40,110,1040,62,26,GOLD,"strong",p)
	var a=field(40,185,1077,120,loc("Dein Lieblingsmoment …"),s.notes.get("fun",""),p,true)
	a.text_changed.connect(func():s.notes.fun=a.text;delay_save())
	txt(loc("Was hat sich wie Hausaufgaben angefühlt?"),40,323,1040,62,26,GOLD,"strong",p)
	var b=field(40,398,1077,120,loc("Hier hätte ich gern etwas anderes gemacht …"),s.notes.get("work",""),p,true)
	b.text_changed.connect(func():s.notes.work=b.text;delay_save())
	txt(loc("Beides bleibt als Notiz in deinem Journal auf diesem PC. Es wird nichts verschickt."),42,546,1042,53,20,MUTED,"body",p)
	btn(loc("Speichern und zur Stadt"),540,615,577,67,finish_feedback,"gold",23,p,"savefeedback")
func finish_feedback():
	s.reflected=true
	save_game()
	go("map")
