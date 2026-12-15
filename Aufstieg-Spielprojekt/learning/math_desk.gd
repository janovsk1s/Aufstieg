extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

const Constraints=preload("res://learning/constraints.gd")
const Venn=preload("res://learning/venn.gd")
const KINDS=["open","short","plot","pick","two","gaps","pair"]
const TITLES=["Offene Rechnung","Ergänzen","Konstruieren","1 aus 5","2 aus 5","Lückentext","2 zu 4"]
const HOTKEYS=[KEY_Q,KEY_W,KEY_E,KEY_R,KEY_T]
const SECOND_KEYS=[KEY_A,KEY_S,KEY_D,KEY_F]
const GRID=Vector2(152,447)
const SCALE=39
var owner
var hub:
	get:return owner.get_ref()
var g
var selected="open"
var row={}
var stage="select"
var german=false
var bridged=false
var orders=[]
var choices=[]
var result
var cursor=Vector2i(5,5)
var marked=false
var graph
var answer=""
var method=""
var seconds=0.
var error
var timer
var venn_prompt

func open(studio):
	owner=weakref(studio)
	g=studio.g
	select_kind(selected)

func back():
	if stage=="select":hub.menu()
	elif row.get("follow",false):g.go("today")
	else:select_kind(selected)

func text_of(item):
	return item.en if g.english and not german else item.de

func label(kind):
	return g.loc(TITLES[KINDS.find(kind)])

func select_kind(kind):
	if "answer_log" in g:g.answer_log.clear()
	selected=kind
	german=false
	stage="select"
	row={}
	hub.header(g.loc("MATHE   /   7 FORMATE"),g.loc("BRP    /    Eigene Aufgaben"),hub.menu)
	var left=g.box(49,159,507,689,Color("20242c"),g.CLEAR,3)
	g.tag(g.loc("Antwortformat"),24,20,442,left)
	for i in KINDS.size():
		var code=KINDS[i]
		var b=g.btn("",21,68+i*76,465,65,select_kind.bind(code),"teal" if kind==code else "dark",22,left,"format_"+code)
		g.txt("%02d"%(i+1),17,0,70,65,23,g.GREEN,"strong",b)
		g.txt(label(code),84,0,302,65,22,g.PAPER,"strong",b)
		g.glyph("arrow",413,21,24,24,g.PAPER,b)
	g.btn(g.loc("Gemischt starten   ›"),22,606,464,61,mixed,"gold",22,left,"mixed_math")
	var right=g.box(578,159,972,689,Color("191d25"),g.CLEAR,3)
	g.tag(g.loc("Am besten auf Papier mit Gerät"),29,20,895,right,g.GREEN)
	var rows=hub.math_items.filter(func(item):return item.kind==kind)
	for i in rows.size():
		var r=rows[i]
		var tile=g.btn("",28,68+101*i,910,89,start.bind(r),"ghost",22,right,"problem"+str(i))
		g.tag(g.syllabus[int(r.catalogue)].topic,20,7,702,tile,g.ACC.ma)
		g.txt(text_of(r)[0],20,41,632,39,24,g.PAPER,"strong",tile)
		g.txt(hub.label(r.id),680,19,168,51,20,g.MUTED,"strong",tile,2)
		g.glyph("chev",865,33,19,21,g.PAPER,tile)
	g.btn("F3    /    Paper exercises   ›" if g.english else "F3    /    Aufgaben mit Schlüssel   ›",28,580,528,80,hub.work_pages.open.bind(hub),"teal",22,right,"paper_work")
	g.btn("F4    /    Paired cases   ›" if g.english else "F4    /    Fallpaare   ›",580,580,358,80,paired,"teal",22,right,"paper_pairs")
	if g.keys.keyboard:g.keys.select(g.hooks["format_"+kind])

func paired():
	var avoid=int(row.catalogue) if row.has("form") else -1
	start(hub.paper.pick(hub,avoid))

func mixed():
	# A random tie order keeps the format unpredictable, but a due exercise
	# still outranks an unseen one and an unseen one beats today's repeats.
	var items=hub.math_items.duplicate()
	items.shuffle()
	start(items[hub.suggest(items)])

