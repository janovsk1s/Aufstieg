extends RefCounted

## Entry point to existing Exam Hall components. Opening this view never
## starts a timer, creates evidence or overwrites an unfinished draft.
const ORDER=["M","D","DM","E","B","BP","BM"]
const BOOKS=["2025-05","2025-09","2025-01","2024-09","2024-05","2026-01","2026-05","2026-09"]
const FILES="res://learning/mock_papers.json"
const FOLDER="FLUX/Pruefungen/2026-12"
const DATE={"M":"20.12.","D":"27.12.","DM":"30.12.","E":"03.01.","B":"04.01.","BP":"—","BM":"—"}
const START={
 "M":["270 min   /   Teil A + Cluster P","270 min   /   Part A + Cluster P"],
 "D":["300 min   /   zwei Texte","300 min   /   two texts"],
 "DM":["Eigene Klausur + zweite Person","Your written paper + partner"],
 "E":["30 + 4 min + Dialog mit Partner","30 + 4 min + partner dialogue"],
 "B":["Erst nach Freigabe und Gegenlesen","Needs approval and a reviewer"],
 "BP":["Nach eigener Arbeit   /   5–6 min","After your own paper   /   5–6 min"],
 "BM":["4 RW + 5 BW   /   zweite Person","4 accounting + 5 business chapters"]
}
const STEPS={
 "M":["Beide Teile desselben Termins ungesehen bereitlegen. Rechner prüfen. Um 08.30 beginnen, um 13.00 stoppen. Ansatz und Geräteeingaben dokumentieren. Danach alle 42 Schritte mit dem Schlüssel prüfen.",
 "Keep both parts of the same sitting unseen. Check the calculator. Start at 08.30 and stop at 13.00. Document methods and technology. Then mark all 42 steps against the key."],
 "D":["Alle drei Pakete verdeckt halten. Um 08.30 eines wählen, beide Texte schreiben, um 13.30 stoppen. Je Text die Wortgrenze prüfen. Mit Kommentierung und Raster bewerten lassen. Für das Gespräch aufheben.",
 "Keep all three packages covered. Choose one at 08.30 and write both texts by 13.30. Check each word limit. Have a reader use the commentary and rubric. Keep your script for the oral."],
 "DM":["Nach der eigenen Klausur. Eine Person gibt dir einen neuen Text und einen Auftrag. Folien erstellen, etwa fünf Minuten frei präsentieren, danach deine Klausur besprechen. Übungszeit für Vorbereitung und Gespräch 20 + 6 Minuten.",
 "After writing your paper, have a partner supply a fresh text and task. Prepare slides, speak for about five minutes and discuss your own script. The preparation and discussion budgets of 20 + 6 minutes are local practice times."],
 "E":["Eine Person hält Material verdeckt. Zwei der zehn Themen ziehen, eines wählen. Ca. 30 Minuten vorbereiten, ca. vier Minuten frei sprechen. Danach auf neue Fragen eingehen. Sechs Minuten Dialog sind ein Übungswert.",
 "Ask a partner to keep prompts hidden. Draw two of ten topics and choose one. Prepare for about 30 minutes and speak for about four. Respond to new questions in English. Six minutes of dialogue is a practice allowance."],
 "B":["15.12. Betrieb, Datenzugang und Fragestellung klären. Bis 04.01. einen anonymen Einseiter und den Entwurf des Handbuchs prüfen. Das ersetzt keine Projektarbeit. Handbuch binnen drei Wochen nach Anmeldung.",
 "15 Dec. Identify a company, data access and a question. By 4 Jan review an anonymised one-page proposal and draft the handbook. Keep the full project outstanding. The handbook is due within three weeks of registration."],
 "BP":["Erst mit eigener bestätigter Arbeit und Gegenüber. Frei vortragen, Methode und Befunde anhand der Folien erklären. Fünf bis sechs Minuten, dann Einwände beantworten. Drei Minuten Diskussion sind ein Übungswert.",
 "Use your own approved work and a partner. Explain your method and findings freely with slides for five to six minutes, then address challenges. Three minutes of discussion is a practice allowance."],
 "BM":["Eine zweite Person wählt neue Fragen aus vier RW- und fünf BW-Kapiteln. Rechne vor, begründe und ändere eine Annahme. 15 Minuten Vorbereitung, drei Minuten Einstieg und neun Minuten Gespräch sind Übungswerte.",
 "Have a partner choose new questions from four accounting and five business chapters. Show working, justify a decision and change an assumption. The 15 + 3 + 9 minute phases are local practice budgets."]
}

