extends RefCounted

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
	g.txt(g.loc("Die App prüft die Eingabe. Vergleiche deinen Lösungsweg selbst mit dem Beispiel. Die Aufgaben sind kein vollständiger Prüfungssatz."),32,570,907,97,22,g.MUTED,"body",right)
	if g.keys.keyboard:g.keys.select(g.hooks["format_"+kind])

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

func show():
	var words=text_of(row)
	hub.header(words[0],g.loc("Mathematik")+"   /   "+label(selected),back)
	var p=g.box(49,155,653,698,Color("20242c"),g.CLEAR,3)
	g.box(0,0,653,6,g.SUN,g.CLEAR,0,p)
	var term=g.lang.original_rows[int(row.catalogue)].topic if german else g.syllabus[int(row.catalogue)].topic
	if row.get("follow",false) and stage=="answer":term=g.loc("Sprint   /   Mit anderen Zahlen lösen")
	g.tag(term,30,30,593,p)
	g.txt(words[1],30,88,593,270,29,g.PAPER,"strong",p)
	g.line(29,381,594,p)
	if g.english:g.btn("F7    English" if german else "F7    Deutsch",28,408,226,60,switch_terms,"ghost",21,p,"original")
	timer=g.txt("",339,410,280,50,28,g.GREEN,"strong",p,2)
	refresh_time()
	if stage=="answer":
		var tip=g.loc("Schreibe zuerst deinen Ansatz auf. Gib erst ab, wenn du deine Antwort geprüft hast.")
		if selected=="plot":tip=g.loc("Klicke ins Raster oder bewege das Kreuz mit den Pfeiltasten. Leertaste markiert den Punkt. Enter prüft.")
		if selected=="two":tip=g.loc("Kreuze genau zwei Aussagen an. Ein erneuter Druck hebt die Auswahl auf.")
		if selected=="open":tip=g.loc("Schreibe Ansatz, Geräteeingabe und Begründung auf. Die App prüft nur die Zahl. Abgabe mit Strg + Enter.")
		g.txt(tip,31,499,586,149,23,g.MUTED,"body",p)
	else:
		g.tag(g.loc("Deine Eingabe"),29,481,590,p,g.GREEN)
		g.txt(response_text(words),30,525,590,133,22,g.PAPER,"body",p)
	var right=g.box(728,155,821,698,Color("191d25"),g.CLEAR,3)
	if stage=="solution":
		solution(words,right)
		return
	if selected in ["open","short"]:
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
	if selected in ["open","short"]:return answer if answer!="" else "—"
	if selected=="plot":return "(%d | %d)"%[cursor.x,cursor.y] if marked else "—"
	var lines=[]
	for i in choices.size():
		var slot=choices[i]
		lines.append(option(words,i,slot) if slot>=0 else "—")
	return "\n".join(lines) if lines else "—"

static func grade(item,typed,selection):
	if item.kind in ["short","open"]:
		return preload("res://sprint/gedaechtnis.gd").matches_number(typed,item.key)
	if selection.size()!=item.key.size():return false
	var chosen=selection.duplicate()
	if item.kind=="two":chosen.sort()
	for i in chosen.size():
		if int(chosen[i])!=int(item.key[i]):return false
	return true

func finish(reveal):
	if stage!="answer":return
	if not reveal:
		if selected in ["open","short"]:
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
	hub.record(row.id,result,"en" if g.english and not german else "de",seconds,details)
	show()

func solution(words,p):
	var title=g.loc("Musterlösung") if result=="shown" else (g.loc("Eingabe richtig") if result=="hit" else g.loc("Noch einmal prüfen"))
	var color=g.GREEN if result=="hit" else (g.SUN if result=="shown" else g.RED)
	g.txt(title,31,20,734,74,40,color,"title",p)
	var right=[]
	if selected=="plot":
		right.append("(%d | %d)"%row.key)
	elif selected in ["open","short"]:
		right.append(g.decimal(str(float(row.key)).trim_suffix(".0")))
	else:
		for i in row.key.size():right.append(option(words,i,int(row.key[i])))
	g.txt("\n".join(right),32,106,752,111,25,g.PAPER,"strong",p)
	g.line(33,230,746,p)
	g.txt(words[2],33,248,747,190,24,g.PAPER,"body",p)
	if selected=="open" and not method.is_empty():
		g.tag(g.loc("Dein Ansatz   /   selbst vergleichen"),35,444,744,p,g.GREEN)
		var work=g.field(32,483,755,95,"",method,p,true)
		work.editable=false
	else:
		g.txt(g.loc("Vergleiche den Rechenweg. Kein Prüfungspunkt und keine Bewertung deiner Begründung."),33,452,743,108,21,g.MUTED,"body",p)
	if row.get("follow",false):
		g.btn(g.loc("Neue Zahlen   ›"),30,603,304,68,hub.retry.bind(row.id),"ghost",22,p,"new_values")
		g.btn(g.loc("Zurück zu Heute   ›"),351,603,435,68,back,"gold",23,p,"math_next")
		if g.keys.keyboard:g.keys.select(g.hooks.math_next)
		return
	g.btn(g.loc("Formate"),30,603,304,68,back,"ghost",22,p,"formats")
	g.btn(g.loc("Nächste Aufgabe   ›"),351,603,435,68,mixed,"gold",23,p,"math_next")
	if g.keys.keyboard:g.keys.select(g.hooks.math_next)

func input(e):
	if not (e is InputEventKey and e.pressed) or stage=="select":return false
	var code=e.keycode
	if g.english and code==KEY_F7:
		if not e.echo:switch_terms()
		return true
	if stage!="answer":return false
	if code in [KEY_ENTER,KEY_KP_ENTER] and (e.ctrl_pressed or (selected=="plot" and g.keys.owner()==graph)):
		if not e.echo:finish(false)
		return true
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
