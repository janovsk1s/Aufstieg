extends RefCounted

## Hand checks are appended to a completed mock only. No raw answers, reviewer
## names or model grades. Recompute the comparison when reading it back.
const Papers=preload("res://learning/baseline.gd")
const Mock=preload("res://learning/mock_evidence.gd")
const Sheet=preload("res://learning/math_marks.gd")
const German=preload("res://learning/german_rubric.gd")
const SCHEME={
	"M":"https://www.matura.gv.at/index.php?eID=dumpFile&f=6813&t=f&token=2fc28e918f2e194f210716fbccbe8845c74dda9d",
	"D":German.GUIDE,
	"DM":"https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2022/06/tipps-fuer-d-mndl-brp.pdf",
	"E":"https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2026/02/brp-enws-externisten-info-ab-6-2019.pdf",
	"B":"https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2024/10/externisten-checklist-abgabe-fachbereich-bwrw-projektarbeit.pdf",
	"BP":Mock.Project.GUIDE, "BM":Mock.Project.GUIDE
}
const KEYS=[
	"https://www.matura.gv.at/index.php?eID=dumpFile&f=7089&t=f&token=d97334b02208a01d0effa05d72b6215298374ae5",
	"https://www.matura.gv.at/index.php?eID=dumpFile&f=7095&t=f&token=a709cb98c5f367e5e4b6a2da5c7307ff982bc2d1"
]

static func maths_grade(points):
	if points<0 or points>42 or points*2!=floor(points*2):return 0
	if points>=37:return 1
	if points>=31:return 2
	if points>=25:return 3
	if points>=20:return 4
	return 5

static func criteria(r):
	if r.key=="M":
		var mark=Sheet.inspect(r.title,r.get("math_marks",[]))
		return [mark.a,mark.p] if mark.has("points") else [Mock.score(r.score)]
	if r.key=="D":
		var areas=German.groups(r.rubric)
		return [int(areas[0]),int(areas[1]),int(areas[2]==2 or areas[2]==1 and r.get("compensation")==true)]
	var flags=r.get("flags")
	if not flags is Array or flags.size()!=3:return []
	var out=[]
	for v in flags:
		if typeof(v)!=TYPE_BOOL:return []
		out.append(int(v))
	return out

static func compare(r,ref):
	if not ref is Dictionary or not Mock.whole(ref.get("v")) or ref.v!=1:return {}
	if typeof(ref.get("independent"))!=TYPE_BOOL:return {}
	var values=ref.get("values")
	if not values is Array:return {}
	var target=criteria(r)
	if target.is_empty():return {}
	if r.key=="M":
		if values.size()!=2:return {}
		for i in 2:
			if typeof(values[i]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(values[i])):return {}
			if values[i]<0 or values[i]>[24,18][i] or not Mock.whole(values[i]*2):return {}
		var total=values[0]+values[1]
		var diff=total-Mock.score(r.score)
		var matches=diff==0 and (target.size()==1 or (values[0]==target[0] and values[1]==target[1]))
		return {"agree":matches,"delta":diff,"grade":maths_grade(total),"decision":total>=20}
	if values.size()!=3 or typeof(ref.get("decision"))!=TYPE_BOOL:return {}
	var same=ref.decision==r.passed
	for i in 3:
		if not Mock.whole(values[i]) or not int(values[i]) in [0,1]:return {}
		if values[i]!=target[i]:same=false
		# Written German and the local project protocol have mandatory areas.
		if r.key in ["D","B"] and ref.decision and values[i]==0:return {}
	return {"agree":same,"decision":ref.decision}

static func valid_day(r,check,day):
	if not check is Dictionary:return false
	var when=check.get("day")
	if not when is String or when.length()!=10 or when>day or when<r.day:return false
	if when[4]!="-" or when[7]!="-":return false
	for i in [0,1,2,3,5,6,8,9]:
		if when[i] not in "0123456789":return false
	var month=int(when.substr(5,2))
	if month<1 or month>12 or int(when.right(2)) not in range(1,32):return false
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(when+"T12:00:00"))==when

static func result(r,day):
	var checks=r.get("score_checks",[])
	if not checks is Array:return "invalid"
	var status="missing"
	for check in checks:
		if not valid_day(r,check,day):return "invalid"
		var actual=compare(r,check)
		if actual.is_empty() or typeof(check.get("agree"))!=TYPE_BOOL or actual.agree!=check.agree:return "invalid"
		if check.independent:status="agree" if actual.agree else "disagree"
		elif status=="missing":status="self"
	return status

static func status(rows,day):
	if rows.is_empty():return "missing"
	for r in rows:
		var s=result(r,day)
		if s in ["invalid","disagree"]:return s
	# hall_results is newest first. A later selection cannot bypass the baseline.
	return result(rows.back(),day)

