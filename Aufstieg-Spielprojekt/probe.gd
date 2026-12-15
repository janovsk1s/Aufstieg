extends Node

var game
var testfile
var visual=false
var fail=0
var nav_views=0
var nav_count=0
func begin(g):
	game=g
	testfile=FileAccess.open(game.dir+"test.txt",FileAccess.WRITE)
	visual=DisplayServer.get_name()!="headless"
	var args=OS.get_cmdline_user_args()
	if visual and "--uhd" in args:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		if DisplayServer.window_get_size()!=Vector2i(3840,2160):DisplayServer.window_set_size(Vector2i(3840,2160))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var resolution=get_viewport().get_texture().get_image().get_size()
		logline("UHD   "+str(resolution))
		verify(resolution==Vector2i(3840,2160),"Native UHD-Ausgabe")
	await get_tree().process_frame
	if "--academy-test" in args:
		var academy=preload("res://academy/probe.gd").new()
		add_child(academy)
		academy.begin(self,"--weiter" in args)
		return
	if "--aurora-test" in args:
		var expedition=preload("res://aurora/probe.gd").new()
		add_child(expedition)
		expedition.begin(self,"--weiter" in args)
		return
	if "--checks" in args:
		var check_test=preload("res://learning/checks_probe.gd").new()
		add_child(check_test)
		check_test.begin(self,"--weiter" in args)
		return
	if "--lab" in args:
		var lab=preload("res://learning/lab_probe.gd").new()
		add_child(lab)
		lab.begin(self,"--weiter" in args)
		return
	if "--studio" in args:
		var studio_test=preload("res://learning/studio_probe.gd").new()
		add_child(studio_test)
		studio_test.begin(self,"--weiter" in args)
		return
	if "--learning" in args:
		var learning=preload("res://learning/probe.gd").new()
		add_child(learning)
		learning.begin(self,"--weiter" in args)
		return
	if "--language" in args:
		var language_test=preload("res://probe_language.gd").new()
		add_child(language_test)
		language_test.begin(self,"--weiter" in args)
		return
	if "--praxis" in args:
		var lab_test=preload("res://probe_praxis.gd").new()
		add_child(lab_test)
		lab_test.begin(self)
		return
	if "--anzeige" in args:
		await options_test("--weiter" in args)
		finish_test()
		return
	if OS.get_cmdline_user_args().has("--flux-test"):
		var trial=preload("res://flux/probe.gd").new()
		add_child(trial)
		trial.begin(self)
		return
	if OS.get_cmdline_user_args().has("--tasten"):
		var nav_test=preload("res://probe_tasten.gd").new()
		add_child(nav_test)
		nav_test.begin(self)
		return
	if OS.get_cmdline_user_args().has("--takt"):
		var timing_test=preload("res://probe_zeit.gd").new()
		add_child(timing_test)
		timing_test.begin(self)
		return
	if OS.get_cmdline_user_args().has("--fachspiele"):
		var arcade_test=preload("res://arcade/probe.gd").new()
		add_child(arcade_test)
		arcade_test.begin(self)
		return
	if OS.get_cmdline_user_args().has("--sprint-test"):
		var tester=preload("res://sprint/probe_lauf.gd").new()
		add_child(tester)
		tester.begin(self)
		return
	if OS.get_cmdline_user_args().has("--startseite"):
		for scr in ["home","setup","guide","study","science","history","options","map","district"]:
			game.go(scr)
			await shot("neu-"+scr)
		game.enter("ma0",true)
		await shot("neu-mathe")
		ck("a1")
		await shot("neu-preis")
		finish_test()
		return
	game.go("map")
	if OS.get_cmdline_user_args().has("--bewegt"):
		await motion_test()
	elif OS.get_cmdline_user_args().has("--alle"):
		await all_cases()
	elif OS.get_cmdline_user_args().has("--weiter"):
		await resume_case()
	else:await suite()

func logline(value):
	print(value)
	testfile.store_line(str(value))
	testfile.flush()
func verify(condition,note):
	if not condition:
		fail+=1
		logline("FEHLER  "+note)
