extends "res://camp.gd"

const ReviewSchedule=preload("res://learning/review.gd")
const BLITZ_NAMES = ["Gleichungen", "Klammern", "Prozente", "Geraden", "Überschlag", "Ableitung", "Deckungsbeitrag", "Umsatzsteuer"]
const BLITZ_CODES = ["A 2.4", "A 2.1", "A 1.5", "A 3.2", "A 1.4", "A 4.3", "BWRW", "BWRW"]
const BLITZ_INFO = ["Die Waage ausgleichen", "Vorzeichen und Faktoren", "Grundwert oder Anteil?", "Anstieg und Startwert", "Schnell und sinnvoll runden", "Steigung an einer Stelle", "Was bleibt für die Fixkosten?", "Netto, Steuer und Brutto"]
const BLITZ_N = 5

func blitz_view():
	if not s.has("blitz"):
		s["blitz"] = {"skills": {}, "round": {}, "log": [], "recent": []}
	var b = s.blitz
	for i in BLITZ_NAMES.size():
		if not b.skills.has(str(i)):
			b.skills[str(i)] = {"level": 0, "solo": 0, "n": 0, "due": 0, "miss": false, "chain": 0}
	if not b.round.is_empty():
		if b.round.get("finished", false):
			blitz_result()
		else:
			blitz_play()
		return
	page("ma", .24)
	btn("‹   "+nav_title(play_origin),36,31,190,57,go.bind(play_origin),"dark",22,null,"back")
	txt(loc("Rechenwerkstatt"),247,31,293,57,27,GOLD,"title")
	var p = panel(44, 126, 513, 694)
	tag(loc("5 Aufgaben   ·   etwa 3–5 Minuten"), 34, 30, 454, p)
	txt(loc("Eine kleine\nSchicht"), 32, 75, 449, 135, 53, PAPER, "title", p)
	txt(loc("Rechne selbst. Nach jedem Versuch siehst du, was deine Zahl bewirkt."), 35, 229, 447, 89, 24, MUTED, "body", p)
	var weak = blitz_pick(-1, [])
	var x = b.skills[str(weak)]
	var why = loc("Hier fehlt noch ein Versuch.") if x.n == 0 else (loc("Beim letzten Mal war Hilfe nötig.") if x.miss else (loc("Heute ist ein Abruf fällig.") if x.due <= stamp else loc("Ein neuer Fall hält dich in Übung.")))
	box(30,340,453,154,Color("153c41"),Color("396260"),12,p)
	tag(loc("Dein Start im Mix"),48,350,410,p,GREEN)
	txt(loc(BLITZ_NAMES[weak]),48,384,420,50,31,PAPER,"strong",p)
	txt(why,48,434,414,49,19,MUTED,"body",p)
	btn(loc("Gemischt starten   ›"), 30, 514, 453, 74, blitz_start.bind(-1,weak), "gold", 26, p, "blitz_mix")
	btn(loc("Mit Zeitdruck zum Ringflug   ›"),30,603,453,57,go.bind("flight"),"ghost",21,p,"flight")
	var h = panel(584, 57, 970, 763)
	txt(loc("Oder wähle dein Thema"),35,22,895,61,37,PAPER,"title",h)
	txt(loc("Die Anzeige zählt richtige erste Versuche ohne Hilfe."),36,86,890,41,21,MUTED,"body",h)
	for i in BLITZ_NAMES.size():
		var a = b.skills[str(i)]
		var v = btn("",34+456*(i%2),145+146*int(i/2),443,133,blitz_start.bind(i,i),"ghost",22,h,"blitz_topic"+str(i))
		var cc = GOLD if i<6 else GREEN
		tag(BLITZ_CODES[i]+loc("    /    Stufe ")+str(int(a.level)+1),17,8,288,v,cc)
		txt(str(int(a.solo))+" / "+str(int(a.n)),308,7,115,31,18,cc,"strong",v,2)
		txt(loc(BLITZ_NAMES[i]),17,38,406,41,27,PAPER,"strong",v)
		txt(loc(BLITZ_INFO[i]),17,79,406,30,18,MUTED,"body",v)
		gauge(18,114,405,float(a.solo)/max(1,a.n),cc,v)

func blitz_pick(mode, history):
	if mode >= 0:
		return int(mode)
	var best = -9999.0
	var selected = 0
	for i in BLITZ_NAMES.size():
		var st = s.blitz.skills[str(i)]
		var score = randf() + 1.0 / (1.0 + st.n)
		if st.n == 0: score += 4.0
		elif st.due <= stamp: score += 5.0
		if st.miss: score += 7.0
		if st.n == 0 and i == 0: score += 1.1
		for j in history.size():
			if history[j].i == i:
				if j >= history.size()-2: score -= 50.0
				elif history[j].solo: score -= 10.0
				else: score += 3.0
		if score > best:
			selected = i
			best = score
	return selected

func blitz_start(mode, first):
	s.blitz.round = {"mode": mode, "history": [], "finished": false}
	blitz_deal(first)

