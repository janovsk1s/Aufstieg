extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Draft -> feedback -> deliberate revision -> self/reader note. No text
## quality score is inferred from length, a button, or an AI response.
const CRITERIA=[
	["Uzdevums un adresāts","Vai izpildītas visas prasības? Pasvītro secinājumu un nosauc adresātu."],
	["Loģika un saikne","Vai katrai rindkopai ir sava doma? Atrodi pāreju no iebilduma uz atbildi."],
	["Vārdu izvēle","Kur vispārīga vārda vietā vari lietot precīzāku? Vai stils atbilst lasītājam?"],
	["Teikumu uzbūve","Vai garā teikumā var noteikt, kas rīkojas? Salīdzini divas teikuma konstrukcijas."],
	["Gramatika un rakstība","Pārbaudi saskaņojumu, garumzīmes, locījumus un palīgteikumu robežas."]]
var ref
var lv:
	get:return ref.get_ref()
var g
var page=""
var topic={}
var row={}
var memory={}
var editor
var number
var target
var meter
var info
var scroll=0.
var line=0
var column=0
var word_pattern=RegEx.new()
var p_pattern=RegEx.new()

func _init():
	word_pattern.compile("[\\p{L}\\p{N}]+(?:[-’'][\\p{L}\\p{N}]+)*")
	p_pattern.compile("(?m)^\\h*\\S")

func setup(parent):
	ref=weakref(parent)
	g=lv.g

func t(de,en):
	return lv.t(de,en)

func count(body):
	return word_pattern.search_all(body).size()

func saved(id):
	return memory.get(id,lv.profile.writing.get(id,{}))

func menu():
	lv.view="writing"
	page="menu"
	lv.heading("RAKSTĪŠANA",t("C1-Schreibwerkstatt    /    erfundene Quellen","C1 writing desk    /    fictional sources"),lv.menu)
	for j in 2:
		var col=54+753*j
		g.tag(["Izvērtējums    /    150+","Komentārs    /    200+"][j],col,221,680,null,lv.TINT if j==0 else g.GREEN)
		for k in 5:
			var id=j*5+k
			var entry=lv.texts[id]
			var doc=saved(entry.id)
			var b=g.btn("",col,270+k*100,731,89,pick.bind(id),"teal" if doc.get("text","") else "ghost",24,null,"draft"+str(id))
			g.txt("%02d"%(id+1),24,9,65,68,33,lv.TINT if j==0 else g.GREEN,"race",b,1)
			g.txt(entry.title,101,6,549,44,28,g.PAPER,"strong",b)
			var note=t("Neuer Entwurf","New draft")
			if doc.get("text",""):
				note=t("%d Wörter","%d words")%count(doc.text)
				if doc.get("first","")!="":note+=t("    ·    Überarbeitung","    ·    Revision")
				if doc.get("last_review","")!="":note+=t("    ·    Rückmeldung","    ·    Review note")
			g.txt(note,102,49,537,31,18,g.MUTED,"body",b)
			g.glyph("arrow",656,27,34,34,g.SUN,b)
	g.txt(t("Texte bleiben standardmäßig nur in dieser Sitzung. Schalte lokales Speichern im Entwurf ein, um später weiterzuschreiben.","Drafts stay in this session by default. Turn on local saving in the editor to continue later."),55,790,1460,65,21,g.MUTED,"body")
	if g.keys.keyboard:g.keys.select(g.hooks.draft0)

func pick(i):
	lv.view="writing"
	topic=lv.texts[i]
	row=saved(topic.id)
	if row.is_empty():
		row={"text":"","first":"","note":"","reader":false,"last_review":"","proof":"","day":g.stamp}
		memory[topic.id]=row
	line=0
	column=0
	scroll=0.
	write()

func local():
	return topic.id in lv.profile.writing

func toggle_save():
	if local():
		lv.profile.writing.erase(topic.id)
		memory[topic.id]=row
	else:
		lv.profile.writing[topic.id]=row
		memory.erase(topic.id)
	g.save_game()
	refresh_store()

func refresh_store():
	var on=local()
	info.text=t("Lokal gespeichert","Saved locally") if on else t("Nur diese Sitzung","Session only")
	if on and not g.saved_ok:info.text=t("Speichern fehlgeschlagen","Save failed")
	info.add_theme_color_override("font_color",g.GREEN if on and g.saved_ok else g.RED if on else g.MUTED)
	var b=g.hooks.store_draft
	b.tooltip_text=t("Text aus dem aktuellen Spielstand entfernen. Die Sicherung kann ihn noch enthalten.","Remove from current save. A backup may still contain this draft.") if on else t("Auf diesem PC im Spielstand speichern","Store in this PC’s local save")
	b.get_child(0).text=t("Speichern aus","Disable saving") if on else t("Lokal speichern","Save locally")

