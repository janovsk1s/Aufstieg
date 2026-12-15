extends Node

var g
var test
var args
func begin(t):
	test=t
	g=t.game
	args=OS.get_cmdline_user_args()
	g.set_process(false)
	if "--relay" in args:
		await run_relay("--weiter" in args)
	elif "--rush" in args:
		await run_rush("--weiter" in args)
	elif "--serie" in args:
		await run_series("--weiter" in args)
	elif "--warum" in args:
		await run_explain()
	elif "--himmel" in args:
		await run_horizon()
	elif "--minute" in args:
		await run_minute("--weiter" in args)
	elif "--zeiten" in args:
		await run_history()
	elif "--wechsel" in args:
		if "--weiter" in args:await resume_all()
		else:await change_games()
	elif "--markt" in args:
		await run_market()
	elif "--funk" in args:
		await run_radio()
	elif "--druck" in args:
		await run_press()
	elif "--weiter" in args:
		await resume_flight()
	else:await run_flight()
	test.finish_test()

func key(k):
	var vp=get_viewport()
	for down in [true,false]:
		var ev=InputEventKey.new()
		ev.keycode=k
		ev.physical_keycode=k
		if k>=KEY_0 and k<=KEY_9:ev.unicode=k
		ev.pressed=down
		vp.push_input(ev,true)

func step(t):
	while t>.0001:
		var dt=minf(t,1./60.)
		g._process(dt)
		t-=dt

func input_number(v):
	# Saved integer answers come back as floats. A decimal point is not a digit key.
	test.verify(float(v)==float(int(v)),"Ganze Zahl im Ringflug")
	for ch in str(int(v)):
		if ch=="-":key(KEY_MINUS)
		else:key(KEY_0+int(ch))

func run_relay(resume):
	key(KEY_Q)
	var flight=g.activities.flight
	var a=flight.relay
	var engine=a.engine
	if resume:
		var saved=engine.run
		test.verify(saved.hits==7 and saved.draft=="-" and saved.lives==2,"Kette gespeichert")
		test.pointer("relay")
		await test.shot("relay-saved")
		key(KEY_ENTER)
		key(KEY_BACKSPACE)
		input_number(saved.q.value)
		test.verify(saved.hits==8 and engine.stage()==3,"Kette fortgesetzt")
		step(saved.time+.5)
		test.verify(saved.lives==1 and saved.phase=="feedback" and saved.timeouts==1,"Reserve erschöpft")
		key(KEY_ENTER)
		step(.6)
		key(KEY_0)
		key(KEY_ENTER)
		test.verify(saved.lives==0 and a.state=="feedback","Keine Leben")
		key(KEY_ENTER)
		test.verify(a.state=="result" and engine.best(2).hits==8 and engine.profile.last.mistakes.size()==3,"Eigene Rekorde")
		await test.shot("relay-result")
		key(KEY_W)
		key(KEY_RIGHT)
		test.verify(a.inspect==1 and a.state=="review","Fehlerarchiv")
		await test.shot("relay-review")
		key(KEY_ESCAPE)
		key(KEY_R)
		test.verify(engine.run.hits==0 and engine.run.level==2,"Noch einmal")
		step(.81)
		input_number(engine.run.q.value)
		key(KEY_ESCAPE)
		test.ck("finish_series")
		test.verify(engine.best(2).hits==8 and engine.profile.last.hits==1,"Bestwert bleibt")
		key(KEY_ESCAPE)
		key(KEY_ESCAPE)
		test.verify(flight.menu=="config" and flight.logic.race.draft=="-" and g.theatre.kind=="flug","Alter Ringflug bleibt erhalten")
		test.ck("start")
		test.verify(flight.logic.race.draft=="-" and g.theatre.back.visible,"Rückkehr zur Flugansicht")
		return
	await test.shot("relay-config")
	test.ck("start")
	if flight.logic.race.phase=="count":key(KEY_SPACE)
	key(KEY_MINUS)
	key(KEY_ESCAPE)
	test.ck("exit_run")
	var original=JSON.stringify(flight.logic.profile)
	key(KEY_C)
	test.verify(flight.menu=="relay" and g.theatre.kind=="relay","C öffnet Relay auch mit gespeichertem Flug")
	key(KEY_A)
	test.verify(not engine.profile.adaptive,"A für feste Zeit in Relay")
	test.ck("relay_pace")
	test.verify(engine.profile.adaptive,"Relay wieder adaptiv")
	test.ck("relay_level2")
	engine.rng.seed=123843
	await test.shot("relay")
	key(KEY_ENTER)
	var r=engine.run
	test.verify(r.lives==3 and r.level==2 and engine.stage()==1,"Start")
	key(KEY_K)
	test.ck("digit11")
	test.ck("digit1")
	test.verify(r.draft=="8","Ziffernfeld")
	await test.shot("relay-keys")
	key(KEY_BACKSPACE)
	key(KEY_K)
	key(KEY_F)
	test.verify(not a.prop.visible and not g.theatre.back.visible,"Fokus")
	await test.shot("relay-focus")
	key(KEY_F)
	test.verify(a.prop.visible and g.theatre.back.visible,"Motiv zurück")
	var slowest=0
	for i in 7:
		step(.81)
		if i==3:
			await test.shot("relay-double")
			test.verify(r.q.steps.size()==2,"Zwei Schritte")
			var q=r.q
			input_number(0)
			key(KEY_ENTER)
			var saved_time=r.time
			step(2.)
			test.verify(r.lives==2 and r.phase=="feedback" and r.time==saved_time,"Nachrechnen pausiert")
			await test.shot("relay-wrong")
			key(KEY_ENTER)
			test.verify(r.q.a==q.a and r.q.steps.size()==2 and r.q!=q,"Andere Aufgabe am gleichen Kettenglied")
			step(.98)
		var answer=int(r.q.value)
		var then=Time.get_ticks_usec()
		input_number(answer)
		slowest=maxi(slowest,Time.get_ticks_usec()-then)
		test.verify(r.hits==i+1 and r.q.a==answer and r.draft=="" and r.age==0.,"Sofort nächste Zahl")
		if i==1:
			await test.shot("relay-hit")
			key(KEY_5)
			test.verify(r.hits==1 and r.draft==str(answer)+"5","Ziffernfolge zurückgenommen")
			key(KEY_BACKSPACE)
			test.verify(r.hits==2 and r.q.a==answer,"Korrektur")
		await get_tree().process_frame
	step(.42)
	key(KEY_KP_SUBTRACT)
	var age=r.age
	flight.action("pause")
	step(3.)
	test.verify(a.state=="pause" and r.age==age,"Fensterwechsel pausiert")
	await test.shot("relay-pause")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.verify(flight.menu=="config" and JSON.stringify(flight.logic.profile)==original,"Ringflug unverändert")
	test.logline("RELAY   sofortige Eingabe bis sichtbarer Formel, max. "+str(slowest)+" µs für 7 Antworten vor Bildausgabe")
	g.save_game()

