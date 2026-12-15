extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Longer production deliberately has no automatic score. A revised text
## and an optional reflection can stay in RAM or be saved locally by choice.
const PATH="res://learning/de_writing.json"
var host
var app:
	get:return host.get_ref()
var g
var topics=[]
var task={}
var session={}
var row={}
var editor
var count_label
var words=RegEx.new()
var page=""
var notice
var pos=Vector2i.ZERO
var scroll=0.
var disabled_local={}

func setup(owner):
	g=owner.g
	host=weakref(owner)
	if topics.is_empty():
		topics=JSON.parse_string(FileAccess.get_file_as_string(PATH))
		words.compile("[\\p{L}\\p{N}]+(?:[-’'][\\p{L}\\p{N}]+)*")

func t(de,en):
	return app.t(de,en)

func saved(id):
	return session.get(id,app.profile.writing.get(id,{}))

func local():
	return app.profile.writing.has(task.id)

func menu():
	app.view="desk"
	page="list"
	app.head(t("Schreibwerkstatt","Writing desk"),t("Deutsch    /    Eigene Texte zu erfundenen Fällen","German    /    Original writing on fictional cases"),app.menu)
	g.txt(t("Schreibe 100–150 Wörter. Danach ändert sich ein Detail. Passe deinen Text an und prüfe die Wirkung.","Write 100–150 words. Then a detail changes. Revise your text and check how it reads."),55,176,1468,65,24,g.PAPER,"strong")
	for i in topics.size():
		var entry=topics[i]
		var record=saved(entry.id)
		var b=g.btn("",55+(i%2)*752,250+int(i/2)*133,735,120,pick.bind(i),"teal" if record.get("text","") else "ghost",24,null,"de_text"+str(i))
		var code=g.box(22,25,53,64,app.INK_RED,g.CLEAR,1,b)
		g.txt("%02d"%(i+1),0,-1,53,64,27,g.INK,"race",code,1)
		g.txt(entry.title,93,9,583,56,28,g.PAPER,"title",b)
		var label=app.by_id[entry.skills[0]].title
		if record.get("text",""):
			label=t("Erstfassung","Draft") if record.first.is_empty() else t("Überarbeitung","Revision")
			if record.review and record.proof==record.text:label=t("Selbst geprüft","Self-reviewed")
			label+="    /    "+t("%d Wörter","%d words")%count(record.text)
		g.txt(label,94,62,588,45,20,g.MUTED,"body",b)
		g.glyph("chev",682,47,24,26,app.INK_RED,b)
	g.txt(t("Nur für diese Sitzung, außer du schaltest lokales Speichern ein. Freie Texte erhalten keine automatische Grammatiknote.","Session only unless you turn on local saving. Your free writing has no automatic grammar grade."),56,794,1462,65,21,g.MUTED,"body")
	app.select("de_text0")

func for_skill(id):
	for i in topics.size():
		if id in topics[i].skills:
			pick(i)
			return
	menu()

func pick(index):
	app.view="desk"
	task=topics[index]
	row=saved(task.id)
	if row.is_empty():
		row={"text":"","first":"","review":"","proof":"","day":g.stamp}
		session[task.id]=row
	pos=Vector2i.ZERO
	scroll=0.
	write()

func toggle():
	remember()
	if local():
		session[task.id]=row
		disabled_local[task.id]=true
		app.profile.writing.erase(task.id)
	else:
		session.erase(task.id)
		disabled_local.erase(task.id)
		app.profile.writing[task.id]=row
	g.save_game()
	write()

func count(text):
	return words.search_all(text).size()