func ck(k):
	if not k in game.hooks:
		verify(false,"Fehlender Button "+str(k)+" bei "+game.screen+"  "+str(game.hooks.keys()))
		return
	var b=game.hooks[k]
	verify(not b.disabled and b.is_visible_in_tree(),"gesperrt "+k)
	b.pressed.emit()
func shot(name):
	if visual:
		await RenderingServer.frame_post_draw
		var im=get_viewport().get_texture().get_image()
		im.save_png(game.dir+name+".png")
	check_layout()
	logline(name+"  |  "+game.screen)
func check_layout():
	check_tab_order()
	for item in game.ui_boxes:
		var n=item[0]
		if not is_instance_valid(n):continue
		if n.get_minimum_size().y>item[1]+4:verify(false,"Überlauf "+str(n.text).left(40)+" "+str(n.get_minimum_size().y)+"/"+str(item[1]))

# Cross-check the computed Tab order against the active controls themselves.
# The separate keyboard path presses real keys, including arrows and Shift-Tab.
func visible_actions(parent,list):
	for child in parent.get_children():
		if not child is Control or not child.is_visible_in_tree():continue
		if child is BaseButton and not child.disabled and child.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
			list.append(child)
		elif child is TextEdit or child is LineEdit or child is HSlider:list.append(child)
		else:visible_actions(child,list)

func check_tab_order():
	var interactive=[]
	var paused=game.timing.paused
	var page=game.timing.modal if paused else game.stage
	if not is_instance_valid(page) or not page.is_visible_in_tree():return
	visible_actions(page,interactive)
	var candidates=game.timing.actions if paused else game.keys.controls()
	var walked=[]
	if not paused and not candidates.is_empty():
		var cursor=game.keys.initial()
		for i in candidates.size():
			walked.append(cursor)
			cursor=game.keys.cycle(cursor,false)
	else:walked=candidates
	for b in interactive:
		verify(b.focus_mode==Control.FOCUS_ALL and b in walked,"Tab-Reihenfolge "+game.screen+" / "+str(game.hooks.find_key(b)))
	nav_views+=1
	nav_count+=interactive.size()

func pointer(k):
	if not game.hooks.has(k):
		verify(false,"Fehlendes Ziel "+k)
		return
	var target=game.hooks[k]
	var pt=target.get_global_rect().get_center()
	var vp=get_viewport()
	var move=InputEventMouseMotion.new()
	move.position=pt
	move.global_position=pt
	vp.push_input(move,true)
	for pressed in [true,false]:
		var click=InputEventMouseButton.new()
		click.position=pt
		click.global_position=pt
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=pressed
		vp.push_input(click,true)
	verify(not target.is_visible_in_tree(),"Mausklick "+k)
func suite():
	var g=game
	logline("START  "+str(g.cards.size()))
	if visual:logline("Stimmen EN/DE  "+str(DisplayServer.tts_get_voices_for_language("en").size())+" / "+str(DisplayServer.tts_get_voices_for_language("de").size()))
	await shot("karte")
	pointer("start")
	verify(g.screen=="play" and g.mid=="ma0","Erste Empfehlung")
	ck("back")
	ck("rec1")
	verify(g.rec!="ma0","Bewusste Auswahl bei pausierter Mission")
	g.enter("ma0",true)
	await shot("intro")
	pointer("a0")
	await shot("lesson")
	g.knobs[0].value=8
	verify(g.labtext[2].text.contains(g.loc("Gleich teuer")),"Schnittpunkt")
	ck("next")
	ck("a0")
	await shot("hilfe")
	ck("back")
	pointer("pinde")
	await shot("liste")
	g.enter("de0",true)
	await shot("redaktion")
	g.go("plan")
	await shot("plan")
	g.go("course")
	await shot("stoff")
	g.go("exam")
	await shot("exam")
	g.go("blitz")
	await shot("blitz")
	await full_test()

func put(idx,v):
	var n=game.edits[idx]
	n.text=v
	if n is LineEdit:n.text_changed.emit(n.text)
	else:n.text_changed.emit()

