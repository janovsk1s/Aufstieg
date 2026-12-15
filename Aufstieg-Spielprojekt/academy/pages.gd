extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

const Plot = preload("res://academy/plot.gd")
const Book = preload("res://academy/book.gd")
const NAVY = Color("101b29")
const TILE = Color("1a293b")
const FAINT = Color("26384b")
const ICE = Color("76e2fc")
const SKY = Color("b6c6d9")
const ACCENTS = {"ma":Color("72e4ff"),"de":Color("ffa486"),"en":Color("79f2c7"),"bw":Color("cbb6ff"),"gr":Color("ffc386"),"lv":Color("ff9cb0")}
var owner
var a:
	get: return owner.get_ref()
var g
var book
var listings
var preview
var handle
var graph
var readout
var meaning
var value
var warning

func setup(host):
	owner = weakref(host)
	g = a.g
	book = a.book

func t(de,en):
	return en if g.english else de

func begin():
	g.page("flat")
	g.box(0,0,1600,900,Color("0c1420"),g.CLEAR,0)
	g.box(0,0,1600,6,g.SUN,g.CLEAR,0)
	if not g.saved_ok: g.txt(t("Speichern fehlgeschlagen","Save failed"),520,5,600,29,17,g.RED,"strong",null,1)

func back_button():
	var b = g.btn("",56,44,61,61,a.back,"ghost",22,null,"back")
	g.glyph("back",15,15,32,32,g.PAPER,b,3.)
	b.tooltip_text = t("Zurück    /    Esc","Back    /    Esc")

func library():
	begin()
	back_button()
	g.txt("ACADEMY",143,24,551,92,72,g.PAPER,"race")
	var n = book.due().size()
	g.btn(t("Handy","Phone")+"    F6",685,44,196,60,a.exchange.show_menu,"ghost",21,null,"exchange")
	g.btn(t("Gemerkt","Saved"),895,44,182,60,a.use_scope.bind("pins"),"teal" if a.filter == "pins" else "ghost",21,null,"pins")
	g.btn((t("Fällig","Due")+"    %d")%n,1091,44,188,60,a.use_scope.bind("due"),"gold" if n or a.filter == "due" else "ghost",22,null,"due")
	g.language_button(1293,44,251,60)
	var placeholder = t("Suchen   ·   Steigung, Konjunktiv, skonto …","Search   ·   slope, Konjunktiv, skonto …")
	a.field = g.field(56,147,742,68,placeholder,a.search)
	a.field.max_length = 80
	a.field.text_changed.connect(a.set_query)
	a.field.text_submitted.connect(func(_value): a.next())
	g.btn("Ctrl + F",815,147,136,68,a.open_search,"ghost",21,null,"find")
	var x = 56
	var filters = ["all"] + Book.SUBJECTS
	var widths = [82,144,122,122,105,143,117]
	for i in filters.size():
		var f = filters[i]
		var label = t("Alle","All") if i == 0 else Book.NAMES[i-1][int(g.english)]
		g.btn(label,x,239,widths[i],50,a.use_scope.bind(f),"light" if a.filter == f else "dark",19,null,"area_"+f)
		x += widths[i]+10
	refresh_list()

# Refresh the results without reconstructing the editor or losing the caret.
func discard(node):
	if not is_instance_valid(node) or not node.is_visible_in_tree(): return
	node.hide()
	for key in g.hooks.keys():
		if node.is_ancestor_of(g.hooks[key]): g.hooks.erase(key)
	g.ui_boxes = g.ui_boxes.filter(func(pair): return is_instance_valid(pair[0]) and not node.is_ancestor_of(pair[0]))
	node.queue_free()

