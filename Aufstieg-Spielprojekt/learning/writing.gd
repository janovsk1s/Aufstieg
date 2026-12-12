extends RefCounted

## Original writing assignments in German. Save the texts only when the
## learner opts in. A review records judgments, never an exam result.
const LIMIT=300*60
const Marking=preload("res://learning/german_rubric.gd")
var owner
var hub:
	get:return owner.get_ref()
var g
var stage
var row={}
var index=0
var texts=["",""]
var scores=[]
var partner=false
var elapsed=0.
var paused=false
var storing=false
var source_open=false
var clock
var counter
var source
var draft
var labels=[]
var note
var regex=RegEx.new()
var text_pos=[[],[]]
var reading_pos=[0.,0.]

func _init():
	regex.compile("[\\p{L}\\p{N}]+(?:[-’'][\\p{L}\\p{N}]+)*")

func count_words(value):
	return regex.search_all(value).size()

func open(studio):
	owner=weakref(studio)
	g=studio.g
	menu()

func draft_for(id):
	return g.s.get("essays",{}).get(id,{})

func menu():
	paused=false
	stage="select"
	texts=["",""]
	row={}
	hub.header(g.loc("DEUTSCH   /   SCHREIBEN"),g.loc("2 Texte   /   300 Minuten"),hub.menu)
	for i in 4:
		var pack=hub.packages[i]
		var b=g.btn("",49+(i%2)*762,162+int(i/2)*221,739,201,choose.bind(pack),"ghost",22,null,"packet"+str(i))
		g.box(0,0,739,5,g.ACC.de,g.CLEAR,0,b)
		g.tag(g.loc("Paket")+"   /   0"+str(i+1),25,19,290,b,g.ACC.de)
		var status=g.loc("Entwurf gespeichert") if draft_for(pack.id) else hub.label(pack.id)
		g.txt(status,348,15,358,44,21,g.GREEN,"strong",b,2)
		g.txt(pack.title,25,57,645,71,37,g.PAPER,"title",b)
		g.txt(pack.tasks[0].genre+"    +    "+pack.tasks[1].genre,26,135,606,46,24,g.MUTED,"strong",b)
		g.glyph("arrow",662,139,30,30,g.PAPER,b)
	g.txt(g.loc("Wähle ein Paket und bearbeite beide Texte auf Deutsch. Plane Zeit für die Lektüre und die Überarbeitung ein. Bei der Prüfung wählst du eines von drei Paketen."),52,632,976,176,25,g.PAPER)
	g.txt(g.loc("Eigene Texte und fiktive Quellen. Die Wortzählung ist eine Orientierung. Eine zweite Person sollte deine Texte mit dem offiziellen Raster prüfen."),1069,631,473,181,22,g.MUTED)
	if g.keys.keyboard:g.keys.select(g.hooks.packet0)

func choose(pack):
	row=pack
	stage="choose"
	hub.header(pack.title,g.loc("Deutsch   /   Textpaar"),menu)
	var d=draft_for(row.id)
	for i in 2:
		var item=pack.tasks[i]
		var p=g.box(49+762*i,163,739,283,Color("20242c"),g.CLEAR,3)
		g.tag(g.loc("Text")+" "+str(i+1)+"     /     "+range_text(item),30,26,680,p,g.ACC.de)
		g.txt(item.genre,30,74,677,76,45,g.PAPER,"title",p)
		g.txt(item.headline,31,162,678,72,26,g.MUTED,"body",p)
	g.txt(g.loc("Beim lokalen Speichern stehen beide Texte im Klartext im Spielstand und in seiner Sicherung. Spätere Änderungen werden automatisch gespeichert. Verwende keine persönlichen Daten."),52,475,969,162,23,g.PAPER)
	if d:
		g.txt(g.loc("Gespeicherter Entwurf   /   %d + %d Wörter")%[count_words(d.texts[0]),count_words(d.texts[1])],1050,478,493,137,24,g.GREEN,"strong",null,2)
		g.btn(g.loc("Entwurf entfernen …"),49,684,643,85,confirm_delete,"ghost",24,null,"writing_remove")
		g.btn(g.loc("Entwurf fortsetzen   ›"),725,684,816,85,start.bind(true),"gold",25,null,"writing_saved")
	else:
		g.btn(g.loc("Nur für diese Sitzung"),49,684,643,85,start.bind(false),"ghost",24,null,"writing_private")
		g.btn(g.loc("Starten und lokal speichern   ›"),725,684,816,85,start.bind(true),"gold",25,null,"writing_saved")
	g.txt(g.loc("Strg + S aktiviert die lokale Speicherung auch während des Schreibens."),52,785,1438,58,21,g.MUTED,"body")
	if g.keys.keyboard:g.keys.select(g.hooks.writing_saved)