func run_flight():
	await test.shot("home")
	test.pointer("play_menu")
	test.pointer("games")
	await test.shot("hub")
	test.pointer("flight")
	await test.shot("config")
	var a=g.activities.flight
	var m=a.logic
	test.ck("level1")
	test.ck("timer2")
	test.ck("level0")
	test.ck("timer1")
	test.pointer("start")
	var r=m.race
	test.verify(r.warm==2 and r.phase=="solve" and r.limit==0.,"Aufwärmen")
	await test.shot("warm")
	for j in 2:
		key(KEY_8 if int(r.q.value)==9 else KEY_9)
		key(KEY_BACKSPACE)
		input_number(int(r.q.value))
		key(KEY_ENTER)
		test.verify(r.phase==("count" if j==1 else "solve") and r.last.ok,"Aufwärmen ohne Eingabepause")
		step(.87)
	test.verify(r.phase=="count" and r.log.is_empty(),"Start nach Aufwärmen")
	await test.shot("count")
	step(2.1)
	test.verify(r.phase=="solve" and r.limit>0.,"Echter Countdown")
	step(r.limit*.4)
	await test.shot("solve")
	test.pointer("pause_run")
	test.verify(a.paused,"Maus pausiert")
	var value=r.age
	step(3.)
	test.verify(r.age==value,"Pause hält Uhr")
	await test.shot("pause")
	test.ck("keys")
	key(KEY_ESCAPE)
	test.verify(not a.paused and m.profile.config.keys,"Tastenfeld")
	test.ck("digit1" if int(r.q.value)==7 else "digit0")
	await test.shot("keypad")
	test.ck("digit11")
	test.verify(r.draft=="","Löschen")
	key(KEY_K)
	for i in 10:
		if i==1:
			step(r.limit)
			test.verify(r.phase=="repair" and r.last.timeout and not r.last.ok,"Unbeantwortet")
			await test.shot("timeout")
			step(10.)
			test.verify(r.phase=="repair","Beliebig langer Stopp")
			key(KEY_SPACE)
		elif i==2:
			input_number(int(r.q.value)+1)
			key(KEY_ENTER)
			test.verify(r.phase=="repair" and not r.last.timeout,"Falscher Versuch")
			await test.shot("mistake")
			test.ck("next")
		else:
			if i==4:test.verify(r.q.type==r.log[1].type,"Neues Beispiel nach zwei anderen")
			if i>0:step(1.38)
			if i==6:
				step(r.limit*.28)
				await test.shot("high")
			input_number(int(r.q.value))
			key(KEY_ENTER)
			test.verify(r.phase==("boost" if i==9 else "solve") and r.last.ok,"Treffer "+str(i))
			key(KEY_ENTER)
			if i==0:
				step(.48)
				await test.shot("boost")
			step(.77)
		await get_tree().process_frame
	test.verify(a.menu=="end" and m.profile.rounds==1,"Flugende")
	test.verify(m.profile.last.correct==8 and m.profile.last.misses==1 and m.profile.last.timeouts==1,"Getrennte Wertung")
	await test.shot("result")
	test.ck("round1")
	await test.shot("repair")
	test.ck("back")
	var before=m.profile.last.log.duplicate(true)
	var counts=m.profile.skills.duplicate(true)
	var history=m.profile.history.duplicate(true)
	test.pointer("practice")
	test.verify(m.race.has("practice"),"Nur Fehler")
	if m.race.has("practice"):
		await test.shot("remedy")
		input_number(int(m.race.q.value)+1)
		key(KEY_ENTER)
		test.verify(m.race.phase=="repair","Nachtraining Korrektur")
		key(KEY_ENTER)
		for index in [2,1]:
			var q=m.race.q
			var prev=before[index]
			test.verify(q.type==prev.type and int(q.numbers[3])==int(prev.variant) and q.form!=prev.form and m.race.limit==0.,"Gleicher Rechenweg mit neuen Zahlen")
			step(11.)
			input_number(int(q.value))
			key(KEY_ENTER)
			step(.78)
		test.verify(m.profile.last.log==before and m.profile.history==history and m.profile.skills==counts,"Rekorde und Versuche unberührt")
		test.verify(m.pending().is_empty() and m.race.is_empty() and a.menu=="end","Alle Fehler nachtrainiert")
		await test.shot("fixed")
	test.ck("history")
	await test.shot("history")
	test.ck("back")
	test.ck("topic5")
	test.ck("level2")
	test.ck("warm")
	test.ck("start")
	r=m.race
	key(KEY_SPACE)
	step(2.6)
	input_number(-95 if int(r.q.value)==-7 else -75)
	test.verify(r.draft in ["-75","-95"],"Negative Antwort")
	key(KEY_ESCAPE)
	test.ck("exit_run")
	await test.shot("continue")
	test.ck("back")
	test.verify(g.screen=="games","Zurück in Fachspiele")
	g.save_game()

func resume_flight():
	key(KEY_Q)
	var a=g.activities.flight
	var r=a.logic.race
	test.verify(r.get("draft","") in ["-75","-95"] and r.get("track",0)==5,"Flug gespeichert")
	test.ck("start")
	test.verify(absf(r.age-2.6)<.01 and r.level==2,"Zeit und Level")
	await test.shot("resume")
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.ck("reset")
	test.ck("confirm")
	test.verify(a.logic.race.is_empty() and a.logic.profile.rounds==1,"Rücksetzen erhält Ergebnisse")
	test.ck("timer0")
	test.ck("start")
	key(KEY_SPACE)
	step(12.)
	test.verify(a.logic.race.phase=="solve" and a.logic.race.limit==0.,"Freie Runde")
	test.ck("show")
	test.verify(a.logic.race.last.given and not a.logic.race.last.ok and a.showing_way,"Lösung nur Übung")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.ck("back")
	test.ck("back")
	test.verify(g.s.marks.is_empty() and g.s.proof.is_empty(),"Kein falsches Siegel")

