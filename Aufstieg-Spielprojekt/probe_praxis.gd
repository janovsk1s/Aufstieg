extends Node

## Exercise the same keyboard, controls and saved-data readers as the game.
## Invoked only for an isolated --testlauf --praxis.
var t
var g
var lab

func key(code,typed=0,control=false):
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		event.unicode=typed
		event.ctrl_pressed=control
		get_viewport().push_input(event,true)

func begin(test):
	t=test
	g=test.game
	g.set_process(false)
	lab=g.praxis
	t.verify(lab.pairs.size()==93 and g.syllabus.size()==93,"93 Lernziele")
	g.save_game() # Include the normal settings stored on every disk write.
	var before=g.s.duplicate(true)
	key(KEY_P)
	t.verify(g.screen=="course" and g.pf=="ma" and g.hooks.praxis0.has_focus(),"P zur ersten Aufgabe")
	for i in [3,2,1,0]:
		key(g.GAME_KEYS[i])
		t.verify(g.pf==g.CODES[i] and g.hooks.praxis0.has_focus(),"Fachwechsel "+str(i))
		key(KEY_ENTER)
		t.verify(g.screen=="praxis" and lab.row.f==g.CODES[i],"Direkt im Fach")
		key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	t.verify(g.screen=="home","Über Stoffliste zum Start")
	g.go("study")
	t.ck("quick")
	t.ck("praxis0")
	t.ck("back")
	t.ck("back")
	t.verify(g.screen=="study","Zur aufrufenden Lernzentrale")
	var seen={}
	var total=0
	var numeric=0
	var shots=[6,29,30,37,40,41,48,49,51,57,68,77,84,85]
	for f in g.CODES:
		g.open_course(f)
		await get_tree().process_frame
		var rows=g.topics(f)
		t.check_layout()
		if f=="ma":await t.shot("stoff")
		for i in rows.size():
			var n=g.syllabus.find(rows[i])
			if "--bilder" in OS.get_cmdline_user_args() and n not in shots:continue
			var hook="praxis"+str(i)
			g.keys.select(g.hooks[hook])
			key(KEY_ENTER)
			t.verify(g.screen=="praxis" and lab.row==rows[i] and not lab.revealed and not lab.second,"Start "+str(n))
			var tag=lab.pair.id+"."+str(int(lab.pair.variant))
			t.verify(tag not in seen and lab.pair.id.begins_with(f),"Fach und eindeutiger Impuls "+tag)
			seen[tag]=true
			var entry=lab.first
			t.verify(not entry[0].is_empty() and not lab.pair.change.is_empty() and not lab.pair.reason.is_empty(),"Beide Aufgaben "+tag)
			for stage in 2:
				var desc=rows[i].id+" Durchgang "+str(stage)
				t.verify(g.edits.size()==(2 if lab.expected!=null else 1) and g.edits[0].has_focus() and lab.second==bool(stage),"Tastatur "+desc)
				t.check_layout()
				if n==51:
					var spoken=lab.listening_text()
					t.verify(("dritte" if stage else "Bim") in spoken and "Formuliere" not in spoken,"Nur die Durchsage vorlesen")
					if g.hooks.has("transcript"):
						t.verify(spoken not in lab.question_label.text and g.hooks.has("speak"),"Zuerst hören")
						key(KEY_F6)
						t.verify(spoken in lab.question_label.text and g.edits[0].has_focus(),"Transkript anzeigen")
						key(KEY_F6)
						t.verify(spoken not in lab.question_label.text,"Transkript ausblenden")
					else:t.verify(spoken in lab.question_label.text,"Lesefassung ohne Stimme")
				key(KEY_F8)
				lab.tick(65.)
				t.verify(lab.timer_text.text=="1:05" and lab.ticking,"Stoppuhr "+desc)
				lab.pause()
				lab.tick(360.)
				t.verify(lab.elapsed==65. and not lab.ticking,"Pause "+desc)
				key(KEY_F8)
				lab.tick(4.)
				key(KEY_F8)
				if n in shots and stage==0:await t.shot("frage-"+str(n))
				var given="Here is my reasoning and my own proposed solution." if f=="ma" and g.english else "Unser Beispiel mit einem eigenen begründeten Lösungsvorschlag."
				if lab.expected!=null:
					numeric+=1
					t.put(1,"I double-check my method and my units here." if f=="ma" and g.english else "So überprüfe ich meinen Ansatz und meine Einheit.")
					t.put(0,"−")
					key(KEY_ENTER)
					t.verify(not lab.revealed and ("number" if f=="en" or g.english else "Zahl") in lab.alert.text,"Unvollständige Zahl "+desc)
					if not stage:
						var distractor=entry[2]
						var wrong=g.LEARN.parse_entry(distractor,g.LEARN.unit_of(distractor))
						t.put(0,str(wrong))
						key(KEY_KP_ENTER)
						t.verify(not lab.revealed and lab.alert.text==(g.lang.gates[tag][5] if g.english and f=="ma" else g.memory.hints[tag][0]),"Hinweis "+desc)
					given=str(lab.expected).replace(".",",").replace("-","−")
					t.put(0,given)
					lab.tick(.15)
					t.verify(not lab.revealed,"Noch Zeit für die nächste Ziffer "+desc)
					var longer=given+(",5" if given=="0" else "5")
					t.put(0,longer)
					lab.tick(.7)
					t.verify(not lab.revealed and g.edits[0].text==longer,"Richtiger Anfang allein zählt nicht "+desc)
					t.put(0,given)
					if (n==12 and not stage) or (n==24 and stage):
						key(KEY_F6)
						lab.tick(1.5)
						t.verify(not lab.revealed and not lab.auto_number,"F6 stoppt automatische Wertung "+desc)
						t.put(0,longer)
						key(KEY_ENTER)
						t.verify(not lab.revealed,"Im manuellen Modus ganze Eingabe prüfen "+desc)
						t.put(0,given)
						lab.tick(2.)
						t.verify(not lab.revealed,"Richtige Zahl wartet auf Enter "+desc)
						key(KEY_KP_ENTER)
						t.verify(lab.revealed and not lab.auto_number,"Strenge Abgabe per Enter "+desc)
						t.ck("edit")
						key(KEY_F6)
						t.put(0,given)
						key(KEY_KP_ENTER)
					else:lab.tick(.47)
				else:
					key(KEY_ENTER,0,true)
					t.verify(not lab.revealed and not lab.alert.text.is_empty(),"Erst selbst lösen "+desc)
					t.put(0,given)
					key(KEY_ENTER,0,true)
				t.verify(lab.revealed and lab.note==given and g.hooks.has("next"),"Lösung "+desc)
				if n==51:t.verify(lab.listening_text() in lab.question_label.text,"Durchsage beim Vergleich lesbar")
				t.verify(g.edits.size()==1 and not g.edits[0].editable and g.edits[0].get_theme_color("font_readonly_color")==g.INK,"Lesbarer eigener Text "+desc)
				t.verify(g.hooks.next.has_focus() and not lab.ticking and lab.elapsed==69.,"Fokus nach Antwort "+desc)
				t.check_layout()
				if n in shots and stage==1:await t.shot("vergleich-"+str(n))
				t.ck("edit")
				t.verify(g.edits[0].text==given and not lab.revealed,"Bearbeiten "+desc)
				t.ck("show")
				t.check_layout()
				key(KEY_ENTER)
				total+=1
			t.verify(g.screen=="course" and g.hooks[hook].has_focus(),"Stoffliste und Fokus "+str(n))
			await get_tree().process_frame
			if t.fail>12:
				t.finish_test()
				return
	if "--bilder" not in OS.get_cmdline_user_args():
		t.verify(total==186 and numeric==108,"Alle Eingaben der Praxisprobe")
	g.open_course("ma")
	g.keys.select(g.hooks.praxis29)
	key(KEY_ENTER)
	t.put(0,"-1")
	lab.tick(.09)
	key(KEY_ESCAPE)
	lab.tick(5.)
	t.verify(g.screen=="course" and g.hooks.praxis29.has_focus(),"Escape und Rücksprung")
	var after=g.s.duplicate(true)
	var meta=after.get("practice_review",{})
	t.verify(not meta.is_empty() and meta.events.size()>=total,"Pro Aufgabe nur ein Erstversuch")
	t.verify(not JSON.stringify(meta).contains("Unser Beispiel") and not JSON.stringify(meta).contains("Here is my reasoning"),"Kein Text in Statistik")
	after.erase("practice_review")
	t.verify(after==before,"Keine Selbstauskunft, Note, automatische Textspeicherung oder Änderung der Spielwertung")
	g.go("dates")
	await t.shot("termine")
	g.go("plan")
	await t.shot("woche")
	g.go("book")
	await t.shot("bilanz")
	t.logline("PRAXIS   %d Aufgaben, %d Zahlen und %d offene Antworten"%[total,numeric,total-numeric])
	check_saved_questions()
	await check_bookmark()
	t.finish_test()