func confirm_delete():
	stage="delete"
	hub.header(g.loc("ENTWURF ENTFERNEN"),row.title,choose.bind(row))
	g.txt(g.loc("Beide Texte und die zugehörigen Notizen aus dem aktuellen Spielstand entfernen? In älteren Sicherungen kann eine Kopie bestehen bleiben."),154,247,1292,181,32,g.PAPER,"strong",null,1)
	g.btn(g.loc("Entwurf entfernen"),202,542,529,86,remove_draft,"bad",25,null,"writing_delete")
	g.btn(g.loc("Behalten"),766,542,621,86,choose.bind(row),"gold",25,null,"writing_cancel")
	if g.keys.keyboard:g.keys.select(g.hooks.writing_cancel)

func remove_draft():
	g.s.essays.erase(row.id)
	g.save_game()
	menu()

func range_text(item):
	return "%d–%d "%[int(item.words)*9/10,int(item.words)*11/10]+g.loc("Wörter")

func start(local):
	storing=local
	paused=false
	source_open=false
	reading_pos=[0.,0.]
	text_pos=[[],[]]
	var saved=draft_for(row.id) if local else {}
	texts=saved.get("texts",["",""]).duplicate()
	index=int(saved.get("part",0))
	elapsed=float(saved.get("elapsed",0.))
	scores=saved.get("scores",[[-1,-1,-1,-1],[-1,-1,-1,-1]]).duplicate(true)
	partner=saved.get("partner",false)
	show()
	if local:save(true)

func save(immediate=false):
	if not storing:return
	if not g.s.has("essays"):g.s.essays={}
	g.s.essays[row.id]={"part":index,"texts":texts.duplicate(),"elapsed":int(elapsed),"scores":scores.duplicate(true),"partner":partner}
	if immediate:g.save_game()
	else:g.delay_save()

func enable_save():
	storing=true
	save(true)
	if stage=="write" and not paused:update_count()

func back():
	match stage:
		"select":hub.menu()
		"choose":menu()
		"delete":choose(row)
		"review":show()
		"write":
			if paused:resume()
			else:pause()

func show():
	stage="write"
	paused=false
	var item=row.tasks[index]
	hub.header(row.title,g.loc("Text")+"    /    "+str(index+1)+"    /    "+item.genre,pause)
	labels=[]
	for i in 2:
		var b=g.btn("",49+i*457,143,442,61,switch.bind(i),"teal" if i==index else "ghost",22,null,"text"+str(i))
		labels.append(g.txt("",14,0,414,61,21,g.PAPER,"strong",b,1))
	clock=g.txt("",1010,139,529,70,30,g.GREEN,"strong",null,2)
	update_time()
	var p=g.box(49,222,665,509,Color("20242c"),g.CLEAR,3)
	g.btn(g.loc("Auftrag"),17,16,207,54,read.bind(false),"ghost" if source_open else "teal",20,p,"brief")
	g.btn(g.loc("Quelle"),237,16,197,54,read.bind(true),"teal" if source_open else "ghost",20,p,"source")
	g.tag("F6",469,28,149,p,g.ACC.de)
	source=g.field(17,84,631,406,"",reading(),p,true)
	source.editable=false
	if source_open:source.scroll_vertical=reading_pos[index]
	draft=g.field(732,222,817,509,g.loc("Schreibe hier deinen Text. Setze Leerzeilen zwischen die Absätze."),texts[index],null,true)
	restore_cursor()
	draft.text_changed.connect(typed)
	counter=g.txt("",50,739,814,46,22,g.PAPER,"strong")
	note=g.txt("",855,738,693,49,20,g.MUTED,"strong",null,2)
	update_count()
	g.btn(g.loc("Pause"),49,797,182,64,pause,"ghost",21,null,"writing_pause")
	g.btn(g.loc("Text wechseln    /    F4"),245,797,392,64,switch.bind(1-index),"ghost",21,null,"switch_text")
	g.btn(g.loc("Speichern    /    Strg + S"),651,797,407,64,enable_save,"ghost",21,null,"save_text")
	g.btn(g.loc("Beide Texte prüfen   ›"),1072,797,478,64,review,"gold",23,null,"writing_check")
	if g.keys.keyboard:draft.grab_focus()