func start(item):
	row=item
	selected=row.kind
	stage="answer"
	german=false
	bridged=false
	seconds=0.
	answer=""
	method=""
	choices=[-1,-1] if selected in ["gaps","pair"] else []
	orders=[]
	if selected in ["pick","two","pair","gaps"]:
		var order=range(3 if selected=="gaps" else (4 if selected=="pair" else 5))
		order.shuffle()
		orders.append(order)
		if selected=="gaps":
			order=range(3)
			order.shuffle()
			orders.append(order)
		elif selected=="pair":orders.append(order)
	cursor=Vector2i(5,5)
	marked=false
	show()

func trace_id():
	if row.has("form"):return "paper-drill/"+row.id
	if row.get("follow",false):return Trace.instance_id("variant/"+row.id+"/"+str(int(row.get("page",0))),row.de[1])
	return "math/"+row.id

func show():
	var words=text_of(row)
	hub.header(words[0],g.loc("Mathematik")+"   /   "+label(selected),back)
	var p=g.box(49,155,653,698,Color("20242c"),g.CLEAR,3)
	g.box(0,0,653,6,g.SUN,g.CLEAR,0,p)
	var term=g.lang.original_rows[int(row.catalogue)].topic if german else g.syllabus[int(row.catalogue)].topic
	if row.get("follow",false) and stage=="answer":term=g.loc("Sprint   /   Mit anderen Zahlen lösen")
	if row.has("form") and stage=="answer":
		term="Paper practice   /   Choose a method" if g.english else "Papieraufgabe   /   Methode wählen"
	if row.get("diagram",false) and stage=="answer":
		term="Paper practice   /   Diagram" if g.english and not german else "Papieraufgabe   /   Diagramm"
	g.tag(term,30,30,593,p)
	g.txt(words[1],30,88,593,270,29,g.PAPER,"strong",p)
	g.line(29,381,594,p)
	if g.english:g.btn("F7    English" if german else "F7    Deutsch",28,408,226,60,switch_terms,"ghost",21,p,"original")
	timer=g.txt("",339,410,280,50,28,g.GREEN,"strong",p,2)
	refresh_time()
	if stage=="answer":
		var tip=g.loc("Schreibe zuerst deinen Ansatz auf. Gib erst ab, wenn du deine Antwort geprüft hast.")
		if row.get("diagram",false):
			tip=("Click a region or press 1–8. Backspace undoes your last placement." if selected=="short" else "Click or use 1–8 to mark a region. Select it again to remove it. Include all matching regions.") if g.english and not german else ("Klicke ins Diagramm oder drücke 1–8. Die Rücktaste nimmt die letzte Eingabe zurück." if selected=="short" else "Klicke oder drücke 1–8 zum Markieren. Erneut wählen zum Entfernen. Erfasse alle passenden Bereiche.")
		elif selected=="plot":tip=g.loc("Klicke ins Raster oder bewege das Kreuz mit den Pfeiltasten. Leertaste markiert den Punkt. Enter prüft.")
		if selected=="two":tip=g.loc("Kreuze genau zwei Aussagen an. Ein erneuter Druck hebt die Auswahl auf.")
		if selected=="open":tip=g.loc("Schreibe Ansatz, Geräteeingabe und Begründung auf. Die App prüft nur die Zahl. Abgabe mit Strg + Enter.")
		if row.get("track")=="model":
			tip="Write each condition directly. Don’t solve the system or combine different rows. Ctrl + Enter checks all three." if g.english and not german else "Schreibe jede Bedingung direkt als Gleichung. Löse das System nicht und kombiniere keine Zeilen. Strg + Enter prüft alle drei."
		g.txt(tip,31,480,586,122,22,g.MUTED,"body",p)
		Trace.confidence(g,trace_id(),30,615,588,57,p)
	else:
		g.tag(g.loc("Deine Eingabe"),29,481,590,p,g.GREEN)
		if row.get("track")=="model":
			var entered=g.field(29,523,594,148,"",method,p,true)
			entered.editable=false
		else:g.txt(response_text(words),30,525,590,133,22,g.PAPER,"body",p)
	var right=g.box(728,155,821,698,Color("191d25"),g.CLEAR,3)
	if stage=="solution":
		solution(words,right)
		return
	if row.get("track")=="model":Constraints.draw(self,right)
	elif row.get("diagram",false):diagram(right,false)
	elif selected in ["open","short"]:
		numbers(words,right)
	elif selected=="plot":plot(right)
	else:options(words,right)
	error=g.txt("",28,531,766,61,19,g.RED,"strong",right)
	g.btn(g.loc("Lösung zeigen"),27,604,279,66,finish.bind(true),"ghost",21,right,"show_math")
	g.btn(g.loc("Abgeben    /    Strg + Enter    ›"),322,604,470,66,finish.bind(false),"gold",23,right,"submit_math")