func refresh_list():
	discard(listings)
	listings = g.box(56,312,895,551,g.CLEAR,g.CLEAR,0)
	var total = a.match_ids.size()
	var ids = a.match_ids.slice(a.offset,a.offset+a.PAGE)
	if not ids:
		var words = t("Kein Treffer","No matches")
		var detail = t("Versuche ein Stichwort wie „Steigung“ oder suche in allen Fächern.","Try a keyword such as “slope” or search across all subjects.")
		if a.filter == "pins" and not a.search:
			words = t("Noch keine Lesezeichen","No saved lessons yet")
			detail = t("Öffne eine Lektion und wähle „Merken“. Sie erscheint dann hier.","Open a lesson and choose Save to bring it back here.")
		if a.filter == "due" and not a.search:
			words = t("Heute ist alles erledigt","All caught up")
			detail = t("Nach einer Soloaufgabe erscheinen neue Kurzchecks nach 7, 30 und 90 Tagen. Fehler kommen früher zurück.","After a solo answer, new checks appear at 7, 30 and 90 days. Missed items return sooner.")
		g.txt(words,20,90,829,100,46,g.PAPER,"title",listings)
		g.txt(detail,23,195,743,126,25,SKY,"body",listings)
		g.btn(t("Alle Lektionen","Browse all lessons"),22,356,372,70,a.use_scope.bind("all"),"teal",22,listings,"clear")
	for i in ids.size():
		var key = ids[i]
		var r = book.data[key]
		var tint = ACCENTS[r.area]
		var b = g.btn("",0,77*i,895,71,a.pick.bind(key),"glass",22,listings,"lesson"+str(i))
		g.box(0,14,4,43,tint,g.CLEAR,0,b)
		g.tag(book.name_of(key),23,20,141,b,tint)
		g.txt(book.title(key),169,0,548,70,29,g.PAPER,"title",b)
		var item = book.get_item(key)
		var state = ""
		if book.task(key): state = t("Fällig","Due")
		elif item.get("pin",false): state = t("Gemerkt","Saved")
		elif item.has("solo"): state = t("Geübt","Tried")
		elif item.has("visit"): state = t("Weiter","Resume")
		elif key[0] in "mdbev": state = t("Einstieg","Basics")
		g.txt(state,721,1,118,69,18,g.SUN if book.task(key) else SKY,"strong",b,2)
		g.glyph("chev",854,24,21,23,g.PAPER,b,2.4)
		g.box(0,73,895,1,FAINT,g.CLEAR,0,listings)
		b.focus_entered.connect(focused.bind(key))
	if total:
		g.txt(("%d – %d    /    %d" % [a.offset+1,mini(total,a.offset+a.PAGE),total]),2,475,378,60,23,SKY,"strong",listings)
		g.btn("‹    PgUp",542,475,164,60,a.page.bind(-1),"ghost" if a.offset > 0 else "off",20,listings,"previous_page")
		g.btn("PgDn    ›",718,475,177,60,a.page.bind(1),"ghost" if a.offset+a.PAGE < total else "off",20,listings,"next_page")
	var key = ids[0] if ids else ""
	if not a.search and a.filter == "all" and a.offset == 0:
		var due = book.due()
		key = due[0] if due else book.progress.get("last","19")
		if not key in book.data: key = "19"
	spotlight(key)

func focused(key):
	if g.keys.keyboard and a.view == "index" and a.highlighted != key: spotlight(key)

