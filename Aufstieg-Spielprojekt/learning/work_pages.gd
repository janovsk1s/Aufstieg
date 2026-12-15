extends RefCounted

# Extra exercises in the existing maths desk. A numerical match does not
# certify an approach. A self-mark is never an Exam Hall score.
const Trace=preload("res://learning/answer_journal.gd")
const Diagram=preload("res://learning/work_diagram.gd")
const SIZE=7
const PICKS=[KEY_Q,KEY_W,KEY_E,KEY_R,KEY_T]
const SECOND=[KEY_A,KEY_S,KEY_D,KEY_F]
var owner
var hub:
	get:return owner.get_ref()
var g
var groups={}
var list=[]
var offset=0
var mode=""
var cat=-1
var stage=""
var row={}
var german=false
var bridge=false
var text=""
var notes=""
var on_paper=false
var selected=[]
var result
var warning
var elapsed=0.
var flagged={}

func setup(studio):
	owner=weakref(studio)
	g=studio.g
	if groups.is_empty():
		for item in studio.read_bank("paper_work"):
			var n=int(item.exercise)
			if not groups.has(n):groups[n]=[]
			groups[n].append(item)

func open(studio,topic=-1):
	setup(studio)
	hub.active=self
	filter("",topic)

func filter(kind="",topic=-1):
	mode=kind
	cat=topic
	list=[]
	for n in groups:
		var r=groups[n][0]
		if mode and r.kind!=mode:continue
		if cat>=0 and r.catalogue!=cat:continue
		list.append(n)
	if list.is_empty() and (mode or cat>=0):
		filter()
		return
	page(0)

func tr2(de,en):
	return en if g.english else de

func words():
	return row.en if g.english and not german else row.de

func id():
	return "sheet/"+row.id

func back():
	if stage=="index":hub.choose("ma")
	else:page(offset)

func pick(n,avoid=""):
	# Prefer the least attempted variant. A switch of language never re-rolls it.
	var best=groups[n][0]
	var count=INF
	for r in groups[n]:
		if r.id==avoid:continue
		var tries=hub.item_state("sheet/"+r.id).get("attempts",0)+flagged.get(r.id,0)
		if tries<count:
			count=tries
			best=r
	return best

func stat(n):
	var tried=0
	var wrong=false
	for r in groups[n]:
		var prev=hub.item_state("sheet/"+r.id)
		if prev:
			tried+=1
			if prev.result in ["shown","miss"]:wrong=true
	return ("%d / %d" % [tried,groups[n].size()])+("   !" if wrong else "")

func page(pos):
	if "answer_log" in g:g.answer_log.clear()
	stage="index"
	offset=clampi(pos,0,floori((list.size()-1)/float(SIZE))*SIZE)
	row={}
	hub.header(tr2("Aufgaben mit Punkteschlüssel","Paper exercises"),tr2("Mathe    /    Aufgaben auf Papier","Maths    /    Work on paper"),back)
	var group=hub.math.label(mode) if mode else (g.syllabus[cat].topic if cat>=0 else tr2("Alle Formate · Stochastik zuerst","All formats · statistics first"))
	g.txt(group,54,137,728,58,25,g.PAPER,"strong")
	g.btn(tr2("F3   /   Alle oder aktuelles Format","F3   /   All or current format"),857,137,417,56,change_filter,"ghost",21,null,"work_filter")
	g.txt("%d – %d   /   %d" % [offset+1,mini(offset+SIZE,list.size()),list.size()],1300,137,246,56,22,g.GREEN,"strong",null,2)
	for i in mini(list.size()-offset,SIZE):
		var n=list[offset+i]
		var item=pick(n)
		var tile=g.btn("",49,211+i*77,1500,68,start.bind(item),"dark",22,null,"sheet_"+str(i))
		var code="+" if item.catalogue==null else g.syllabus[int(item.catalogue)].topic.split("·")[0].strip_edges()
		g.txt("%03d"%n,19,0,65,68,21,g.MUTED,"strong",tile)
		g.txt(code,90,0,142,68,21,g.GREEN,"strong",tile)
		g.txt((item.en if g.english else item.de)[0],260,0,627,68,25,g.PAPER,"strong",tile)
		g.txt(hub.math.label(item.kind),890,0,345,68,22,g.MUTED,"strong",tile)
		g.txt(stat(n),1240,0,153,68,22,g.PAPER,"strong",tile,2)
		g.glyph("chev",1444,23,20,20,g.PAPER,tile)
	g.btn(tr2("‹   Bild auf","‹   Page up"),49,766,242,66,page.bind(offset-SIZE),"ghost",22,null,"work_prev")
	g.txt(tr2("Zähler für Varianten. ! bedeutet Fehler oder Lösung angesehen. + ergänzt den Lehrplan.","Counts are variants tried. ! marks a miss or reveal. + indicates curriculum extensions."),319,759,945,85,21,g.MUTED,"body",null,1)
	g.btn(tr2("Bild ab   ›","Page down   ›"),1306,766,243,66,page.bind(offset+SIZE),"teal",22,null,"work_next")
	if g.keys.keyboard and list:g.keys.select(g.hooks.sheet_0)

