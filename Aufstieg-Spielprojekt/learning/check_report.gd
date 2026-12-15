extends RefCounted

## Keep numerator, denominator and elapsed time visible. A point on a new
## context requires both an independent response and a correct explanation.
const R=preload("res://learning/retention.gd")

static func pair(a,b):
	return "%d/%d"%[a,b] if b else "—"

static func compare_note(c,first,r):
	var elapsed=int(r.day)-int(first.day)
	if r.phase=="base":
		return c.t("Dein Startwert. Neue Fälle folgen an Tag 7, 30 und 90.","Your baseline. Fresh checks follow on days 7, 30 and 90.")
	var note=c.t("Start  %d/%d   ·   nach %d Tagen  %d/%d","Start  %d/%d   ·   after %d days  %d/%d")%[first.hit,first.n,elapsed,r.hit,r.n]
	if c.domain in R.FIELDS:
		var cmp=R.comparison(first,r)
		note+=c.t("    /    Wieder richtig  %s    ·    Neu richtig  %s","    /    Correct again  %s    ·    Newly correct  %s")%[pair(cmp.both,cmp.known),pair(cmp.new_hits,cmp.unknown)]
	elif c.domain=="memory":
		note+=c.t("   /   Späterer Abruf  %d/4 → %d/4","   /   Later recall  %d/4 → %d/4")%[first.late,r.late]
	else:
		note+="    /    Median   "+c.time_text(c.domain,first)+"  →  "+c.time_text(c.domain,r)
		if r.hit<first.hit:note+=c.t("   ·   Mehr Fehler","   ·   More errors")
	return note