func check_bookmark():
	g.open_course("ma")
	g.keys.select(g.hooks.praxis30)
	key(KEY_ENTER)
	t.ck("show")
	g.keys.select(g.hooks.bookmark)
	key(KEY_ENTER)
	t.verify(g.hooks.bookmark.has_focus() and lab.bookmark_key() in g.memory.profile.bookmarks,"Vormerken im Dialog")
	await t.shot("merken")
	key(KEY_ENTER)
	t.verify(g.memory.profile.bookmarks.is_empty(),"Vormerkung entfernen")
	key(KEY_ESCAPE)
	t.verify(g.screen=="course" and g.hooks.praxis30.has_focus(),"Vormerkung ohne Ortswechsel")

func check_saved_questions():
	var old={"id":"de10","variant":2,"typed":true,"answer":"17"}
	var fresh=old.duplicate()
	fresh.edition=1
	t.verify("432" in g.library_item(old)[0] and "522" in g.library_item(fresh)[0],"Alte und neue Textaufträge")
	old.edition=0
	t.verify("415" in g.memory.diagnosis(old) and "505" in g.memory.diagnosis(fresh),"Alte und neue Hinweise")
	var previous={"id":"ma0","variant":7,"edition":1,"answer":"60 €","typed":false}
	t.verify(("0.01x²" if g.english else "0,01x²") in g.library_item(previous)[0] and ("quadratic" if g.english else "quadratische") in g.memory.diagnosis(previous,true),"Alter Kostenansatz")
	previous.edition=2
	t.verify(("0.0005x³" if g.english else "0,0005x³") in g.library_item(previous)[0] and "20³" in g.memory.diagnosis(previous,true),"Neuer Kostenansatz")
	var original=g.s
	g.s=original.duplicate(true)
	g.s.sessions.de9={"phase":"transfer","short":false,"answer":"Im alten Entwurf kommt Anna früher.","trial":0,"follow":0,"flags":[false,false,false],"version":0}
	g.enter("de9")
	t.verify("Anna möchte" in g.task.transfer and "Anna" in g.edits[0].text,"Alter Entwurf")
	t.verify(g.choice_order()==[0,1,2],"Altes Antwortschema")
	for perm in [[1,0,2],[2,1,0],[0,2,1],[2,0,1],[1,2,0]]:
		g.run.order=JSON.parse_string(JSON.stringify(perm))
		t.verify(g.choice_order()==perm,"Gespeicherte QWE-Folge "+str(perm))
	for bad in [null,[0,0,1],[3,2,0],[null,1,2],[1,0],[2.,1.5,0.]]:
		g.run.order=bad
		t.verify(g.choice_order()==[0,1,2],"Ungültige Folge "+str(bad))
	g.enter("de9",true)
	t.verify("Mila will" in g.task.transfer and g.run.has("order"),"Neu formulierter Auftrag")
	g.s=original