func new_day():
	game.stamp+=1
	game.day=game.dt(game.stamp)

func finish_test():
	if nav_views:logline("TAB-PRÜFUNG  %d Elemente in %d Ansichten"%[nav_count,nav_views])
	logline("ENDE  "+str(fail))
	testfile.close()
	if game.music.playing or game.sprint_music.playing or OS.get_cmdline_user_args().has("--bewegt"):
		await game.stop_audio()
	get_tree().quit(fail)

func full_test():
	var g=game
	g.go("map")
	ck("post")
	ck("post_de")
	for lang in ["de","en"]:
		ck("post_"+lang)
		ck("post_case0")
		ck("post_00")
		ck("post_10")
		ck("post_20")
		ck("post_send")
		ck("post_retry")
		for cmd in ["01","12","20"]:ck("post_"+cmd)
		await shot("post"+lang)
		ck("post_send")
		ck("post_next")
		for cmd in ["02","10","21"]:ck("post_"+cmd)
		ck("post_send")
		await shot("antwort"+lang)
	verify(g.s.post.stamps.size()==2,"Zwei Sprachstempel")
	ck("post_back")
	ck("shop")
	for v in [35,12,50,8,23]:
		g.knobs[0].value=v
		if v==50:await shot("laden")
		ck("shop_sell")
		ck("shop_next")
	await shot("bilanz")
	verify(g.s.shop.wins==1,"Handelsziel")
	g.go("map")
	ck("blitz")
	ck("blitz_mix")
	await shot("blitzspiel")
	for i in 5:
		var digit=str(g.s.blitz.round.q.answer)
		put(0,digit)
		g.timing.tick(.10)
		put(0,digit+(",5" if digit=="0" else "5"))
		g.timing.tick(.30)
		verify(not g.s.blitz.round.q.solved and g.s.blitz.round.q.tries.is_empty(),"Werkstatt wertet keinen Präfix")
		var before=g.timing.item.seconds
		put(0,digit)
		g.timing.tick(.25)
		verify(g.s.blitz.round.q.solved and g.hooks.has("blitz_next"),"Werkstatt zählt ohne Enter")
		verify(absf(g.timing.profile.rows.back().seconds-before)<.001,"Bestehende Lösungszeit in der Werkstatt")
		ck("blitz_next")
	await shot("blitzende")
	g.go("map")
	ck("pinbw")
	ck("case0")
	ck("a2")
	verify(g.knobs.size()==2,"Wareneinkauf")
	g.knobs[1].value=100
	await shot("handel")
	ck("next")
	ck("a2")
	ck("next")
	put(0,"Ich nutze den erwarteten Bedarf und die verfügbare Liquidität.")
	ck("submit")
	await shot("frage")
	put(0,"Eigenes Projekt kurz begründen")
	ck("submit")
	await shot("kontrolle")
	ck("check0")
	ck("check1")
	ck("check2")
	ck("finish")
	await shot("erfolg")
	ck("end")
	verify(g.count_mark("seal","bw")==1,"Selbstprüfung")
	ck("exam")
	ck("examB")
	ck("prepare")
	put(0,"eigene Testarbeit")
	ck("begin")
	ck("grade1")
	ck("check0")
	ck("check1")
	ck("check2")
	ck("fair")
	ck("reader")
	for ix in 3:
		put(ix,str(ix+3))
		ck("project_cell_%d_1"%ix)
	ck("save_project")
	put(0,"Frage")
	put(1,"Nächster Schritt")
	put(2,"Nur Probelauf")
	ck("commit")
	verify(g.verdict("B")=="bereit","Projektbeleg")
	verify(g.verdict("BM")=="zu wenig Evidenz","Getrennte Wertung")
	ck("examM")
	ck("prepare")
	put(0,"2026-05")
	ck("begin")
	await shot("clock")
	g.s.exam.M.limit-=10000
	ck("advance")
	put(0,"18")
	ck("check0")
	ck("fair")
	put(1,"Lesen")
	put(2,"Üben")
	put(3,"Beleg")
	ck("commit")
	verify(g.verdict("M")=="noch nicht bereit","negativer Satz")
	ck("prepare")
	ck("begin")
	verify(not g.s.exam.has("M"),"Doppelprüfung gesperrt")
	g.go("plan")
	ck("dates")
	put(0,"2027-02-30")
	ck("apply")
	verify(not g.s.deadlines.has("M"),"Datum ungültig")
	put(0,"2027-05-10")
	ck("apply")
	verify(g.s.deadlines.get("M","")=="2027-05-10","Datum gespeichert")
	ck("shifts")
	g.knobs[0].value=5
	await shot("zeit")
	ck("course")
	ck("deep0")
	await shot("kurs")
	g.enter("ma0")
	verify(g.run.phase=="hint","Wiedereinstieg Hinweis")
	ck("a2")
	ck("next")
	ck("submit")
	verify(g.run.phase=="transfer","Leerantwort abgewehrt")
	put(0,"9,0")
	put(1,"Die Differenz sinkt um drei Liter je Minute.")
	await shot("transfer")
	ck("back")
	verify(g.s.rivals[g.task.rival].n>=2,"Rivale aktiv")
	g.go("book")
	ck("tab2")
	await shot("rivalen")
	g.go("map")
	g.save_game()
	finish_test()