func spotlight(key):
	discard(preview)
	a.highlighted = key
	preview = g.box(994,147,550,700,NAVY,g.CLEAR,0)
	var p = preview
	if not key:
		g.box(0,0,550,5,ICE,g.CLEAR,0,p)
		g.glyph("book",43,54,112,112,ICE,p,4.)
		g.txt(t("Du bestimmst den Einstieg","Pick your starting point"),40,185,468,120,48,g.PAPER,"title",p)
		g.txt(t("Jede Lektion ist direkt zugänglich. Der Lernpfad zeigt dir, welche Grundlagen davor helfen und was du danach ausprobieren kannst.","Every lesson is open. The path shows which building blocks might help and what you can try next."),42,320,460,199,26,SKY,"body",p)
		g.btn(t("Bei den Grundlagen beginnen","Start with the basics"),40,575,470,80,a.pick.bind("m1",false,false),"gold",22,p,"foundation")
		return
	var r = book.data[key]
	var item = book.get_item(key)
	var accent = ACCENTS[r.area]
	var due = book.task(key)
	var head = t("Zum Einstieg","Start here")
	if due: head = t("Heute aus dem Kopf","Recall today")
	elif item.has("visit"): head = t("Weiterlernen","Continue")
	elif a.search or a.filter != "all": head = t("Vorschau","Preview")
	g.box(0,0,550,5,accent,g.CLEAR,0,p)
	g.tag(head+"    /    "+book.name_of(key),34,28,484,p,accent)
	g.txt(book.title(key),31,71,484,121,50,g.PAPER,"title",p)
	if due:
		g.glyph("time",195,200,163,163,accent,p,4.)
	elif r.area == "ma":
		var lab = book.lab(key)
		make_plot(lab,int(lab.start),24,182,500,219,p,true)
	else:
		g.glyph("book" if r.area != "bw" else "flag",194,213,151,154,accent,p,4.)
	var line = book.lesson(key)[1]
	if due: line = t("Versuche die Aufgabe vor dem Nachlesen. Du kannst jederzeit Hilfe holen.","Try a question before reopening the lesson. You can ask for help whenever you need it.")
	g.txt(line,35,406,473,115,26,SKY,"body",p)
	g.btn((t("Kurzcheck starten","Start recall") if due else head if item.has("visit") else t("Lektion öffnen","Open lesson"))+"    /    Enter    ›",33,546,484,78,a.pick.bind(key),"gold",24,p,"open_lesson")
	var first = {"ma":"m1","de":"d1","en":"e1","bw":"b1","gr":"d1","lv":"v1"}[r.area]
	if key != first:
		g.btn(t("Bei den Grundlagen beginnen","Start with the basics")+"    ›",33,634,484,52,a.pick.bind(first,false,false),"glass",19,p,"foundation")
	else:
		g.txt(t("Du kannst jede Lektion direkt öffnen.","You can open any lesson directly."),33,633,484,53,19,SKY,"body",p,1)

func make_plot(spec,index,x,y,w,h,p=null,miniature=false):
	var panel = Plot.new()
	g.place(panel,x,y,w,h,p)
	panel.configure(spec,index,g.face.strong,g.english,miniature)
	return panel

func heading(stepbar=true):
	begin()
	back_button()
	var r = book.data[a.id]
	var item = book.get_item(a.id)
	var course = book.name_of(a.id)
	if r.topic:
		if r.area=="ma": course += "    /    " + r.topic.get_slice("·",0).strip_edges()
		else: course += "    /    BRP"
	elif a.id[0] in "mdbev": course += "    /    " + t("Grundlagen","Foundations")
	elif r.area == "gr": course += "    /    C1–C2"
	elif r.area == "lv": course += "    /    C1"
	g.tag("Academy    /    "+course,149,20,885,null,ACCENTS[r.area])
	g.txt(book.title(a.id),145,47,874,73,54,g.PAPER,"title")
	if a.view != "review":
		var pinned = item.get("pin",false)
		g.btn(t("Gemerkt","Saved") if pinned else t("Merken","Save"),1042,44,137,57,a.pin,"teal" if pinned else "ghost",20,null,"pin")
		g.btn(t("Lernpfad","Path")+"   M",1190,44,164,57,a.show_map if stepbar else a.unmap,"teal" if not stepbar else "ghost",20,null,"path")
		if a.view not in ["solo","guided"]: g.language_button(1366,44,177,57)
		else: g.btn("Academy",1366,44,177,57,a.index,"ghost",21,null,"index")
	else:
		g.btn(t("Zur Übersicht","Library"),1260,44,283,57,a.index,"ghost",20,null,"index")
	if not stepbar: return
	for i in a.STAGES.size():
		var selected = a.view == a.STAGES[i]
		var btn = g.btn("",56+i*249,144,242,61,a.show_stage.bind(a.STAGES[i]),"glass",22,null,"stage"+str(i))
		if selected: g.box(0,0,242,61,TILE,g.CLEAR,0,btn)
		g.txt("%02d"%(i+1),18,2,43,54,20,g.SUN if selected else Color("8ba3bb"),"strong",btn)
		g.txt(a.CAPTIONS[i][int(g.english)],66,0,170,59,25,g.PAPER if selected else SKY,"title",btn)
		g.box(0,58,242,3,g.SUN if selected else FAINT,g.CLEAR,0,btn)