func run_press():
	key(KEY_W)
	var a=g.activities.press
	test.verify(g.screen=="press","Druck geöffnet")
	await test.shot("proof")
	var total=0
	for j in a.data.size():
		test.verify(a.targets.size()==3 and a.line_count<700,"Korrekturstellen und Zeilen "+str(j))
		if j==0:
			test.pointer("word0")
			test.verify(a.draft.false_alarms.size()==1,"Fehlalarm")
			key(KEY_H)
			await test.shot("help")
		for i in 3:
			test.verify(a.line_count<700,"Textlänge "+str(j))
			var pos=a.targets[i]
			if j==0 and i==0:key(KEY_ENTER)
			else:test.pointer("word"+str(pos))
			test.verify(a.selected==i and a.order.size()==3,"Wort korrigieren")
			if j==0 and i==0:
				await test.shot("edit")
				key(g.PICK[a.order.find(1)])
				test.verify(a.selected==0 and a.draft.slips==1,"Fehlerbehandlung")
			if j==0:test.pointer("choice"+str(a.order.find(0)))
			else:key(g.PICK[a.order.find(0)])
			test.verify(a.tokens[pos]==a.row[3][i][0],"Wort gesetzt")
			test.check_layout()
			total+=1
			if j==0 and i==1:
				key(KEY_ESCAPE)
				key(KEY_W)
				test.verify(a.draft.fixed.size()==2,"Wiedereinstieg")
			await get_tree().process_frame
		test.verify(a.line_count<700 and a.draft.fixed.size()==3,"Gesetzte Zeilen")
		var sentence=" ".join(a.tokens)
		test.verify(sentence.ends_with(".") or sentence.ends_with("?“") or sentence.ends_with("?"),"Satzende "+sentence)
		if j==0 or j==6:await test.shot("correct"+str(j))
		test.ck("publish")
		step(.35)
		if j==1:await test.shot("printing")
		step(.5)
		test.verify(a.state=="done" and a.draft.published,"Gedruckt")
		if j==0:
			await test.shot("printed")
			test.verify(a.points()==210,"Druckpunkte")
		if j<a.data.size()-1:test.ck("next")
	test.verify(a.profile.best.size()==18,"18 Ausgaben abgeschlossen")
	test.ck("again")
	test.verify(a.draft.fixed.is_empty() and a.profile.best.size()==18,"Wiederspielen")
	test.logline("DRUCK   "+str(total)+" Korrekturen")

func run_radio():
	key(KEY_E)
	var a=g.activities.radio
	test.logline("FUNK   Stimmen "+str(a.voices.size()))
	test.verify(g.screen=="radio" and a.call.turn==0,"Funk geöffnet")
	await test.shot("call")
	key(KEY_F)
	test.verify(a.compose and not g.hooks.has("reply0"),"Antworten verdeckt")
	key(g.PICK[a.call.order.find(0)])
	test.verify(a.call.turn==0,"Kein blindes Durchklicken")
	await test.shot("speaking")
	test.pointer("compare")
	test.verify(not a.compose and g.hooks.has("reply0"),"Vergleich")
	test.ck("compose")
	test.verify(not a.profile.speak_first,"Direktantwort")
	if not a.voices.is_empty():
		test.ck("script")
		test.verify(a.profile.auto_voice and a.profile.listen_first and not a.reveal_text,"Hörmodus")
		await test.shot("listen")
		test.ck("script")
		test.ck("voice")
	for j in a.data.size():
		var marker=int(a.profile.index)
		for step_index in 2:
			var branches=a.row[4]
			test.verify(branches.size()==3 and branches[0].size()==5 and branches[1].size()==4 and branches[2].size()==4,"Daten")
			test.verify(a.inbound()==branches[0][step_index*2],"Eingangstext")
			for w in [1,2]:
				var pos=a.call.order.find(w)
				key(g.PICK[pos])
				test.verify(a.call.tried.has(w) and a.call.turn==step_index and a.call.follow==branches[w][1+step_index*2],"Antwort auf falsche Option")
				test.check_layout()
				if j==0 and step_index==0 and w==1:await test.shot("radio-repair")
			test.pointer("reply"+str(a.call.order.find(0)))
			test.verify(a.call.turn==step_index+1,"Nächster Schritt")
			test.check_layout()
		test.verify(a.row[5].size()==4 and a.call.parts.size()==5,"Vier Satzteile und eine Falle")
		var pos=a.call.parts.find(4)
		key(g.FRAGMENTS[pos])
		test.verify(a.call.built.size()==1,"Satzteil auswählen")
		key(KEY_BACKSPACE)
		test.verify(a.call.built.is_empty(),"Zurück")
		for i in [0,1,4,3]:test.ck("part"+str(a.call.parts.find(i)))
		test.ck("send")
		test.verify(a.call.hint and a.call.built==[0,1],"Präzises Feedback")
		if j==0:
			await test.shot("parts")
			key(KEY_ESCAPE)
			key(KEY_E)
			test.verify(a.call.built==[0,1],"Gespeicherte Satzteile")
		for i in [2,3]:key(g.FRAGMENTS[a.call.parts.find(i)])
		test.verify(a.sentence()==" ".join(a.row[5]),"Funkspruch "+str(j))
		test.check_layout()
		test.pointer("send")
		test.verify(a.call.turn==3 and int(a.profile.best[str(marker)])==0,"Fehlversuche")
		if j==0:await test.shot("connected")
		test.ck("again")
		for i in 2:key(g.PICK[a.call.order.find(0)])
		for i in 4:key(g.FRAGMENTS[a.call.parts.find(i)])
		key(KEY_ENTER)
		test.verify(a.profile.best[str(marker)]==3,"Drei Erstversuche")
		test.check_layout()
		if j<a.data.size()-1:test.ck("next")
		await get_tree().process_frame
	test.verify(a.profile.best.size()==12,"Gespräche vollständig")
	test.logline("FUNK   12 Anrufe  48 Rückfragen  12 Sätze")