func resume_case():
	var g=game
	ck("start")
	verify(g.run.phase=="transfer" and g.mid=="ma0","Wiedereinstieg Transfer")
	verify(g.edits.size()==2 and g.edits[1].text.begins_with("Die Differenz"),"Freitext behalten")
	verify(g.verdict("B")=="bereit" and g.verdict("M")=="noch nicht bereit","Prüfprotokoll nach Neustart")
	verify(g.s.week[0]==5,"Stunden nach Neustart")
	verify(g.s.post.stamps.size()==2 and g.s.shop.wins==1,"Kiosk und Post gespeichert")
	ck("submit")
	verify(g.run.get("math_ok",false),"Dezimalkomma")
	verify(g.edits.size()==1 and not g.edits[0].editable and g.run.answer in g.edits[0].text,"eigene Antwort neben Beispiel")
	await shot("gegenlesen")
	ck("check0")
	ck("check1")
	ck("check2")
	ck("finish")
	verify(g.s.marks.ma0.seal and not g.due("ma0"),"Transfer frei, Abruf erst morgen")
	var rname=g.task.rival
	verify(not g.s.rivals[rname].win,"Rivale bleibt am ersten Tag")
	new_day()
	g.enter("ma0")
	verify(g.run.phase=="review","späterer Abruf")
	await shot("duell")
	ck("a"+str(g.task.key))
	reason_test()
	verify(g.s.rivals[rname].win and g.mark("ma0").held,"Rivale an anderem Tag besiegt")
	g.stamp+=3
	g.day=g.dt(g.stamp)
	g.enter("ma0")
	verify(g.recall_item().review!=g.task.review,"anderer zweiter Abruf")
	ck("a"+str(g.recall_item().key))
	reason_test()
	g.s.short=true
	g.enter("en0")
	ck("a2")
	ck("next")
	ck("a1")
	ck("pause")
	g.enter("en0")
	verify(g.run.phase=="transfer","Kurzrunde")
	g.go("map")
	for f in g.CODES:
		for i in 3:g.s.marks[f+str(i)]={"seal":true,"held":i==0,"seen":true}
	await shot("laternen")
	ck("festival")
	verify(g.s.fest,"Fest")
	await shot("fest")
	finish_test()

func reason_test():
	put(0,"Eine eigene Testbegründung für die Prüfung.")
	ck("submit")
	ck("confirm")

