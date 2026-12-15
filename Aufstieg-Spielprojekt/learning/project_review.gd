extends RefCounted

## Documents and names stay with the reader. A short protocol is stored only
## on explicit confirmation and never interpreted as an authenticated mark.
const GUIDE="https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2024/10/brp-projektarbeit-bwrw-ab2024.pdf"
const ID="project/full/decision-01"

static func task():
	return JSON.parse_string(FileAccess.get_file_as_string("res://learning/project_task.json"))

static func brief(g,back):
	var item=task()
	if g.screen=="drills":
		g.page("flat")
		g.top(item.title)
	else:g.hall_top(item.title)
	g.tag("Übungsauftrag   /   Gegenlesen im Prüfsaal unter BWRW · Projektarbeit   /   Firmendaten bleiben außerhalb von FLUX",53,104,1490,null,g.GREEN)
	for i in 6:
		var step=item.brief[i]
		var p=g.panel(49+759*(i/3),153+(i%3)*202,740,190)
		g.txt(step[0],22,10,696,39,23,g.GOLD,"strong",p)
		g.txt(step[1],22,51,696,129,20,g.PAPER,"body",p)
	g.btn("VBS   /   Leitfaden   ↗",49,774,535,76,g.link_to.bind(GUIDE),"ghost",23,null,"project_guide")
	g.btn(g.loc("‹   Zurück"),797,774,752,76,back,"gold",24,null,"project_back")
	if g.keys.keyboard:g.keys.select(g.hooks.project_back)

static func complete(review):
	if not review is Array or review.size()!=3:return false
	for row in review:
		if not row is Array or row.size()!=2:return false
		for i in 2:
			if typeof(row[i]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(row[i])) or int(row[i])!=row[i]:return false
		if row[0]<1 or row[0]>9999 or int(row[1]) not in [0,1]:return false
	return true

static func supports(r):
	var review=r.get("project_review")
	if r.get("reader_checked")!=true or not complete(review):return false
	for k in ["weak","action","evidence"]:
		if not r.get(k) is String or r[k].strip_edges().length()<3:return false
	if r.get("grade")==0:return true
	for row in review:
		if row[1]!=1:return false
	return r.get("flags")==[true,true,true]

static func open(g):
	var r=g.s.exam.B
	var review=r.get("project_review",[])
	if not complete(review):review=[[0,-1],[0,-1],[0,-1]]
	show(g,review.duplicate(true))

static func show(g,review,focus=""):
	var item=task()
	g.hall_top("BWRW   /   Gegenlesen")
	g.txt("Für die zweite Person. Prüfe die echte Fassung. Nenne je eine Seite der Arbeit und einen Befund. Bei einer Lücke wähle die Seite, an der der Nachweis fehlt.",55,103,1480,77,22,g.PAPER,"body")
	for i in 3:
		var p=g.panel(49,191+i*162,1500,151)
		g.txt(item.checks[i][0],23,13,722,41,23,g.GOLD,"strong",p)
		g.txt(item.checks[i][1],23,56,721,85,21,g.PAPER,"body",p)
		g.tag("Seite",770,16,145,p)
		var edit=g.field(770,65,136,59,"Nr.",str(int(review[i][0])) if review[i][0] else "",p)
		edit.max_length=4
		edit.text_changed.connect(update_page.bind(review,i))
		for j in 2:
			var id="project_cell_%d_%d"%[i,j]
			g.btn(["Überarbeiten","Belegt"][j],944+267*j,59,252,72,change.bind(g,review,i,j,id),"teal" if review[i][1]==j else "ghost",22,p,id)
	g.msg=g.txt("FLUX speichert Seiten und Befunde im lokalen Protokoll. Trage dort keine Firmendaten ein.",54,685,1491,67,20,g.MUTED,"body")
	g.btn("Ohne Änderung zurück",49,774,467,76,g.hall_grade,"ghost",22,null,"cancel_project")
	g.btn("Ich bestätige die Prüfung zu zweit   ›",705,774,844,76,confirm.bind(g,review),"gold",22,null,"save_project")
	if g.keys.keyboard:
		if focus in g.hooks:g.keys.select(g.hooks[focus])
		else:g.edits[0].grab_focus()

static func update_page(text,review,i):
	review[i][0]=int(text) if text.is_valid_int() and int(text)>0 and text==str(int(text)) else 0

static func change(g,review,i,j,id):
	review[i][1]=j
	g.no_anim=true
	show(g,review,id)

static func confirm(g,review):
	if not complete(review):
		g.setmsg("Trage für alle drei Prüfungen eine Seitenzahl ein und wähle jeweils einen Befund.")
		return
	var r=g.s.exam.B
	r.project_review=review.duplicate(true)
	r.reader_checked=true
	g.save_game()
	g.hall_grade()