func run_market():
	key(KEY_R)
	var m=g.activities.market
	test.verify(g.screen=="market","Markt startet")
	await test.shot("booth")
	test.ck("sign")
	test.ck("max")
	test.verify(g.s.shop.buy==27 and m.lamp.visible,"Schild und Budget")
	test.ck("price2")
	test.ck("forecast")
	await test.shot("shop-predict")
	test.ck("location")
	await test.shot("shop-choose")
	test.ck("cancel")
	test.ck("sign")
	test.ck("price1")
	test.ck("match")
	test.verify(m.a.buy==22,"Nachfrage abdecken")
	key(KEY_LEFT)
	test.verify(m.a.buy==21,"Weniger Hefte")
	key(KEY_ESCAPE)
	key(KEY_R)
	test.verify(m.a.buy==21,"Stand behalten")
	for market in 3:
		if market>0:
			test.ck("change")
			test.ck("stand"+str(market))
			test.ck("confirm")
		for n in [[35,12,50,8,23],[30,33,12,44,9],[35,18,50,21,6]][market]:
			m.bar.value=n
			step(.22)
			test.verify(m.a.buy==n,"Druckmenge")
			var total=m.a.stock+m.a.buy
			test.verify(m.books.filter(func(item):return item.visible).size()==total,"Bestand im Modell")
			if market==0 and m.a.index==0:await test.shot("books")
			var quote=g.shop_quote()
			test.pointer("sell")
			step(.67)
			if market==0 and m.a.index==0:await test.shot("sold")
			step(.68)
			test.verify(m.a.phase=="receipt" and m.a.cash==quote.cash,"Verkaufsbuchung")
			test.verify(m.books.filter(func(item):return item.visible).size()==m.a.stock,"Gedruckt minus verkauft im Modell")
			test.ck("next")
			test.check_layout()
			await get_tree().process_frame
		test.verify(m.a.won and m.a.wins==market+1,"Sieg "+str(market))
		test.logline("MARKT   "+str(market)+"   "+str(m.a.sold)+" Verkäufe   "+str(m.a.cash)+" Euro")
		if market==2:await test.shot("shop-win")
	test.ck("again")
	for j in 5:
		test.ck("sell")
		test.ck("next")
	test.verify(not m.a.won and m.a.wins==3,"Kein falscher Sieg")
	test.ck("done")
	test.verify(g.screen=="games","Zurück in der Halle")

func change_games():
	test.pointer("play_menu")
	test.pointer("games")
	for mode in ["blitz","post","science"]:
		test.pointer(mode)
		test.pointer("post_back" if mode=="post" else "back")
		test.verify(g.screen=="games",mode+" aus Halle")
	test.pointer("flight")
	test.pointer("workshop")
	test.pointer("back")
	test.verify(g.screen=="flight","Aus der Werkstatt zum Flug")
	key(KEY_ESCAPE)
	test.pointer("back")
	test.pointer("train_menu")
	test.pointer("study")
	for page in ["science","book","plan","exam"]:
		test.pointer(page)
		if page=="plan":
			test.pointer("course")
			test.pointer("dates")
		test.pointer("back")
		test.verify(g.screen=="study",page+" zur Zentrale")
	test.pointer("back")
	test.pointer("play_menu")
	test.pointer("map")
	for i in 4:
		var mode=g.FIELDS[i]
		test.pointer(mode)
		test.verify(g.screen==mode and g.theatre.visible and g.theatre.cam.current,"Karte "+mode)
		key(KEY_ESCAPE)
		test.verify(g.screen=="map" and not g.theatre.visible,"Karte zurück")
		test.pointer("pin"+g.CODES[i])
		await get_tree().process_frame
		test.check_layout()
		test.pointer("subjectgame")
		test.verify(g.screen==mode,"Viertel "+mode)
		test.pointer("back")
		test.verify(g.screen=="district","Zum Viertel zurück")
		test.pointer("back")
		await get_tree().process_frame
	test.pointer("home")
	test.pointer("setup")
	for i in 4:
		test.pointer("subject"+str(i+1))
		test.pointer("subjectgame")
		test.verify(g.screen==g.FIELDS[i],"Sprintoptionen")
		key(KEY_ESCAPE)
		test.verify(g.screen=="setup","Zum Sprint zurück")
		await get_tree().process_frame
	test.pointer("subject0")
	test.pointer("sprint")
	test.verify(g.city.visible and g.city.cam.current and not g.theatre.visible,"Kamera für Wien")
	step(.2)
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.verify(g.screen=="home","Sprint verlassen")
	key(KEY_W)
	test.verify(g.theatre.cam.current and not g.city.visible,"Kamera für Druckerei")
	var p=g.activities.press
	test.ck("word0")
	key(KEY_H)
	key(KEY_ENTER)
	key(g.PICK[p.order.find(0)])
	key(KEY_ESCAPE)
	key(KEY_E)
	var a=g.activities.radio
	key(g.PICK[a.call.order.find(0)])
	key(g.PICK[a.call.order.find(2)])
	key(KEY_ESCAPE)
	key(KEY_R)
	test.ck("sign")
	test.ck("max")
	test.ck("sell")
	key(KEY_ESCAPE)
	key(KEY_Q)
	test.ck("warm")
	test.ck("timer2")
	test.ck("start")
	key(KEY_SPACE)
	var m=g.activities.flight.logic
	for i in 10:
		step(.35)
		input_number(int(m.race.q.value)+(1 if i in [3,6,9] else 0))
		key(KEY_ENTER)
		if m.race.phase=="repair":key(KEY_ENTER)
		else:step(.81)
		await get_tree().process_frame
	test.ck("practice")
	input_number(int(m.race.q.value))
	key(KEY_ENTER)
	step(1.)
	input_number(-82 if int(m.race.q.value) in [-5,-52] else -52)
	key(KEY_ESCAPE)
	g.save_game()
	test.verify(m.race.has("practice") and m.race.practice==[6,9],"Nachtraining hat zwei Restaufgaben")
	test.logline("WECHSEL   12 Wege  4 Teilergebnisse  1 Sprint gespeichert")

