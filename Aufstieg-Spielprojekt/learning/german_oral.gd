extends RefCounted

## Training material is deliberately separate from independent partner mocks.
const Trace=preload("res://learning/answer_journal.gd")
const PREFIX="FLUX DM / "

static func items():
	return JSON.parse_string(FileAccess.get_file_as_string("res://learning/german_presentations.json"))

static func lookup(id):
	for row in items():
		if row.id==id:return row
	return {}

static func uses(g,id):
	var n=0
	for r in g.s.proof:
		if r.get("stimulus")==id:n+=1
	return n

static func choose(g):
	if g.screen!="exam":g.go("exam")
	g.exam_id="DM"
	if g.hall_running():
		g.exam_view()
		return
	g.hall_top("Deutsch   /   Mündlich üben")
	g.txt("Lege beide eigenen Texte eines Pakets bereit. Bitte eine zweite Person um Rückfragen und Feedback. Erst mit dem Start siehst du die neue Quelle. Diese Übung bleibt im Trainingsprotokoll.",56,113,1485,109,24,g.PAPER,"body")
	var rows=items()
	for i in rows.size():
		var row=rows[i]
		var count=uses(g,row.id)
		var b=g.btn("",50,247+i*121,1497,100,begin.bind(g,row.id),"ghost",22,null,"oral_packet"+str(i))
		g.txt("0"+str(i+1),22,14,92,72,30,g.GREEN,"title",b)
		g.txt(row.topic,116,14,827,72,29,g.PAPER,"strong",b)
		g.txt("Schon geöffnet" if count else "Neu im Archiv",945,18,270,64,21,g.MUTED,"body",b,2)
		g.txt("Start   ›",1230,16,232,69,23,g.GOLD,"strong",b,2)
	g.txt("20 Min. vorbereiten   /   5 Min. vortragen   /   3 Rückfragen",50,770,958,74,22,g.MUTED,"body")
	g.btn("Zur externen Probe   ›",1042,772,501,74,g.hall_prepare,"teal",22,null,"external_dm")
	if g.keys.keyboard:g.keys.select(g.hooks.oral_packet0)

static func begin(g,id):
	if g.hall_running() or not lookup(id):return
	var n=uses(g,id)+1
	var title=PREFIX+id+" / "+str(n)
	g.hall_begin({"title":title,"stimulus":id})

static func prepare(g,r,item):
	var p=g.panel(45,115,1510,745)
	g.tag("Fiktiver Übungstext   /   "+item.topic,29,18,756,p,g.GREEN)
	g.txt(item.headline,27,64,755,66,34,g.PAPER,"title",p)
	var source=g.field(27,139,748,468,"",item.body,p,true)
	source.editable=false
	g.tag("Vorbereitung   /   Übungszeit",815,18,395,p,g.GOLD)
	g.clock_lbl=g.txt("…",1215,13,258,73,43,g.GOLD,"title",p,2)
	g.txt("Bereite einige Folien vor. Sprich danach fünf Minuten frei. Der Text wird ausgeblendet.",816,94,652,101,22,g.PAPER,"strong",p)
	for i in 3:
		g.txt(str(i+1),815,218+129*i,46,99,26,g.GREEN,"title",p)
		g.txt(item.prompts[i],868,211+129*i,600,116,23,g.PAPER,"body",p)
	g.txt("Die Uhr läuft auch nach dem Schließen weiter.",27,608,735,49,19,g.MUTED,"body",p)
	g.btn(g.loc("Probe abbrechen"),27,663,375,62,g.hall_cancel,"ghost",21,p,"abort")
	g.btn("Zum Vortrag   ›",814,646,652,75,g.hall_advance.bind(false),"gold",22,p,"advance")
	g.deadline=r.limit
	if g.keys.keyboard:g.keys.select(g.hooks.advance)
	return p

static func log_step(g,r,seconds):
	var phase=int(r.index)
	if phase==0:return
	var id="presentation/de/"+r.stimulus
	if phase>1:id+="/"+str(phase-1)
	Trace.mark(g,id,null,seconds,null,{"kind":"open","stage":phase,"language":"de"})