func blitz_deal(i):
	var r = s.blitz.round
	var st = s.blitz.skills[str(i)]
	var q
	for spin in 30:
		q = blitz_make(i,int(st.level))
		if not q.form in s.blitz.recent: break
	s.blitz.recent.append(q.form)
	if s.blitz.recent.size() > 30: s.blitz.recent.pop_front()
	q["why"] = "Noch kein Versuch in diesem Thema." if st.n == 0 else ("Noch einmal mit neuen Zahlen, weil du zuletzt Hilfe gebraucht hast." if st.miss else ("Der nächste Abruf ist fällig." if st.due <= stamp else "Neue Zahlen auf deiner aktuellen Stufe."))
	r["q"] = q
	save_game()
	blitz_play()

func blitz_num(n,locale=lang):
	if abs(n-round(n)) < .000001:
		return str(int(round(n)))
	var value=("%.2f"%n).trim_suffix("0")
	return value if locale.english else value.replace(".",",")

func blitz_sign(n):
	return (" − " if n<0 else " + ")+blitz_num(abs(n))

func blitz_make(i, level):
	var a = randi_range(2,5+2*level)
	var b = randi_range(2,10+level*5)
	var x = randi_range(2,9+level*3)
	var c = 0
	var y = 0
	match i:
		0:
			if level >= 1: b = -b
			if level == 2:
				c = randi_range(1,a-1)
				if randf() < .5: x = -x
			y = (a-c)*x+b
		1:
			if level > 0: b = -b
			c = -randi_range(2,6) if level == 2 else randi_range(1,9)
			y = a*(x+b)+c*x
		2:
			a = [5,10,15,20,25,30,40,50,60,75].pick_random()
			b = 20*randi_range(3,18)
			c = int(a*b/100)
		3:
			if level == 1: b = -b
			if level == 2: a = -a
			y = a*x+b
		4:
			a = randi_range(1,4+level*4)*10+randi_range(1,9)
			b = randi_range(1,5+level*2)*10+randi_range(1,9)
			c = int(floor((a+5)/10.0))*10
			x = int(floor((b+5)/10.0))*10
			y = a*b
		5:
			if level == 0: b = 0
			if level == 2: b = -b
			c = randi_range(1,9)
			y = 2*a*x+b
		6:
			a = randi_range(12,30)
			b = randi_range(3,a-2)
			x = randi_range(2,6+level*5)
			c = randi_range(1,8)*10
			y = x*(a-b)
		7:
			a = [10,20].pick_random()
			b = randi_range(3,25)*10
			c = int(b*a/100)
			y = b+c
	return blitz_problem(i,level,[a,b,x,c,y],preload("res://i18n/language.gd").new())