func switch_terms():
	if stage=="answer":bridged=true
	german=not german
	g.no_anim=true
	show()

func tick(delta):
	if stage!="answer":return
	seconds+=delta
	refresh_time()

func refresh_time():
	timer.text="%d:%02d"%[int(seconds)/60,int(seconds)%60]

func clear_error():
	if is_instance_valid(error):error.text=""

func numbers(words,p):
	if selected=="open":
		g.tag(g.loc("Ansatz und Begründung"),32,33,740,p,g.GREEN)
		var field=g.field(32,85,754,242,g.loc("Welche Gleichung oder Eingabe verwendest du? Was bedeutet das Ergebnis?"),method,p,true)
		field.text_changed.connect(func():method=field.text)
		field.text_changed.connect(clear_error)
		g.tag(g.loc("Ergebnis   /   Zahl ohne Einheit"),32,354,734,p,g.SUN)
	else:
		g.tag(g.loc("Ergänze die fehlende Zahl"),32,39,734,p,g.SUN)
		g.txt(words[3],34,140,745,117,43,g.PAPER,"title",p,1)
		g.txt(g.loc("Die Zahl wird erst bei Abgabe geprüft. Komma oder Punkt ist möglich."),36,270,741,89,22,g.MUTED,"body",p,1)
	var f=g.field(33,413,401,78,g.loc("Zahl eingeben"),answer,p)
	f.text_changed.connect(func(v):answer=v)
	f.text_changed.connect(clear_error.unbind(1))
	f.text_submitted.connect(func(_value):finish(false))
	if selected=="open":g.txt(words[3],461,412,310,78,25,g.PAPER,"strong",p)
	g.edits[0].grab_focus()

func diagram(p,solved):
	graph=Venn.new()
	p.add_child(graph)
	graph.setup(g,selected=="short",row.key if solved else choices,solved)
	if solved:
		graph.position=Vector2(110,72)
		graph.scale=Vector2(.79,.79)
	else:
		graph.position=Vector2(32,64)
		graph.region_pressed.connect(choose_region)
		venn_prompt=g.txt("",34,6,555,52,22,g.GREEN,"strong",p)
		g.btn("Undo" if g.english and not german else "Zurücknehmen",593,7,193,45,undo_region,"ghost",19,p,"venn_undo")
		refresh_prompt()

func undo_region():
	if stage=="answer" and choices:
		choices.pop_back()
		clear_error()
		refresh_prompt()

func refresh_prompt():
	var en=g.english and not german
	if selected=="short":
		if choices.size()==4:
			venn_prompt.text="All four placed. Check and submit." if en else "Alle vier eingetragen. Prüfen und abgeben."
		else:
			venn_prompt.text=("Place %s   /   1–8" if en else "%s eintragen   /   1–8")%"PQRS"[choices.size()]
	else:
		venn_prompt.text=("Mark the set   /   %d selected" if en else "Menge markieren   /   %d ausgewählt")%choices.size()
	graph.queue_redraw()

func choose_region(n):
	if stage!="answer" or n<1 or n>8:return
	clear_error()
	if selected=="short":
		if choices.size()<4:choices.append(n)
	elif n in choices:choices.erase(n)
	else:choices.append(n)
	refresh_prompt()

func plot(p):
	graph=g.btn("",31,20,755,498,mark_cursor,"dark",22,p,"graph")
	graph.draw.connect(draw_graph)
	graph.gui_input.connect(graph_input)
	graph.grab_focus()

func graph_input(e):
	if stage!="answer" or not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT or not e.pressed:return
	var pos=(e.position-GRID)/SCALE
	cursor=Vector2i(clampi(roundi(pos.x),0,10),clampi(roundi(-pos.y),0,10))
	mark_cursor()