func resume_all():
	key(KEY_Q)
	var m=g.activities.flight.logic
	test.verify(int(m.profile.last.correct)==7 and m.pending()==[6,9],"Ursprüngliches Ergebnis")
	test.ck("start")
	test.verify(m.race.get("draft","") in ["-52","-82"],"Nachtraining Entwurf")
	test.ck("stop_practice")
	test.verify(m.race.is_empty() and m.profile.rounds==1,"Prüfung bleibt")
	test.ck("practice")
	for i in 2:
		var q=m.race.q
		input_number(int(q.value))
		key(KEY_ENTER)
		step(.9)
	test.verify(m.pending().is_empty() and m.profile.last.correct==7,"Neu gelöst")
	test.ck("back")
	key(KEY_W)
	var p=g.activities.press
	test.verify(p.draft.fixed==[0] and p.draft.help==[0] and p.draft.false_alarms==[0],"Alle drei Redaktionsmerker")
	test.ck("word0")
	test.ck("word"+str(p.targets[0]))
	test.verify(p.selected==-1 and p.points()==240,"Kein doppelter Abzug")
	test.ck("back")
	key(KEY_E)
	var a=g.activities.radio
	test.verify(a.call.turn==1 and 2 in a.call.tried and a.call.follow==a.row[4][2][3],"Funk mit Rückfrage")
	key(g.PICK[a.call.order.find(0)])
	test.verify(a.call.parts.size()==5 and a.call.turns==[true,false],"Satz erreichbar")
	key(KEY_ESCAPE)
	key(KEY_R)
	var n=g.activities.market
	test.verify(n.a.history.size()==1 and n.a.phase=="receipt" and n.a.stock==1 and n.a.cash==184,"Handel mit Bon")
	test.ck("next")
	test.verify(n.a.index==1 and n.a.sign and n.a.stock==1,"Vorrat und Schild übernommen")
	test.ck("back")
	test.ck("back")
	test.verify(not g.s.sprint.current.is_empty(),"Sprint offen")
	test.ck("sprint")
	test.verify(g.city.visible and g.city.cam.current and not g.theatre.visible,"Kamera nach Wechsel")
	test.verify(g.s.proof.is_empty() and g.s.marks.is_empty(),"Ohne Siegel")
	test.logline("FORTSETZUNG   Alle vier Spielstände und Sprint wieder da")
	await get_tree().process_frame

func run_history():
	key(KEY_Q)
	var a=g.activities.flight
	var m=a.logic
	m.rng.seed=401
	var config=m.profile.config
	config.warm=false
	for i in 12:
		config.timer=1 if i not in [3,10] else 2
		config.level=0 if i!=9 else 2
		config.track=1 if i!=8 else 7
		m.start()
		m.start_clock()
		for j in 10:
			var r=m.race
			r.age=2.77-.069*float(i)+float(j)*.01
			var success=j<mini(9,5+int(i/2))
			r.draft=str(int(r.q.value)+int(not success))
			m.check()
			m.advance()
		if i%2==1:test.new_day()
	a.display()
	test.ck("history")
	var group=a.comparable()
	test.verify(group.size()==6 and group[0].track==1 and group[0].level==0 and group[-1].timer==1,"Vergleichsgruppe")
	test.verify(a.comparison_note(group).contains("1 more hit than" if g.english else "1 Treffer mehr"),"Treffer zuerst")
	var faster=a.comparison_note([{"correct":9,"median":2.7},{"correct":9,"median":2.4}])
	test.verify(faster.contains("0.30 s faster" if g.english else "0,30 s schneller"),"Schneller bei gleich vielen Treffern")
	var worse=a.comparison_note([{"correct":10,"median":2.1},{"correct":9,"median":.32}])
	test.verify(worse.contains("1 fewer hit than" if g.english else "1 Treffer weniger") and not worse.contains("faster" if g.english else "schneller"),"Verlorene Treffer nicht als Fortschritt zeigen")
	var slower=a.comparison_note([{"correct":8,"median":2.7},{"correct":8,"median":3.1}])
	test.verify(slower.contains("0.40 s slower" if g.english else "0,40 s langsamer"),"Langsamer bei gleich vielen Treffern")
	await test.shot("progress")
	test.pointer("compare1")
	group=a.comparable()
	test.verify(group.size()==2 and group[0].timer==2 and group[1].timer==2,"Fester Modus getrennt")
	test.ck("compare2")
	group=a.comparable()
	test.verify(group.size()==1 and group[0].level==2,"Stufen getrennt")
	test.ck("compare3")
	test.ck("compare_start")
	test.verify(config.track==7 and config.timer==1 and config.level==0 and a.menu=="config","Einstellungen übernehmen")
	test.ck("history")
	test.ck("last")
	test.verify(a.menu=="end","Letztes Ergebnis")
	test.check_layout()
	test.logline("ZEITEN   12 Flüge nach Thema, Modus und Stufe verglichen")

func run_rush(resume):
	key(KEY_Q)
	var a=g.activities.flight
	var m=a.logic
	var rules=a.Math
	m.rng.seed=210117
	if resume:
		test.verify(rules.clock_mode(m.race)==rules.RUSH and m.race.draft=="-" and m.race.series.n==4,"Gespeicherter Dauerflug")
		test.ck("start")
		key(KEY_BACKSPACE)
		input_number(m.race.q.value)
		step(.40)
		key(KEY_ESCAPE)
		test.ck("finish_series")
		test.verify(m.profile.last_series.hits==5 and rules.clock_mode(m.profile.last_series)==rules.RUSH,"Rush-Serie wiederaufgenommen")
		await test.shot("rush-series")
		return
	await test.shot("rush-config")
	test.ck("topic2")
	test.ck("level1")
	test.ck("timer4")
	test.verify(g.hooks.warm.disabled and m.profile.config.warm,"Aufwärmen nur für Rush ausgesetzt")
	key(KEY_A)
	test.verify(not m.profile.config.adaptive,"A für feste Zeiten in Rush")
	test.ck("flight_pace")
	test.verify(m.profile.config.adaptive,"Rush wieder adaptiv")
	await test.shot("rush-settings")
	key(KEY_R)
	var r=m.race
	test.verify(rules.clock_mode(r)==rules.RUSH and r.warm==0 and r.phase=="count","R direkt in Rush")
	step(.95)
	test.verify(r.phase=="solve" and r.limit==rules.rush_budget(2,1,0),"Start unter einer Sekunde")
	var initial=r.limit
	var record=rules.record_key(r)
	for i in 10:
		test.verify(r.phase=="solve" and r.q.type==2 and rules.demanding(r.q),"Anspruchsvolle Rechenaufgabe")
		test.verify(r.limit==rules.rush_budget(2,1,r.step),"Zeitfenster folgt dem geprüften Tempo")
		if i==6:
			test.verify(r.limit==initial,"Sechs Treffer allein verkürzen die Zeit nicht")
			step(r.limit+.04)
			test.verify(r.phase=="repair" and r.last.timeout,"Zeit aus")
			await test.shot("rush-miss")
			key(KEY_W)
			var age=r.age
			step(10.)
			test.verify(a.showing_way and age==r.age,"Rechenweg pausiert")
			key(KEY_ENTER)
			test.verify(r.limit>initial and r.streak==0,"Sofort mehr Zeit nach Ablauf")
			continue
		step(.92)
		if i==3:await test.shot("rush")
		if i==5:
			step(r.limit-r.age-.36)
			await test.shot("rush-close")
		var entered=r.age
		input_number(r.q.value)
		test.verify(r.phase==("boost" if i==9 else "solve") and r.last.ok and is_equal_approx(entered,r.last.seconds),"Letzte Ziffer gilt im selben Tastendruck")
		if i<9:test.verify(r.age==0. and r.draft=="" and a.hud.formula.text==a.Way.formula(r.q,g.lang),"Nächste Formel ohne Tick")
		step(.115)
		if i==3:await test.shot("rush-hit")
		step(.15)
		await get_tree().process_frame
	test.verify(a.menu=="end" and m.profile.last.correct==9 and m.profile.last.won and m.profile.best.has(record),"Neun Treffer zum Sieg")
	await test.shot("rush-result")
	test.ck("config")
	test.ck("timer2")
	test.verify(rules.record_key(m.profile.config)!=record and not g.hooks.warm.disabled,"Getrennte Wertung und Aufwärmen")
	test.ck("history")
	test.ck("compare_start")
	test.verify(rules.clock_mode(m.profile.config)==rules.RUSH,"Aus der Statistik wieder anwählbar")
	test.ck("timer0")
	test.ck("history")
	test.ck("last")
	key(KEY_R)
	test.verify(rules.clock_mode(m.race)==rules.RUSH and m.race.phase=="count","R wiederholt die gewertete Runde")
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.ck("reset")
	test.ck("confirm")
	key(KEY_I)
	key(KEY_SPACE)
	for i in 4:
		step(.79)
		input_number(m.race.q.value)
		step(.40)
	key(KEY_MINUS)
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.verify(m.race.series.n==4 and m.race.draft=="-","Vier Aufgaben und offene Eingabe")
	g.save_game()