# Saved workshop questions keep the original German keys and their operands.
# Rebuild the wording without drawing numbers or mutating an attempt.
func blitz_problem(i,level,values,locale):
	var a=int(values[0])
	var b=int(values[1])
	var x=int(values[2])
	var c=int(values[3])
	var y=int(values[4])
	var q = {"i":i,"level":level,"draft":"","tries":[],"help":false,"shown":false,"solved":false,"clue":"","unit":"","traps":[]}
	match i:
		0:
			q.form = "%dx%s = "%[a,blitz_sign(b)]+(str(c)+"x"+blitz_sign(y) if c else str(y))
			q.ask = locale.text("Für welchen Wert von x sind beide Seiten gleich?")
			q.answer = x
			q.hint = locale.text("Ziehe auf beiden Seiten ")+str(c)+locale.text("x ab. Verschiebe danach den konstanten Term.") if c else locale.text("Welche Rechnung hebt %s auf? Führe sie auf beiden Seiten aus.")%blitz_sign(b).strip_edges()
			q.explain = locale.text("Auf beiden Seiten dieselben Terme entfernen. Es bleibt %dx = %d. Durch %d teilen ergibt x = %d.")%[a-c,y-b,a-c,x]
			q.traps = [[y-b,locale.text("Du hast den gemeinsamen Faktor noch vor x. Wie bekommst du ein einzelnes x?")],[float(y)/a,locale.text("Du hast nur die erste Zahl vor x berücksichtigt. Prüfe auch die übrigen Terme.")],[-x,locale.text("Prüfe das Vorzeichen beim Umstellen. Setze deine Zahl in beide Seiten ein.")]]
		1:
			q.form = "%d(x%s)%s x   ·   x = %d"%[a,blitz_sign(b),blitz_sign(c),x]
			q.ask = locale.text("Welchen Wert hat der gesamte Term für dieses x?")
			q.answer = y
			q.hint = locale.text("Setze x an beiden Stellen ein. Rechne zuerst in der Klammer und beachte beim letzten Produkt sein Vorzeichen.")
			q.explain = locale.text("Die Klammer ergibt %d. Der erste Block ist %d · (%d) = %d. Der zweite trägt %d bei. Zusammen ergibt das %d.")%[x+b,a,x+b,a*(x+b),c*x,y]
			q.traps = [[a*x+b+c*x,locale.text("Beim Ausmultiplizieren gehört der Faktor vor der Klammer zu beiden Summanden.")],[a*(x+b),locale.text("Rechts von der Klammer steht noch ein Produkt mit x.")],[a*(x+b)-c*x,locale.text("Prüfe das Vorzeichen unmittelbar vor dem zweiten x.")]]
		2:
			if level == 0:
				q.form = locale.text("%d %% von %d €")%[a,b]
				q.ask = locale.text("Der Laden gibt diesen Rabatt. Wie viele Euro sparst du?")
				q.answer = c
				q.hint = locale.text("Teile den vollen Preis durch 100 und nimm den Wert so oft wie die Prozentzahl.")
				q.explain = locale.text("Ein Prozent sind ")+blitz_euro(b/100.0,locale)+locale.text(". Die Ersparnis beträgt ")+blitz_euro(c,locale)+"."
			elif level == 1:
				q.form = locale.text("%d €   ·   %d %% Rabatt")%[b,a]
				q.ask = locale.text("Wie viel zahlst du nach Abzug des Rabatts?")
				q.answer = b-c
				q.hint = locale.text("Gesucht ist der Rest des Preises. Wie viel Prozent bleiben von 100 % übrig?")
				q.explain = locale.text("%d € Rabatt gehen von %d € ab. Du zahlst %d €.")%[c,b,b-c]
			else:
				q.form = locale.text("%d € nach %d %% Rabatt")%[b-c,a]
				q.ask = locale.text("Wie hoch war der ursprüngliche Preis?")
				q.answer = b
				q.hint = locale.text("Der reduzierte Preis entspricht nur einem Teil von 100 %. Teile durch den verbleibenden Anteil.")
				q.explain = locale.text("%d € stehen für %d %%. Teile durch %s, um zum Ausgangspreis von %d € zu kommen.")%[b-c,100-a,blitz_num((100-a)/100.0,locale),b]
			q.unit = "€"
			q.traps = [[c,locale.text("Du hast die Ersparnis berechnet. Prüfe genau, welcher Preis gefragt ist.")],[b-c,locale.text("Das ist der reduzierte Preis. Welche andere Größe suchst du?")],[(b-c)*(1+a/100.0),locale.text("Der Aufschlag verwendet den kleineren Preis als Basis. Der Rabatt bezog sich auf den ursprünglichen Preis.")]]
		3:
			q.form = "f(x) = %dx%s"%[a,blitz_sign(b)]
			q.ask = locale.text("Welchen Funktionswert hat die Gerade bei x = %d?")%x if level<2 else locale.text("Bei welchem x hat die Gerade den Wert %d?")%y
			q.answer = y if level<2 else x
			q.hint = locale.text("Ersetze x in der Geradengleichung durch die gegebene Zahl. Den Startwert zählst du einmal.") if level<2 else locale.text("Setze den Zielwert für f(x) ein. Ziehe den Startwert ab und teile durch die Steigung.")
			q.explain = locale.text("f(%d) = %d · %d%s = %d.")%[x,a,x,blitz_sign(b),y]
			if level==2: q.explain += locale.text(" Aus %dx = %d folgt x = %d.")%[a,y-b,x]
			q.traps = [[a*x,locale.text("Beachte den konstanten Term und prüfe, ob nach x oder nach f(x) gefragt wird.")],[b*x+a,locale.text("Startwert und Anstieg spielen verschiedene Rollen. Nur der Anstieg steht direkt vor x.")]]
		4:
			q.form = locale.text("%d Kartons   ×   %d Stück")%[a,b]
			q.ask = locale.text("Runde beide Faktoren zuerst auf ganze Zehner, ab 5 aufwärts. Wie viele Stück ergibt dieser Überschlag?")
			q.answer = c*x
			q.unit = locale.text("Stück")
			q.hint = locale.text("Sieh dir jeweils die Einerstelle an. Runde jeden Faktor getrennt, erst dann multipliziere.")
			q.explain = locale.text("%d · %d = %d ist der Überschlag. Der exakte Bestand beträgt %d Stück.")%[c,x,c*x,y]
			q.traps = [[y,locale.text("Das ist genau gerechnet. Hier sollst du zuerst beide Faktoren auf Zehner runden.")],[c*x/10,locale.text("Jeder gerundete Faktor hat eine Null am Ende. Wie viele Nullen ergeben sich mindestens?")]]
		5:
			q.form = "f(x) = %dx²"%a + (blitz_sign(b)+"x" if b else "") + blitz_sign(c)
			q.ask = locale.text("Welche Steigung hat die Tangente bei x = %d?")%x
			q.answer = y
			q.hint = locale.text("Leite jeden Summanden einzeln ab. Aus x² wird 2x, der konstante Term fällt weg. Setze danach die Stelle ein.")
			q.explain = "f′(x) = %dx"%(2*a) + (blitz_sign(b) if b else "") + locale.text(". Also ist f′(%d) = %d. Die Höhe der Kurve wäre ein anderer Wert.")%[x,y]
			q.traps = [[a*x*x+b*x+c,locale.text("Das ist die Höhe des Graphen. Gesucht ist seine lokale Steigung.")],[y+c,locale.text("Eine Konstante verschiebt die Kurve nur nach oben. Ändert sie den Anstieg?")],[a*x+b,locale.text("Bei der Potenzregel wird der Exponent zum Faktor.")]]
		6:
			q.form = locale.text("%d Stück   ·   %d € je Stück")%[x,a]
			q.ask = locale.text("Variable Kosten je Stück %d €. Welchen gesamten Deckungsbeitrag erzielst du netto?")%b
			q.hint = locale.text("Vom Nettoverkaufspreis pro Stück gehen die variablen Stückkosten ab. Wie viele Stück verkaufst du?")
			q.answer = y
			q.explain = locale.text("Jedes Stück trägt %d € bei. %d Stück ergeben %d € Deckungsbeitrag.")%[a-b,x,y]
			if level==2:
				q.ask = locale.text("Variable Stückkosten %d €, gesamte Fixkosten %d €. Wie hoch ist das Betriebsergebnis in Euro? Ein Verlust trägt ein Minus.")%[b,c]
				q.answer = y-c
				q.hint += locale.text(" Ziehe dann die gesamten Fixkosten einmal ab.")
				q.explain += locale.text(" Nach %d € Fixkosten bleiben %d €.")%[c,y-c]
			q.traps = [[x*a,locale.text("Das ist der gesamte Umsatz. Die variablen Kosten gehen noch ab.")],[a-b,locale.text("Das ist der Beitrag eines einzelnen Stücks. Wie viele Stücke sind verkauft?")],[y,locale.text("Der gesamte Deckungsbeitrag ist richtig. Die Fixkosten sind noch offen.")]]
			q.unit = "€"
		7:
			q.form = locale.text("%d € netto   ·   %d %% USt")%[b,a] if level==0 else locale.text("%d € brutto   ·   %d %% USt")%[y,a]
			q.ask = [locale.text("Wie hoch ist der Bruttobetrag?"),locale.text("Wie hoch ist der Nettobetrag?"),locale.text("Wie viel Umsatzsteuer ist im Endpreis enthalten?")][level]
			q.answer = [y,b,c][level]
			q.unit = "€"
			q.hint = locale.text("Der Nettowert entspricht 100 %. Der Bruttopreis enthält die Steuer zusätzlich. Welche Größe kennst du?")
			q.explain = locale.text("Netto %d € mal %s ergibt brutto %d €. Umgekehrt teilst du durch diesen Faktor. Die Differenz von %d € ist die Steuer.")%[b,blitz_num(1+a/100.0,locale),y,c]
			q.traps = [[y*a/100.0,locale.text("Du berechnest den Steuersatz vom Bruttopreis. Bezugsgröße ist der Nettobetrag.")],[y*(1-a/100.0),locale.text("Ein Abzug vom Brutto verwendet die falsche Basis. Kehre die Multiplikation um.")],[b,locale.text("Das ist der Nettowert. Lies noch einmal, welche Größe gesucht ist.")],[c,locale.text("Das ist nur die Steuer. Prüfe die gesuchte Größe.")]]
	q["v"] = values
	return q