func bottom(call_to_action, with_tutor=true):
	g.line(56,757,1488)
	g.btn("Academy",56,786,185,70,a.index,"ghost",21,null,"index")
	if with_tutor:
		g.btn(t("Tutor fragen","Ask tutor")+"   F4",255,786,242,70,a.ask,"ghost",21,null,"tutor")
	var ref = book.data[a.id].ref
	if ref:
		g.btn(t("Fachquelle","Source")+"   ↗",511,786,208,70,g.link_to.bind(ref),"ghost",20,null,"source")
	g.btn(call_to_action+"    ›",1029,783,515,76,a.next,"gold",24,null,"next")

func key_idea():
	var idea = book.lesson(a.id)[3]
	if book.data[a.id].area=="ma" and "    ·    " in idea:
		return idea.replace("    ·    ","\n")
	return idea

func read():
	heading()
	var x = book.lesson(a.id)
	var tint = ACCENTS[book.data[a.id].area]
	g.txt(x[1],58,237,775,123,40,g.PAPER,"title")
	var explain = x[4] if a.alternate else x[2]
	var body = g.txt(explain,60,379,763,248,27,SKY,"body")
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	g.btn(t("Erste Erklärung","First explanation") if a.alternate else t("Anders erklären","Explain another way"),59,653,353,64,a.toggle_alt,"teal",22,null,"alternate")
	var prv = book.data[a.id].prev
	if prv: g.btn(t("Was brauche ich dafür?","What comes first?"),428,653,395,64,a.show_map,"ghost",21,null,"needs")
	var p = g.box(870,241,674,241,TILE,g.CLEAR,0)
	g.box(0,0,6,241,tint,g.CLEAR,0,p)
	g.tag(t("Merksatz","Key idea"),32,24,602,p,tint)
	g.txt(key_idea(),32,63,605,149,30,g.PAPER,"strong",p)
	var q = g.box(870,495,674,223,NAVY,g.CLEAR,0)
	g.tag(t("Achte darauf","Watch for this"),32,22,604,q,g.RED)
	g.txt(x[5],32,57,604,145,24,SKY,"body",q)
	bottom(t("Selbst entdecken","Try it yourself"))

func discover():
	heading()
	var r = book.data[a.id]
	if r.area == "ma":
		var lab = book.lab(a.id)
		if a.position < 0: a.position = int(book.get_item(a.id).get("position",lab.start))
		a.position = clampi(a.position,0,lab.states.size()-1)
		var frame = lab.states[a.position]
		var p = g.box(56,237,859,481,NAVY,g.CLEAR,0)
		g.tag(t("Beobachte die Veränderung","Watch what changes"),33,22,644,p,ICE)
		g.glyph("sliders",792,19,32,31,ICE,p)
		graph = make_plot(lab,a.position,25,72,811,381,p)
		var q = g.box(933,237,611,481,TILE,g.CLEAR,0)
		var lang = int(g.english)
		g.txt(lab.label[lang],28,20,388,41,23,g.SUN,"strong",q)
		value = g.txt(g.decimal(str(frame[0])),398,14,181,54,30,g.SUN,"strong",q,2)
		g.btn("−",29,86,60,56,a.move_cursor.bind(-1),"ghost",31,q,"minus")
		handle = g.slider(110,98,387,0,lab.states.size()-1,a.position,slide,q)
		g.btn("+",519,86,60,56,a.move_cursor.bind(1),"ghost",29,q,"plus")
		readout = g.txt(frame[1+lang],30,159,551,94,29,g.PAPER,"strong",q)
		g.line(31,263,548,q)
		meaning = g.txt(frame[3+lang],30,275,552,129,23,SKY,"body",q)
		g.btn(t("Zurücksetzen","Reset"),30,416,179,46,reset_graph,"glass",19,q,"reset_graph")
		g.txt(t("←   →    ändern","←   →    adjust"),267,414,303,46,19,SKY,"strong",q,2)
		bottom(t("Schritt für Schritt","Work through an example"))
		if g.keys.keyboard: g.keys.select(handle)
	else:
		var tint = ACCENTS[r.area]
		g.txt(r.lab[0],58,229,1449,91,36,g.PAPER,"title")
		for i in 3:
			var active = a.show_effect and a.position == i
			var b = g.btn("",56,341+126*i,737,116,a.choose.bind(i),"teal" if active else "ghost",24,null,"choice"+str(i))
			g.box(22,34,47,47,tint if active else FAINT,g.CLEAR,2,b)
			g.txt(g.LETTERS[i],22,32,47,47,23,g.INK if active else g.PAPER,"strong",b,1)
			g.txt(r.lab[i*2+1],93,6,612,103,23,g.PAPER,"strong",b)
		var q = g.box(819,341,725,368,NAVY,g.CLEAR,0)
		g.box(0,0,725,5,tint,g.CLEAR,0,q)
		g.tag(t("Was ändert sich?","What changes?") if a.show_effect else t("Erst vorhersagen","Predict first"),32,33,643,q,tint)
		var message = t("Wähle eine Variante. Überlege zuerst, was sie bewirkt. Vergleiche dann die anderen beiden.","Choose a version. Predict its effect before revealing it, then compare it with the other two.")
		if a.show_effect: message = r.lab[2*a.position+2]
		g.txt(message,32,83,651,207,29,g.PAPER,"body",q)
		g.txt(t("Q   W   E    /    Varianten vergleichen","Q   W   E    /    Compare versions"),32,298,625,52,21,SKY,"strong",q)
		bottom(t("Schritt für Schritt","Work through an example") if a.show_effect else t("Erste Variante aufdecken","Reveal first version"))

