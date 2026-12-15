extends Node

## Keyboard-only integration path. Drive full press/release pairs through the
## viewport so shortcuts, focus, text editing and native controls all compete
## exactly as in a real window. Only runs with --testlauf --tasten.
var test
var g
var visits=0
var pages=0
var events=0

func key(code,reverse=false,letter=0):
	events+=1
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=code
		e.physical_keycode=code
		e.shift_pressed=reverse
		e.unicode=letter
		if code>=KEY_0 and code<=KEY_9:e.unicode=code
		get_viewport().push_input(e,true)

func owner():
	return get_viewport().gui_get_focus_owner()

func reach(node):
	for i in 200:
		if node==owner():return true
		key(KEY_TAB)
	test.verify(false,"Tab springt über "+str(g.hooks.find_key(node))+" in "+g.screen)
	return false

func click(id):
	if id not in g.hooks:
		test.verify(false,"Fehlende Taste "+id+" in "+g.screen)
		return
	if reach(g.hooks[id]):key(KEY_ENTER)

func check(page):
	test.verify(g.screen==page,"Erwartet "+page+", erhalten "+g.screen)

func collect(parent,list):
	for child in parent.get_children():
		if not child is Control or not child.is_visible_in_tree():continue
		if child is Button:
			if not child.disabled and child.mouse_filter!=Control.MOUSE_FILTER_IGNORE:list.append(child)
		elif child is LineEdit or child is TextEdit or child is HSlider:list.append(child)
		else:collect(child,list)

func audit():
	var list=[]
	collect(g.stage,list)
	var seen=[]
	for i in list.size()+3:
		key(KEY_TAB)
		var b=owner()
		if not b:break
		if b in seen:break
		seen.append(b)
		test.verify(not (b is Button and b.disabled),"Gesperrtes Ziel im Fokus")
	for b in list:
		test.verify(b in seen,"Unerreichbar in "+g.screen+" / "+str(g.hooks.find_key(b)))
	pages+=1
	visits+=list.size()
	test.check_layout()