func blitz_euro(value,locale):
	return "€%.2f"%value if locale.english else euro(value)

func blitz_display(q):
	if not english:return q
	var view=blitz_problem(int(q.i),int(q.level),q.v,lang)
	if q.clue.ends_with(q.hint):
		view.clue=loc(q.clue.trim_suffix(q.hint))+view.hint
	else:
		view.clue=loc(q.clue)
	return view

func blitz_id(q):
	return Journal.instance_id("generator/blitz/"+str(int(q.i)),[int(q.level),q.v])

func blitz_play():
	var r = s.blitz.round
	var q = r.q
	var view=blitz_display(q)
	var i = int(q.i)
	var n = r.history.size()
	var done = q.solved or q.shown
	if not done:Journal.begin(self,blitz_id(q))
	no_anim = true
	page("bw" if i>=6 else "ma", .23)
	top(loc("Blitzrunde   /   ")+loc(BLITZ_NAMES[i]))
	btn(loc("Runde wechseln"),1315,31,245,56,blitz_pause,"ghost",21,null,"blitz_change")
	var row = box(721,31,540,56,DARK,Color("d4a762"),12)
	txt(loc("Aufgabe %d / %d")%[n+1,BLITZ_N],18,3,179,50,21,PAPER,"strong",row)
	for j in BLITZ_N:
		var col = Color("416065")
		if j < n: col = GREEN if r.history[j].solo else GOLD
		if j == n: col = (GREEN if q.solved and not q.help else GOLD) if done else PAPER
		box(198+65*j,22,55,12,col,CLEAR,6,row)
	var p = panel(42,121,795,731)
	tag(BLITZ_CODES[i]+loc("    /    Stufe %d von 3")%(int(q.level)+1),35,23,722,p)
	txt(loc(q.why),35,59,720,54,20,MUTED,"body",p)
	box(34,128,727,118,Color("153c41"),Color("42726d"),12,p)
	txt(view.form,45,138,704,97,42,PAPER,"title",p,1)
	txt(view.ask,35,251,722,116,28,PAPER,"strong",p)
	if not done:
		var edit = field(35,378,341,68,loc("Deine Zahl"),q.draft,p)
		edit.max_length = 22
		txt(view.unit,386,377,88,68,22,MUTED,"strong",p)
		btn(loc("Prüfen   ↵"),480,377,280,69,blitz_submit.bind(edit),"gold",25,p,"blitz_submit")
		edit.text_changed.connect(func(value):
			if not is_instance_valid(edit) or not edit.is_visible_in_tree() or timing.paused:return
			q.draft = value
			var correct=preload("res://sprint/gedaechtnis.gd").matches_number(value,q.answer,.000001) and absf(q.answer)<=999999.
			timing.watch_number(edit,correct,blitz_submit.bind(edit))
			delay_save())
		edit.text_submitted.connect(func(_value):
			if is_instance_valid(edit) and edit.is_visible_in_tree(): blitz_submit(edit))
		if not auto:
			edit.grab_focus()
			edit.select_all()
		msg = txt("",36,447,718,36,19,RED,"strong",p)
		box(34,492,727,136,Color("17383b"),Color("396260"),12,p)
		if q.help:
			tag(loc("Denkimpuls") if q.tries.is_empty() else loc("Versuch %d   ·   Noch einmal")%q.tries.size(),53,499,680,p)
			txt(view.clue,53,533,686,83,22,PAPER,"body",p)
		else:
			tag(loc("Dein erster Versuch"),53,500,680,p,GREEN)
			txt(loc("Richtige Zahlen zählen sofort. Komma und Punkt funktionieren. Bei Bedarf hol dir einen Denkimpuls."),53,531,679,84,21,MUTED,"body",p)
		btn(loc("Denkimpuls"),35,648,290,54,blitz_hint,"ghost",21,p,"blitz_hint")
		if q.help:
			btn(loc("Rechenweg ansehen"),339,648,420,54,blitz_reveal,"ghost",21,p,"blitz_reveal")
		else:
			txt(loc("Mit Hilfe zählt der Fall als geübt."),348,642,410,62,18,MUTED,"body",p)
	else:
		var color = GREEN if q.solved else GOLD
		box(34,377,727,237,Color("143d3d"),color,12,p)
		var headline = loc("Rechenweg") if q.shown else (loc("Mit Hilfe gelöst") if q.help else loc("Im ersten Versuch gelöst"))
		tag(headline,55,389,681,p,color)
		txt(blitz_num(q.answer)+" "+view.unit,53,419,680,68,45,color,"title",p)
		txt(view.explain,54,484,678,112,23,PAPER,"body",p)
		btn(loc("Auswertung   ›") if n+1 == BLITZ_N else loc("Nächste Aufgabe   ›"),34,638,726,65,blitz_next,"gold",24,p,"blitz_next")
	var side = panel(868,121,688,731)
	var captions = [loc("Gleichgewichtsprobe"),loc("Bausteine des Terms"),loc("Preisanteile"),loc("Gerade im Koordinatensystem"),loc("Zehnerraster"),loc("Kurve und Tangente"),loc("Verkauf und Kosten"),loc("Nettowert und Steuer")]
	tag(captions[i],34,24,378,side,GREEN)
	if not done:
		timing.mount(q,"calc","bw" if i>=6 else "ma",40+15*int(q.level),Rect2(1291,135,238,55),BLITZ_NAMES[i])
	elif q.get("clocks",{}).has("calc"):
		txt(timing.split(q.clocks.calc),415,12,239,57,24,PAPER,"title",side,2)
	var drawing = Control.new()
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(drawing,33,82,622,431,side)
	drawing.draw.connect(blitz_draw.bind(drawing,q))
	line(34,535,620,side)
	var result = loc("Deine Rechnung verändert die Darstellung. Probier zuerst deinen eigenen Weg.")
	var head = loc("Vorschau")
	if done:
		head = loc("Kontrolle")
		result = [loc("Bei diesem x haben beide Seiten denselben Wert."),loc("Die Beiträge beider Blöcke ergeben zusammen den Wert des Terms."),loc("Der grüne Anteil ist der Preis nach dem Rabatt. Gold markiert die Ersparnis."),loc("Der markierte Punkt verbindet die Stelle x mit ihrem Funktionswert."),loc("Vergleiche den gerundeten Wert mit dem exakten Bestand."),loc("Die goldene Tangente hat an der markierten Stelle dieselbe Steigung wie die Kurve."),loc("Der Deckungsbeitrag ist der Abstand zwischen Umsatz und variablen Kosten."),loc("Die grüne Basis entspricht 100 %. Gold zeigt die zusätzlich verrechnete Steuer.")][i]
	elif not q.tries.is_empty():
		head = loc("Deine Probe   ·   ")+blitz_num(q.tries.back())+" "+view.unit
		result = loc("Die schwerere Seite sinkt. Versuche, beide Seiten mit demselben x ins Gleichgewicht zu bringen.") if i==0 else loc("Der letzte Wert passt noch nicht. Prüfe den Denkimpuls links und ändere dann deine Eingabe.")
	elif i==0:
		result = loc("Die Balken stehen vor der Probe waagrecht. Setze x ein und beobachte, welche Seite schwerer ist.")
	elif i in [3,5]:
		result = loc("Der Graph zeigt den Verlauf. Die Achsen haben unterschiedliche Maßstäbe. Nach deinem Versuch erscheint die Probe.")
	tag(head,34,550,619,side)
	txt(result,34,584,618,114,22,MUTED,"body",side)