func run_minute(resume):
	g.go("flight")
	var a=g.activities.flight
	var m=a.logic
	if not resume:
		test.ck("timer3")
		test.ck("topic2")
		await test.shot("minute-menu")
		test.ck("start")
		test.ck("skip")
		key(KEY_SPACE)
		var fresh=m.race
		test.verify(fresh.warm==0 and fresh.limit==6. and fresh.phase=="solve","Minute Start")
		step(1.75)
		input_number(int(fresh.q.value))
		test.verify(fresh.phase=="solve" and fresh.log.size()==1 and fresh.age==0.,"Vollständige Zahl ohne Enter und ohne Wartezeit")
		test.verify(is_equal_approx(fresh.bank,4.25),"4,25 s gutgeschrieben")
		await test.shot("credit")
		test.verify(is_equal_approx(fresh.limit,10.25),"Restzeit verlängert Ring 2")
		step(3.)
		await test.shot("minute")
		key(KEY_0)
		key(KEY_ESCAPE)
		test.ck("exit_run")
		return
	var r=m.race
	test.verify(int(r.timer)==3 and is_equal_approx(r.age,3.) and is_equal_approx(r.bank,4.25),"Zeit und Guthaben gespeichert")
	test.ck("start")
	if r.phase=="solve":
		test.verify(r.draft=="0","Teilantwort nach Neustart")
		input_number(int(r.q.value))
		test.verify(r.phase=="solve" and r.draft=="","Weiter im selben Tastenereignis")
	else:test.verify(r.phase=="boost" and r.last.typed==str(int(r.q.value)),"Alte richtige Eingabe zum gespeicherten Zeitpunkt geprüft")
	test.verify(r.last.ok and r.log.size()==2 and is_equal_approx(r.last.seconds,3.) and is_equal_approx(r.bank,7.25),"Antwort mit ursprünglicher Zeit genau einmal gewertet")
	test.verify(is_equal_approx(r.limit,12.),"Höchstens 6 Extra-Sekunden")
	step(.5)
	input_number(int(r.q.value)+1)
	key(KEY_ENTER)
	test.verify(not r.last.ok and is_equal_approx(r.bank,7.25),"Keine Gutschrift bei Fehler")
	key(KEY_ENTER)
	step(12.1)
	test.verify(r.phase=="repair" and r.last.timeout and is_equal_approx(r.bank,1.25),"Timeout verbraucht Guthaben")
	key(KEY_ENTER)
	test.verify(is_equal_approx(r.limit,7.25),"Verbleibender Zeitvorteil")
	for i in 6:
		step(4.5)
		input_number(int(r.q.value))
		key(KEY_ENTER)
		step(.85)
		await get_tree().process_frame
	test.verify(m.profile.last.correct==8 and m.profile.last.seconds<=60. and m.profile.last.won,"60 s abgeschlossen")
	await test.shot("minute-result")
	test.ck("history")
	await test.shot("minute-history")
	test.ck("back")
	test.verify(g.hooks.has("timer3"),"Zeitziel wieder anwählbar")
	await test.shot("minute-target")