func reading():
	var item=row.tasks[index]
	if source_open:return item.headline+"\n"+item.source+" · Fiktiver Übungstext"+"\n\n"+item.body
	return item.genre+"    /    "+range_text(item)+"\n\n"+item.instructions+"\n\n"+g.loc("Quelle")+"    /    "+item.headline

func remember():
	if stage!="write" or paused or not is_instance_valid(draft):return
	text_pos[index]=[draft.get_caret_line(),draft.get_caret_column(),draft.scroll_vertical]
	if source_open:reading_pos[index]=source.scroll_vertical

func restore_cursor():
	var pos=text_pos[index]
	if pos.size()==3:
		draft.set_caret_line(pos[0])
		draft.set_caret_column(pos[1])
		draft.scroll_vertical=pos[2]

func read(original):
	if source_open:reading_pos[index]=source.scroll_vertical
	if source_open!=original:
		var a=g.hooks.source
		var b=g.hooks.brief
		for state in ["normal","hover","pressed"]:
			var theme=a.get_theme_stylebox(state)
			a.add_theme_stylebox_override(state,b.get_theme_stylebox(state))
			b.add_theme_stylebox_override(state,theme)
	source_open=original
	source.text=reading()
	source.scroll_vertical=reading_pos[index] if original else 0.
	source.grab_focus()

func switch(i):
	if index==i:return
	typed()
	remember()
	index=i
	source_open=false
	g.no_anim=true
	show()
	save()

func typed():
	if texts[index]==draft.text:return
	texts[index]=draft.text
	scores[index]=[-1,-1,-1,-1]
	partner=false
	save()
	update_count()

func update_count():
	note.add_theme_color_override("font_color",g.MUTED)
	var total=0
	var complete=true
	for i in 2:
		var n=count_words(texts[i])
		total+=n
		if n==0:complete=false
		labels[i].text="%d    %s    /    %d    /    %s"%[i+1,row.tasks[i].genre,n,range_text(row.tasks[i])]
	counter.text=g.loc("%d Wörter insgesamt   /   Ziel 810–990")%total
	if not complete:counter.text+="    ·    "+g.loc("Beide Texte beginnen")
	note.text=g.loc("Lokale Speicherung aktiv") if storing else g.loc("Nur diese Sitzung   /   nicht gespeichert")
	if storing and not g.saved_ok:note.text=g.loc("Speichern fehlgeschlagen. Ordner prüfen!")

func update_time():
	var secs=LIMIT-int(elapsed)
	clock.text=("%s%d:%02d   /   300 min"%["+" if secs<=0 else "",absi(secs)/60,absi(secs)%60])
	clock.add_theme_color_override("font_color",g.GREEN if secs>0 else g.SUN)

func tick(delta):
	if stage!="write" or paused:return
	var previous=int(elapsed)
	elapsed+=delta
	if int(elapsed)!=previous:
		update_time()
		if int(elapsed)%60==0:save()

func input(e):
	if stage!="write" or paused or not (e is InputEventKey and e.pressed):return false
	if e.keycode==KEY_F4 and not e.alt_pressed:
		if not e.echo:switch(1-index)
		return true
	if e.keycode==KEY_F6:
		if not e.echo:read(not source_open)
		return true
	if e.ctrl_pressed and e.keycode==KEY_S:
		if not e.echo:enable_save()
		return true
	return false

func pause():
	if paused or stage!="write":return
	typed()
	remember()
	paused=true
	save(true)
	hub.header(g.loc("PAUSE"),row.title,resume)
	var info=g.loc("Der Entwurf ist lokal gespeichert. Du kannst im selben Paket weiterschreiben.") if storing and g.saved_ok else g.loc("Beim Verlassen gehen ungespeicherte Texte verloren.")
	g.txt(info,156,246,1286,156,32,g.PAPER,"strong",null,1)
	g.btn(g.loc("Zur Paketauswahl") if storing and g.saved_ok else g.loc("Ungespeichert verlassen"),146,513,470,81,menu,"ghost",22,null,"writing_leave")
	g.btn(g.loc("Lokal speichern"),639,513,365,81,pause_save,"teal",22,null,"writing_keep")
	g.btn(g.loc("Fortsetzen   ›"),1029,513,430,81,resume,"gold",24,null,"writing_resume")
	if g.keys.keyboard:g.keys.select(g.hooks.writing_resume)