func all_cases():
	var g=game
	for k in g.cards:
		g.enter(k,true)
		var m=g.task
		check_layout()
		ck("a"+str(m.right))
		check_layout()
		ck("next")
		check_layout()
		ck("a"+str((m.correct+1)%3))
		check_layout()
		ck("a"+str(m.correct))
		check_layout()
		ck("next")
		check_layout()
		if m.f=="ma":
			put(0,str(m.value))
			put(1,"Eigene Lösung im Test.")
		else:put(0,"Eigene Lösung im Test.")
		ck("submit")
		if m.f!="ma":
			check_layout()
			put(0,"Mein Kommentar")
			ck("submit")
		check_layout()
		for i in 3:ck("check"+str(i))
		ck("finish")
		verify(g.mark(k).get("seal",false),"Siegel "+k)
		check_layout()
		new_day()
		for z in 2:
			g.enter(k)
			verify(g.run.phase=="review","Abruf "+k)
			check_layout()
			ck("a"+str(g.recall_item().key))
			reason_test()
			verify(g.mark(k).get("held",false),"Abruf gelungen "+k)
			check_layout()
			g.stamp+=4
			g.day=g.dt(g.stamp)
		if fail>30:break
		await get_tree().process_frame
	logline("Siegel "+str(g.count_mark("seal"))+"    Log "+str(g.s.log.size()))
	await audit()
	finish_test()

func audit():
	var g=game
	g.day="2026-12-12"
	g.stamp=g.dnum(g.day)
	g.s.marks.clear()
	g.s.sessions.clear()
	g.s.rivals.clear()
	g.s.last=""
	for key in g.CODES:
		var all=g.topics(key)
		var unique={}
		var start=g.stamp-(g.stamp+3)%7
		for i in 17:
			for elem in g.weekly_slice(key,start+i*7,start+6+i*7,all):
				verify(not unique.has(elem.id),"Doppeltes Thema "+elem.id)
				unique[elem.id]=true
		verify(unique.size()==all.size(),"Gesamtplan "+key)
	logline("PLAN  "+str(g.syllabus.size()))
	g.enter("ma0",true)
	ck("a0")
	ck("next")
	ck("a0")
	ck("a2")
	ck("next")
	for i in 2:
		put(0,str(i))
		put(1,"Dieser Wert ist falsch.")
		ck("submit")
	ck("finish")
	verify(not g.mark("ma0").seal,"Fehler darf kein Siegel geben")
	new_day()
	g.enter("ma0")
	ck("a"+str(g.task.key))
	put(0,"Ich wusste es nicht")
	ck("submit")
	ck("unsure")
	verify(not g.mark("ma0").seal,"Glückstreffer zählt nicht")
	new_day()
	g.enter("ma0")
	ck("a"+str((g.recall_item().key+1)%3))
	put(0,"Wieder falsche Antwort hier")
	ck("submit")
	verify(not g.mark("ma0").seal,"Fehlversuch kein Siegel")
	new_day()
	g.enter("ma0")
	verify(g.run.phase=="own","Eigener Praxisfall")
	put(0,"Diese Übung prüfe ich unabhängig mit dem Schlüssel in einem neuen Fall.")
	ck("confirm")
	verify(g.mark("ma0").seal,"Extern geprüft")
	logline("TRANSFER  bestanden")
	for f in ["de","en"]:
		g.go("post")
		ck("post_"+f)
		for j in 3:
			ck("post_case"+str(j))
			for part in 2:
				var idx=g.post_index()
				for row in 3:ck("post_"+str(row)+str(g.post_keys[idx][row]))
				ck("post_send")
				check_layout()
				if part==0:ck("post_next")
				await get_tree().process_frame
	verify(g.s.post.stamps.size()==6,"Sprachpost alle Stempel")
	for i in 3:
		g.go("exam")
		ck("examM")
		ck("prepare")
		if i==0:
			put(0,"2023-05")
			ck("begin")
			verify(not g.s.exam.has("M") and "2024" in g.msg.text,"Alten 48er-Satz abweisen")
			g.s.proof.append({"key":"M","title":"2024-01","valid":true,"safe":true})
			verify(g.hall_results("M").is_empty(),"Alte Wertung bleibt im Archiv")
			g.s.proof.pop_back()
		put(0,"202"+str(4+i)+"-05")
		ck("begin")
		g.s.exam.M.limit-=10000
		ck("advance")
		put(0,"32")
		ck("check0")
		ck("fair")
		for j in [1,2,3]:put(j,"Testbeleg")
		ck("commit")
		verify(g.verdict("M")==("bereit" if i==2 else "zu wenig Evidenz"),"Mathe dreifacher Nachweis")
	for key in ["E","BP","DM","BM","D"]:
		g.go("exam")
		ck("exam"+key)
		ck("prepare")
		put(0,"2025-09" if key=="D" else "Eigene Aufgabe")
		ck("begin")
		while g.hooks.has("advance"):
			if key=="D":g.s.exam.D.limit-=10000
			check_layout()
			ck("advance")
		for name in ["grade1","check0","check1","check2","fair"]:ck(name)
		for j in 3:put(j,"Testbeleg")
		if key=="D":
			ck("commit")
			verify(g.s.exam.has("D") and g.msg.text!="","require German dimensions")
			ck("rubric")
			for a in 2:
				for d in 4:ck("rating%d_%d_3"%[a,d])
			ck("rating0_0_0")
			ck("return_grade")
			ck("commit")
			verify(g.s.exam.has("D") and g.msg.text!="","weak content cannot pass")
			ck("rubric")
			ck("rating0_0_3")
			ck("rating1_3_0")
			ck("return_grade")
			ck("commit")
			verify(g.s.exam.has("D") and g.msg.text!="","language requires review")
			ck("rubric")
			ck("compensate")
			await shot("raster")
			ck("return_grade")
		ck("commit")
		if key=="D":
			verify(g.s.proof.back().passed and not g.s.proof.back().safe and g.s.proof.back().compensation,"documented compensation only")
			ck("history")
			ck("proof0")
			check_layout()
		verify(g.verdict(key)==("noch nicht bereit" if key=="D" else "zu wenig Evidenz"),"Zeitfenster, Reserve oder fehlende Proben")
	logline("SPRACHPOST & PRÜFSAAL  bestanden")
	for scr in ["map","dates","plan","course","options","feedback","shifts","book","festival","sources"]:
		g.go(scr)
		check_layout()
		await get_tree().process_frame