static func label(status_code,en):
	match status_code:
		"agree":return "Check agrees" if en else "Abgleich stimmt"
		"disagree":return "Unvalidated · mismatch" if en else "Unvalidiert · Abweichung"
		"invalid":return "Unvalidated · check entry" if en else "Unvalidiert · Eintrag prüfen"
		"self":return "Unvalidated · self-check" if en else "Unvalidiert · Selbstcheck"
	return "Unvalidated" if en else "Unvalidiert"

static func comparison_target(rows,day):
	for r in rows:
		if result(r,day) in ["invalid","disagree"]:return r
	if rows and result(rows.back(),day)!="agree":return rows.back()
	return rows[0] if rows else {}

var owner
var g:
	get:return owner.get_ref()
var record
var ref
var draft=["",""]
var notice

func t(de,en):
	return en if g.english else de

func open(host,r):
	if not host.counted_mock(r):return
	owner=weakref(host)
	record=r
	ref={"v":1,"values":[-1,-1,-1],"independent":false,"day":host.day}
	draft=["",""]
	show()

func compare_names():
	if record.key=="D":
		return ["K1   "+t("Inhalt und Aufbau, Text 1","Content and structure, text 1"),
			"K2   "+t("Inhalt und Aufbau, Text 2","Content and structure, text 2"),
			"K3   "+t("Sprache in beiden Texten, inkl. Ausgleich","Language across texts, incl. compensation")]
	var pairs={
		"DM":[["Vortrag und Belege","Presentation and evidence"],["Klausur erklärt","Explained the written paper"],["Einwand und Revision","Objection and revision"]],
		"E":[["Monolog und Belege","Monologue and evidence"],["Spontane Interaktion","Spontaneous interaction"],["Verständlichkeit und Beispiele","Clear delivery and examples"]],
		"B":[["Auftrag und Handbuch","Approval and project plan"],["Praxisbezug und Quellen","Real evidence and sources"],["Abgabe und Nachweise","Submission requirements"]],
		"BP":[["Frei, im Zeitfenster","Delivery and timing"],["Daten und Methode","Data and method"],["Grenzen und Einwände","Limits and objections"]],
		"BM":[["Fachliche Richtigkeit","Subject accuracy"],["Begründung und Folgen","Reasons and impact"],["Geänderte Annahme","Changed assumption"]]}
	var labels=[]
	for pair in pairs[record.key]:labels.append(t(pair[0],pair[1]))
	return labels