static func summary(c):
	var g=c.g
	var r=c.picked
	var d=c.domain
	var color=c.tint(d)
	var before=R.sessions(g.s,d)[0]
	var caption=c.phase(r.phase)+"    /    "+c.date(r.day)+"    /    "+("EN" if r.en else "DE")
	if r.get("split",false):caption+=c.t("    /    Fortgesetzt · Übung möglich","    /    Resumed · possible practice")
	c.head(c.name_of(d),caption,c.overview.bind(d))
	var stats=[]
	if d in R.FIELDS:
		stats=[[c.t("Beides richtig","Both correct"),pair(r.hit,r.n)],[c.t("Erste Antwort","First answer"),pair(r.first,r.n)],[c.t("Begründung","Reason"),pair(r.why,r.n)]]
	elif d=="arithmetic":
		stats=[[c.t("Richtig","Correct"),pair(r.hit,r.n)],[c.t("Median der Treffer","Median correct time"),c.time_text(d,r)],[c.t("Gültige Trefferzeiten","Timed hits"),pair(r.timed,r.hit)]]
	elif d=="reaction":
		stats=[[c.t("Erste Taste richtig","Correct first key"),pair(r.hit,r.n)],[c.t("Median der Treffer","Median correct time"),c.time_text(d,r)],[c.t("Falsche Taste","Wrong key"),str(int(r.wrong))]]
	else:
		stats=[[c.t("Sofort richtig","Direct recall"),pair(r.hit,r.n)],[c.t("Nach zwei Aufträgen","After two jobs"),pair(r.late,r.late_n)],[c.t("Lesezeit pro Auftrag","Reading limit per job"),"15 s"]]
	for i in stats.size():
		var tile=g.box(55+i*501,191,484,128,Color("202733"),g.CLEAR,2)
		g.tag(stats[i][0],24,13,436,tile,color if i==0 else g.MUTED)
		g.txt(stats[i][1],22,40,436,80,54,color if i==0 else g.PAPER,"race",tile)
	g.txt(compare_note(c,before,r),55,328,1482,68,24,g.PAPER,"strong")
	var note=""
	if d in R.FIELDS:
		var skills=c.lookup(r.en).skills
		var focus=0
		for i in r.rows.size():
			var item=r.rows[i]
			if not item.hit and r.rows[focus].hit:focus=i
			var x=55+(i%2)*751
			var y=404+int(i/2)*126
			var b=g.btn("",x,y,737,112,c.inspect.bind(i),"ghost",22,null,"item"+str(i))
			var ink=g.GREEN if item.hit else g.RED
			var badge=g.box(23,32,49,49,ink,g.CLEAR,2,b)
			g.txt(str(i+1),0,-1,49,49,24,g.INK,"strong",badge,1)
			g.txt(skills[item.skill].title,96,7,571,58,27,g.PAPER,"title",b)
			var line=c.t("Beides richtig","Both correct") if item.hit else c.t("Beides prüfen","Review both")
			if item.skip:line=c.t("Ausgelassen","Skipped")
			elif item.first and item.reason!=0:line=c.t("Begründung prüfen","Review the reason")
			elif not item.first and item.reason==0:line=c.t("Antwort prüfen","Review the answer")
			g.txt(line,98,61,552,39,21,ink,"strong",b)
			g.glyph("arrow",675,39,32,32,ink,b)
		note=c.t("1–4 öffnet die Erklärung und die passende Übung. Vier Fälle sind eine kleine Stichprobe. Übung dazwischen zählt mit.","Press 1–4 for the explanation and a matching exercise. Four cases are a small sample. Practice between checks matters.")
		if r.en!=before.en and d in ["ma","bw","judgement"]:note=c.t("Die Aufgabensprache hat sich geändert. Vergleiche vorsichtig. 1–4 öffnet den Lösungsweg.","The prompt language changed. Compare with care. Press 1–4 for worked answers.")
		c.select("item"+str(focus))
	elif d=="arithmetic":
		for i in r.rows.size():
			var item=r.rows[i]
			var tile=g.box(55+(i%4)*375,399+int(i/4)*63,361,55,Color("24303a") if item.hit else Color("4a2828"),g.CLEAR,1)
			var line="%d %s %d = %d"%[item.a,item.skill,item.b,item.value]
			g.txt(line,15,0,221,54,23,g.PAPER,"strong",tile)
			var time=c.time_text(d,item) if item.hit else c.t("Fehler","Miss")
			g.txt(time,233,0,110,54,21,g.GREEN if item.hit else g.RED,"strong",tile,2)
		note=c.t("Zeiten nur für richtige, ununterbrochene Eingaben. Mehr Fehler bei kürzeren Zeiten sind kein sicherer Fortschritt.","Only correct, uninterrupted attempts count for timing. Faster times with more mistakes do not establish improvement.")
	else:
		var panel=g.box(55,405,1487,228,Color("1a2331"),g.CLEAR,1)
		if d=="reaction":
			g.tag(c.t("Signaltest   /   Erster Tastendruck","Signal test   /   First response"),31,20,1374,panel,color)
			g.txt(c.t("%d vor dem Signal     ·     %d unter 100 ms     ·     %d verpasst     ·     %d unterbrochen","%d early     ·     %d below 100 ms     ·     %d missed     ·     %d interrupted")%[r.early,r.fast,r.omitted,r.invalid],32,59,1416,68,30,g.PAPER,"strong",panel)
			g.txt(c.t("Vergleiche nur dieselbe Tastatur und denselben Bildschirm. Halte die Finger locker auf D F J K und warte auf das helle Feld.","Use the same keyboard and screen. Rest your fingers lightly on D F J K and wait for the bright square."),32,130,1416,80,24,g.MUTED,"body",panel)
			note=c.t("Zeit nur bei Treffern. Die Messung gilt für diese Aufgabe. Auch das Gerät und die Übung mit diesen Tasten beeinflussen sie.","Only hits are timed. This measure is task-specific. Hardware and familiarity with the keys affect it.")
		else:
			g.tag(c.t("Übergabe    /    Eine Änderung pro Auftrag","Handover    /    One update per job"),31,20,1374,panel,color)
			g.txt(c.t("Beim vierten Abruf hast du die Angaben des ersten Auftrags noch einmal rekonstruiert.","On recall four, you reconstructed the details from the first handover again."),32,57,1421,77,27,g.PAPER,"strong",panel)
			g.txt(c.t("Übe die Änderung im Kopf. Sage dir die endgültige Uhrzeit und den endgültigen Ort in einem kurzen Satz vor.","Practise updating the details mentally. Put the final time and location into a single short sentence."),32,135,1416,77,24,g.MUTED,"body",panel)
			note=c.t("Beide Abrufe fanden in derselben Runde statt. Beim nächsten Termin prüfst du dieselbe Fähigkeit mit neuen Aufträgen.","Both recalls were in one session. Your next check tests the same skill using new jobs.")
	if not g.saved_ok:note=c.t("Speichern fehlgeschlagen. Prüfe den freien Speicherplatz, bevor du das Spiel schließt.","Save failed. Check available disk space before closing the game.")
	g.txt(note,56,664,1472,83,22,g.MUTED if g.saved_ok else g.RED,"body")
	g.btn(c.t("Üben","Practise")+"    /    P",55,773,427,78,c.practise,"teal",24,null,"result_practice")
	g.btn(c.t("Alle Checks","All checks"),503,773,438,78,c.menu,"ghost",24,null,"all_checks")
	g.btn(c.t("Termine & Verlauf","Schedule & history")+"    ›",962,773,580,78,c.overview.bind(d),"gold",24,null,"result_dates")
	if d not in R.FIELDS:c.select("result_dates")

