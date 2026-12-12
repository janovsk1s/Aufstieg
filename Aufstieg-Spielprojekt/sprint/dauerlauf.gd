extends RefCounted

const Trainer=preload("res://sprint/trainer.gd")
const SUBJECTS=["","ma","de","en","bw"]

static func percent(lap):
	return "%d %%"%roundi(100.*lap.solved/maxi(1,lap.n)) if lap.n else "–"

static func speed(lap,english=false):
	if not lap.solved:return "–"
	var value="%.1f s"%(lap.right_seconds/lap.solved)
	return value if english else value.replace(".",",")

static func display(g):
	var p=g.memory.profile
	var live=not p.practice.is_empty()
	var cfg=p.practice if live else g.memory.practice_options()
	var stats=Trainer.overview(g.memory,cfg.subject)
	g.layout_header(g.loc("DAUERLAUF"),g.loc("Übe ohne Ziellinie. Nach fünf Toren beginnt die nächste Runde mit neuen Hindernissen."))
	var left=g.box(53,201,935,533,g.DARK,g.CLEAR,0)
	g.tag(g.loc("Themen    /    ")+(g.loc("Lauf gespeichert") if live else g.loc("Fach wählen")),31,23,843,left,g.SUN)
	for i in SUBJECTS.size():
		var id=SUBJECTS[i]
		var label="Mix" if id=="" else g.subject_name(id)
		var b=g.btn(label,29+176*i,71,166,65,setting.bind(g,"subject",id),"gold" if cfg.subject==id else ("off" if live else "ghost"),21,left,"train_subject"+str(i))
		if live:b.disabled=true
	var noted=Trainer.bookmarks(g.memory,cfg).size()
	g.tag(g.loc("Auswahl")+(g.loc("    /    %d Aufgaben vorgemerkt")%noted if noted>0 else ""),31,169,858,left,g.MUTED)
	var can=stats.known>=3
	var first=g.btn(g.loc("Automatisch"),30,211,417,66,setting.bind(g,"known",false),"gold" if not cfg.known else ("off" if live else "ghost"),24,left,"train_auto")
	var second=g.btn(g.loc("Nur Bekanntes    /    B"),461,211,443,66,setting.bind(g,"known",true),"gold" if cfg.known else ("off" if live or not can else "ghost"),23,left,"train_known")
	if live:
		first.disabled=true
		second.disabled=true
	var expl=g.loc("Fehler und geratene Antworten kommen nach anderen Themen wieder. Gelegentlich lernst du etwas Neues.")
	if cfg.known:expl=g.loc("Nur Themen aus deinen bisherigen Toren oder Stadtfällen. Wir wechseln die Beispiele, damit du den Rechenweg oder die Regel übst.")
	elif not can:expl=g.loc("Die ersten Tore zeigen, was du schon kannst. Ab drei bekannten Themen kannst du gezielt wiederholen.")
	g.txt(expl,30,295,869,105,24,g.PAPER,"body",left)
	g.line(30,417,869,left)
	var config=p.config
	var tempo=g.loc(g.LEARN.PACE[int(config.pace)])
	if config.assist:tempo+=g.loc("   +   Laufhilfe")
	g.txt(tempo+"     /     "+g.loc(g.timing.MODES[int(g.timing.profile.mode)]),31,441,491,60,24,g.PAPER,"strong",left)
	g.txt(g.loc("Esc im Lauf öffnet die Pause."),497,439,401,65,21,g.MUTED,"body",left,2)
	var card=g.box(1008,201,538,533,Color("1a2331"),g.CLEAR,0)
	g.box(0,0,538,6,g.GREEN,g.CLEAR,0,card)
	g.tag(g.loc("Dein Lernstand    /    ")+g.memory.subject_label(cfg.subject),29,23,477,card,g.GREEN)
	g.txt("%d / %d"%[stats.known,stats.total],24,55,292,106,82,g.PAPER,"race",card)
	g.txt(g.loc("Themen\nbekannt"),290,61,208,92,25,g.PAPER,"strong",card)
	g.line(28,174,479,card)
	var items=[[g.loc("Noch unsicher"),stats.weak,g.RED],[g.loc("Heute fällig"),stats.due,g.SUN],[g.loc("Richtig, noch langsam"),stats.slow,g.GREEN]]
	for i in items.size():
		var row=items[i]
		g.txt(row[0],28,191+i*61,379,56,23,g.PAPER,"strong",card)
		g.txt(str(int(row[1])),389,190+i*61,113,56,34,row[2],"title",card,2)
	g.line(28,389,479,card)
	var summary=p.practice if live else p.last_practice
	if not summary.is_empty():
		g.tag(g.loc("Aktueller Lauf") if live else g.loc("Letzter Lauf"),27,405,471,card,g.MUTED)
		g.txt(g.loc("%d Tore    /    ")%summary.n+percent(summary)+"    /    "+speed(summary,g.english),27,438,485,67,30,g.PAPER,"title",card)
	else:g.txt(g.loc("Deine Antworten und Zeiten bleiben auf diesem PC. Das Training passt sich nach jedem Tor an."),28,401,475,115,22,g.MUTED,"body",card)
	if live:g.btn(g.loc("Lauf abschließen"),54,775,401,79,g.go.bind("close_training"),"ghost",24,null,"train_finish")
	else:
		g.btn(g.loc("Letzter Lauf"),54,775,401,79,g.go.bind("training_result"),"ghost" if not p.last_practice.is_empty() else "off",23,null,"train_last")
	g.btn(g.loc("Antworten ansehen"),472,775,373,79,g.go.bind("history"),"ghost",22,null,"train_history")
	g.btn((g.loc("Weiterlaufen") if live else g.loc("Dauerlauf starten"))+"    /    Enter    ›",861,775,684,79,g.go.bind("long_run"),"gold",27,null,"train_start")