func show():
	var k=record.key
	var math=k=="M"
	var actual=criteria(record)
	g.hall_top(t("Abgleich   /   ","Manual check   /   ")+g.loc(g.H_NAME[k]))
	var p=g.panel(42,111,752,752)
	var q=g.panel(810,111,748,752)
	g.tag("FLUX    /    "+record.title,31,21,683,p,g.GREEN)
	g.tag(t("Blatt oder zweite Beurteilung","Paper key or second assessment"),31,21,680,q,g.GOLD)
	g.txt(g.hall_result_text(record),32,74,683,60,31,g.PAPER,"title",p)
	var right_note=t("Zuerst unabhängig auf Papier beurteilen. Erst danach die zweite Bewertung hier eintragen.","Mark independently on paper first. Then enter that assessment here.")
	g.txt(right_note,32,63,680,78,20,g.MUTED,"body",q)
	if math:
		var points=Mock.score(record.score)
		var total="A   %s / 24       P   %s / 18"%[str(actual[0]),str(actual[1])] if actual.size()==2 else t("Nur Gesamtsumme erfasst","Only the total was recorded")
		g.txt(total,33,150,681,53,24,g.PAPER,"strong",p)
		g.txt(t("Note laut Punkteschlüssel   ","Grade from the official key   ")+str(maths_grade(points)),33,207,681,51,24,g.GREEN,"strong",p)
		g.txt(t("Note 1 ab 37   ·   2 ab 31   ·   3 ab 25   ·   4 ab 20\nHalbe Punkte nur an den markierten Stellen. Offene Rechnungen ohne nachvollziehbaren Ansatz oder dokumentierten Geräteeinsatz ergeben null.","Grade 1 from 37   ·   2 from 31   ·   3 from 25   ·   4 from 20\nUse halves only where allowed. Open calculations need a traceable method or a documented tool approach for any credit."),33,270,684,164,22,g.PAPER,"body",p)
		for i in 2:
			g.btn(("Teil " if not g.english else "Part ")+["A","P"][i]+"   /   "+t("Schlüssel","Key")+"   ↗",32+i*345,456,335,57,Papers.document.bind(g,record.title+"-Key-"+["A","P"][i],KEYS[i]),"ghost",20,p,"key"+str(i))
			g.txt(["A    /    24","P    /    18"][i],32,150+i*79,274,64,23,g.PAPER,"strong",q)
			var input=g.field(350,150+i*79,359,65,t("Punkte","Points"),draft[i],q)
			input.max_length=6
			input.text_changed.connect(edit.bind(i))
		g.txt(t("Abgleich mit dem Schlüssel des richtigen Termins. A umfasst die Aufgaben 1–6, P die Aufgaben 7–9. Die Prüfung kontrolliert übertragene Punkte.","Use the key for the same sitting. A covers tasks 1–6, P tasks 7–9. This check compares transcribed marks."),32,316,678,128,21,g.PAPER,"body",q)
	else:
		var captions=compare_names()
		for i in 3:
			var value=actual[i] if actual.size()==3 else -1
			var answer=(t("ja","yes") if value==1 else t("nein","no")) if value>=0 else "—"
			g.txt("%d   "%(i+1)+captions[i],31,146+i*68,566,63,22,g.PAPER,"strong",p)
			g.txt(answer,605,146+i*68,102,63,23,g.GREEN if value==1 else g.GOLD,"strong",p,2)
		var info=t("Vergleiche die Kriterien und das eingetragene Urteil. Das Gespräch oder den Text beurteilt ein Mensch.","Compare the criteria and the recorded assessment. A person marks the actual performance.")
		if k=="D":info+=t(" K1, K2 und K3 müssen positiv sein. Ausgleich nur in K3 nach Beurteilung."," All three areas must pass. Only K3 allows a reviewer's compensation.")
		else:info+=t(" Die drei Prüfpunkte sind Übungshilfen. Sie ergeben keine amtliche Note."," These three practice checks do not determine an official grade.")
		g.txt(info,31,354,684,149,21,g.PAPER,"body",p)
		for i in 4:
			var value=int(ref.get("decision",false)) if ref.has("decision") else -1
			if i<3:value=ref.values[i]
			g.txt(str(i+1) if i<3 else t("Gesamturteil","Overall"),33,147+i*75,206,62,23,g.PAPER,"strong",q)
			for j in 2:
				var title=[t("Nein","No"),t("Ja","Yes")][j] if i<3 else [t("Negativ","Fail"),t("Positiv","Pass")][j]
				g.btn(("✓   " if value==j else "")+title,252+230*j,147+i*75,219,62,select.bind(i,j),"teal" if value==j else "ghost",21,q,"compare%d_%d"%[i,j])
	var last=result(record,g.day)
	var history=record.get("score_checks",[])
	g.txt(label(last,g.english)+"    ·    "+str(history.size() if history is Array else 0)+t(" Vergleiche"," checks"),31,524,683,65,21,g.GOLD,"strong",p)
	g.btn(t("Vorgaben   ↗","Official guidance   ↗"),32,624,329,75,Papers.document.bind(g,{"M":"Marks","D":"Grid","DM":"DM","E":"E","BP":"B","BM":"B","B":"Check"}.get(k,""),SCHEME[k]),"ghost",21,p,"scheme")
	g.btn(t("‹   Ohne Eintrag","‹   Cancel"),375,624,332,75,g.exam_view,"ghost",21,p,"cancel_compare")
	g.btn(("✓   " if ref.independent else "○   ")+t("Zweite Person hat unabhängig geprüft","Independently marked by a second person"),32,454,678,62,toggle,"teal" if ref.independent else "ghost",21,q,"independent")
	notice=g.txt("",32,523,677,88,21,g.GOLD,"strong",q)
	g.btn(t("Abgleich hinzufügen   ›","Append check   ›"),32,624,678,75,save,"gold",22,q,"commit_compare")
	update_info()

func toggle():
	ref.independent=not ref.independent
	show()
	if g.keys.keyboard:g.keys.select(g.hooks.independent)

func select(i,j):
	if i<3:ref.values[i]=j
	else:ref.decision=bool(j)
	show()
	if g.keys.keyboard:g.keys.select(g.hooks["compare%d_%d"%[i,j]])

func edit(s,index):
	draft[index]=s
	update_info()

func update_info():
	if record.key=="M":ref.values=[Mock.score(draft[0]),Mock.score(draft[1])]
	var outcome=compare(record,ref)
	if outcome.is_empty():
		notice.text=t("Alle Werte eintragen und Widersprüche prüfen.","Enter all values and check for contradictions.")
		return
	var remark=t("Stimmt überein.","Agrees.") if outcome.agree else t("Abweichung. Bitte nachprüfen.","Mismatch. Review the marking.")
	if record.key=="M":remark+="   Δ "+str(outcome.delta)+t(" Pkt.   Note "," pts   Grade ")+str(outcome.grade)
	notice.text=remark+("" if ref.independent else t("   Selbstcheck bleibt unvalidiert.","   Self-check remains unvalidated."))

func save():
	if not g.counted_mock(record):return
	update_info()
	var outcome=compare(record,ref)
	if outcome.is_empty():return
	if result(record,g.day)=="invalid":
		notice.text=t("Früherer Eintrag unlesbar. Original bleibt erhalten.","Unreadable earlier check. Original preserved.")
		return
	ref.agree=outcome.agree
	if not record.has("score_checks"):record.score_checks=[]
	record.score_checks.append(ref.duplicate(true))
	g.save_game()
	g.exam_id=record.key
	g.exam_view()