static func detail(c):
	var g=c.g
	var run=c.picked
	var i=c.detail
	var row=run.rows[i]
	var bank=c.lookup(run.en)
	var skill=bank.skills[row.skill]
	var task=bank.forms[row.id]
	var color=c.tint(c.domain)
	c.head(skill.title,c.name_of(c.domain)+"    /    "+c.phase(run.phase)+"    /    %02d   –   %02d"%[i+1,run.rows.size()],c.show_result.bind(run))
	var prompt=task.prompt+("  "+task.ask if row.reason>0 else "")
	g.txt(prompt,55,183,1480,132,24,g.PAPER,"body")
	var left=g.box(55,333,719,402,Color("202733"),g.CLEAR,2)
	var right=g.box(790,333,751,402,Color("19222c"),g.CLEAR,2)
	var flag=c.t("richtig","correct") if row.first else c.t("prüfen","review")
	if row.skip:flag=c.t("ausgelassen","skipped")
	g.tag(c.t("Antwort","Answer")+"   /   "+flag,24,17,664,left,g.GREEN if row.first else g.RED)
	var answer=str(task.answers[0])
	if task.kind=="number":answer=g.decimal(answer)
	g.txt(answer,24,48,666,61,31,g.PAPER,"strong",left)
	var own=c.recorded.get(row.id,"")
	if own and not row.first:g.txt(c.t("Dein Versuch   ","Your answer   ")+own,25,109,663,46,19,g.RED,"body",left)
	g.line(25,160,667,left)
	var wrong=row.reason>0
	g.tag(c.t("Richtige Begründung","Correct reason"),25,173,666,left,g.GREEN)
	if not wrong:
		g.txt(task.ask,25,206,667,87,20,g.MUTED,"body",left)
		g.txt(task.options[0],25,295,665,94,22,g.PAPER,"strong",left)
	else:
		g.txt(task.options[0],25,206,665,75,20,g.PAPER,"strong",left)
		g.tag(c.t("Deine Wahl","Your choice"),25,284,665,left,g.RED)
		g.txt(task.options[int(row.reason)],25,318,665,73,20,g.MUTED,"body",left)
	g.tag(c.t("So kommst du darauf","How to get there"),26,17,683,right,color)
	g.txt(task.why,26,54,693,173,23,g.PAPER,"body",right)
	g.line(26,242,690,right)
	g.tag(c.t("Nächste Übung","Next practice"),26,253,689,right,g.GREEN)
	var advice=skill.practice
	if c.domain=="lv" and g.s.get("lv",{}).get("pending",{}):
		advice=c.t("Eine Runde läuft noch. Schließe sie zuerst ab und öffne dann hier die passende Regel.","You have a set in progress. Finish it first, then return here for the matching rule.")
	g.txt(advice,26,291,695,102,21,g.PAPER,"body",right)
	g.btn(c.t("Ergebnis","Result"),55,768,333,80,c.show_result.bind(run),"ghost",24,null,"review_result")
	g.btn(c.t("‹   Zurück","‹   Previous"),406,768,234,80,c.inspect.bind(posmod(i-1,4)),"ghost",22,null,"previous")
	g.btn(c.t("Weiter   ›","Next   ›"),656,768,234,80,c.inspect.bind((i+1)%4),"ghost",22,null,"next")
	g.btn(c.t("Dazu üben","Practise this")+"   /   P    ›",911,768,630,80,c.practise,"gold",24,null,"review_practice")
	c.select("next")