func change_filter():
	filter("" if mode else hub.math.selected)

func start(item):
	row=item
	bridge=false
	german=false
	on_paper=false
	text=""
	notes=""
	elapsed=0.
	result=""
	selected=[-1,-1] if item.kind in ["pair","gaps"] else []
	flagged[row.id]=1
	stage="task"
	Trace.begin(g,id())
	render()

func tick(delta):
	if stage=="task":elapsed+=delta

func language():
	if stage=="task":bridge=true
	german=not german
	render()

func render():
	var w=words()
	hub.header(w[0],hub.math.label(row.kind)+"   /   %03d · %d"%[int(row.exercise),int(row.draw)+1],back)
	var p=g.box(49,149,743,706,Color("20242c"),g.CLEAR,4)
	var right=g.box(812,149,738,706,Color("191d25"),g.CLEAR,4)
	var stamp=tr2("Zusatzstoff   /   kein Prüfungsgewicht","Extension   /   no sample weight") if row.catalogue==null else g.syllabus[int(row.catalogue)].topic
	g.tag(stamp,29,20,681,p,g.GREEN)
	g.txt(w[1],29,62,685,180 if row.view else 304,27 if row.view else 30,g.PAPER,"strong",p)
	if row.view:
		var figure=Diagram.new()
		figure.setup(g,row.view,stage=="mark")
		g.place(figure,22,251,699,345,p)
	else:
		g.line(29,391,681,p)
		var caption=tr2("Ein Punkt für alle geforderten Schritte. Rechne ohne Hilfe und vergleiche dann mit dem Schlüssel.","One point for all required steps. Work unaided, then compare with the marking key.")
		if row.kind=="open":
			caption=tr2("Dokumentiere Ansatz oder Gerätefunktion mit Eingaben. Schreibe Einheiten und Begründung dazu. Ohne nachvollziehbaren Rechenweg kein Punkt.","Document the approach or tool function and inputs. Include units and reasoning. Without traceable working a calculation earns zero.")
		g.txt(caption,30,412,677,173,23,g.MUTED,"body",p)
	if g.english:g.btn("F7    English" if german else "F7    Deutsch",24,619,217,60,language,"ghost",20,p,"work_lang")
	if stage=="task":
		if row.key!=null:Trace.confidence(g,id(),267 if g.english else 28,619,448 if g.english else 685,60,p)
		else:g.txt(tr2("Eigene Kontrolle   /   keine automatische Note","Self-check   /   no automatic grade"),263 if g.english else 28,619,450 if g.english else 685,60,20,g.MUTED,"body",p)
		question(w,right)
	else:
		g.txt(tr2("Vergleich   /   keine Prüfungsnote","Comparison   /   no exam grade"),264 if g.english else 28,619,450 if g.english else 685,60,21,g.MUTED,"body",p)
		feedback(w,right)

func paper_toggle():
	on_paper=not on_paper
	render()