static func catalog():
	return JSON.parse_string(FileAccess.get_file_as_string(FILES))

static func local_path(id):
	if OS.has_feature("windows") and not OS.get_environment("LOCALAPPDATA").is_empty():
		return OS.get_environment("LOCALAPPDATA").path_join(FOLDER).path_join(id+".pdf")
	return ""

static func available(id):
	if id.is_empty() or not catalog().has(id):return false
	var path=local_path(id)
	return path!="" and FileAccess.file_exists(path)

static func document(g,id,fallback=""):
	if g.auto:return
	var data=catalog()
	if data.has(id):
		var path=local_path(id)
		if available(id) and FileAccess.get_sha256(path)==data[id].sha:
			if OS.shell_open(path)==OK:return
		g.link_to(data[id].url)
	elif fallback!="":
		g.link_to(fallback)

static func used(g,k,term):
	for r in g.s.proof:
		if r is Dictionary and r.get("key")==k and str(r.get("title","")).strip_edges()==term:return true
	return false

static func first_term(g,k):
	for t in BOOKS:
		if t<=g.day.left(7) and not used(g,k,t):return t
	return ""

static func material_label(id,caption):
	if available(id):return caption+"   ·   PDF"
	var data=catalog().get(id,{})
	return caption+("   "+data.pages if data.get("pages","") else "")+"   ↗"

static func prepare(g,k,term):
	if g.hall_running()!="":
		g.hall_resume()
		return
	g.exam_id=k
	if term and not used(g,k,term):
		if not g.s.exam.has("draft"):g.s.exam.draft={}
		var draft=g.s.exam.draft
		if not draft.has(k) or str(draft[k].get("title","")).strip_edges()=="":
			draft[k]={"title":term}
	g.hall_prepare()