func run_horizon():
	g.go("flight")
	var a=g.activities.flight
	var m=a.logic
	m.rng.seed=210091
	test.ck("timer3")
	test.ck("warm")
	test.ck("topic2")
	test.ck("start")
	key(KEY_SPACE)
	var r=m.race
	step(1.75)
	input_number(int(r.q.value))
	key(KEY_ENTER)
	step(.3)
	for i in 900:
		r.q=m.make_problem(2,0,0)
		if r.q.form=="3 × 3":break
	a.display()
	var camera=g.theatre.cam.transform
	var sky=g.theatre.back.transform
	var rim=a.target.transform
	step(2.7)
	test.verify(r.q.form=="3 × 3","Referenzrechnung")
	test.verify(g.theatre.cam.transform==camera and g.theatre.back.transform==sky and a.target.transform==rim,"Fester Horizont und ruhiges Ziel")
	test.verify(not a.rival.visible and a.target.visible and g.theatre.back.visible,"Nur eine Öffnung und der Himmel")
	await test.shot("sky")
	input_number(8)
	key(KEY_F)
	test.verify(r.draft=="8" and is_equal_approx(r.age,3.) and not a.target.visible and not g.theatre.back.visible,"Fokus erhält Eingabe und Zeit")
	await test.shot("focus")
	test.pointer("focus_view")
	key(KEY_K)
	test.verify(g.theatre.back.visible and a.target.visible and r.draft=="8","Ansicht mit Ziffernfeld")
	await test.shot("sky-keys")
	key(KEY_K)
	g.auto=false
	get_viewport().propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var age=r.age
	test.verify(g.focus_pending,"Während Fensterwechsel sofort eingefroren")
	await get_tree().process_frame
	await get_tree().process_frame
	test.verify(g.stage.is_visible_in_tree() and g.hooks.resume.is_visible_in_tree(),"Pause nach Fensterwechsel sichtbar")
	get_viewport().propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	g.auto=true
	step(2.)
	test.verify(a.paused and r.age==age,"Fensterwechsel im Flug")
	key(KEY_ESCAPE)
	key(KEY_BACKSPACE)
	key(KEY_K)
	var prior_skills=m.profile.skills.duplicate(true)
	var prior_log=r.log.duplicate(true)
	var prior_recent=m.profile.recent.duplicate()
	var prior_bank=r.bank
	var prior_rng=m.rng.state
	test.ck("digit2")
	test.verify(r.phase=="solve" and r.log.size()==prior_log.size()+1 and r.draft=="" and r.age==0.,"9 sofort gewertet")
	step(.10)
	key(KEY_5)
	step(.3)
	test.verify(r.phase=="solve" and r.draft=="95","95 zählt nicht als 9")
	test.verify(m.profile.skills==prior_skills and m.profile.recent==prior_recent and r.log==prior_log and r.bank==prior_bank and m.rng.state==prior_rng,"Ziffernfolge ohne falschen Lernerfolg")
	var last_digit=r.age
	key(KEY_BACKSPACE)
	test.verify(r.phase=="solve" and r.last.typed=="9" and r.last.ok and is_equal_approx(r.last.seconds,last_digit),"Korrektur und Zeit ohne Enter")
	step(.85)
	key(KEY_K)
	var longest=""
	var measured=0.
	var equations=0
	for k in range(1,8):
		for level in 3:
			for variant in 2:
				var chosen={}
				var width=0.
				for sample in 100:
					var item=m.make_problem(k,level,variant)
					var w=g.face.title.get_string_size(item.form,HORIZONTAL_ALIGNMENT_LEFT,-1,108).x
					if w>width:
						chosen=item
						width=w
					equations+=1
				r.q=chosen
				a.display()
				test.check_layout()
				var label=a.hud.formula
				test.verify(label.get_line_count()==1 and label.get_minimum_size().x<=476. and label.get_theme_font_size("font_size")>=40,"Formel passt "+chosen.form)
				if width>measured:
					longest=chosen.form
					measured=width
					await test.shot("long")
				await get_tree().process_frame
	test.logline("HIMMEL  "+str(equations)+" Formeln, 42 Gruppen, größte Breite   "+longest)
	key(KEY_F)
	g.go("press")
	test.verify(g.theatre.back.visible,"Fokus bleibt auf Ringflug beschränkt")
	g.go("flight")
	test.verify(not g.theatre.back.visible and m.profile.config.focus,"Fokus gespeichert")
	test.ck("start")
	test.verify(not g.theatre.back.visible,"Fokus nach Rückkehr")

func run_explain():
	key(KEY_Q)
	var a=g.activities.flight
	var m=a.logic
	m.rng.seed=1234
	test.ck("timer0")
	test.ck("topic7")
	test.ck("start")
	key(KEY_SPACE)
	var r=m.race
	for i in 2000:
		r.q=m.make_problem(7,0,1)
		if r.q.form=="Δy = -3    Δx = 3":break
	a.display()
	test.verify(int(r.q.value)==-1 and r.q.numbers[0]==3,"Aufgabe aus dem Foto")
	key(KEY_1)
	test.verify(r.phase=="solve" and r.draft=="1","Falsches Vorzeichen bleibt editierbar")
	key(KEY_ENTER)
	await test.shot("minus")
	key(KEY_W)
	test.verify(a.showing_way and a.Way.steps(r.last)[2][0]=="−3 ÷ 3 = −1","Dreieck der echten Aufgabe")
	var legacy=r.last.duplicate(true)
	legacy.erase("numbers")
	test.verify(a.Way.steps(legacy)==a.Way.steps(r.last),"Steigungsdreieck für alte Spielstände")
	await test.shot("warum")
	var snapshot=JSON.stringify(r)
	key(KEY_L)
	test.verify(g.screen=="academy" and g.academy.id=="19","L opens the slope lesson")
	key(KEY_ESCAPE)
	test.verify(g.screen=="flight" and a.showing_way and JSON.stringify(r)==snapshot,"same flight after Academy")
	a.example.random.seed=81231
	key(KEY_A)
	var ex=a.example
	test.verify(ex.problem.title==g.loc("Wasserstand im Tank") and not ex.visible,"Anwendung zunächst ohne Auswahl")
	await test.shot("alltag")
	key(KEY_1)
	a.action("pause")
	test.verify(a.showing_way and ex.draft=="1" and not a.paused,"Rechenweg bei Fensterwechsel")
	key(KEY_BACKSPACE)
	test.verify(ex.draft=="" and ex.picked==-1,"Eingabe beim Anwenden ändern")
	key(KEY_SPACE)
	test.verify(ex.visible,"Vorschläge im Alltag")
	var other=posmod(ex.problem.right+1,3)
	key([KEY_Q,KEY_W,KEY_E][other])
	test.verify(ex.picked==other and g.hooks.has("apply_another"),"Erste Wahl erklärt")
	await test.shot("richtung")
	key(KEY_A)
	input_number(ex.problem.answer)
	step(.24)
	test.verify(ex.picked==ex.problem.right,"Auch im Beispiel ohne Enter")
	await test.shot("alltag-richtig")
	key(KEY_ESCAPE)
	test.verify(a.showing_way and ex.problem.is_empty() and JSON.stringify(r)==snapshot,"Zur Erklärung ohne Einfluss auf Flug")
	step(40.)
	test.verify(r.phase=="repair" and r.log.size()==1,"Rechenweg hält an")
	key(KEY_ESCAPE)
	test.verify(not a.showing_way and g.hooks.has("next"),"Zurück zur Korrektur")
	test.pointer("why")
	test.ck("why_next")
	for i in 2000:
		r.q=m.make_problem(1,1,1)
		if r.q.value==-12:break
	test.verify(r.q.value==-12,"Zweistellige Differenz für Nummernblock")
	a.display()
	key(KEY_KP_SUBTRACT)
	key(KEY_KP_1)
	test.verify(r.phase=="solve" and r.draft=="-1","Minus mit Teilantwort")
	key(KEY_KP_2)
	step(.24)
	test.verify(r.phase=="solve" and r.last.typed=="-12" and r.log.size()==2,"Negativer Treffer am Nummernblock")
	step(.9)
	key(KEY_W)
	test.verify(a.showing_way and r.last.given and not r.last.ok,"Ungemessener Lösungsweg")
	key(KEY_ENTER)
	for i in 7:
		input_number(r.q.value)
		step(.85)
	test.verify(a.menu=="end","Rückkehr zur Auswertung")
	test.ck("round0")
	key(KEY_W)
	await test.shot("warum-archiv")
	test.pointer("why_apply")
	test.pointer("apply_choices")
	test.pointer("apply_"+str(ex.problem.right))
	test.verify(ex.picked==ex.problem.right,"Anwendung aus alten Ergebnissen mit der Maus")
	test.ck("apply_back")
	key(KEY_ESCAPE)
	test.ck("back")
	test.ck("practice")
	input_number(1)
	key(KEY_ENTER)
	key(KEY_W)
	test.verify(a.showing_way and m.race.has("practice"),"Nachtraining mit Hilfe")
	key(KEY_ENTER)
	test.verify(m.race.phase=="solve","Neue Zahlen im Nachtraining")
	for t in range(1,8):
		for level in 3:
			for mode in 2:
				m.race.q=m.make_problem(t,level,mode)
				m.race.draft=""
				test.verify(m.race.phase=="solve" and not a.showing_way,"Neues Beispiel vorbereiten "+str(t)+" "+m.race.phase)
				a.reveal()
				test.verify(a.showing_way and a.way_row().form==m.race.q.form and a.Way.steps(m.race.last).size()==3,"Erklärung "+m.race.q.form+" vs. "+a.way_row().form)
				test.check_layout()
				if mode==1 and level==2:await test.shot("weg"+str(t))
				key(KEY_A)
				test.check_layout()
				if mode==0:
					key(KEY_SPACE)
					test.check_layout()
					key([KEY_Q,KEY_W,KEY_E][ex.problem.right])
				else:
					key(KEY_0)
					key(KEY_ENTER)
				test.verify((mode==0 and ex.picked==ex.problem.right) or (mode==1 and ex.picked==-2),"Übung ausgewertet")
				test.check_layout()
				await get_tree().process_frame
				key(KEY_ENTER)
	test.logline("RECHENWEGE   42 Gruppen, Praxis, Archiv, Nachtraining, Foto und Eingaben")