func slide(n):
	if g.screen != "academy" or a.view != "lab": return
	a.position = int(n)
	graph.select(a.position)
	var frame = book.lab(a.id).states[a.position]
	value.text = g.decimal(str(frame[0]))
	resize(readout,frame[1+int(g.english)],29,94)
	resize(meaning,frame[3+int(g.english)],23,129)
	book.active(a.id).position = a.position
	g.delay_save()

func resize(label,line,px,height):
	label.text = line
	label.add_theme_font_size_override("font_size",px)
	while label.get_minimum_size().y > height+2 and px>16:
		px -= 1
		label.add_theme_font_size_override("font_size",px)
	label.size.y = height

func reset_graph():
	handle.value = int(book.lab(a.id).start)

func worked():
	heading()
	var ex = book.example(a.id)
	var p = g.box(56,241,506,476,TILE,g.CLEAR,0)
	g.tag(t("Der Fall","The case"),28,25,435,p,ICE)
	g.txt(ex[0],28,81,452,243,32,g.PAPER,"title",p)
	g.txt(t("Überlege vor jedem Schritt, wie du weitermachen würdest.","Before each step, predict what you would do next."),30,340,442,97,22,SKY,"body",p)
	for i in 3:
		var seen = a.reveal > i
		var text = ex[i+1] if seen else (t("Was wäre dein nächster Schritt?","What would you do next?") if a.reveal == i else "")
		var y = 241+161*i
		var tile = g.box(585,y,959,153,NAVY if not seen else TILE,g.CLEAR,0)
		g.txt("%02d"%(i+1),28,26,70,95,46,g.SUN if seen else Color("50637b"),"race",tile)
		g.txt(text,111,12,816,127,25,g.PAPER if seen else SKY,"body",tile)
	if a.reveal > 0: g.btn("‹   "+t("Schritt zurück","Previous step"),742,786,246,70,a.see_step.bind(-1),"dark",20,null,"less")
	bottom(t("Nächster Schritt","Reveal next step") if a.reveal < 3 else t("Selbst versuchen","Try with help"))