func write():
	Trace.begin(g,"essay/"+task.id+("/brief" if row.first.is_empty() else "/change"))
	app.view="desk"
	page="write"
	var rewrite=not row.first.is_empty()
	app.head(task.title,t("Deutsch    /    Überarbeitung","German    /    Revision") if rewrite else t("Deutsch    /    Erstfassung","German    /    First draft"),leave)
	var p=g.box(55,191,628,556,Color("202733"),g.CLEAR,1)
	g.tag(t("Notizen    /    Fiktiver Fall","Notes    /    Fictional case"),25,18,570,p,g.GREEN)
	g.txt(task.source,25,52,576,165,21,g.PAPER,"body",p)
	g.line(25,231,574,p)
	g.tag(t("Auftrag","Assignment"),25,246,575,p,app.INK_RED)
	g.txt(task.brief,25,280,581,167,21,g.PAPER,"strong",p)
	if rewrite:
		var change=g.field(22,452,584,93,t("Änderung","Change"),task.change,p,true)
		change.editable=false
		change.add_theme_font_size_override("font_size",19)
	else:
		g.txt(t("Nutze beide Strukturen. Die Vergleichsstelle siehst du erst nach deinem Entwurf.","Use both structures. A model passage appears after your draft."),25,455,574,85,19,g.MUTED,"body",p)
	count_label=g.txt("",708,181,429,64,22,g.GREEN,"strong")
	var save_name=t("Lokal speichern","Save locally")+("   ✓" if local() else "   –")
	var save_toggle=g.btn(save_name,1155,188,386,52,toggle,"teal" if local() else "ghost",20,null,"de_local")
	save_toggle.tooltip_text=t("Text im lokalen Spielstand speichern. Ohne Verschlüsselung.","Store text in the local save file. Unencrypted.")
	editor=g.field(706,258,836,337,t("Schreibe auf Deutsch …","Write in German …"),row.text,null,true)
	editor.add_theme_font_size_override("font_size",24)
	editor.text_changed.connect(edit)
	editor.set_caret_line(mini(pos.y,editor.get_line_count()-1))
	editor.set_caret_column(pos.x)
	editor.scroll_vertical=scroll
	update_count()
	for i in 4:
		g.btn(app.SYMBOLS[i],706+i*64,609,56,49,letter.bind(i),"ghost",23,null,"letter"+str(i))
	g.txt(t("Alt + A O U S","Alt + A O U S"),984,605,190,57,20,g.MUTED,"body")
	g.btn(t("KI-Vorschläge","AI suggestions")+"   ↗",1185,608,356,51,review_ai,"ghost",20,null,"de_ai")
	notice=g.txt("",706,663,831,86,20,g.MUTED,"body")
	notice.text=t("Lokal im Spielstand gespeichert. Keine persönlichen Daten eingeben.","Stored in your local save. Leave out personal data.") if local() else t("Nur in dieser Sitzung. Lokales Speichern ist ausgeschaltet.","Session only. Local saving is off.")
	if not g.saved_ok:
		notice.text=t("Speichern fehlgeschlagen. Der letzte lokale Spielstand kann weiterhin den früheren Text enthalten.","Save failed. Your previous local save may still contain the earlier text.")
		notice.add_theme_color_override("font_color",g.RED)
	elif task.id in disabled_local:
		notice.text=t("Der Entwurf fehlt in neuen Spielständen. Eine ältere lokale Sicherung kann ihn noch enthalten.","New saves exclude the draft. An older local backup may still contain it.")
	g.btn(t("Alle Texte","All texts"),55,783,318,70,leave,"ghost",22,null,"de_all_texts")
	if rewrite:g.btn(t("Änderung ansehen","View change"),390,783,357,70,turn,"teal",22,null,"de_turn")
	var cta=t("Fassungen vergleichen","Compare drafts") if rewrite else t("Änderung aufdecken","Reveal change")
	g.btn(cta+"   /   Ctrl + Enter    ›",766,783,776,70,proceed,"gold",23,null,"de_proceed")
	editor.grab_focus()

func letter(i,upper=false):
	editor.grab_focus()
	var symbol=app.SYMBOLS[i]
	if upper or Input.is_key_pressed(KEY_SHIFT):symbol="ẞ" if i==3 else symbol.to_upper()
	editor.insert_text_at_caret(symbol)

func remember():
	if page=="write" and is_instance_valid(editor):
		pos=Vector2i(editor.get_caret_column(),editor.get_caret_line())
		scroll=editor.scroll_vertical
	if local() and g.wait_save:g.save_game()

func leave():
	remember()
	menu()

func update_count():
	count_label.text=t("%d Wörter    /    Ziel 100–150","%d words    /    Aim for 100–150")%count(row.text)

func edit():
	row.text=editor.text
	row.day=g.stamp
	update_count()
	if local():g.delay_save()

func warn(line):
	notice.add_theme_color_override("font_color",app.INK_RED)
	notice.text=line
	editor.grab_focus()

func proceed():
	if row.text.strip_edges().is_empty():
		warn(t("Schreibe zuerst deinen Text.","Write a draft first."))
		return
	remember()
	if row.first.is_empty():
		Trace.mark(g,"essay/"+task.id+"/brief",null,null,null,{"kind":"open","language":"de"})
		row.first=row.text
		if local():g.save_game()
		turn()
	elif row.first.strip_edges()==row.text.strip_edges():
		warn(t("Passe die Erstfassung an die geänderte Situation an.","Update the first draft to reflect the new situation."))
	else:
		Trace.mark(g,"essay/"+task.id+"/change",null,null,null,{"kind":"open","language":"de"})
		compare()