func run_series(resume):
	key(KEY_Q)
	var a=g.activities.flight
	var m=a.logic
	m.rng.seed=4015
	if resume:
		test.ck("start")
		var saved=m.race
		test.verify(saved.series.n==23 and saved.series.hits==21 and saved.draft=="-" and saved.timer==3,"Dauerflug gespeichert")
		key(KEY_BACKSPACE)
		var submitted=int(saved.q.value)
		input_number(submitted)
		step(.24)
		test.verify(saved.phase=="solve" and saved.series.hits==22 and saved.last.typed==str(submitted),"Fortgesetzt mit "+str(submitted))
		step(.84)
		key(KEY_ESCAPE)
		await test.shot("pause")
		test.ck("finish_series")
		test.verify(a.menu=="series_result" and m.profile.rounds==0 and m.race.is_empty(),"Eigene Wertung")
		test.verify(m.profile.last_series.tail.size()==10 and m.profile.last_series.n==24,"Zehn letzte Eingaben")
		await test.shot("ende")
		test.ck("series_ring9")
		key(KEY_W)
		await test.shot("weg")
		key(KEY_ENTER)
		test.verify(a.stats_page==0 and a.review_rows().size()==10,"Blättern")
		key(KEY_ESCAPE)
		test.verify(a.menu=="series_result","Zurück zur Serie")
		key(KEY_ESCAPE)
		test.ck("series_last")
		test.ck("config")
		test.ck("timer1")
		test.ck("series")
		key(KEY_SPACE)
		var fresh=m.race
		for i in 10:
			step(.71)
			input_number(int(fresh.q.value))
			step(.82)
		test.verify(fresh.series.n==10 and fresh.log.is_empty() and fresh.step==0,"Zehn gemischte Aufgaben sind noch keine zehn pro Rechenart")
		step(fresh.limit-fresh.age-.035)
		var just_in_time=fresh.age
		input_number(fresh.q.value)
		step(.08)
		test.verify(fresh.phase=="solve" and fresh.last.ok and is_equal_approx(fresh.last.seconds,just_in_time),"Treffer 35 ms vor Ablauf zählt")
		return
	test.ck("warm")
	test.ck("timer3")
	await test.shot("wahl")
	key(KEY_I)
	key(KEY_SPACE)
	var r=m.race
	test.verify(r.has("series") and r.warm==0 and r.timer==3,"Endlos mit I")
	var error_type=-1
	for i in 23:
		if i in [9,16]:
			error_type=r.q.type
			input_number(0 if int(r.q.value)!=0 else 1)
			key(KEY_ENTER)
			test.verify(r.phase=="repair","Serie Korrektur")
			key(KEY_W)
			test.verify(a.showing_way,"Rechenweg")
			key(KEY_ENTER)
		else:
			if i in [12,19]:test.verify(r.q.type==error_type,"Rechenart nach zwei anderen Ringen")
			step(1.75)
			input_number(int(r.q.value))
			step(.24)
			test.verify(r.phase=="solve" and r.last.ok,"Automatischer Treffer")
			step(.57)
		if i in [9,19]:
			test.verify(r.log.is_empty() and r.bank==0. and r.used==0. and r.series.n==i+1 and r.limit==6.,"Neues Minutenbudget und fortlaufende Wertung")
			await test.shot("weiter"+str(i))
		await get_tree().process_frame
	test.verify(r.series.n==23 and r.series.hits==21 and r.series.tail.size()==10 and r.log.size()==3,"Über zwei Runden")
	key(KEY_MINUS)
	key(KEY_ESCAPE)
	test.ck("exit_run")
	g.save_game()