func begin(probe):
	test=probe
	g=probe.game
	g.set_process(false)
	check("home")
	key(KEY_TAB)
	test.verify(owner()==g.hooks.sprint,"Erster Tab startet beim Sprint")
	key(KEY_DOWN)
	test.verify(owner()==g.hooks.setup,"Pfeil zur Konfiguration")
	await test.shot("fokus")
	key(KEY_TAB,true)
	test.verify(owner()==g.hooks.sprint,"Shift-Tab")
	key(KEY_TAB,true)
	test.verify(owner()==g.hooks.options,"Umlauf rückwärts")
	key(KEY_KP_ENTER)
	check("options")
	var sound=g.sound
	key(KEY_TAB)
	key(KEY_ENTER)
	test.verify(owner()==g.hooks.opt0 and sound!=g.sound,"Ton geändert und Fokus bleibt")
	key(KEY_SPACE)
	test.verify(sound==g.sound,"Leertaste schaltet Ton wieder ein")
	audit()
	key(KEY_ESCAPE)
	audit()
	click("setup")
	audit()
	click("pace2")
	test.verify(g.memory.profile.config.pace==2 and owner()==g.hooks.pace2,"Tempo und Fokus erhalten")
	key(KEY_LEFT)
	key(KEY_ENTER)
	test.verify(g.memory.profile.config.pace==1,"Pfeil nach links")
	click("guide")
	audit()
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	click("train_menu")
	audit()
	click("study")
	check("study")
	audit()
	click("plan")
	audit()
	click("course")
	await get_tree().process_frame
	key(KEY_PAGEDOWN)
	await get_tree().process_frame
	test.verify(owner() is ScrollContainer and owner().scroll_vertical>200,"Bild ab in langer Liste")
	key(KEY_HOME)
	test.verify(owner().scroll_vertical==0,"Pos1 zur ersten Zeile")
	reach(g.hooks.deep8)
	await get_tree().process_frame
	await get_tree().process_frame
	var sc=g.keys.parent_scroll(owner())
	test.logline("Scroll "+str(sc.scroll_vertical)+" "+str(sc.get_global_rect())+" -> "+str(owner().get_global_rect()))
	test.verify(sc.scroll_vertical>0 and sc.get_global_rect().encloses(owner().get_global_rect()),"Fokus scrollt neue Zeile ins Bild")
	key(KEY_ENTER)
	await get_tree().process_frame
	await get_tree().process_frame
	test.verify(owner()==g.hooks.deep8 and g.keys.parent_scroll(owner()).scroll_vertical>0,"Markierte Zeile beim Neuzeichnen behalten")
	await test.shot("liste")
	audit()
	click("dates")
	audit()
	click("shifts")
	audit()
	click("sources")
	audit()
	key(KEY_END)
	key(KEY_ENTER)
	test.verify(g.edits.size()==1 and not g.edits[0].editable,"Lizenzen per Tastatur")
	audit()
	key(KEY_END)
	key(KEY_TAB,true)
	key(KEY_ENTER)
	check("sources")
	key(KEY_ESCAPE)
	check("study")
	click("exam")
	audit()
	click("drill")
	audit()
	click("hallhome")
	key(KEY_ESCAPE)
	click("map")
	check("map")
	audit()
	click("pinma")
	audit()
	click("case0")
	check("play")
	key(KEY_2)
	test.verify(g.run.phase=="intro","Ziffern wählen keine Antworten")
	key(KEY_F8)
	test.verify(g.timing.paused,"F8")
	key(KEY_TAB,true)
	test.verify(owner()==g.hooks.pace_save,"Pause bleibt im Dialog")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	test.verify(not g.timing.paused,"Abschicken im Pausendialog")
	var intro=g.choice_order()
	var first=intro.find(g.task.right)
	test.verify(g.hooks["a"+str(g.task.right)].position.y==477+109*first,"Sichtbare Zeile entspricht QWE")
	key(g.PICK[first])
	test.verify(g.run.phase=="lesson" and g.run.guess==g.task.right,"QWE zum Fall")
	reach(g.knobs[0])
	var n=g.knobs[0].value
	key(KEY_LEFT)
	test.verify(g.knobs[0].value==n-1,"Regler")
	click("next")
	var order=g.choice_order()
	var wrong=(g.task.correct+1)%3
	key(g.PICK[order.find(wrong)])
	test.verify(g.run.phase=="hint" and g.choice_order()==order and g.run.last_wrong==wrong,"Gleiche Reihenfolge für den Hinweis")
	key(g.PICK[order.find(wrong)])
	test.verify(g.run.errors==1,"Gesperrte Zeile ignoriert dieselbe Taste")
	key(g.PICK[order.find(g.task.correct)])
	click("next")
	test.verify(g.run.phase=="transfer","Freitext")
	reach(g.edits[0])
	key(KEY_2)
	key(KEY_5)
	key(KEY_TAB)
	for ch in "qwe flux":
		key(ch.to_upper().unicode_at(0),false,ch.unicode_at(0))
	await get_tree().process_frame
	test.verify(g.edits[0].text=="25" and g.edits[1].text=="qwe flux","Schreiben ohne Kurzbefehle")
	key(KEY_TAB)
	test.verify(owner()==g.hooks.submit,"Tab aus mehrzeiligem Feld")
	await test.shot("eingabe")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check("home")
	click("play_menu")
	audit()
	click("games")
	audit()
	key(KEY_Q)
	check("flight")
	audit()
	click("start")
	if g.activities.flight.logic.race.phase=="count":key(KEY_SPACE)
	key(KEY_K)
	audit()
	click("digit0")
	key(KEY_3)
	key(KEY_BACKSPACE)
	test.verify(g.activities.flight.logic.race.draft=="7","Ziffernfeld und Direktwahl")
	key(KEY_ESCAPE)
	audit()
	click("exit_run")
	key(KEY_ESCAPE)
	check("games")
	key(KEY_W)
	check("press")
	audit()
	click("tip")
	key(KEY_ENTER)
	test.verify(g.activities.press.selected>=0,"Wort wählen und mit Enter korrigieren")
	audit()
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_E)
	check("radio")
	audit()
	key(KEY_ESCAPE)
	key(KEY_R)
	check("market")
	audit()
	key(KEY_E)
	test.verify(g.activities.market.a.price==2,"Preis über E")
	click("location")
	audit()
	click("cancel")
	key(KEY_ESCAPE)
	check("games")
	click("post")
	audit()
	key(KEY_HOME)
	var expected=g.post_keys[g.post_index()]
	for col in expected:key(g.PICK[col])
	test.verify(owner()==g.hooks.post_send,"Wortgruppen nacheinander mit QWE")
	key(KEY_ENTER)
	test.verify(g.hooks.has("post_next"),"Sprachpost über Tastatur")
	key(KEY_ESCAPE)
	click("blitz")
	audit()
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check("home")
	key(KEY_ENTER)
	check("sprint")
	var r=g.runner
	key(KEY_SPACE)
	for i in 100:r.run_frame(.01)
	key(KEY_SHIFT)
	test.verify(r.slide>0. and r.buff==0.,"Shift rutscht")
	key(KEY_TAB)
	test.verify(r.paused and owner()==g.hooks.resume,"Tab zur Laufpause")
	audit()
	click("resume")
	for i in 5:
		for frame in 1000:
			if r.phase=="choice":break
			if r.phase=="think":key(KEY_SPACE)
			r.run_frame(.04)
		test.verify(r.phase=="choice","Torauswahl "+str(i))
		var q=r.lap.question
		key(KEY_1)
		test.verify(r.phase=="choice","Keine Zahlenkürzel")
		if i==0:
			key(KEY_TAB)
			key(KEY_RIGHT)
			test.verify(owner()==g.hooks.gate2 and r.selected==2,"Tor mit Pfeil und Fokus wählen")
			await test.shot("tor")
		key(g.PICK[int(q.correct)])
		test.verify(r.phase=="feedback" and r.lap.feedback.correct,"Q/W/E trifft")
		if i==1:
			key(KEY_TAB)
			key(KEY_ENTER)
		else:key(KEY_SPACE)
		await get_tree().process_frame
	for i in 400:
		if g.screen!="sprint":break
		r.run_frame(.04)
	check("results")
	audit()
	click("home")
	test.logline("%d Tastendrücke, %d aktive Steuerelemente in %d Ansichten"%[events,visits,pages])
	test.finish_test()
