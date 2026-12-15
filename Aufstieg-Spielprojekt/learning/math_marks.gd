extends RefCounted

## Optional transcriptions from the matching official marking guide.
## The bundled data contains only order and half-point availability.
const Trace=preload("res://learning/answer_journal.gd")
const SRC="res://learning/math_marks.json"

static func protocol(term):
	if not term is String:return []
	var register=JSON.parse_string(FileAccess.get_file_as_string(SRC))
	return register.get(term,[])

static func inspect(term,rows):
	var spec=protocol(term)
	if not spec or not rows is Array or rows.size()!=9:return {}
	var result={"points":0.,"a":0.,"p":0.,"documentation":0,"missing":0}
	for i in 9:
		var required=spec[i].split(" ")
		if not rows[i] is String or rows[i].length()!=required.size():return {"error":i+1}
		for j in required.size():
			var value=rows[i][j]
			if value not in ["1","0","H","D"] or (value=="H" and not required[j].ends_with("*")):
				return {"error":i+1}
			var credit=1.0 if value=="1" else (0.5 if value=="H" else 0.)
			result.points+=credit
			result["a" if i<6 else "p"]+=credit
			result.documentation+=int(value=="D")
			result.missing+=int(value=="0")
	return result

static func reconciles(r,points):
	if not r.has("math_marks"):return true
	var v=inspect(r.get("title",""),r.math_marks)
	return v.has("points") and v.points==points

static func show(g):
	var r=g.s.exam.M
	var spec=protocol(r.title)
	if not spec or not r.done:return
	var rows=r.get("math_marks",[])
	g.hall_top("Mathematik   /   "+r.title)
	var p=g.panel(45,115,1510,744)
	var heading="After marking with the official key, enter one character per instruction." if g.english else "Übertrage nach der Korrektur mit dem offiziellen Schlüssel je ein Zeichen pro Anweisung."
	g.txt(heading,32,14,1442,54,24,g.PAPER,"strong",p)
	var input=[]
	for i in 9:
		var y=76+59*i
		g.txt(("A" if i<6 else "P")+"    "+str(i+1),31,y,112,52,22,g.GREEN,"strong",p)
		g.txt(spec[i].replace(" ","    "),151,y,476,52,21,g.PAPER,"strong",p)
		var value=rows[i] if rows is Array and rows.size()==9 and rows[i] is String else ""
		var count=spec[i].split(" ").size()
		var field=g.field(637,y,253,51,str(count)+(" marks" if g.english else " Zeichen"),value,p)
		field.max_length=16
		input.append(field)
	for i in 9:
		input[i].text_submitted.connect(next.bind(g,input,i))
	g.tag("42 instructions" if g.english else "42 Anweisungen",934,77,538,p,g.GREEN)
	var legend="1   Full point\nH   Half point, only where marked *\n0   No credit, including unanswered\nD   Zero for missing working or tool record" if g.english else "1   Ganzer Punkt\nH   Halber Punkt, nur bei *\n0   Null Punkte, auch bei leerer Antwort\nD   Null wegen fehlendem Rechenweg oder Gerätenachweis"
	g.txt(legend,934,123,537,182,22,g.PAPER,"body",p)
	var advice="Use D only if your marker found that gap. Review how you documented the method. Check your result against the total on paper." if g.english else "D nur bei entsprechendem Korrekturbefund. Prüfe, wie du den Ansatz dokumentiert hast. Vergleiche die Summe mit der Korrektur am Papier."
	g.txt(advice,934,306,537,131,20,g.MUTED,"body",p)
	g.msg=g.txt("",934,452,537,133,21,g.GOLD,"strong",p)
	for field in input:
		field.text_changed.connect(refresh.bind(g,input).unbind(1))
	refresh(g,input)
	g.btn("Discard edits" if g.english else "Änderungen verwerfen",30,637,463,74,g.hall_grade,"ghost",22,p,"marks_back")
	g.btn("Save entries and use total   ›" if g.english else "Einträge speichern und Summe übernehmen   ›",559,637,909,74,apply.bind(g,input),"gold",22,p,"marks_save")
	input[0].grab_focus()

static func next(_text,g,input,i):
	if i<8:input[i+1].grab_focus()
	else:g.keys.select(g.hooks.marks_save)

static func values(input):
	return input.map(func(field):return field.text.strip_edges().to_upper())

static func summary(g,v):
	var text="A  %s/24    ·    P  %s/18\n%s/42   ·   %d " % [g.decimal(str(v.a)),g.decimal(str(v.p)),g.decimal(str(v.points)),int(v.documentation)]
	return text+("lost for documentation" if g.english else "durch fehlenden Nachweis verloren")

static func refresh(g,input):
	var result=inspect(g.s.exam.M.title,values(input))
	if result.has("points"):
		g.msg.text=summary(g,result)
	else:
		g.msg.text=("Check task %d. Fill all slots. H only at *." if g.english else "Aufgabe %d prüfen. Alle Stellen ausfüllen. H nur bei *.")%int(result.get("error",1))

static func apply(g,input):
	var r=g.s.exam.M
	var rows=values(input)
	var result=inspect(r.title,rows)
	if not result.has("points"):
		refresh(g,input)
		return
	r.math_marks=rows
	r.score=g.decimal(str(float(result.points)).trim_suffix(".0"))
	g.save_game()
	g.hall_grade()

static func log_items(g,r):
	if not r.has("math_marks"):return
	var spec=protocol(r.title)
	if not inspect(r.title,r.math_marks).has("points"):return
	for i in 9:
		var labels=spec[i].split(" ")
		for j in labels.size():
			var mark=r.math_marks[i][j]
			var id="paper-mark/"+r.title+"/"+str(i+1)+labels[j].trim_suffix("*")
			var info={"kind":"open" if mark=="H" else "answer","assessed":r.valid,"partner":r.get("reader_checked",false),
				"language":"de","part":2 if mark=="1" else (1 if mark=="H" else 0)}
			if mark=="D":info.documented=false
			Trace.mark(g,id,null if mark=="H" else mark=="1",null,null,info)