func motion_test():
	var g=game
	g.auto=false
	g.sound=true
	g.show_music=true
	g.music.play()
	g.go("map")
	await get_tree().create_timer(.72).timeout
	await shot("startseite")
	verify(g.music.playing,"Audio")
	pointer("start")
	await get_tree().create_timer(.66).timeout
	verify(g.screen=="play" and g.mid=="ma0","Transfer in den Laden")
	pointer("a1")
	await get_tree().create_timer(.43).timeout
	g.knobs[0].value=3
	await shot("vergleich")
	pointer("next")
	await get_tree().create_timer(.35).timeout
	pointer("a2")
	pointer("next")
	put(0,"9")
	put(1,"Die Lücke schrumpft um drei Liter pro Minute.")
	await get_tree().create_timer(.85).timeout
	verify(not g.wait_save,"Verzögertes Speichern")
	pointer("submit")
	for ix in 3:pointer("check"+str(ix))
	pointer("finish")
	await get_tree().create_timer(.72).timeout
	await shot("siegel")
	pointer("feedback")
	put(0,"Test zum Feedback")
	put(1,"Test zu den Aufgaben")
	pointer("savefeedback")
	verify(g.s.reflected,"Feedback gespeichert")
	g.go("options")
	ck("opt2")
	verify(not g.moving,"Bewegung aus")
	ck("opt2")
	g.go("map")
	await get_tree().create_timer(.62).timeout
	verify(g.lamp_counts[0]==1,"Druckerei trägt ein Siegel")
	g.music.stop()
	g.auto=true
	finish_test()