func question(w,p):
	if w.size()>5:options(w,p)
	else:
		var manual=row.key==null
		var working=row.kind=="open" or manual
		if working:
			g.tag(tr2("Ansatz und Begründung","Working and reasoning"),29,21,656,p,g.GREEN)
			var message=tr2("Rechnung oder Erklärung eingeben. Auf Papier gelöst? Unten bestätigen.","Enter your calculation or explanation. Working on paper? Confirm below.")
			var editor=g.field(29,65,680,231 if not manual else 322,message,notes,p,true)
			editor.text_changed.connect(func():notes=editor.text)
			g.btn(("✓   " if on_paper else "")+tr2("F6   /   Auf Papier ausgearbeitet","F6   /   Completed on paper"),
				29,402 if manual else 309,680,57,paper_toggle,"teal" if on_paper else "ghost",21,p,"work_done")
		if not manual:
			var y=381 if working else 75
			var places=int(row.places)
			var hint=tr2("Zahl ohne Einheit","Number only") if row.key.size()==1 else tr2("%d Werte, getrennt durch ;","%d entries separated by ;")%row.key.size()
			if w[4]:hint+="   /   "+w[4]
			g.txt(hint,30,y,675,45,21,g.PAPER,"strong",p)
			var round_hint=tr2("Ganzzahlig","Whole numbers") if not places else tr2("Auf %d Nachkommastellen runden","Round to %d decimal places")%places
			var field=g.field(29,y+55,680,68,round_hint,text,p)
			field.text_changed.connect(func(s):text=s)
			field.text_submitted.connect(func(_value):finish(false))
			if not working or on_paper:field.grab_focus()
			else:g.edits[0].grab_focus()
		elif not on_paper:g.edits[0].grab_focus()
	warning=g.txt("",29,518,681,70,21,g.RED,"strong",p)
	g.btn(tr2("Lösung zeigen","Show solution"),29,610,244,68,finish.bind(true),"ghost",21,p,"work_show")
	g.btn(tr2("Abgeben   /   Strg + Enter","Submit   /   Ctrl + Enter"),290,610,419,68,finish.bind(false),"gold",22,p,"work_submit")

func options(w,p):
	var paired=row.kind in ["pair","gaps"]
	if not paired:g.tag(tr2("Auswahl","Your choice")+"    /    "+hub.math.label(row.kind),29,22,663,p,g.GREEN)
	for i in (2 if paired else 1):
		var opts=w[5+i] if row.kind=="gaps" else w[5]
		var y=19+247*i if paired else 71
		if paired:
			g.tag(tr2("Teil ","Part ")+str(i+1),28,y,650,p,g.GREEN)
			y+=34
		for j in opts.size():
			var chosen=selected[i]==j if paired else j in selected
			var hot=OS.get_keycode_string(SECOND[j] if i else PICKS[j])
			var title=hot+"    "+("×    " if chosen else "")+opts[j]
			var step=52 if paired else 85
			g.btn(title,29,y+step*j,679,step-6,choose.bind(i,j),"teal" if chosen else "ghost",21,p,"work_%d_%d"%[i,j])

func choose(i,j):
	if row.kind in ["pair","gaps"]:selected[i]=j
	elif row.kind=="pick":selected=[j]
	elif j in selected:selected.erase(j)
	elif selected.size()<2:selected.append(j)
	else:
		warning.text=tr2("Hebe zuerst eine der beiden Markierungen auf.","Deselect one of your two choices first.")
		return
	render()

static func parse_values(s,n):
	var bits=s.replace("−","-").replace(",",".").split(";")
	if bits.size()!=n:return []
	var values=[]
	for bit in bits:
		var t=bit.strip_edges()
		if not t.is_valid_float() or "e" in t.to_lower() or not t.right(1).is_valid_int() or not is_finite(t.to_float()):return []
		values.append(t.to_float())
	return values

static func matches(item,values):
	if item.key==null or values.size()!=item.key.size():return false
	var chosen=values.duplicate()
	if item.kind=="two":chosen.sort()
	var eps=0. if item.en.size()>5 or not item.places else pow(.1,int(item.places))*.5
	for i in chosen.size():
		if not is_finite(float(chosen[i])) or absf(float(chosen[i])-float(item.key[i]))>eps+1e-8:return false
	return true