func update_meter():
	var n=count(row.text)
	var blocks=p_pattern.search_all(row.text).size()
	number.text=t("%d / %d Wörter    ·    %d Absätze","%d / %d words    ·    %d paragraphs")%[n,topic.min,blocks]
	number.add_theme_color_override("font_color",g.GREEN if n>=topic.min else g.MUTED)
	meter.size.x=891.*minf(1.,float(n)/float(topic.min))
	target.text=t("Mindestlänge erreicht. Prüfe deinen Text.","Minimum reached. Review your writing.") if n>=topic.min else t("Noch %d Wörter bis zur Mindestlänge.","%d more words to reach the minimum.")%(int(topic.min)-n)

func remember():
	if not is_instance_valid(editor):return
	line=editor.get_caret_line()
	column=editor.get_caret_column()
	scroll=editor.scroll_vertical

func change():
	row.day=g.stamp
	if local():g.delay_save()

func write():
	Trace.begin(g,"essay/"+topic.id+"/task")
	page="edit"
	lv.heading("",topic.title+"    /    "+(t("Überarbeitung","Revision") if row.first else t("Erster Entwurf","First draft")),menu,true)
	var p=g.box(54,130,566,624,Color("222b39"),g.CLEAR,0)
	g.tag(t("Quelle    /    erfunden","Source    /    fictional"),25,18,493,p,lv.TINT)
	g.txt(topic.source,25,53,517,231,23,g.PAPER,"body",p)
	g.line(25,298,514,p)
	g.tag("Uzdevums    /    %d+"%topic.min,25,315,500,p,g.GREEN)
	g.txt(topic.task,25,359,517,177,22,g.PAPER,"strong",p)
	target=g.txt("",25,549,514,59,19,g.MUTED,"body",p)
	number=g.txt("",651,124,560,52,22,g.PAPER,"strong")
	info=g.txt("",1202,125,337,52,20,g.MUTED,"body",null,2)
	g.box(648,182,891,5,g.BORDER,g.CLEAR,0)
	meter=g.box(648,182,0,5,g.GREEN,g.CLEAR,0)
	editor=g.field(648,203,891,428,"Tavs teksts …",row.text,null,true)
	lv.editor=editor
	editor.text_changed.connect(func():
		row.text=editor.text
		update_meter()
		change())
	editor.set_caret_line(line)
	editor.set_caret_column(column)
	editor.scroll_vertical=scroll
	lv.glyphs(648,646,47)
	g.btn(t("Lokal speichern","Save locally"),1226,646,313,53,toggle_save,"ghost",21,null,"store_draft")
	g.txt(t("Alt + Grundbuchstabe    ·    Shift für Großbuchstaben    ·    Tab zur Navigation","Alt + base letter    ·    Shift for capitals    ·    Tab to navigate"),650,706,889,50,18,g.MUTED,"body")
	g.btn(t("Beispiel und Entwurf","Example and draft"),54,781,567,74,example,"ghost",23,null,"compare")
	g.btn(t("KI-Vorschläge","AI suggestions"),648,781,314,74,ask_ai,"teal",22,null,"ask_ai")
	g.btn(t("Überarbeiten","Revise")+"    ›" if not row.first else t("Text prüfen","Review draft")+"    ›",977,781,562,74,review,"gold",24,null,"self_review")
	refresh_store()
	update_meter()
	editor.grab_focus()

func example():
	remember()
	show_example()

func show_example():
	page="example"
	lv.heading(t("VOM ENTWURF ZUR FASSUNG","FROM DRAFT TO REVISION"),topic.title,write)
	var p=g.box(54,242,727,523,Color("202733"),g.CLEAR,0)
	g.tag(t("Beispiel    /    Erste Fassung","Example    /    First draft"),26,18,653,p,lv.TINT)
	g.txt(topic.before,26,57,665,98,24,g.PAPER,"body",p)
	g.line(26,179,673,p)
	g.tag(t("Eine mögliche Überarbeitung","One possible revision"),26,205,667,p,g.GREEN)
	g.txt(topic.after,26,248,666,231,25,g.PAPER,"strong",p)
	g.tag(t("Dein Text","Your text"),810,242,664,null,g.SUN)
	g.field(810,287,727,283,"…",row.text,null,true).editable=false
	g.txt(topic.focus,810,596,713,152,24,g.PAPER,"body")
	g.btn(t("Zurück zum Text","Back to writing")+"    ›",810,776,726,73,write,"gold",23,null,"back_draft")