func road():
	heading(false)
	var r = book.data[a.id]
	var advanced = book.edges[a.id]
	var before = r.prev
	var after = advanced.slice(a.path_page*5,a.path_page*5+5)
	g.line(56,140,1486)
	for i in 3:
		var names = [t("Davor","Before"),t("Hier bist du","Current lesson"),t("Danach","After")]
		g.tag(names[i],58+521*i,185,435,null,ICE if i != 1 else g.SUN)
	for i in [0,1]:
		var options = after if i else before
		var x = 56+1044*i
		if not options:
			var line = t("Guter Einstieg. Es gibt keine vorausgesetzte Lektion.","Start here. No earlier lesson required.") if not i else t("Wende das Thema im eigenen Fall an.","Apply the idea to a situation of your own.")
			g.txt(line,x+10,341,415,178,28,SKY,"body")
		for j in options.size():
			var key = options[j]
			var y = 243+j*91
			var b = g.btn("",x,y,443,82,a.pick.bind(key,true,false),"ghost",22,null,"node"+str(i)+"_"+str(j))
			g.box(0,0,5,82,ACCENTS[book.data[key].area],g.CLEAR,0,b)
			g.txt(book.title(key),22,5,373,70,26,g.PAPER,"title",b)
			g.glyph("chev",398,30,22,22,g.SUN if book.task(key) else SKY,b)
		if options: g.glyph("arrow",518+i*520,433,42,45,g.SUN,null,3.)
	var p = g.box(577,282,443,339,TILE,g.CLEAR,0)
	g.box(0,0,443,5,g.SUN,g.CLEAR,0,p)
	g.tag(book.name_of(a.id),27,26,388,p,g.SUN)
	g.txt(book.title(a.id),25,69,391,123,36,g.PAPER,"title",p)
	g.btn(t("Zur Lektion","Return to lesson")+"   ›",24,229,393,78,a.unmap,"gold",23,p,"current")
	if advanced.size() > 5:
		g.btn("‹   PgUp",1100,700,211,45,a.turn_map.bind(-1),"ghost" if a.path_page else "off",20,null,"path_prev")
		g.btn("PgDn   ›",1321,700,221,45,a.turn_map.bind(1),"ghost" if (a.path_page+1)*5<advanced.size() else "off",20,null,"path_next")
	g.line(56,757,1488)
	g.txt(t("Die Pfeile zeigen, was aufeinander aufbaut. Jede Lektion lässt sich direkt öffnen.","Arrows show how the topics connect. You can jump to any lesson."),56,771,898,101,22,SKY,"body")
	g.btn(t("Alle Lektionen","All lessons")+"    ›",1033,786,511,70,a.index,"ghost",22,null,"index")

func symbols(p,x,y,w):
	var code = book.language(a.id)
	var letters = "āčēģīķļņšūž" if code=="lv" else ("äöüß" if code=="de" and book.data[a.id].area not in ["ma","bw"] else "")
	var gap = 57
	for i in letters.length():
		var b = g.btn(letters[i],x+i*gap,y,50,45,a.insert.bind(letters[i]),"ghost",23,p,"letter"+str(i))
		if code=="lv": b.tooltip_text = "Alt + " + a.Latvian.BASE[i]
	if letters:
		g.txt("Alt + A → ā" if code=="lv" else "Shift → Ä",x+gap*letters.length()+5,y,w-gap*letters.length()-5,45,17,SKY,"strong",p)
	else:
		var s = t("Die ganze Antwort mit Enter prüfen.","Press Enter to check the complete answer.")
		if book.data[a.id].area == "ma":
			s = t("Dezimalpunkt oder Komma    ·    Rechenweg auf Papier mitführen","Decimal point or comma    ·    Keep your working on paper")
		g.txt(s,x,y,w,45,19,SKY,"body",p)

