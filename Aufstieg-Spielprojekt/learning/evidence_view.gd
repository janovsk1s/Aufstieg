extends RefCounted

## Answer logs are local and capped. Time on a task cannot grade reasoning.
const Evidence=preload("res://learning/practice_log.gd")
const Flight=preload("res://arcade/rechnen.gd")
var g
var tab=0
var match_flight=""

func open(game):
	g=game
	g.studio.setup(game)
	match_flight=""
	display(0)

func display(which):
	tab=which
	g.layout_header(g.loc("ERGEBNISSE"),g.loc("Vergleiche gleichartige Aufgaben. Achte zuerst auf richtige Antworten und dann auf die Zeit."),"today")
	var titles=[g.loc("Praxisprobe"),g.loc("Prüfungstraining"),g.loc("Ringflug"),g.loc("Signaltest")]
	for i in 4:
		g.btn(titles[i],54+302*i,185,283,67,display.bind(i),"teal" if tab==i else "ghost",22,null,"metric"+str(i))
	g.btn(g.loc("Sprint   /   Tore"),1262,185,283,67,g.go.bind("history"),"ghost",22,null,"metric4")
	match which:
		0:practice()
		1:studio()
		2:flights()
		3:signals()
	if g.keys.keyboard:g.keys.select(g.hooks["metric"+str(tab)])

func heading(title,message,action,callback):
	var p=g.box(54,274,1491,161,Color("20242c"),g.CLEAR,3)
	g.box(0,0,6,161,g.GREEN,g.CLEAR,0,p)
	g.txt(title,27,9,1062,67,32,g.PAPER,"title",p)
	g.txt(message,29,79,1068,71,20,g.MUTED,"body",p)
	g.btn(action,1121,41,341,78,callback,"gold",22,p,"evidence_go")

func table(size):
	if size==0:
		g.txt(g.loc("Hier erscheinen deine ersten Ergebnisse."),89,512,1360,153,30,g.PAPER,"strong",null,1)
	return g.scrollarea(53,460,1501,389,maxi(387,size*95))

func line(list,i,day,title,detail,measure,callback):
	var b=g.btn("",2,95*i+3,1451,82,callback,"ghost",22,list,"history"+str(i))
	g.txt(g.nice(day),19,0,153,82,20,g.MUTED,"strong",b)
	g.txt(title,188,0,517,82,24,g.PAPER,"strong",b)
	g.txt(detail,716,0,365,82,21,g.MUTED,"body",b)
	g.txt(measure,1091,0,275,82,21,g.GREEN,"strong",b,2)
	g.glyph("arrow",1391,28,25,25,g.PAPER,b)

func practice():
	var stats=Evidence.summary(g)
	var title=g.loc("Später richtig   /   %d von %d Zahlen   ·   %d offene Aufgaben")%[stats.correct,stats.checks,stats.written]
	var why=g.loc("Nur der erste Versuch im fälligen zweiten Fall zählt. Eine gezeigte Lösung zählt als Fehler. Bis zu 600 Einträge, offene Antworten vergleichst du selbst.")
	heading(title,why,g.loc("Zur Stoffliste   ›"),g.go.bind("plan"))
	var rows=g.s.get("practice_review",{}).get("events",[])
	var list=table(rows.size())
	var names={"shown":g.loc("Lösung geöffnet"),"auto":g.loc("Automatisch erkannt"),"miss":g.loc("Fehler"),"number":g.loc("Zahl richtig"),"written":g.loc("Selbst vergleichen")}
	for i in rows.size():
		var e=rows[rows.size()-i-1]
		var item=g.syllabus[int(e.id.get_slice("-",1))]
		var label=g.loc("Späterer Abruf") if e.delayed else (g.loc("Veränderter Fall") if e.second else g.loc("Erster Fall"))
		label+="   ·   "+e.language.to_upper()
		if e.timed:label+="   ·   "+time(e.seconds)
		line(list,i,g.dt(e.date),item.topic,label,names[e.result],open_practice.bind(item))

func open_practice(item):
	if item.id in Evidence.due(g):g.praxis.open_from_today(item,true)
	else:g.praxis.open_from_today(item,false)

func time(seconds):
	if seconds<0.:return "—"
	if seconds<60.:return g.decimal("%.1f"%seconds)+" s"
	return "%d:%02d"%[int(seconds)/60,int(seconds)%60]