func turn():
	remember()
	page="turn"
	app.head(t("Ein Detail ändert sich","A detail changes"),task.title,write)
	var p=g.box(55,197,726,518,Color("202733"),g.CLEAR,1)
	g.tag(t("Ein möglicher Ausschnitt    /    Vor der Änderung","One sample passage    /    Before the change"),28,21,667,p,g.GREEN)
	g.txt(task.example,28,66,672,206,23,g.PAPER,"strong",p)
	g.line(28,289,672,p)
	g.txt(task.look,28,307,674,190,22,g.MUTED,"body",p)
	var q=g.box(800,197,742,518,Color("242e42"),g.CLEAR,1)
	g.tag(t("Neue Information","New information"),30,22,670,q,app.INK_RED)
	g.txt(task.change,30,69,676,181,27,g.PAPER,"strong",q)
	g.line(30,289,670,q)
	for i in 2:
		var skill=app.by_id[task.skills[i]]
		g.txt("%02d    /    "%(i+1)+skill.title,30,316+i*80,673,74,23,g.GREEN,"strong",q)
	g.txt(t("Deine Erstfassung bleibt zum Vergleich erhalten.","Your first draft is kept for comparison."),55,760,705,85,22,g.MUTED,"body")
	g.btn(t("Text überarbeiten","Revise your text")+"    /    Enter    ›",799,763,742,79,write,"gold",24,null,"de_revise")
	app.select("de_revise")

func compare():
	page="compare"
	app.head(t("Fassungen vergleichen","Compare drafts"),task.title,write)
	for i in 2:
		var x=55+755*i
		g.tag([t("Erstfassung","First draft"),t("Überarbeitung","Revision")][i],x,182,710,null,g.GREEN)
		var text=g.field(x,225,730,305,"",[row.first,row.text][i],null,true)
		text.editable=false
	g.txt(preload("res://learning/open_guides.gd").get_note("essay/"+task.id+"/change"),56,536,1484,102,22,g.PAPER,"strong")
	g.tag(t("Eigene Prüfung    /    Welche Form hast du warum geändert?","Self-review    /    Which form did you change and why?"),55,648,1472,null,app.INK_RED)
	editor=g.field(55,687,1486,62,t("Regel und konkretes Beispiel aus deinem Text","Rule and specific example from your text"),row.review)
	editor.max_length=280
	editor.text_submitted.connect(func(_value):reflect())
	notice=g.txt(t("Diese Notiz ist deine Einschätzung. Sie ändert keine Trefferquote.","This note records your judgement. It does not change your accuracy."),55,763,785,93,20,g.MUTED,"body")
	g.btn(t("Bearbeiten","Edit"),861,784,247,68,write,"ghost",21,null,"de_edit")
	g.btn(t("Notiz übernehmen","Keep reflection")+"    ›",1126,784,415,68,reflect,"gold",22,null,"de_reflect")
	editor.grab_focus()

func reflect():
	if editor.text.strip_edges().is_empty():
		warn(t("Erkläre eine Stelle aus deiner Überarbeitung.","Explain one change in your revision."))
		return
	row.review=editor.text.strip_edges()
	row.proof=row.text
	if local():g.save_game()
	menu()

func review_ai():
	if row.text.strip_edges().is_empty():
		warn(t("Schreibe zuerst deinen Text.","Write a draft first."))
		return
	remember()
	var prompt="Übung für fortgeschrittene deutsche Grammatik (Ziel C1–C2), kein Einstufungstest.\n"+task.source+"\n"+task.brief
	if row.first:prompt+="\nNeue Situation für die überarbeitete Fassung\n"+task.change
	g.mentor.open(g,"de",prompt,row.text,write)

func input(e):
	var k=e.keycode
	if k==KEY_ESCAPE:
		match page:
			"list":app.menu()
			"write":leave()
			_:write()
		return true
	if page=="turn" and k in [KEY_ENTER,KEY_KP_ENTER] and not g.keys.owner():
		write()
		return true
	if page=="write" and g.keys.owner()==editor:
		if e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed and k in [KEY_A,KEY_O,KEY_U,KEY_S]:
			letter([KEY_A,KEY_O,KEY_U,KEY_S].find(k),e.shift_pressed)
			return true
		if (e.ctrl_pressed or e.meta_pressed) and k in [KEY_ENTER,KEY_KP_ENTER]:
			proceed()
			return true
	return false