func pause_save():
	enable_save()
	paused=false
	pause()

func resume():
	show()

func review():
	if stage=="write":
		typed()
		remember()
		if count_words(texts[0])==0 or count_words(texts[1])==0:
			note.text=g.loc("Schreibe zuerst in beiden Textfeldern.")
			note.add_theme_color_override("font_color",g.SUN)
			return
		save(true)
	stage="review"
	var item=row.tasks[index]
	hub.header(g.loc("TEXTE VERGLEICHEN"),g.loc("Selbsteinschätzung   /   keine Note"),show)
	for i in 2:
		var words=count_words(texts[i])
		var target=int(row.tasks[i].words)
		var fits=words>=target*9/10 and words<=target*11/10
		var b=g.btn("",49+i*497,142,478,61,review_part.bind(i),"teal" if i==index else "ghost",21,null,"review"+str(i))
		g.txt(str(i+1)+"    "+row.tasks[i].genre+"    /    "+str(words)+"    /    "+range_text(row.tasks[i]),12,0,452,61,21,g.PAPER if fits else g.SUN,"strong",b,1)
	g.btn(g.loc("Weiter schreiben"),1041,142,508,61,show,"ghost",22,null,"edit_pair")
	var sample=g.field(49,223,671,349,"",texts[index],null,true)
	sample.editable=false
	g.txt(item.look,49,583,671,133,22,g.PAPER,"body")
	var right=g.box(742,223,806,491,Color("20242c"),g.CLEAR,3)
	g.tag(g.loc("Markiere jede Dimension für beide Texte"),21,14,759,right,g.ACC.de)
	var guide=g.loc("0  verfehlt    /    1  überwiegend    /    2  ganz    /    3  darüber    /    4  weit darüber")
	g.txt(guide,22,47,766,54,19,g.MUTED,"strong",right)
	for i in 4:
		g.txt(g.loc(Marking.DIMENSIONS[i]),23,118+64*i,263,55,21,g.PAPER,"strong",right)
		for j in 5:
			var kind=("bad" if j==0 else "teal") if scores[index][i]==j else "dark"
			g.btn(str(j),287+j*98,118+i*64,91,54,rate.bind(i,j),kind,22,right,"rate%d_%d"%[i,j])
	var complete=all_marked()
	g.txt(summary(),22,377,765,98,20,g.MUTED,"body",right)
	g.btn(g.loc("Zweite Person") if partner else g.loc("Selbst verglichen"),49,760,371,78,switch_reviewer,"teal" if partner else "ghost",21,null,"writing_partner")
	g.txt(g.loc("Gelbe Wortzahl außerhalb des Zielbereichs. Besprich Ausgleich und Gewichtung mit einer Fachperson."),443,735,654,68,19,g.MUTED)
	g.btn(g.loc("Beurteilungsanleitung") + "   ↗",445,813,639,50,g.link_to.bind(Marking.GUIDE),"ghost",19,null,"rubric_source")
	g.btn(g.loc("Eintrag speichern   ›") if complete else g.loc("Zum anderen Text   ›"),1111,760,438,78,complete_review,"gold",22,null,"finish_pair")

func review_part(i):
	index=i
	g.no_anim=true
	review()
	if g.keys.keyboard:g.keys.select(g.hooks["review"+str(i)])

func rate(dimension,level):
	scores[index][dimension]=level
	save()
	g.no_anim=true
	review()
	if g.keys.keyboard:g.keys.select(g.hooks["rate%d_%d"%[dimension,level]])

func switch_reviewer():
	partner=not partner
	g.no_anim=true
	review()
	if g.keys.keyboard:g.keys.select(g.hooks.writing_partner)

func all_marked():
	return Marking.rated_count(scores)==8

static func groups(marks):
	return Marking.groups(marks)

func summary():
	return Marking.summary(g,scores)

func complete_review():
	if not all_marked():
		review_part(1-index)
		return
	save(true)
	hub.record(row.id,"written","de",elapsed,{"words":[count_words(texts[0]),count_words(texts[1])],"ratings":scores.duplicate(true),"partner":partner})
	menu()