func finish(reveal):
	if stage!="task":return
	var auto=row.key!=null
	var values=selected
	if not reveal:
		if (row.kind=="open" or not auto) and notes.strip_edges().is_empty() and not on_paper:
			warning.text=tr2("Ansatz eintragen oder mit F6 die Arbeit auf Papier bestätigen.","Write your approach or press F6 to confirm your paper solution.")
			return
		if auto:
			if words().size()==5:values=parse_values(text,row.key.size())
			if values.size()!=row.key.size() or -1 in selected:
				warning.text=tr2("Ergänze die Auswahl oder alle Zahlen. Trenne Werte mit ;","Complete every choice or number. Separate numbers with ;")
				return
	result="show" if reveal else ("compare" if not auto else ("hit" if matches(row,values) else "miss"))
	var lang="en" if g.english and not german else "de"
	var extra={"language":lang,"kind":"reveal" if reveal else ("answer" if auto else "open"),"bridge":bridge,
		"work":on_paper or not notes.strip_edges().is_empty(),"documented":on_paper}
	if row.catalogue!=null:extra.catalogue=int(row.catalogue)
	Trace.mark(g,id(),result=="hit" if result in ["hit","miss"] else null,elapsed,reveal or bridge,extra)
	hub.record(id(),"shown" if reveal else ("written" if not auto else result),lang,elapsed,{"bridge":bridge,"work":extra.work})
	flagged.erase(row.id)
	stage="mark"
	render()

func expected(w):
	if row.key==null:return ""
	var parts=[]
	for i in row.key.size():
		var v=row.key[i]
		if w.size()>5:
			var opts=w[5+i] if row.kind=="gaps" else w[5]
			parts.append(opts[int(v)])
		else:parts.append(str(v).replace(".","," if german or not g.english else "."))
	return "    /    ".join(parts)+" "+w[4]

func feedback(w,p):
	var phrase=tr2("Mit deinem Lösungsweg vergleichen","Compare with your own solution")
	if result=="hit":
		phrase=tr2("Eingabe stimmt   /   Weg prüfen","Input matches   /   check your work") if row.kind=="open" else tr2("Eingabe stimmt","Input matches")
	elif result=="miss":phrase=tr2("Abweichung   /   erneut prüfen","Mismatch   /   check again")
	elif result=="show":phrase=tr2("Lösung angesehen","Solution viewed")
	g.txt(phrase,29,17,673,61,28,g.GREEN if result=="hit" else (g.RED if result=="miss" else g.SUN),"strong",p)
	g.txt(expected(w),29,81,673,74,25,g.PAPER,"strong",p)
	g.txt(w[2],29,162,678,120,23,g.PAPER,"body",p)
	g.line(29,292,680,p)
	g.tag(tr2("1 Punkt, wenn alle Kriterien zutreffen. Sonst 0.","1 point if all criteria are met. Otherwise 0."),29,308,680,p,g.GREEN)
	g.txt(w[3],29,344,677,91,22,g.PAPER,"strong",p)
	if result!="show":
		var recap=tr2("Deine Eingabe   /   ","Your answer   /   ")
		if w.size()>5:
			for i in selected.size():
				var opts=w[5+i] if row.kind=="gaps" else w[5]
				recap+=opts[selected[i]]+"   "
		else:recap+=text+("    "+tr2("Auf Papier","On paper") if on_paper else "")+"   "+notes
		var review=g.field(29,451,680,113,"",recap,p,true)
		review.editable=false
	g.btn(tr2("Zur Liste","List"),29,610,175,68,back,"ghost",21,p,"work_list")
	g.btn(tr2("Variante","Variant"),219,610,197,68,repeat,"ghost",21,p,"work_retry")
	g.btn(tr2("Weiter   ›","Continue   ›"),432,610,277,68,advance,"gold",22,p,"work_forward")
	if g.keys.keyboard:g.keys.select(g.hooks.work_forward)

func repeat():
	start(pick(int(row.exercise),row.id))

func advance():
	var index=(list.find(int(row.exercise))+1)%list.size()
	offset=index-index%SIZE
	start(pick(list[index]))

func input(e):
	if not e is InputEventKey or not e.pressed or e.echo or e.alt_pressed:return false
	var code=e.keycode
	if code==KEY_ESCAPE:
		back()
		return true
	if stage=="index":
		if code==KEY_F3:change_filter()
		elif code==KEY_PAGEUP:page(offset-SIZE)
		elif code==KEY_PAGEDOWN:page(offset+SIZE)
		else:return false
		return true
	if g.english and code==KEY_F7:
		language()
		return true
	if stage!="task":return false
	if code==KEY_F6 and (row.kind=="open" or row.key==null):
		paper_toggle()
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER] and e.ctrl_pressed:
		finish(false)
		return true
	if words().size()>5:
		var i=1 if code in SECOND else 0
		var slot=(SECOND if i else PICKS).find(code)
		if i and not row.kind in ["pair","gaps"]:return false
		if slot>=0 and slot<words()[5].size():
			choose(i,slot)
			return true
	return false