static func show(g,k="",term=""):
	if k not in ORDER:k=g.exam_id if g.exam_id in ORDER else "M"
	var en=int(g.english)
	g.hall_top(["Erste Proben","First mocks"][en])
	var left=g.panel(42,112,502,751)
	var right=g.panel(566,112,992,751)
	g.tag(["Vorschlag   /   15.12. bis 05.01.","Provisional   /   15 Dec to 5 Jan"][en],26,20,453,left)
	for i in ORDER.size():
		var c=ORDER[i]
		var done=not g.hall_results(c).is_empty()
		var b=g.btn("",21,65+95*i,460,85,show.bind(g,c),"teal" if k==c else "ghost",21,left,"slot"+c)
		var status="✓" if done else DATE[c]
		g.txt(status,11,0,85,85,21,g.GREEN if done else g.GOLD,"strong",b,1)
		g.txt(g.loc(g.H_NAME[c]),103,4,347,39,22,g.PAPER,"strong",b)
		g.txt(["Erfasst · Abgleich prüfen","Logged · review marking"][en] if done else START[c][en],103,42,349,35,18,g.MUTED,"body",b)
	g.tag(["Nur an freien Tagen   /   höchstens eine volle Probe","Free days only   /   at most one full mock per day"][en],36,23,916,right,g.GREEN)
	g.txt(g.loc(g.H_NAME[k]),35,66,916,62,38,g.PAPER,"title",right)
	g.txt(STEPS[k][en],36,135,916,140,23,g.PAPER,"body",right)
	g.line(36,285,916,right)
	var written=k in ["M","D"]
	var warning=""
	if written:
		if not term in BOOKS:term=first_term(g,k)
		var start=BOOKS.find(term)
		var chosen=term!="" and (used(g,k,term) or term>g.day.left(7))
		g.btn("‹",36,310,78,61,show.bind(g,k,BOOKS[posmod(start-1,BOOKS.size())]),"ghost",25,right,"prev_book")
		g.btn("›",406,310,78,61,show.bind(g,k,BOOKS[posmod(start+1,BOOKS.size())]),"ghost",25,right,"next_book")
		g.txt(term if term else "—",120,309,280,62,28,g.GOLD,"strong",right,1)
		g.txt(["Schon verwendet oder noch nicht erschienen","Already used or unreleased"][en] if chosen else ["Nur ungesehene Hefte wählen","Choose unseen material only"][en],510,306,440,70,21,g.RED if chosen else g.MUTED,"strong",right)
		if term:
			var ids=["A","P"] if k=="M" else ["D"]
			for i in ids.size():
				var doc=term+"-"+ids[i]
				var title=[["Aufgaben A","Aufgaben P"],["Paper A","Paper P"]][en][i] if k=="M" else ["Aufgabenheft","Question paper"][en]
				g.btn(material_label(doc,title),36+466*i,392,450,69,document.bind(g,doc),"ghost",21,right,"book"+ids[i])
			if k=="D":g.btn(material_label("Rubric",["Raster","Rubric"][en]),502,392,450,69,document.bind(g,"Rubric"),"ghost",21,right,"grid_ref")
		warning=["Erst beim Start öffnen oder verdeckt drucken lassen. Bei Schicht auf den nächsten freien Tag verschieben. Ein vorhandener Entwurf behält seine Kennung.","Open at the start or have someone print it face down. If working, move it to the next free day. Existing drafts keep their ID."][en]
		if chosen:term=""
	else:
		var project=k in ["B","BP","BM"]
		var doc="B" if project else k
		var text=["Die drei Teile zählen 20 %, 20 % und 60 %. Jeder muss positiv sein. Das Abgabedatum ist der 3. Mai 2027. Die mündlichen Projekttermine sind unbestätigt.",
			"The three parts count for 20%, 20% and 60%. Each must pass. Submission is 3 May 2027. The project oral dates are unconfirmed."][en] if project else ["Neues Material und Rückfragen von einer zweiten Person. Nur zu zweit unter Prüfungsbedingungen werten. Die Originalimpulse bleiben bis zum Start verdeckt.",
			"Ask a partner to choose fresh material and follow-up questions. Only count work with a partner under exam conditions. Keep the prompts hidden until the start."][en]
		g.txt(text,36,295,916,86,21,g.PAPER,"strong",right)
		g.btn(material_label(doc,["VBS-Leitfaden","VBS guidance"][en]),36,392,450,69,document.bind(g,doc),"ghost",21,right,"vbs_ref")
		if project:g.btn(material_label("Check",["Abgabe prüfen","Submission checklist"][en]),502,392,450,69,document.bind(g,"Check"),"ghost",21,right,"list_ref")
		warning=["Ohne bestätigtes Projekt bleibt der Nachweis offen. Nur Entwurf und Datenzugang vorbereiten. Keine vertraulichen Angaben eingeben.",
			"Without an approved project leave the assessment pending. Prepare the proposal and data access. Keep confidential details outside FLUX."][en] if project else ["Kein Gegenüber verfügbar? Übe allein und lasse die Bestätigung aus. Verschiebe die volle Probe auf einen freien Termin zu zweit.",
			"No partner available? Rehearse solo and leave the attestation off. Move the full mock to a free day with a partner."][en]
	g.txt(warning,36,477,916,103,21,g.GOLD,"body",right)
	g.line(36,595,916,right)
	var action=["Vorbereiten   ›","Prepare   ›"][en]
	if g.hall_running()!="":action=["Laufende Probe   ›","Resume active mock   ›"][en]
	g.btn(["Terminplan","Dates"][en],36,632,330,75,g.go.bind("dates"),"ghost",22,right,"official_dates")
	if k=="B" and not g.hall_results(k) and g.hall_running()=="":
		g.btn(["Projektauftrag ansehen   ›","Review project brief   ›"][en],388,632,564,75,g.ProjectCheck.brief.bind(g,show.bind(g,k)),"gold",22,right,"review_project")
	else:
		g.btn(action,388,632,564,75,prepare.bind(g,k,term),"gold",22,right,"slot_prepare")
	if g.keys.keyboard:g.keys.select(g.hooks["slot"+k])

static func after(g,k,r):
	if not r.done or not k in ["M","D"] or not r.title in BOOKS:return
	var ids=["A","P"] if k=="M" else ["D"]
	if k=="D":g.btn(material_label("Rubric","Rubric" if g.english else "Raster öffnen"),1011,31,266,57,document.bind(g,"Rubric"),"dark",19,null,"answer_grid")
	for i in ids.size():
		var id=r.title+"-Key-"+ids[i]
		var name=("Key " if g.english else "Schlüssel ")+ids[i] if k=="M" else ("Task commentary" if g.english else "Kommentierung")
		g.btn(material_label(id,name),730+281*i,31,266,57,document.bind(g,id),"dark",19,null,"answer_"+ids[i])