func exercise():
	heading(not a.review)
	var task = book.quiz(a.id,a.slot)
	var item = book.get_item(a.id)
	var reviewed = a.review
	var check_name = ""
	if reviewed:
		check_name = t("Wiederholen","Revisit") if a.slot==1 else (t("Kurzcheck ab Tag %d","Check from day %d") % Book.OFFSETS[a.slot-2])
		g.box(55,146,1489,57,TILE,g.CLEAR,0)
		g.tag(check_name,83,159,510,null,g.SUN)
		g.txt(t("Der erste Versuch bleibt erhalten.","Only your first attempt counts."),625,151,889,45,20,SKY,"body",null,2)
	var state = a.result
	var p = g.box(56,240,930,483,NAVY,g.CLEAR,0)
	var label = t("Aus dem Kopf","From memory")
	if a.slot == 0: label = t("Verwende den Merksatz","Use the key idea")
	if a.correction: label = t("Korrektur aus dem Kopf","Correct from memory")
	elif reviewed and a.assisted: label = t("Fortgesetzt    /    Übung","Resumed    /    Practice")
	g.tag(label,33,22,856,p,ICE)
	g.txt(task[0],32,69,857,149,34,g.PAPER,"title",p)
	var right = g.box(1005,240,539,483,TILE,g.CLEAR,0)
	if not state:
		a.field = g.field(33,242,862,75,t("Deine Antwort","Your answer"),a.try_text,p)
		a.field.max_length = 250
		a.field.add_theme_font_size_override("font_size",29)
		a.field.text_changed.connect(a.typed)
		a.field.text_submitted.connect(func(_value): a.submit())
		a.field.caret_column = a.field.text.length()
		symbols(p,35,339,855)
		warning = g.txt("",35,404,855,58,21,g.RED,"strong",p)
		if a.hint:
			g.tag(t("Merksatz","Key idea"),32,24,465,right,g.SUN)
			g.txt(key_idea(),32,71,474,223,26,g.PAPER,"strong",right)
		else:
			g.tag(t("Vor dem Nachsehen","Before looking it up"),32,25,470,right,g.SUN)
			var desc = t("Versuche zuerst eine vollständige Antwort. Nach dem Prüfen siehst du die Begründung.","Try a complete answer first. Once you submit, you can inspect the reasoning.")
			if reviewed and not a.correction: desc = t("Ein Tipp oder ein Blick in die Lektion zählt als Hilfe. Eine Korrektur lässt das erste Ergebnis stehen.","A hint or opening the lesson counts as help. Corrections leave the first result intact.")
			g.txt(desc,32,72,468,159,24,g.PAPER,"body",right)
			g.btn(t("Tipp anzeigen","Show hint")+"    /    F1",31,262,476,69,a.give_hint,"teal",22,right,"hint")
		g.btn(t("Lösung & Erklärung","Answer and explanation")+"    /    F3",31,365,476,75,a.submit.bind(true),"ghost",21,right,"show_answer")
		g.btn(t("Lektion lesen","Read lesson")+"   ›",56,786,355,72,a.show_stage.bind("learn"),"ghost",22,null,"read_lesson")
		g.btn(t("Prüfen","Check")+"    /    Enter    ›",1030,783,514,77,a.submit,"gold",24,null,"check")
		if not a.assisted and not a.correction:
			Trace.confidence(g,a.item_id(),444,786,550,72,null,a.field)
		else: Trace.begin(g,a.item_id())
		a.field.grab_focus()
		return
	g.line(33,230,856,p)
	g.tag(t("Deine Antwort","Your answer"),33,248,405,p,SKY)
	g.txt(a.try_text if a.try_text else "—",32,280,855,70,26,g.PAPER,"strong",p)
	g.tag(t("Zielform","Target answer"),33,362,406,p,g.GREEN)
	var answer = task[1].get_slice("~",0)
	if answer.is_valid_float() and book.language(a.id) != "en": answer = answer.replace(".",",")
	g.txt(answer,32,392,855,66,33,g.GREEN,"strong",p)
	var feedback = t("Das passt","That works") if state.hit else t("Vergleiche die Lösung","Compare the answer")
	if a.correction and state.hit: feedback = t("Korrigiert","Corrected")
	g.tag(feedback,30,27,472,right,g.GREEN if state.hit else g.RED)
	g.txt(task[2],30,70,478,222,25,g.PAPER,"body",right)
	var when = book.next_date(a.id)
	var extra = t("Versuche jetzt die nächste Aufgabe ohne Hilfe.","Try the next question without help.")
	if a.slot > 0:
		extra = (t("Nächste Übung ab ","Next review from ")+g.nice(g.dt(when))) if when >= 0 else t("Keine weitere Aufgabe geplant.","No further review scheduled.")
	if not state.hit:
		extra = t("Tippe die Antwort noch einmal ohne Vorlage. Freie Formulierungen können vom Ziel abweichen.","Try again without the model. Other valid wordings may differ from the target.")
	elif reviewed:
		extra = (t("Ohne Hilfe richtig.","Correct unaided.") if state.counted else t("Als Übung festgehalten.","Recorded as practice.")) + "  " + extra
	g.line(30,309,476,right)
	g.txt(extra,30,325,478,136,21,SKY,"body",right)
	g.btn(t("Lektion lesen","Read lesson")+"   ›",56,786,355,72,a.show_stage.bind("learn"),"ghost",22,null,"read_lesson")
	var call = t("Allein versuchen","Try solo") if a.slot == 0 else t("Im Alltag anwenden","Apply it")
	if reviewed: call = t("Nächster Kurzcheck","Next review") if book.due() else t("Fertig","Finish")
	if not state.hit: call = t("Noch einmal","Try again")
	g.btn(call+"    /    Enter    ›",1030,783,514,77,a.next,"gold",23,null,"next")