func blitz_ink(d,text,x,y,w,px,col=PAPER):
	var font = face.strong
	var copy = str(text)
	while px>14 and font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
		px -= 1
	d.draw_string(font, Vector2(x,y), copy,HORIZONTAL_ALIGNMENT_CENTER,w,px,col)

func blitz_bar(d,label,y,amount,cap,cc,caption):
	blitz_ink(d,label,21,y,292,21,MUTED)
	blitz_ink(d,caption,318,y,280,24,cc)
	d.draw_rect(Rect2(36,y+17,546,22),Color("325157"))
	d.draw_rect(Rect2(36,y+17,clampf(amount/float(max(1,cap)),0,1)*546,22),cc)

func blitz_draw(d,q):
	var i = int(q.i)
	var a = int(q.v[0])
	var b = int(q.v[1])
	var x = int(q.v[2])
	var c = int(q.v[3])
	var y = int(q.v[4])
	var done = q.solved or q.shown
	var checked = done or not q.tries.is_empty()
	var guess = float(q.answer if done else (q.tries.back() if checked else 0))
	var accent = GREEN if done else RED
	var chalk = Color("3b5f60")
	d.draw_rect(Rect2(0,0,622,431),Color("0c3034"))
	for j in 22:
		d.draw_line(Vector2(j*30,0),Vector2(j*30,431),Color("28515461"))
	for j in 15:
		d.draw_line(Vector2(0,j*30),Vector2(622,j*30),Color("28515461"))
	match i:
		0:
			var left = a*guess+b
			var right = c*guess+y
			var tilt = clampf((left-right)/max(1.0,abs(left)+abs(right))*105.0,-52,52) if checked else 0.0
			if checked and abs(tilt)<9 and not done: tilt=sign(tilt)*9
			d.draw_colored_polygon(PackedVector2Array([Vector2(311,145),Vector2(245,344),Vector2(377,344)]),chalk)
			d.draw_line(Vector2(127,149+tilt),Vector2(495,149-tilt),GOLD,9,true)
			d.draw_circle(Vector2(311,149),16,GOLD)
			d.draw_circle(Vector2(311,149),8,INK)
			for k in 2:
				var pos = Vector2(127+368*k,149+tilt*(1-2*k))
				var weight = left if k==0 else right
				var cc = (GREEN if done else RED if weight>min(left,right) else PAPER) if checked else PAPER
				d.draw_line(pos,pos+Vector2(-90,105),cc,2.5,true)
				d.draw_line(pos,pos+Vector2(90,105),cc,2.5,true)
				d.draw_line(pos+Vector2(-96,105),pos+Vector2(96,105),cc,8,true)
				blitz_ink(d,blitz_num(weight) if checked else "?",pos.x-78,pos.y+88,156,29,cc)
				blitz_ink(d,q.form.split(" = ")[k],pos.x-116,71,232,28)
			blitz_ink(d,"x = "+blitz_num(guess) if checked else "x = ?",34,402,554,28,accent if checked else GOLD)
		1:
			var vals = ["%d(%d%s)"%[a,x,blitz_sign(b)],"%d · %d"%[c,x]]
			for j in 2:
				var px = 34+j*287
				d.draw_rect(Rect2(px,108,264,180),Color("215054"))
				blitz_ink(d,vals[j],px,172,264,29)
				blitz_ink(d,blitz_num([a*(x+b),c*x][j]) if done else "?",px,245,264,37,GREEN)
			blitz_ink(d,loc("Summe   ")+(blitz_num(guess) if checked else "?"),20,372,582,28,accent if checked else GOLD)
		2,7:
			var basis = b if i==2 else y
			var small = b-c if i==2 else b
			var frac = float(small)/basis
			blitz_ink(d,loc("Ausgangspreis") if i==2 else loc("Bruttopreis"),25,74,572,26,MUTED)
			blitz_ink(d,blitz_euro(basis,lang) if done or (i==2 and q.level<2) or (i==7 and q.level>0) else "?",25,136,572,40)
			d.draw_rect(Rect2(34,185,554,68),GOLD)
			d.draw_rect(Rect2(34,185,554*frac,68),GREEN)
			for j in 2:
				var label = [loc("Restpreis"),loc("Rabatt")][j] if i==2 else [loc("Netto"),loc("USt")][j]
				var cc = GREEN if j==0 else GOLD
				blitz_ink(d,label,25+286*j,316,286,23,cc)
				blitz_ink(d,blitz_euro(small if j==0 else c,lang) if done else ("?" if j==0 else str(a)+" %"),25+286*j,374,286,28,cc)
		3,5:
			var last = max(x+2,10) if not (i==3 and q.level==2 and not done) else 18
			var low = min(0,b,y)-3 if i==3 else min(-3,c-b*b/(4.0*a)-3)
			var high = max(0,b,a*last+b)+3 if i==3 else a*last*last+b*last+c+5
			if i==3: low=min(low,a*last+b-3)
			var sx = 512.0/last
			var sy = 321.0/(high-low)
			var origin = Vector2(71,369+low*sy)
			d.draw_line(Vector2(71,30),Vector2(71,384),MUTED,2)
			d.draw_line(origin,origin+Vector2(530,0),MUTED,2)
			blitz_ink(d,"x",587,origin.y-6,29,20,MUTED)
			blitz_ink(d,"f(x)",3,35,64,18,MUTED)
			blitz_ink(d,"0",22,origin.y+7,36,18,MUTED)
			var pts = PackedVector2Array()
			for j in 101:
				var xx = last*j/100.0
				var yy = a*xx+b if i==3 else a*xx*xx+b*xx+c
				pts.append(origin+Vector2(xx*sx,-yy*sy))
			d.draw_polyline(pts,GREEN,4,true)
			var cy = y if i==3 else a*x*x+b*x+c
			var pt = origin+Vector2(x*sx,-cy*sy)
			if i == 5 or done or q.level<2:
				d.draw_dashed_line(Vector2(pt.x,origin.y),pt,GOLD,2,6)
				blitz_ink(d,str(x),pt.x-30,400,60,21,GOLD)
				d.draw_circle(pt,7,GOLD)
			if done or (i==3 and q.level==2):
				d.draw_dashed_line(Vector2(origin.x,pt.y),pt,GOLD,2,6)
				blitz_ink(d,str(cy),0,pt.y+6,67,18,GOLD)
			if i==5 and done:
				var v = Vector2(sx,-y*sy)*min(x*.75,1.4)
				d.draw_line(pt-v,pt+v,GOLD,3,true)
			if checked and not done:
				var marker = origin+Vector2(guess*sx,-y*sy) if i==3 and q.level==2 else origin+Vector2(x*sx,-guess*sy)
				if i==5:
					var v = Vector2(sx,-guess*sy).normalized()*min(58,min(406-pt.y,pt.y-14))
					d.draw_line(pt-v,pt+v,RED,3,true)
				elif Rect2(68,35,522,346).has_point(marker):d.draw_circle(marker,8,RED)
		4:
			for j in 2:
				var number = [a,b][j]
				var decade = int(floor(number/10.0))*10
				var line_y = 123+j*180
				d.draw_line(Vector2(55,line_y),Vector2(565,line_y),MUTED,3)
				for k in 11:
					var px = 55+k*51
					d.draw_line(Vector2(px,line_y-8),Vector2(px,line_y+8),MUTED,2)
					if k in [0,5,10]:blitz_ink(d,str(decade+k),px-42,line_y+48,84,20,MUTED)
				var marker = 55+(number-decade)*51
				d.draw_circle(Vector2(marker,line_y),10,GOLD)
				blitz_ink(d,str(number),marker-52,line_y-28,104,26,GOLD)
				if done:d.draw_circle(Vector2(55 if number-decade<5 else 565,line_y),12,GREEN)
		6:
			var total = x*a
			blitz_bar(d,loc("Umsatz"),62,total,total,GREEN,blitz_euro(total,lang) if done else loc("%d × %d €")%[x,a])
			blitz_bar(d,loc("Variable Kosten"),164,x*b,total,GOLD,blitz_euro(x*b,lang) if done else loc("%d × %d €")%[x,b])
			if q.level==2:blitz_bar(d,loc("Fixkosten"),266,c,max(total,c),RED,blitz_euro(c,lang))
			blitz_ink(d,loc("Deckungsbeitrag   ")+(blitz_euro(y,lang) if done else "?"),28,388,566,27,PAPER)