func studio():
	var rows=g.s.get("studio",{}).get("history",[])
	var counts={"n":0,"ok":0,"self":0,"later":0}
	for entry in rows:
		if entry.result in ["talk","written"]:counts.self+=1
		else:
			counts.n+=1
			if entry.result=="hit":counts.ok+=1
			if entry.later:counts.later+=1
	var title=g.loc("Mathe   /   %d von %d richtig   ·   %d später bestätigt")%[counts.ok,counts.n,counts.later]
	var why=g.loc("%d Einträge zu Texten oder Vorträgen. Auch bei Mathe bleibt der Rechenweg ungeprüft. Bis zu 500 Versuche. Wähle eine Zeile, um die Aufgabe zu öffnen.")%counts.self
	heading(title,why,g.loc("Prüfungstraining   ›"),g.go.bind("drills"))
	var list=table(rows.size())
	for i in rows.size():
		var e=rows[rows.size()-i-1]
		var detail=e.language.to_upper()+"    /    "+time(e.seconds)
		var measure=""
		match e.result:
			"written":
				detail=g.loc("%d + %d Wörter")%e.words
				measure=g.loc("Zweite Person") if e.partner else g.loc("Selbst verglichen")
			"talk":
				detail=g.loc("Vortrag")+"   "+time(e.talk_s)+" / "+time(e.target_s)
				var focuses=[g.loc("Inhalt und Belege"),g.loc("Flüssigkeit"),g.loc("Dialog")] if e.language=="en" else [g.loc("Fachbegriff"),g.loc("Begründung"),g.loc("Neue Annahme")]
				measure=g.loc("Ziel")+"   ·   "+focuses[int(e.focus)]
			"hit":measure=g.loc("Später richtig") if e.later else g.loc("Eingabe richtig")
			"miss":measure=g.loc("Fehler")
			"shown":measure=g.loc("Lösung geöffnet")
		if e.get("bridge",false):detail+="   /   EN + DE"
		if e.get("follow",false):detail="Sprint    /    "+detail
		line(list,i,g.dt(e.date),g.studio.title(e.id),detail,measure,g.studio.retry.bind(e.id))

func filter_flights(key):
	match_flight=key if match_flight!=key else ""
	display(2)

func flights():
	var runs=g.activities.flight.logic.profile.history
	var rows=[]
	for r in runs:
		if not match_flight or Flight.record_key(r)==match_flight:rows.append(r)
	var correct=0
	var total=0
	for r in rows:
		correct+=int(r.correct)
		total+=int(r.get("n",10))
	var title=g.loc("%d richtige Antworten von %d   /   %d Flüge")%[correct,total,rows.size()]
	var why=g.loc("Median der richtigen Antworten. Wähle einen Flug, um Strecke, Stufe und Zeitmodus zu filtern. Das Zeitlimit kann sich im Rennen anpassen. Bis zu 80 Flüge.")
	if match_flight:
		heading(title,why,g.loc("Alle Flüge"),filter_flights.bind(""))
	else:heading(title,why,g.loc("Zum Ringflug   ›"),g.go.bind("flight"))
	var list=table(rows.size())
	for i in rows.size():
		var e=rows[rows.size()-i-1]
		var route=g.loc(Flight.TRACKS[int(e.track)])+"   /   "+g.loc(Flight.LEVELS[int(e.level)])
		var mode=g.loc(Flight.MODES[Flight.clock_mode(e)])
		if e.has("adaptive") and Flight.can_adapt(e):mode+="   ·   Auto" if e.adaptive else ("   ·   Fixed" if g.english else "   ·   Fest")
		elif int(e.timer)==1:mode+="   ·   ×"+g.decimal("%.2f"%e.get("factor",1.))
		line(list,i,e.day,route,mode,"%d/%d    ·    "%[e.correct,e.get("n",10)]+time(e.median),filter_flights.bind(Flight.record_key(e)))

func signals():
	var rows=g.s.get("signal_checks",[])
	heading(g.loc("Erste Taste   /   D F J K"),g.loc("Zeit nur bei richtigen Reaktionen. Rechne auch mit Übungseffekten. Vergleiche am selben Bildschirm und mit derselben Tastatur."),g.loc("Zum Signaltest   ›"),g.go.bind("signals"))
	var list=table(rows.size())
	for i in rows.size():
		var e=rows[rows.size()-i-1]
		var title=g.loc("%d von 48 richtig")%e.hit
		var measure="Median   "+("%d ms"%roundi(e.ms) if e.ms>=0. else "—")
		line(list,i,e.day,title,g.loc("%d zu früh   /   %d verpasst")%[e.fast+e.early,e.omitted],measure,signal_detail.bind(e))

func signal_detail(row):
	g.go("signals")
	g.signals.show_result(row)