func transfer():
	heading()
	var r = book.data[a.id]
	var item = book.get_item(a.id)
	g.tag(t("Dein eigener Fall","Your own case"),57,238,791,null,ICE)
	g.txt(book.example(a.id)[4],56,282,819,145,30,g.PAPER,"title")
	a.field = g.field(56,452,824,194,t("Deine Notizen oder dein Rechenweg …","Your notes or working …"),item.get("notes",""),null,true)
	a.field.text_changed.connect(a.transfer_note)
	if r.area in ["lv","gr","de"]: symbols(null,56,670,822)
	else: g.txt(t("Lokal gespeichert    /    Keine automatische Bewertung","Saved locally    /    No automatic grade"),56,666,810,50,20,SKY,"body")
	var p = g.box(903,237,641,487,TILE,g.CLEAR,0)
	if a.comparison_visible:
		g.tag(t("Selbstvergleich   /   keine Note","Self-check   /   no grade"),31,21,572,p,g.SUN)
		var guide = preload("res://learning/open_guides.gd").get_note("apply/"+a.id,g.english)
		g.txt(guide,30,65,579,146,23,g.PAPER,"strong",p)
	elif a.id in ["6","18","20","24","26","36","37","41","48","d2","70","75","b2","91"]:
		g.tag(t("Ausgangslage aus dem Beispiel","Original example"),31,21,572,p,g.SUN)
		g.txt(book.example(a.id)[0],30,65,579,146,22,g.PAPER,"body",p)
	else:
		review_date(item,p)
	var toggle = t("F6    Zurück zur Aufgabe","F6    Back to task") if a.comparison_visible else t("F6    Mit Prüfhinweis vergleichen","F6    Compare with guide")
	g.btn(toggle,30,224,580,62,a.toggle_comparison,"ghost",22,p,"compare_own")
	transfer_links(r,p)

func review_date(item,p):
	g.tag(t("Nächste Schritte","Next steps"),31,27,572,p,g.SUN)
	var day = book.next_date(a.id)
	var next = t("Probier die Soloaufgabe für einen späteren Kurzcheck.","Try the solo task to schedule a later check.")
	if day >= 0:
		next = t("Wieder üben ab ","Review from ")+g.nice(g.dt(day))
	elif item.has("solo"): next = t("Die drei Zeitfenster sind abgeschlossen.","The three review windows are complete.")
	g.txt(next,30,74,579,76,25,g.PAPER,"strong",p)
	var checks = item.get("checks",[])
	var evidence = []
	for d in Book.OFFSETS:
		var value_text = "–"
		for result in checks:
			if int(result.offset) == d:
				value_text = "✓" if result.counted else t("Übung","Practice")
		evidence.append("%d d   %s"%[d,value_text])
	g.txt("      /      ".join(evidence),30,151,584,58,20,g.GREEN,"strong",p)

func transfer_links(r,p):
	var title = t("Passende Praxisprobe","Related practice")
	if r.area == "lv": title = t("Lettisch üben","Latvian practice")
	elif r.area == "gr": title = t("Sätze umformen","Rewrite sentences")
	elif not a.id.is_valid_int(): title = t("Prüfungstraining","Exam practice")
	if r.area in ["lv","gr"]:
		var save = g.s.get("lv" if r.area=="lv" else "grammar",{})
		if save.get("pending",{}): title = t("Laufende Übung fortsetzen","Resume current practice")
	if a.id.is_valid_int() or r.area in ["lv","gr"]:
		g.btn(title+"    ›",30,307,580,67,a.application,"teal",22,p,"related")
	var extended = t("Schreibwerkstatt","Writing desk") if r.area in ["lv","gr"] else t("Längere BRP-Aufgaben","Extended BRP tasks")
	g.btn(extended+"    ›",30,387,580,66,a.long_task,"ghost",22,p,"extended")
	var to = a.suggestion()
	bottom(t("Weiter   /   ","Next   /   ")+book.title(to) if to else t("Zur Übersicht","Return to library"))