func mark_cursor():
	clear_error()
	marked=true
	graph.queue_redraw()

func point(x,y):
	return GRID+Vector2(x,-y)*SCALE

func draw_graph():
	for i in 11:
		graph.draw_line(point(0,i),point(10,i),g.BORDER if i else g.PAPER,1.5)
		graph.draw_line(point(i,0),point(i,10),g.BORDER if i else g.PAPER,1.5)
		graph.draw_string(g.face.body,point(i,0)+Vector2(-9,27),str(i),HORIZONTAL_ALIGNMENT_CENTER,22,17,g.MUTED)
		graph.draw_string(g.face.body,point(0,i)+Vector2(-40,6),str(i),HORIZONTAL_ALIGNMENT_RIGHT,25,17,g.MUTED)
	graph.draw_string(g.face.strong,point(10,0)+Vector2(23,8),"x",HORIZONTAL_ALIGNMENT_LEFT,30,20,g.PAPER)
	graph.draw_string(g.face.strong,point(0,10)+Vector2(-6,-18),"y",HORIZONTAL_ALIGNMENT_LEFT,30,20,g.PAPER)
	for m in row.marks:graph.draw_circle(point(m[0],m[1]),7.,g.GREEN)
	var pos=point(cursor.x,cursor.y)
	graph.draw_line(pos-Vector2(15,0),pos+Vector2(15,0),g.PAPER,2.)
	graph.draw_line(pos-Vector2(0,15),pos+Vector2(0,15),g.PAPER,2.)
	if marked:graph.draw_circle(pos,10.,g.SUN)
	graph.draw_arc(pos,15,0,TAU,32,g.SUN,2.,true)
	graph.draw_string(g.face.strong,Vector2(587,232),"(%d | %d)"%[cursor.x,cursor.y],HORIZONTAL_ALIGNMENT_CENTER,145,27,g.SUN)
	graph.draw_string(g.face.strong,Vector2(582,277),"✓" if marked else g.loc("Leertaste"),HORIZONTAL_ALIGNMENT_CENTER,152,20,g.GREEN)

func option(words,line,slot):
	return words[3][line][slot] if selected=="gaps" else words[3][slot]

func options(words,p):
	if selected in ["pick","two"]:
		g.tag(g.loc("Wähle zwei Aussagen") if selected=="two" else g.loc("Wähle eine Antwort"),32,24,734,p,g.SUN)
		for i in 5:tile(words,p,0,i,25,73+i*89,767,80)
	else:
		for j in 2:
			var title=words[4][j] if selected=="pair" else g.loc("Lücke ")+str(j+1)
			g.txt(title,27,17+256*j,756,58,25,g.PAPER,"strong",p)
			for i in orders[j].size():
				tile(words,p,j,i,26+(i%2)*389,92+256*j+86*int(i/2),379,78)

func tile(words,p,line,i,x,y,w,h):
	var slot=orders[line][i]
	var chosen=choices[line]==slot if selected in ["pair","gaps"] else slot in choices
	var b=g.btn("",x,y,w,h,pick.bind(line,i),"teal" if chosen else "ghost",23,p,"opt%d_%d"%[line,i])
	var hot=HOTKEYS[i] if line==0 else SECOND_KEYS[i]
	var badge=g.box(14,18,43,43,g.SUN if chosen else g.INK,g.CLEAR,3,b)
	g.txt(OS.get_keycode_string(hot),0,0,43,43,23,g.INK if chosen else g.GREEN,"strong",badge,1)
	g.txt(option(words,line,slot),72,3,w-87,h-6,23,g.PAPER,"strong",b)

func pick(line,i):
	var slot=orders[line][i]
	if selected in ["pair","gaps"]:choices[line]=slot
	elif selected=="pick":choices=[slot]
	elif slot in choices:choices.erase(slot)
	elif choices.size()<2:choices.append(slot)
	else:
		error.text=g.loc("Wähle zuerst eine der beiden Aussagen wieder ab.")
		return
	g.no_anim=true
	show()
	if g.keys.keyboard:g.keys.select(g.hooks["opt%d_%d"%[line,i]])

