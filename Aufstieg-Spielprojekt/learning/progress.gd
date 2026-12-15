extends RefCounted

## No combined "brain score". Keep skill, time frame, sample size and
## source visible. Independent work in the exam hall has its own counters.
const Recall=preload("res://learning/recall_set.gd")
const Signals=preload("res://learning/signals.gd")
var g
var side=false

func t(de,en):
	return en if g.english else de

func open(game):
	g=game
	g.studio.setup(g)
	display(false)

func study(kind):
	g.go("drills")
	g.studio.choose(kind)

func hall(k):
	g.exam_id=k
	g.go("exam")

func notes():
	g.go("decisions")
	g.decisions.journal()

func display(everyday):
	side=everyday
	var subtitle=t("Wähle ein Feld zum Üben. Gültige externe Proben aus dem Prüfsaal zählen getrennt.","Select a skill to practise. Valid external mocks logged in the exam hall are shown separately.")
	if side:subtitle=t("Lies zuerst die Trefferzahl. Kürzere Zeiten bei mehr Fehlern sind kein sicherer Fortschritt.","Check accuracy first. Faster times with more mistakes don’t establish improvement.")
	g.layout_header(t("FORTSCHRITT","PROGRESS"),subtitle,"today")
	g.btn("A   /   Checks",568,42,220,62,g.go.bind("checks"),"ghost",22,null,"checks")
	g.btn("BRP    /    Q",805,42,242,62,display.bind(false),"ghost" if side else "teal",22,null,"brp")
	g.btn(t("Alltag","Everyday skills")+"    /    W",1060,42,338,62,display.bind(true),"teal" if side else "ghost",22,null,"daily")
	if side:personal()
	else:subjects()

func subjects():
	var overview={}
	for code in g.CODES:overview[code]={"n":0,"secondary":0}
	for r in g.s.get("studio",{}).get("history",[]):
		var item=g.studio.by_id.get(r.id,{})
		if not item or int(r.date)<g.stamp-27 or int(r.date)>g.stamp:continue
		var code="ma"
		if r.result=="written":code="de"
		elif r.result=="talk":code="bw" if item.has("chapter") else "en"
		var s=overview[code]
		s.n+=1
		match code:
			"ma":s.secondary+=int(r.result=="hit" and not r.get("bridge",false))
			"de","en","bw":s.secondary+=int(r.get("partner",false))
	var messages=[
		t("%d von %d Endergebnissen richtig ohne Sprachhilfe. Rechenwege selbst prüfen.","%d of %d final answers correct without a language hint. Check the working yourself."),
		t("%d von %d Textpaaren laut Eintrag mit zweiter Person verglichen.","%d of %d text pairs reported as checked with another reader."),
		t("%d von %d Vorträgen mit Gesprächspartner vermerkt. Kein Sprachurteil.","%d of %d talks logged with a partner. Speech quality isn’t graded."),
		t("%d von %d Fallgesprächen mit zweiter Person vermerkt.","%d of %d case discussions logged with a second person.")]
	var steps=[
		t("Dokumentiere bei einer unbekannten Aufgabe den Ansatz und die Eingabe am Gerät.","Write down your approach and tool inputs for a task you haven’t seen."),
		t("Verfasse zwei Texte zu einem Paket. Lass beide getrennt gegenlesen.","Write both texts in a package. Have a reader mark each separately."),
		t("Sprich vier Minuten über ein neues Thema. Bitte um eine unerwartete Rückfrage.","Speak on a new topic for four minutes. Ask for an unexpected follow-up."),
		t("Nimm einen anonymisierten Beleg. Erkläre laut, was eine Änderung bewirkt.","Use an anonymised document. Explain aloud what changes under a new assumption.")]
	var keysets=[["M"],["D","DM"],["E"],["B","BP","BM"]]
	var names=[[t("Klausur","Paper")],[t("Texte","Papers"),t("Mündlich","Oral")],[t("Mündlich","Oral")],[t("Projekt","Project"),t("Vortrag","Talk"),t("Gespräch","Oral")]]
	g.tag(t("Training    /    28 Tage","Practice    /    28 days"),55,197,517,null,g.GREEN)
	g.tag(t("Zum Ausprobieren","Try this"),593,197,511,null,g.SUN)
	g.tag(t("Externe Proben    /    Gesamt","External work    /    All time"),1122,197,416,null,g.GREEN)
	for i in 4:
		var code=g.CODES[i]
		var row=overview[code]
		var y=242+i*136
		var b=g.btn("",55,y,1040,124,study.bind(code),"ghost",22,null,"pr_"+code)
		g.txt(g.subject_name(code),22,8,435,48,31,g.PAPER,"title",b)
		var message=messages[i]%[row.secondary,row.n] if row.n else t("Noch kein Eintrag im Prüfungstraining.","No exam-practice entries yet.")
		g.txt(message,22,55,466,62,19,g.MUTED,"body",b)
		g.txt(steps[i],537,10,417,101,21,g.PAPER,"body",b)
		g.glyph("arrow",972,45,33,33,g.SUN,b)
		var keys=keysets[i]
		var count=keys.size()
		for j in count:
			var width=434./count
			var key=keys[j]
			var c=g.btn("",1112+width*j,y,width-8,124,hall.bind(key),"teal",22,null,"external_"+key)
			g.txt(names[i][j],4,15,width-16,32,19,g.PAPER,"strong",c,1)
			g.txt(str(g.hall_results(key).size()),5,47,width-18,62,42,g.GREEN,"race",c,1)
	g.txt(t("Anzahlen belegen Übung. Für eine Einschätzung zählt die Qualität neuer Arbeiten. Die rechte Spalte öffnet das passende Protokoll.","Counts show activity. Judge readiness on the quality of fresh work. The right column opens the relevant exam log."),56,808,1469,61,21,g.MUTED,"body")