func private_updates(u):
	# A placeholder, not a credential. The --testlauf engine never opens a socket.
	var key="github_pat_"+"fixture".repeat(4)
	var tag="v12.3.11"
	var asset={"id":12345,"name":"FLUX-12.3.11.exe","state":"uploaded","size":90,"digest":"sha256:"+"2".repeat(64),"browser_download_url":"https://github.com/"+u.DEFAULT+"/releases/download/"+tag+"/FLUX-12.3.11.exe"}
	var data={"tag_name":tag,"draft":false,"prerelease":false,"assets":[asset]}
	put(1,key)
	ck("check")
	verify(u.busy and u.credential==key and u.token.secret,"Privat, genau eine Freigabe")
	verify(key not in JSON.stringify(game.s),"Kein Token im Spielstand")
	u.completed(0,200,[],JSON.stringify(data).to_utf8_buffer())
	verify(u.phase=="ready" and u.auth_allowed(u.api("assets/12345"),true),"Nur gewählte Datei")
	verify(not u.auth_allowed(u.api("assets/12346"),true) and not u.auth_allowed(asset.browser_download_url,true),"Kein fremdes Ziel")
	ck("download")
	verify(u.credential=="" and u.busy,"Vergiss Token nach Dateianfrage")
	u.completed(HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED,302,["Location: https://release-assets.githubusercontent.com/asset?dummy=1"],PackedByteArray())
	verify(u.forwarded and u.busy and u.credential=="","Genau eine anonyme Weiterleitung")
	u.completed(HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED,302,["Location: https://release-assets.githubusercontent.com/asset"],PackedByteArray())
	verify(not u.busy and u.phase=="error","Zweite Weiterleitung abgelehnt")
	put(1,key)
	ck("check")
	u.completed(0,200,[],JSON.stringify(data).to_utf8_buffer())
	ck("back_settings")
	verify(u.credential=="" and u.phase=="idle","Token beim Verlassen verworfen")
	ck("updates")
	put(1,key)
	ck("check")
	var old=data.duplicate(true)
	old.tag_name="v2.4.0"
	u.completed(0,200,[],JSON.stringify(old).to_utf8_buffer())
	verify(u.phase=="current" and u.credential=="" and not game.hooks.has("download"),"Kein Rückschritt zur GitHub-Version")
	await shot("update-local")
	put(0,"example/Aufstieg")
	put(1,key)
	ck("check")
	verify(not u.busy and u.phase=="error" and u.credential.is_empty(),"Kein Token für Fremdprojekte")