func response_text(words):
	if row.get("diagram",false):
		var entries=[]
		for i in choices.size():entries.append(("PQRS"[i]+" → " if selected=="short" else "")+str(choices[i]))
		return "    ".join(entries) if entries else "—"
	if selected in ["open","short"]:return answer if answer!="" else "—"
	if selected=="plot":return "(%d | %d)"%[cursor.x,cursor.y] if marked else "—"
	var lines=[]
	for i in choices.size():
		var slot=choices[i]
		lines.append(option(words,i,slot) if slot>=0 else "—")
	return "\n".join(lines) if lines else "—"

static func grade(item,typed,selection):
	if item.get("track")=="model":
		var missing=Constraints.check(item,typed)
		return missing!=null and missing.is_empty()
	if item.get("diagram",false):
		var got=selection.duplicate()
		if item.kind=="plot":got.sort()
		if got.size()!=item.key.size():return false
		for i in got.size():
			if int(got[i])!=int(item.key[i]):return false
		return true
	if item.kind in ["short","open"]:
		return preload("res://sprint/gedaechtnis.gd").matches_number(typed,item.key)
	if selection.size()!=item.key.size():return false
	var chosen=selection.duplicate()
	if item.kind=="two":chosen.sort()
	for i in chosen.size():
		if int(chosen[i])!=int(item.key[i]):return false
	return true

func matches_pattern():
	if result!="miss" or not row.get("diagnostic",{}):return false
	var numeric=g.LEARN.numeric(answer)
	return numeric!=null and absf(float(numeric)-float(row.diagnostic.value))<0.0000001

func finish(reveal):
	if stage!="answer":return
	if not reveal:
		if row.get("track")=="model":
			if Constraints.check(row,method)==null:
				error.text="Enter three linear equations on separate lines using "+row.variables+"." if g.english and not german else "Gib drei lineare Gleichungen mit "+row.variables+" ein, eine pro Zeile."
				return
			answer=method
		elif row.get("diagram",false):
			if choices.is_empty() or (selected=="short" and choices.size()!=4):
				error.text=("Place all four people." if selected=="short" else "Select a region.") if g.english else ("Trage alle vier Personen ein." if selected=="short" else "Markiere einen Bereich.")
				return
		elif selected in ["open","short"]:
			if g.LEARN.numeric(answer)==null or "e" in answer.to_lower() or not answer.strip_edges().right(1).is_valid_int():
				error.text=g.loc("Gib eine vollständige Zahl ein.")
				return
			if selected=="open" and method.strip_edges().is_empty():
				error.text=g.loc("Halte deinen Ansatz oder deine Geräteeingabe fest.")
				return
		elif selected=="plot":
			if not marked:
				error.text=g.loc("Markiere einen Punkt im Raster.")
				return
			choices=[cursor.x,cursor.y]
		elif choices.size()!=row.key.size() or -1 in choices:
			error.text=g.loc("Vervollständige zuerst die Auswahl.")
			return
	stage="solution"
	result="shown" if reveal else ("hit" if grade(row,answer,choices) else "miss")
	var details={"work":not method.strip_edges().is_empty(),"bridge":bridged}
	if row.get("follow",false):details.merge({"follow":true,"expected":row.key})
	var language="en" if g.english and not german else "de"
	var meta={"kind":"reveal" if reveal else "answer","language":language,"work":details.work,
		"bridge":bridged,"catalogue":int(row.catalogue)}
	var record_id=row.id
	if row.has("form"):
		meta.stage=int(row.form)
		if result=="miss":meta.pattern=matches_pattern()
		record_id=hub.paper.key(row.get("track",row.catalogue),row.form)
	Trace.mark(g,trace_id(),null if reveal else result=="hit",seconds,reveal or bridged,meta)
	hub.record(record_id,result,language,seconds,details)
	show()