func personal():
	var lv=Recall.summary(g.s.get("lv",{}),g.stamp)
	var plans=g.s.get("decisions",{})
	var ds=Recall.summary(plans,g.stamp)
	var mode=g.s.get("dispatch",{})
	var timed=mode.get("timed",false)
	var runs=mode.get("sprint" if timed else "study",{}).get("history",[])
	var signals=g.s.get("signal_checks",[]).filter(func(r):return int(r.get("protocol",0))==Signals.VERSION and r.get("device","")=="keyboard" and int(r.n)==Signals.TOTAL and r.get("layout","DFJK")==g.bindings.signal_layout(g))
	var routes=g.s.get("seasonal",{}).get("history",[]).filter(func(r):return g.stamp-6<=int(r.day) and int(r.day)<=g.stamp)
	var plans_done=plans.get("plans",[]).filter(func(p):return p.done!="").size()
	var unseen=t("Noch kein Versuch","No attempts yet")
	var pending=t("Noch kein späterer Test","No later checks yet")
	var memory=unseen
	var more=t("Erst einprägen, dann ohne Auswahl aktualisieren. Der letzte Abruf erfolgt nach zwei anderen Aufträgen.","Learn the details, then update them from memory. The final check comes after two other jobs.")
	if runs:
		var last=runs.back()
		var same=runs.filter(func(r):return int(r.stage)==int(last.stage)).slice(-5)
		var hit=0
		var total=0
		for row in same:
			hit+=int(row.late)
			total+=int(row.late_n)
		memory=t("Stufe %d    ·    Später %d/%d","Level %d    ·    Later %d/%d")%[int(last.stage)+1,hit,total]
		more=(t("Auf Zeit","Timed") if timed else t("Ohne Uhr","Untimed"))+t("    ·    Letzte Runden auf dieser Stufe    %d. Zuletzt direkt %d/%d. Der zweite Abruf liegt in derselben Runde.","    ·    Recent sets at this level    %d. Latest immediate score %d/%d. Both checks are in the same round.")%[same.size(),last.hit,last.n]
	var reaction=unseen
	var context=t("Vergleiche erste Tastendrücke und Median am selben Gerät.","Compare first presses and the median on the same device.")
	if signals:
		var now=signals.back()
		reaction="%d/48    ·    "%now.hit+g.signals.ms(now.ms)
		if signals.size()>=2:
			var old=signals[-2]
			context=t("Vorher    %d/48    ·    ","Previous    %d/48    ·    ")%old.hit+g.signals.ms(old.ms)+". "+context
	var cards=[
		["Latviešu valoda",t("%d/%d später richtig","%d/%d later correct")%[lv.hit,lv.late] if lv.late else pending,t("Neue Sätze zu fälligen Regeln. Nach mindestens sieben Tagen ohne diese Regel    %d/%d.","Fresh sentences on due rules. After at least seven days away from that rule    %d/%d.")%[lv.week_hit,lv.week],g.go.bind("latvian")],
		[g.loc("Gedächtnis"),memory,more,g.go.bind("dispatch")],
		[g.loc("Reaktion"),reaction,context,g.go.bind("signals")],
		[g.loc("Entscheiden"),t("%d/%d später richtig","%d/%d later correct")%[ds.hit,ds.late] if ds.late else pending,t("Später zählen richtige Zahl und Entscheidung im selben Fall. %d von 12 Themen geübt.","A later check requires both the number and the decision. %d of 12 skills tried.")%ds.seen,g.go.bind("decisions")],
		[t("Tagesroute","Daily route"),t("%d von %d fehlerfrei","%d of %d perfect")%[routes.filter(func(r):return int(r.points)==3).size(),routes.size()] if routes else unseen,t("Erste Versuche in sieben Tagen. Die Schwierigkeit wechselt mit den Fristen.","First attempts in seven days. The deadlines change the difficulty."),g.go.bind("route")],
		[t("Alltagsversuche","Field tests"),t("1 Beobachtung","1 observation") if plans_done==1 else t("%d Beobachtungen","%d observations")%plans_done,t("Eigene Beobachtungen. Prüfe, ob die geplante Änderung im Alltag wirklich geholfen hat.","Self-reported. Check whether a change you planned actually helped in daily life."),notes]]
	for i in cards.size():
		var a=cards[i]
		var b=g.btn("",54+(i%2)*754,201+int(i/2)*210,734,191,a[3],"ghost",23,null,"skill"+str(i))
		g.tag(a[0],26,13,579,b,g.GREEN)
		g.glyph("arrow",660,25,38,38,g.SUN,b)
		g.txt(a[1],25,49,621,60,37,g.PAPER,"title",b)
		g.txt(a[2],26,111,673,70,20,g.MUTED,"body",b)
	g.txt(t("Jede Anzeige bezieht sich auf ihre eigene Aufgabe. Prüfe Fortschritte zusätzlich in einer echten Situation.","Each measure describes its own task. Try a real situation as a separate check."),57,827,1470,50,21,g.MUTED,"body")

func input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	if e.keycode in [KEY_Q,KEY_W]:
		display(e.keycode==KEY_W)
		return true
	if e.keycode==KEY_ESCAPE:
		g.go("today")
		return true
	return false