static func setting(g,k,value):
	var p=g.memory.profile
	if not p.practice.is_empty():return
	if k=="known" and value and Trainer.overview(g.memory,g.memory.practice_options().subject).known<3:return
	g.memory.practice_options()[k]=value
	if Trainer.overview(g.memory,g.memory.practice_options().subject).known<3:g.memory.practice_options().known=false
	g.save_game()
	g.go("training")

static func key(g,code):
	var p=g.memory.profile
	if code==KEY_B:
		setting(g,"known",not g.memory.practice_options().known)
		return true
	if code in [KEY_LEFT,KEY_RIGHT] and g.keys.owner()==null:
		var step=1 if code==KEY_RIGHT else -1
		var idx=posmod(SUBJECTS.find(g.memory.practice_options().subject)+step,SUBJECTS.size())
		setting(g,"subject",SUBJECTS[idx])
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and g.keys.owner()==null:
		g.go("long_run")
		return true
	return false

static func confirm(g):
	g.page("map",.72)
	var p=g.panel(335,211,930,477)
	var lap=g.memory.profile.practice
	g.tag(g.loc("Dauerlauf    /    %d Tore")%lap.n,43,33,838,p)
	g.txt(g.loc("LAUF ABSCHLIESSEN?"),38,83,856,100,66,g.PAPER,"race",p)
	var note=g.loc("Deine Antworten und Lernfortschritte bleiben gespeichert. Danach kannst du einen neuen Lauf beginnen.")
	if lap.has("question") and not lap.has("feedback"):note=g.loc("Die offene Aufgabe und deine Eingabe werden verworfen. Alle bisherigen Antworten und Lernfortschritte bleiben gespeichert.")
	g.txt(note,43,200,834,120,25,g.PAPER,"body",p)
	g.btn(g.loc("Zurück    /    Esc"),42,356,334,74,g.go.bind("training"),"ghost",24,p,"back")
	g.btn(g.loc("Abschließen"),393,356,492,74,finish.bind(g),"gold",24,p,"train_end")

static func finish(g):
	var n=g.memory.profile.practice.n
	g.memory.end_practice()
	g.timing.prune()
	g.save_game()
	g.go("training_result" if n>0 else "training")

static func summary_view(g):
	var lap=g.memory.profile.last_practice
	g.layout_header(g.loc("DEIN DAUERLAUF"),g.memory.subject_label(lap.subject)+"    /    "+g.nice(lap.day)+"    /    "+(g.loc("Nur Bekanntes") if lap.known else g.loc("Automatisch")),"training")
	var p=g.box(53,211,1491,514,g.DARK,g.CLEAR,0)
	g.box(0,0,1491,6,g.SUN,g.CLEAR,0,p)
	g.tag(g.loc("Sicher gelöst"),37,33,712,p)
	g.txt("%d / %d"%[lap.solved,lap.n],31,69,723,144,106,g.PAPER,"race",p)
	g.txt(percent(lap),790,70,653,138,99,g.SUN,"race",p,2)
	g.line(38,233,1412,p)
	for i in 4:
		var fields=[[g.loc("Aktive Zeit"),g.timing.clock(lap.elapsed)],[g.loc("Ø pro Treffer"),speed(lap,g.english)],[g.loc("Wiederholungen"),str(int(lap.reviews))],[g.loc("Geraten"),str(int(lap.guesses))]]
		g.tag(fields[i][0],39+356*i,255,339,p,g.MUTED)
		g.txt(fields[i][1],36+356*i,296,331,83,51,g.PAPER,"title",p)
	g.txt(g.loc("Geratenes und ausgelassene Tore zählen als offen. %d richtige Antworten haben länger gedauert. Diese Themen übst du noch einmal.")%lap.slow,40,389,1395,94,23,g.MUTED,"body",p)
	g.btn(g.loc("Startmenü"),53,774,365,78,g.go.bind("home"),"ghost",24,null,"train_home")
	g.btn(g.loc("Antworten ansehen"),435,774,453,78,g.go.bind("history"),"ghost",24,null,"train_history")
	g.btn(g.loc("Neuen Lauf einrichten    ›"),906,774,638,78,g.go.bind("training"),"gold",26,null,"train_new")