func solution(words,p):
	if row.get("track")=="model":
		Constraints.solution(self,words,p)
		return
	var title=g.loc("Musterlösung") if result=="shown" else (g.loc("Eingabe richtig") if result=="hit" else g.loc("Noch einmal prüfen"))
	var color=g.GREEN if result=="hit" else (g.SUN if result=="shown" else g.RED)
	if row.get("diagram",false):
		g.txt(title,31,7,470,59,35,color,"title",p)
		if result!="shown":g.txt(g.loc("Musterlösung"),508,7,282,59,22,g.GREEN,"strong",p,2)
		diagram(p,true)
		g.txt(words[2],34,444,746,141,23,g.PAPER,"body",p)
		next_controls(p)
		return
	g.txt(title,31,20,734,74,40,color,"title",p)
	var right=[]
	if selected=="plot":
		right.append("(%d | %d)"%row.key)
	elif selected in ["open","short"]:
		right.append(g.decimal(str(float(row.key)).trim_suffix(".0")))
	else:
		for i in row.key.size():right.append(option(words,i,int(row.key[i])))
	if matches_pattern():
		g.txt(right[0],32,106,170,111,25,g.PAPER,"strong",p)
		var question=row.diagnostic.en if g.english and not german else row.diagnostic.de
		g.txt(question,210,101,575,118,22,g.GOLD,"body",p)
	else:g.txt("\n".join(right),32,106,752,111,25,g.PAPER,"strong",p)
	g.line(33,230,746,p)
	g.txt(words[2],33,248,747,190,24,g.PAPER,"body",p)
	if selected=="open" and not method.is_empty():
		g.tag(g.loc("Dein Ansatz   /   selbst vergleichen"),35,444,744,p,g.GREEN)
		var work=g.field(32,483,755,95,"",method,p,true)
		work.editable=false
	else:
		g.txt(g.loc("Vergleiche den Rechenweg. Kein Prüfungspunkt und keine Bewertung deiner Begründung."),33,452,743,108,21,g.MUTED,"body",p)
	next_controls(p)

func next_controls(p):
	if row.get("follow",false):
		g.btn(g.loc("Neue Zahlen   ›"),30,603,304,68,hub.retry.bind(row.id),"ghost",22,p,"new_values")
		g.btn(g.loc("Zurück zu Heute   ›"),351,603,435,68,back,"gold",23,p,"math_next")
		if g.keys.keyboard:g.keys.select(g.hooks.math_next)
		return
	g.btn(g.loc("Formate"),30,603,304,68,back,"ghost",22,p,"formats")
	if row.has("form"):
		g.btn("Next case   ›" if g.english else "Nächster Fall   ›",351,603,435,68,paired,"gold",23,p,"math_next")
	else:g.btn(g.loc("Nächste Aufgabe   ›"),351,603,435,68,mixed,"gold",23,p,"math_next")
	if g.keys.keyboard:g.keys.select(g.hooks.math_next)

func input(e):
	if not (e is InputEventKey and e.pressed):return false
	var code=e.keycode
	if stage=="select":
		if code==KEY_F3 and not e.alt_pressed:
			if not e.echo:hub.work_pages.open(hub)
			return true
		if code!=KEY_F4 or e.alt_pressed:return false
		if not e.echo:paired()
		return true
	if g.english and code==KEY_F7:
		if not e.echo:switch_terms()
		return true
	if stage!="answer":return false
	if code in [KEY_ENTER,KEY_KP_ENTER] and (e.ctrl_pressed or (selected=="plot" and g.keys.owner()==graph)):
		if not e.echo:finish(false)
		return true
	if row.get("diagram",false):
		var n=Venn.digit(code)
		if n>0:
			if not e.echo:choose_region(n)
			return true
		if code==KEY_BACKSPACE:
			if not e.echo:undo_region()
			return true
		return false
	if selected=="plot" and g.keys.owner()==graph:
		var moves={KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_DOWN:Vector2i.DOWN,KEY_UP:Vector2i.UP}
		if code in moves:
			cursor.x=clampi(cursor.x+moves[code].x,0,10)
			cursor.y=clampi(cursor.y-moves[code].y,0,10)
			marked=false
			graph.queue_redraw()
			return true
		if code==KEY_SPACE:
			mark_cursor()
			return true
	if selected not in ["pick","two","pair","gaps"]:return false
	var line=1 if code in SECOND_KEYS else 0
	var slot=SECOND_KEYS.find(code) if line else HOTKEYS.find(code)
	if slot<0 or line>=orders.size() or slot>=orders[line].size():return false
	if not e.echo:pick(line,slot)
	return true