func options_test(resume):
	var g=game
	g.set_process(false)
	var u=g.updater
	var d=g.display_options
	if resume:
		verify(d.cfg.window==1080 and d.cfg.aa==1 and not d.cfg.sharp,"Anzeige gespeichert")
		verify(u.repo=="example/Aufstieg" and not u.busy and u.phase=="idle","Repository ohne automatischen Abruf")
		return
	await shot("titel")
	ck("options")
	await shot("einstellungen")
	ck("display")
	await shot("anzeige")
	verify(g.screen=="display" and g.home_return=="home","Bildschirmmenü")
	verify(d.pick_window(2160,Vector2i(3840,2110))==Vector2i(2560,1440),"Fenster passt")
	verify(d.scale_for(2160,1080)==.5 and d.scale_for(2160,0)==1. and d.scale_for(1080,2160)==1.,"3D-Skalierung")
	ck("resolution1080")
	ck("aa1")
	ck("sharp")
	verify(g.get_window().msaa_3d==1 and d.cfg.window==1080 and g.back.material==null,"Bildschirmeinstellungen")
	ck("settings")
	ck("updates")
	await shot("update")
	verify(g.screen=="updates" and not u.busy and u.repo==u.DEFAULT,"Offline-Start")
	await private_updates(u)
	for bad in ["",".././../","https://example.com/abc/def","file:///data","g/a?f=2","g/a#token","https://github.com/x/y/releases","api:password@github.com","x/y/..","test\\bad","x/..","a/."]:
		verify(u.repository(bad)=="","Ungültige Adresse")
	for good in ["example/Aufstieg","https://github.com/example/Aufstieg/","example/Aufstieg.git"]:
		verify(u.repository(good)=="example/Aufstieg","GitHub-Adresse")
	for tag in ["v2.3.0-beta.0","2.-1.0","../Aufstieg","v1.2.3.4","v.1.3","v02.4.0","v2.4.0?f=2"]:
		verify(u.version(tag).is_empty(),"Ungültige Version")
	verify(u.newer("v2.10.0","2.9.9") and not u.newer("v2.2.0","2.3.0") and not u.newer("2.3.0","2.3.0"),"Versionsvergleich")
	put(0,"https://other.example/x/y")
	ck("check")
	verify(not u.busy and u.phase=="error","Kein Abruf fremder Quellen")
	put(0,"https://github.com/example/Aufstieg")
	ck("check")
	verify(u.busy and u.phase=="checking" and u.repo=="example/Aufstieg","Manuell suchen")
	u.completed(0,404,[],PackedByteArray())
	verify(not u.busy and u.phase=="error" and u.notice.contains("404"),"Kein Release")
	ck("check")
	u.completed(0,200,[],"{".to_utf8_buffer())
	verify(u.phase=="error" and not u.busy,"Unlesbare Antwort")
	var blob="Nur ein lokales Testpaket"
	var tag="v12.3.10"
	var asset={"name":"Aufstieg-Freunde.zip","state":"uploaded","size":blob.length(),"digest":"sha256:"+blob.sha256_text(),"browser_download_url":"https://github.com/example/Aufstieg/releases/download/"+tag+"/Aufstieg-Freunde.zip"}
	var data={"tag_name":tag,"draft":false,"prerelease":false,"assets":[asset]}
	var malformed=data.duplicate(true)
	malformed.assets[0].digest="sha256:123"
	verify(u.interpret(malformed,u.repo,u.installed).phase=="manual","Kein Download ohne SHA-256")
	malformed.assets[0].digest=asset.digest
	malformed.assets[0].browser_download_url="https://invalid.example/file"
	verify(u.interpret(malformed,u.repo,u.installed).phase=="manual","Nur das gewählte Projekt")
	malformed.prerelease=true
	verify(u.interpret(malformed,u.repo,u.installed).phase=="error","Keine Vorabversion")
	verify(u.interpret(data,u.repo,"13.1.1").phase=="current","Kein Downgrade")
	ck("check")
	u.completed(0,200,[],JSON.stringify(data).to_utf8_buffer())
	await shot("verfuegbar")
	verify(g.hooks.has("download") and u.phase=="ready" and u.latest.hash==blob.sha256_text(),"Freigegebene Datei")
	ck("download")
	# Fixtures only. Re-run the corrupt download even if a previous test
	# already verified the exact same content in the dedicated test folder.
	if u.phase=="done":
		verify(u.destination.begins_with(g.dir+"Updates/"),"Getrenntes Testverzeichnis")
		if u.destination.begins_with(g.dir+"Updates/"):DirAccess.remove_absolute(u.destination)
		ck("check")
		u.completed(0,200,[],JSON.stringify(data).to_utf8_buffer())
		ck("download")
	verify(u.phase=="loading" and u.temp.ends_with(".zip.part"),"Erst Datei in Prüfung")
	var temp=u.temp
	var file=FileAccess.open(temp,FileAccess.WRITE)
	file.store_string(blob.replace("N","X"))
	file.close()
	u.completed(0,200,[],PackedByteArray())
	verify(u.phase=="error" and not FileAccess.file_exists(temp) and not FileAccess.file_exists(u.destination),"Falscher Hash verworfen")
	ck("check")
	u.completed(0,200,[],JSON.stringify(data).to_utf8_buffer())
	ck("download")
	file=FileAccess.open(u.temp,FileAccess.WRITE)
	file.store_string(blob)
	file.close()
	u.completed(0,200,[],PackedByteArray())
	verify(u.phase=="done" and g.hooks.has("update_folder") and u.verify_file(u.destination,u.latest),"Geprüfter Download")
	await shot("gespeichert")
	ck("check")
	ck("back_settings")
	verify(not u.busy and g.screen=="options","Abbruch beim Verlassen")
	ck("back")
	verify(g.screen=="home","Zurück zum Startmenü")
	logline("ANZEIGE    Auflösung, MSAA, Quelle, Versionen, Abbruch und SHA-256")