func blitz_hint():
	var q = s.blitz.round.q
	q.help = true
	q.clue = q.hint
	save_game()
	blitz_play()

func blitz_submit(edit):
	if not is_instance_valid(edit) or not edit.is_visible_in_tree(): return
	var q = s.blitz.round.q
	if q.solved or q.shown: return
	var raw = edit.text.strip_edges().replace(",",".").replace("−","-").replace(" ","")
	if not raw.is_valid_float() or "e" in raw.to_lower() or abs(raw.to_float())>999999:
		setmsg(loc("Gib eine Zahl bis 999999 ohne Einheit ein, zum Beispiel −12,5."))
		return
	var z = raw.to_float()
	Journal.mark(self,blitz_id(q),abs(z-q.answer)<.000001,null,q.help,{"first":q.tries.is_empty(),"instant_mode":true})
	q.tries.append(z)
	q.draft = edit.text
	if abs(z-q.answer)<.000001:
		q.solved = true
		blitz_mark()
		return
	q.help = true
	q.clue = q.hint
	for trap in q.traps:
		if abs(trap[0]-z)<.000001:
			q.clue = trap[1]
			break
	if q.tries.size()>1 and q.clue == q.hint:
		q.clue = ("Deine Zahl ist zu groß. " if z>q.answer else "Deine Zahl ist zu klein. ")+q.hint
	save_game()
	blitz_play()