func review():
	if page=="edit":remember()
	if not row.text.strip_edges():
		target.text=t("Schreib zuerst deinen Entwurf.","Write your draft first.")
		editor.grab_focus()
		return
	if not row.first:
		row.first=row.text
		change()
	page="review"
	lv.heading("",topic.title+"    /    "+t("Eigene Prüfung","Review"),write,true)
	var p=g.box(54,126,665,609,Color("202733"),g.CLEAR,0)
	g.tag(t("Kriterien    /    Einen Punkt gezielt ändern","Criteria    /    Choose one improvement"),24,18,616,p,lv.TINT)
	for i in CRITERIA.size():
		var y=65+106*i
		g.txt(CRITERIA[i][0],24,y,608,38,24,g.PAPER,"strong",p)
		g.txt(CRITERIA[i][1],24,y+39,609,57,20,g.MUTED,"body",p)
	var n=count(row.text)
	g.tag(t("Erstfassung    /    %d Wörter","Original    /    %d words")%count(row.first),749,119,710,null,g.MUTED)
	g.field(748,159,790,131,"",row.first,null,true).editable=false
	g.tag(t("Jetzt    /    %d von mindestens %d Wörtern","Current    /    %d of at least %d words")%[n,topic.min],749,303,731,null,g.GREEN if n>=topic.min else g.RED)
	g.field(748,345,790,131,"",row.text,null,true).editable=false
	g.btn(t("Rückmeldung von außen","Outside reader") if row.reader else t("Eigene Notiz","My own note"),749,495,396,47,toggle_reader,"teal",20,null,"reader")
	g.txt(t("Anklicken zum Wechseln","Click to switch"),1166,493,369,50,18,g.MUTED,"body")
	var note=g.field(749,557,789,109,"Ko mainīji? Kāpēc tā ir precīzāk?",row.note,null,true)
	lv.editor=note
	note.text_changed.connect(func():
		row.note=note.text
		change())
	info=g.txt("",750,673,788,62,20,g.MUTED,"body")
	status()
	g.btn(t("Beispiel","Example"),54,773,270,79,show_example,"ghost",22,null,"review_example")
	g.btn(t("Text ändern","Edit text")+"    ›",338,773,382,79,write,"teal",23,null,"edit_text")
	g.btn(t("Überarbeitung festhalten","Record revision")+"    ›",750,773,788,79,record,"gold",24,null,"record_revision")
	if g.keys.keyboard:g.keys.select(g.hooks.edit_text)

func toggle_reader():
	row.reader=not row.reader
	change()
	review()

func status():
	info.text=t("Keine Note. Ändere einen Satz und begründe den Unterschied.","No grade. Change one sentence and explain why.") if not row.last_review else t("Zuletzt festgehalten    ","Last recorded    ")+row.last_review

func record():
	if row.text.strip_edges()==row.first.strip_edges() or row.note.strip_edges().is_empty():
		info.text=t("Überarbeite den Entwurf und ergänze eine Notiz zur Änderung.","Revise your draft and add a note explaining the change.")
		info.add_theme_color_override("font_color",g.RED)
		return
	if row.text.strip_edges()==row.get("proof","").strip_edges():
		info.text=t("Diese Fassung wurde bereits festgehalten.","This revision has already been recorded.")
		return
	Trace.mark(g,"essay/"+topic.id+"/task",null,null,null,{"kind":"open","partner":row.reader,"language":"lv"})
	row.proof=row.text
	row.observation=row.note
	row.by_reader=row.reader
	row.last_review=g.nice(g.day)
	row.review_day=g.stamp
	change()
	if local():g.save_game()
	finished()

func finished():
	page="done"
	lv.heading(t("ÜBERARBEITET","REVISED"),topic.title,menu)
	g.txt(t("Notiz einer anderen Person","Reader note") if row.by_reader else t("Eigene Notiz","Your note"),55,221,1223,66,33,g.GREEN,"title")
	g.field(54,308,1484,139,"",row.observation,null,true).editable=false
	var message=t("Diese Fassung hat %d Wörter. Ziel sind mindestens %d. Lass Argumentation und Stil unabhängig prüfen.","This version has %d words. Aim for at least %d. Ask a reader to check your argument and style.")%[count(row.proof),topic.min]
	g.txt(message,55,466,1470,81,24,g.PAPER,"body")
	g.tag(t("Passende Übungen    /    "+(" lokal gespeichert" if local() else " nur diese Sitzung"),"Related exercises    /    "+("saved locally" if local() else "this session only")),55,574,1420,null,lv.TINT)
	for i in 2:
		for j in lv.bank.size():
			var skill=lv.bank[j]
			if skill.id==topic.skills[i]:
				g.btn(skill.name+"    ›",54+750*i,626,732,78,lv.explain.bind(j),"teal",23,null,"related"+str(i))
	g.btn(t("Noch einmal bearbeiten","Continue editing"),54,767,707,75,write,"ghost",23,null,"edit_text")
	g.btn(t("Themen","Topics")+"    ›",802,767,734,75,menu,"gold",23,null,"more_topics")

func ask_ai():
	if not row.text.strip_edges():
		target.text=t("Schreib zuerst deinen Entwurf.","Write your draft first.")
		editor.grab_focus()
		return
	remember()
	var prompt=topic.source+"\n"+topic.task+"\nVismaz %d vārdu."%topic.min
	g.mentor.open(g,"lv",prompt,row.text,write)

func input(e):
	if e.keycode==KEY_ESCAPE:
		match page:
			"menu":lv.menu()
			"edit","done":menu()
			_:write()
		return true
	if page=="edit" and e.ctrl_pressed and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		review()
		return true
	return false