func blitz_reveal():
	var q = s.blitz.round.q
	if not q.help or q.solved or q.shown: return
	Journal.mark(self,blitz_id(q),false,null,true,{"kind":"reveal"})
	q.shown = true
	q.help = true
	blitz_mark()

func blitz_mark():
	var q = s.blitz.round.q
	var st = s.blitz.skills[str(int(q.i))]
	var solo = q.solved and not q.help and q.tries.size()==1
	timing.finish("hit" if solo else ("skip" if q.shown and q.tries.is_empty() else ("help" if q.solved and q.tries.size()==1 else "miss")))
	st.n = int(st.n)+1
	st.miss = not solo
	st.solo = int(st.solo)+int(solo)
	st.chain = int(st.chain)+1 if solo else 0
	if solo and st.chain % 2 == 0:
		st.level = min(2,int(st.level)+1)
	elif q.shown:
		st.level = max(0,int(st.level)-1)
	q["later"] = ReviewSchedule.record(st,stamp,solo)
	q["solo"] = solo
	q["due"] = st.due
	s.blitz.log.append({"datum": day,"zeit":Time.get_time_string_from_system(),"kompetenz":BLITZ_NAMES[int(q.i)],"stufe":int(q.level)+1,"fall":q.form,"frage":q.ask,"versuche":q.tries.duplicate(),"erwartet":q.answer,"einheit":q.unit,"hilfe":q.help,"geloest":q.solved,"spaeter":q.later,"wiederholung":dt(st.due)})
	save_game()
	blitz_play()

func blitz_next():
	var r = s.blitz.round
	if r.finished or not (r.q.solved or r.q.shown): return
	r.history.append(r.q)
	if r.history.size()>=BLITZ_N:
		r.finished = true
		save_game()
		blitz_result()
	else:
		blitz_deal(blitz_pick(int(r.mode),r.history))

func blitz_pause():
	page("ma",.55)
	var p = panel(368,209,864,487)
	tag(loc("Kurze Pause"),35,28,787,p)
	txt(loc("Runde wechseln?"),35,78,785,73,43,PAPER,"title",p)
	txt(loc("Abgeschlossene Aufgaben bleiben gespeichert. Beim Wechsel verfällt nur eine noch offene Rechnung. Über den Stadtplan kannst du die ganze Runde später fortsetzen."),36,165,782,136,23,MUTED,"body",p)
	btn(loc("Weiterspielen"),35,340,248,77,blitz_play,"gold",21,p,"blitz_resume")
	btn(nav_title(play_origin),301,340,236,77,go.bind(play_origin),"ghost",21,p,"blitz_leave")
	btn(loc("Themenwahl"),555,340,265,77,blitz_menu,"ghost",21,p,"blitz_menu")

func blitz_menu():
	s.blitz.round = {}
	save_game()
	blitz_view()

func blitz_result():
	var history = s.blitz.round.history
	var solo = 0
	var solved = 0
	var practice = -1
	for q in history:
		if q.solo: solo+=1
		elif practice<0: practice=int(q.i)
		if q.solved:solved+=1
	page("ma",.38)
	top(loc("Blitzrunde   /   Rückblick"))
	var p = panel(80,115,1440,733)
	txt(loc("Deine fünf Rechnungen"),40,19,876,70,42,PAPER,"title",p)
	txt(loc("%d / %d im ersten Versuch ohne Hilfe")%[solo,BLITZ_N],842,26,552,60,25,GREEN,"strong",p,2)
	txt(loc("Insgesamt %d selbst ausgerechnet. Die Werkstatt übt Rechenwege und vergibt keine Prüfungseinstufung.")%solved,42,93,1360,50,21,MUTED,"body",p)
	for row in history.size():
		var q = history[row]
		var view=blitz_display(q)
		var y = 154+row*79
		var tone = GREEN if q.solo else GOLD
		box(38,y,1365,70,Color("15373c"),Color("3b595b"),9,p)
		txt(loc(BLITZ_NAMES[int(q.i)]),55,y+3,252,62,21,PAPER,"strong",p)
		txt(view.form,311,y+3,350,62,20,MUTED,"body",p)
		txt(blitz_num(q.answer)+" "+view.unit,666,y+3,164,62,22,PAPER,"strong",p,1)
		txt(loc("Ohne Hilfe") if q.solo else loc("Mit Hilfe") if q.solved else loc("Weg angesehen"),854,y+3,210,62,20,tone,"strong",p)
		txt(loc("Abruf ab ")+nice(dt(int(q.due))),1078,y+3,303,62,19,MUTED,"body",p)
	txt(loc("Noch üben   ·   ")+loc(BLITZ_NAMES[practice]) if practice>=0 else loc("Alle fünf ohne Hilfe. Versuche ein anderes Thema."),41,553,1350,60,24,GOLD,"strong",p)
	btn(loc("Themenwahl"),39,626,369,68,blitz_menu,"ghost",23,p,"blitz_menu")
	btn(nav_title(play_origin),424,626,340,68,blitz_exit,"ghost",23,p,"blitz_exit")
	btn(loc("Schwieriges Thema üben   ›") if practice>=0 else loc("Noch ein Mix   ›"),780,626,621,68,blitz_start.bind(practice,practice if practice>=0 else blitz_pick(-1,[])),"gold",23,p,"blitz_again")

func blitz_exit():
	s.blitz.round = {}
	save_game()
	go(play_origin)
