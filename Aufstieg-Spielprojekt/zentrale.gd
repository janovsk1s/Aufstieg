extends "res://laden.gd"

const Practice=preload("res://sprint/dauerlauf.gd")
var history_origin="study"
var studio=preload("res://learning/studio.gd").new()
const LEARN=preload("res://sprint/gedaechtnis.gd")
const TOWN=preload("res://sprint/stadt.gd")
const GAMEPLAY=preload("res://sprint/kurs.gd")
var memory=LEARN.new()
var city
var runner
var review_return="home"
var launch_page="home"
var log_offset=0

func load_sprint():
	memory.setup(self,lang)

func home_view():
	page("home")
	var p=memory.profile
	var conf=p.config
	var continuing=not p.current.is_empty()
	var track=p.current.subject if continuing else memory.sprint_subject()
	var home_buttons=[]
	glyph("logo",69,39,72,72,INK)
	txt(loc("WIEN"),159,48,141,48,41,INK,"title")
	box(280 if english else 243,60,3,28,INK,CLEAR,0)
	txt("2091",297 if english else 260,48,141,48,41,INK,"title")
	language_button(935,42,193,61)
	var drill=btn("",1141,42,239,61,quick_practice,"dark",22,null,"quick")
	var badge=box(13,13,35,35,SUN,CLEAR,3,drill)
	txt("P",0,-1,35,35,21,INK,"strong",badge,1)
	txt(loc("Praxisprobe"),62,2,162,55,24,PAPER,"strong",drill)
	drill.tooltip_text=loc("93 Lernziele   /   Selbst lösen und auf einen neuen Fall anwenden")
	var snd=btn("",1393,42,63,61,toggle_all_audio,"dark",20,null,"sound")
	glyph("sound" if sound or show_music else "mute",16,15,32,32,PAPER,snd)
	var opts=btn("",1466,42,63,61,go.bind("options"),"dark",22,null,"options")
	glyph("cog",15,14,33,33,PAPER,opts)
	snd.tooltip_text=loc("Ton umschalten")
	opts.tooltip_text=loc("Einstellungen")
	var title=txt("AUFSTIEG",59,127,702,221,183,INK,"race")
	var measured=face.race.get_string_size("AUFSTIEG",HORIZONTAL_ALIGNMENT_LEFT,-1,183).x
	title.scale.x=621./measured
	title.autowrap_mode=TextServer.AUTOWRAP_OFF
	var subhead=box(73,354,59,7,ORANGE,CLEAR,0)
	txt(loc("ÜBER DEN DÄCHERN VON WIEN"),147,334,588,46,25,INK,"strong")
	if moving and not auto:
		subhead.scale.x=.03
		subhead.create_tween().tween_property(subhead,"scale:x",1.,.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var x=72
	var hero=btn("",x,425,546,91,go.bind("sprint"),"blank",25,null,"sprint")
	box(5,6,546,91,INK,CLEAR,0,hero)
	var plate=box(0,0,546,91,SUN,INK,0,hero,0,2)
	var call=loc("WEITERLAUFEN") if continuing else loc("SPRINT STARTEN")
	glyph("play",25,28,33,33,INK,plate)
	txt(call,78,3,364,82,49,INK,"race",plate)
	glyph("rush",450,18,65,56,INK,plate)
	hero.mouse_entered.connect(func():plate.position=Vector2(-2,-2);play("hoover",-7))
	hero.mouse_exited.connect(func():plate.position=Vector2.ZERO)
	home_buttons.append(hero)

	var configure=btn("",x,538,552,54,go.bind("setup"),"blank",24,null,"setup")
	glyph("sliders",3,11,30,30,INK,configure,2.7)
	var route_text=memory.subject_label(track)+"     /     "+loc(LEARN.PACE[int(conf.pace)])
	if conf.assist:route_text+=loc("  +  Laufhilfe")
	txt(route_text,52,1,422,51,25,INK,"strong",configure)
	glyph("chev",519,14,22,22,INK,configure,3.)
	home_buttons.append(configure)

	box(x,602,550,2,Color("14171c52"),CLEAR,0)
	for i in 4:
		var job=[[loc("Fachspiele"),"games","bolt","Q   W   E   R"],[loc("Stadtplan"),"map","routes",loc("77 Missionen")],[loc("Lernzentrale"),"study","book",loc("Tempo & Treffer")],[loc("Dauerlauf"),"training","rush",loc("I    /    Adaptiv") if p.practice.is_empty() else loc("I    /    Weiter")]][i]
		var y=605+i*51
		var b=btn("",x,y,551,50,go.bind(job[1]),"blank",24,null,job[1])
		if i==0:b.tooltip_text=loc("Q   Kopfrechnen auf Zeit      W   Deutsch      E   Englisch      R   BWRW")
		glyph(job[2],1,10,30,30,INK,b,2.8)
		txt(job[0].to_upper(),54,0,265,49,34,INK,"title",b)
		txt(job[3],294,1,199,49,20,Color("45464b"),"strong",b,2)
		glyph("arrow",514,11,28,28,INK,b,3.)
		home_buttons.append(b)

	for i in range(1,home_buttons.size()):
		var b=home_buttons[i]
		var bar=box(0,b.size.y-4,0,4,INK,CLEAR,0,b)
		b.mouse_entered.connect(home_line.bind(bar,b,true))
		b.mouse_exited.connect(home_line.bind(bar,b,false))
	var hint=loc("5 Tore    /    5 Aufgaben")
	if continuing:
		hint="Checkpoint    /    "+str(p.current.results.size())+loc(" von 5 Toren")
	elif int(p.runs)>0:hint=loc("Bestwert    /    %05d Pkt.")%int(p.best)
	var info=btn("",72,814,521,49,go.bind("guide"),"blank",22,null,"guide")
	var hot=box(0,6,37,37,INK,CLEAR,2,info)
	txt("F1",0,-1,37,37,19,PAPER,"strong",hot,1)
	txt(loc("So spielst du"),52,1,159,47,22,INK,"strong",info)
	txt(hint,216,1,300,47,20,INK,"body",info)

	var checks=praxis.Evidence.due(self).size()
	var agenda=btn("",1047,762,482,97,go.bind("today"),"dark",22,null,"today")
	box(0,0,7,97,SUN,CLEAR,0,agenda)
	txt(loc("T    Heute   ›").to_upper(),24,5,392,46,29,SUN,"strong",agenda)
	txt(loc("%d spätere Aufgaben fällig")%checks if checks else loc("Üben, prüfen, planen"),24,46,393,40,21,PAPER,"strong",agenda)
	glyph("arrow",418,31,34,34,SUN,agenda)

	if restored:home_hint=loc("Sicherung geladen. Der letzte Spielstand war nicht lesbar.")
	show_hint()

func home_line(line_node,b,show):
	if show:play("hoover",-8)
	if line_node.has_meta("move"):
		var old=line_node.get_meta("move")
		if is_instance_valid(old) and old.is_valid():old.kill()
	var width=b.size.x if show else 0
	if not moving:
		line_node.size.x=width
		return
	var tw=line_node.create_tween()
	line_node.set_meta("move",tw)
	tw.tween_property(line_node,"size:x",width,.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func quick_practice():
	plan_filter=false
	open_course(pf)
	if keys.keyboard and hooks.has("praxis0"):keys.select(hooks.praxis0)

func home_key(code):
	if code==KEY_I:
		go("training")
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		var f=get_viewport().gui_get_focus_owner()
		if is_instance_valid(f) and f is Button and f.is_visible_in_tree():f.pressed.emit()
		else:hooks.sprint.pressed.emit()
		return true
	if code in [KEY_F1,KEY_H]:
		go("guide")
		return true
	return false

func toggle_all_audio():
	if sound or show_music:
		s["old_audio"]=[sound,show_music]
		sound=false
		show_music=false
	else:
		var mode=s.get("old_audio",[true,true])
		sound=mode[0]
		show_music=mode[1]
		play("touch")
	update_music(false)
	save_game()
	no_anim=true
	go("home")

func layout_header(title,subtitle,where="home"):
	page("map",.67)
	var b=btn("",51,40,68,64,go.bind(where),"dark",22,null,"back")
	glyph("back",15,14,36,36,SUN,b,3.)
	txt(title,147,21,948,92,68,PAPER,"race")
	txt(subtitle,152,108,1242,41,23,MUTED,"body")
	glyph("logo",1457,32,81,81,SUN)
	box(53,172,1494,2,BORDER,CLEAR,0)

func settings_row(label,key,values,labels,y,width,start,disabled=false):
	var config=memory.profile.config
	var slot=(width-12*(values.size()-1))/values.size()
	txt(label,start,y,245,65,27,PAPER,"strong")
	for i in values.size():
		var locked=key=="suit" and memory.profile.runs<LEARN.TARGETS[i]
		var desc=loc(labels[i])
		if locked:desc+="  ·  "+str(LEARN.TARGETS[i])+(loc(" Lauf") if LEARN.TARGETS[i]==1 else loc(" Läufe"))
		var selected=(memory.sprint_subject() if key=="subject" else config[key])==values[i]
		if key=="subject" and disabled:selected=memory.profile.current.subject==values[i]
		var kind="gold" if selected else ("off" if locked or disabled else "ghost")
		var b=btn(desc,start+225+i*(slot+12),y,slot,65,set_cfg.bind(key,values[i]),kind,21,null,key+str(i))
		if disabled:b.disabled=true

func setup_view():
	layout_header(loc("DEIN SPRINT"),loc("Fünf Tore auf 1,16 km. Deine Zielzeiten stellst du in der Lernzentrale unter „Tempo & Treffer“ ein."))
	var p=memory.profile
	var c=p.config
	var running=not p.current.is_empty()
	settings_row(loc("Fach"),"subject",["","ma","de","en","bw"],[loc("Alle Fächer"),loc("Mathematik"),loc("Deutsch"),loc("Englisch"),loc("BWRW")],211,1256,57,running)
	settings_row(loc("Tempo"),"pace",[0,1,2],[loc("Locker"),"Flow","Rush"],306,733,57)
	var pace_notes=[loc("Weniger Tempo, viel Platz für den nächsten Sprung."),loc("Schnelle Strecke. F8 pausiert die Frage am Tor."),loc("Schlag Fuchs bis zur Zielflagge für +100. Beim Antworten ruht das Rennen.")]
	txt(pace_notes[c.pace],1049,300,488,79,22,MUTED,"body")
	settings_row(loc("Laufhilfe"),"assist",[false,true],[loc("Selbst laufen"),loc("Automatisch")],401,733,57)
	txt(loc("Mit Laufhilfe übernimmt das Spiel Hindernisse und Spurwechsel. Die Tore löst du selbst."),1049,394,488,82,21,MUTED,"body")
	settings_row(loc("Tore"),"recall",[false,true],[loc("Schnelle Auswahl"),loc("Erst selbst lösen")],496,733,57)
	txt(loc("Bei „Erst selbst lösen“ bleiben die drei Antworten verdeckt, bis du sie einblendest."),1049,489,488,82,21,MUTED,"body")
	settings_row(loc("Licht"),"sky",[0,1,2],LEARN.LIGHT,591,535,57)
	var helper=btn(loc("Hinweise   ·   ")+(loc("Ein") if c.signals else loc("Aus")),839,591,328,65,set_cfg.bind("signals",not c.signals),"teal" if c.signals else "ghost",21,null,"signals")
	helper.tooltip_text=loc("Zeigt beim Laufen die passende Taste vor einem Hindernis.")
	btn(loc("Kamerabewegung   ·   ")+(loc("Ein") if moving else loc("Aus")),1184,591,354,65,change_motion,"teal" if moving else "ghost",21,null,"motion")
	settings_row(loc("Jacke"),"suit",[0,1,2,3],LEARN.SKINS,686,1256,57)
	if running:
		btn(loc("Sprint neu beginnen"),56,793,337,68,go.bind("reset_run"),"ghost",21,null,"reset")
		txt(loc("Zum Fachwechsel neu starten. Bisherige Antworten bleiben gespeichert."),418,781,592,92,20,MUTED,"body")
	else:
		btn(loc("So spielst du"),56,793,314,68,go.bind("guide"),"ghost",22,null,"guide")
		if memory.sprint_subject() in CODES:
			var i=CODES.find(memory.sprint_subject())
			btn(loc(GAMES[i])+"    /    "+loc(GAME_TASKS[i])+"    ›",404,793,638,68,go.bind(FIELDS[i]),"teal",22,null,"subjectgame")
		else:txt(loc("Die Jacken schaltest du mit abgeschlossenen Läufen frei."),403,786,648,82,21,MUTED,"body")
	btn(loc("Weiterlaufen   ›") if running else loc("Sprint starten   ›"),1095,791,443,72,go.bind("sprint"),"gold",27,null,"sprint")

func change_motion():
	moving=not moving
	save_game()
	no_anim=true
	go(screen)

func set_cfg(key,value):
	memory.profile.config["subject_en" if key=="subject" and english else key]=value
	save_game()
	no_anim=true
	go(screen)

func reset_view():
	page("map",.67)
	var p=panel(347,245,906,410)
	txt(loc("NEU STARTEN?"),42,25,820,85,62,PAPER,"race",p)
	txt(loc("Dein aktueller Lauf wird durch eine neue Strecke ersetzt. Die Punkte dieses Laufs verfallen. Abgegebene Antworten und deine Wiederholungen bleiben erhalten."),44,112,798,144,26,MUTED,"body",p)
	btn(loc("Abbrechen"),45,300,349,69,go.bind("setup"),"ghost",23,p,"back")
	btn(loc("Lauf zurücksetzen"),416,300,445,69,reset_route,"gold",23,p,"confirm")

func reset_route():
	memory.profile.current={}
	save_game()
	go("setup")

func guide_view():
	layout_header(loc("SO SPIELST DU"),loc("Bring die Sendung über fünf Wiener Viertel zur Zielbrücke. Grün lädt deinen Boost."),launch_page)
	var keys=[["A   D",loc("Spur wechseln"),loc("Mit A und D oder den Pfeiltasten weichst du den roten Sperren aus.")],
		[loc("LEER"),loc("Springen"),loc("Spring über orange Hürden. W, Pfeil nach oben oder ein Linksklick gehen auch.")],
		["SHIFT",loc("Rutschen"),loc("Mit Shift rutschst du unter blauen Balken durch. S, Pfeil nach unten oder Rechtsklick gehen auch.")],
		[loc("STRG"),"Boost",loc("Sammle sechs grüne Zellen. Mit Strg zündest du den Boost. Sprungfelder heben dich ab.")],
		["Q W E",loc("Tor wählen"),loc("Q links, W Mitte, E rechts. F hält die Tore verdeckt. Richtig getippte Zahlen zählen sofort.")],
		["ESC","Pause",loc("Du kannst jederzeit langsamer werden oder die Laufhilfe einschalten. Eine Kollision beendet keinen Lauf.")]]
	for i in 6:
		var item=keys[i]
		var b=box(54+i%2*756,204+int(i/2)*164,732,151,Color("1c212bf9"),CLEAR,0)
		var k=box(22,25,125,98,INK,BORDER,3,b)
		txt(item[0],1,0,123,98,38,SUN,"title",k,1)
		txt(item[1],175,14,541,45,33,PAPER,"title",b)
		txt(item[2],176,58,521,79,22,MUTED,"body",b)
	txt(loc("Im Menü wählst du mit Tab oder Pfeiltasten und bestätigst mit Enter. I öffnet den Dauerlauf am Start. F8 pausiert die Frage. Mit G markierst du einen Treffer als geraten."),55,704,912,143,23,PAPER,"body")
	btn(loc("Anpassen"),1041,765,211,79,go.bind("setup"),"ghost",22,null,"setup")
	btn(loc("Los   ›"),1269,765,270,79,go.bind("sprint"),"gold",27,null,"sprint")

func study_view():
	layout_header(loc("LERNZENTRALE"),loc("Hier findest du deine Sprints, die anspruchsvolleren Fälle und deine Prüfungsvorbereitung."))
	timing.prune()
	btn(loc("T    Heute   ›"),661,38,198,68,go.bind("today"),"ghost",22,null,"today")
	btn(loc("P    Praxisprobe    ›"),873,38,199,68,quick_practice,"teal",23,null,"quick")
	btn(loc("Tempo & Treffer    ›"),1084,38,327,68,go.bind("timing"),"gold",23,null,"timing")
	var p=memory.profile
	var links=[
		[loc("Torverlauf"),str(int(p.total))+loc(" Antworten    /    ")+str(memory.outstanding())+loc(" Themen zum Wiederholen"),"history","bolt"],
		["Journal",str(count_mark("seal"))+loc(" Siegel    /    Versuche, Rivalen und Notizen"),"book","book"],
		[loc("Lernplan"),loc("Wochenziel, Stoff, Schichten und Termine"),"plan","routes"],
		[loc("Prüfsaal"),loc("Simulationen, Nachweise und Zeitkontrolle"),"exam","time"],
		[loc("Stadtplan"),loc("77 Missionen, Fachspiele, Stadtpost und Laden"),"map","flag"],
		[loc("Wie du übst"),loc("Abruf, Rückmeldung und Forschung zum Lernen"),"science","eye"]]
	for i in 6:
		var item=links[i]
		var b=btn("",54+(i%2)*758,221+int(i/2)*205,730,180,go.bind(item[2]),"ghost",25,null,item[2])
		glyph(item[3],29,42,53,53,SUN,b,3.)
		txt(item[0].to_upper(),115,23,530,70,50,PAPER,"race",b)
		txt(item[1],118,91,542,64,23,MUTED,"body",b)
		glyph("arrow",662,66,37,37,PAPER,b,3.)

func science_view(advanced=false):
	layout_header(loc("WIE DU ÜBST"),loc("Diese Studien untersuchen Lernmethoden. Die Wirkung von Aufstieg selbst wurde bisher nicht in einer Studie gemessen."),play_origin)
	var principles=[
		["01",loc("Erst selbst lösen"),loc("Überlege dir vor der Auswahl eine eigene Antwort. Blende die Lösungen mit „Erst selbst lösen“ aus. Zahlen kannst du direkt eintippen."),loc("Yang u. a.  ·  2021"),"https://pubmed.ncbi.nlm.nih.gov/33683913/"],
		["02",loc("Die Lösung prüfen"),loc("Jedes Tor zeigt dir die Lösung und den Grund. Wenn du geraten hast, markiere die Antwort. Das Thema erhält dann Vorrang."),"Butler & Roediger  ·  2008","https://pubmed.ncbi.nlm.nih.gov/18491500/"],
		["03",loc("Mit Abstand wiederkommen"),loc("Nach Erfolg wird das Thema frühestens morgen fällig. Sichere spätere Antworten verlängern den Abstand. Die genauen Abstände sind eine Spielregel."),loc("Cepeda u. a.  ·  2006"),"https://pubmed.ncbi.nlm.nih.gov/16719566/"],
		["04",loc("Anders anwenden"),loc("Ein zweites Beispiel verändert die Situation. Im zugehörigen Stadtfall erklärst du deinen Weg selbst und wendest ihn auf eine neue Aufgabe an."),loc("Butler u. a.  ·  2017"),"https://pubmed.ncbi.nlm.nih.gov/29265856/"],
		["05",loc("Erst sicher, dann schnell"),loc("Übe neue Rechenwege ohne Uhr. Starte den Ringflug auf Zeit, wenn du den Weg beherrschst. Die Empfehlung stammt aus der Forschung mit Kindern."),loc("McNeil u. a.  ·  2025"),"https://pubmed.ncbi.nlm.nih.gov/40297988/"],
		["06",loc("Gezielt üben"),loc("Der Dauerlauf nutzt deine Fehler und die Zeiten richtiger Antworten. Langsam gelöst bleibt richtig. Die Auswahlregeln wurden für dieses Spiel entwickelt."),loc("Mettler u. a.  ·  2016"),"https://pubmed.ncbi.nlm.nih.gov/27123574/"]]
	if advanced:
		principles=[
			["07",loc("Die Methode prüfen"),loc("Nach einem Fehler im Ringflug zeigt W den Rechenweg. Finde den ersten Schritt, bei dem dein Weg abweicht. Probiere mit A ein neues Beispiel."),loc("Barbieri u. a.  ·  2023"),"https://link.springer.com/article/10.1007/s10648-023-09745-1"],
			["08",loc("Rechnen mit Abstand"),loc("Wähle unter „Heute“ eine fällige Aufgabe. Wiederholungen am selben Tag verlängern in der Rechenwerkstatt den Abstand zum nächsten Abruf nicht."),loc("Murray u. a.  ·  2025"),"https://link.springer.com/article/10.1007/s10648-025-10035-1"],
			["09",loc("Die Strategie wählen"),loc("Im Alltagscheck löst du sieben Aufgaben ohne Hinweis auf die Rechenart. Erst am Ende siehst du die Erklärungen. Übe neue Verfahren vorher einzeln."),loc("Rohrer u. a.  ·  2020"),"https://doi.org/10.1037/edu0000367"],
			["10",loc("Ohne Vorlage"),loc("Klappt es auch mit anderen Zahlen, neuen Quellen oder einer unerwarteten Rückfrage? Prüfe deinen Weg mit fremden Aufgaben und lass offene Antworten gegenlesen."),"Pan & Rickard  ·  2018","https://pubmed.ncbi.nlm.nih.gov/29733621/"],
			["11",loc("Treffer und Tempo"),loc("Unter „Heute“ misst der Signaltest Zeit und Fehler getrennt. Nur richtige erste Eingaben zählen zum Median. Wer mehr Fehler macht, kann dadurch schneller aussehen."),"Heitz  ·  2014","https://pubmed.ncbi.nlm.nih.gov/24966810/"],
			["12",loc("Übungseffekt"),loc("Du kannst bei demselben Test durch Wiederholung schneller werden. Vergleiche am gleichen Gerät und probiere auch eine andere Aufgabe. Der Test misst diese Tastenwahl."),loc("Scharfen u. a.  ·  2018"),"https://pubmed.ncbi.nlm.nih.gov/31162433/"]]
	for i in principles.size():
		var v=principles[i]
		var linebox=box(56,188+i*102,1484,96,Color("1c212b"),CLEAR,2)
		txt(v[0],26,1,80,94,49,SUN,"race",linebox)
		txt(v[1],113,1,309,94,31,PAPER,"title",linebox)
		txt(v[2],430,2,698,92,21,MUTED,"body",linebox)
		btn(v[3]+"   ↗",1150,14,306,68,link_to.bind(v[4]),"ghost",20,linebox,"research"+str(i))
	txt(loc("Die Links öffnen die Fachartikel online. Laufpunkte und Schnellantworten ersetzen keine Prüfung und vergeben keine Siegel."),57,805,1038,71,20,PAPER,"strong")
	btn(loc("‹   Abruf und Übung") if advanced else loc("Mathe und Reaktion   ›"),1123,812,415,64,science_view.bind(not advanced),"teal",22,null,"more_studies")

func history_view():
	layout_header(loc("TORVERLAUF"),loc("Die letzten 300 Antworten aus Sprint und Dauerlauf. „Später gelöst“ zählt eine sichere Antwort am fälligen Folgetag."),history_origin)
	var p=memory.profile
	var later=0
	for k in p.skills:later+=int(p.skills[k].later)
	var summary=[["Sprints",int(p.runs)],[loc("Antworten"),int(p.total)],[loc("Später gelöst"),later],[loc("Zum Wiederholen"),memory.outstanding()]]
	for i in 4:
		var x=55+378*i
		var b=box(x,201,356,99,Color("21252d"),CLEAR,0)
		txt(summary[i][0],18,8,230,80,25,PAPER,"strong",b)
		txt(str(summary[i][1]),225,6,109,82,52,SUN,"race",b,2)
	var items=p.history
	if items.is_empty():
		txt(loc("Dein erstes Tor wartet."),60,396,1470,101,61,PAPER,"title",null,1)
		txt(loc("Nach einem Sprint findest du hier deine Antworten, Erklärungen und nächsten Wiederholungen."),165,515,1270,77,25,MUTED,"body",null,1)
	else:
		var content=scrollarea(54,328,1500,424,max(124,items.size()*126))
		for i in items.size():
			var row=items[items.size()-1-i]
			var id=row.id
			var data=library_item(row)
			var b=btn("",2,i*126,1455,113,open_sprint_answer.bind(row,content.get_parent()),"ghost",22,content,"event"+str(i))
			var label=loc("Geraten") if row.guess else (loc("Später gelöst") if row.later else (loc("Richtig") if row.correct else loc("Wiederholen")))
			txt(nice(row.day),19,11,214,44,21,MUTED,"strong",b)
			txt(subject_name(id.left(2)),20,52,207,41,23,ACC[id.left(2)],"strong",b)
			txt(data[0],248,10,865,89,23,PAPER,"body",b)
			txt(label,1123,20,245,65,23,GREEN if row.correct and not row.guess else RED,"strong",b,2)
			glyph("chev",1399,40,29,29,MUTED,b)
		content.get_parent().set_deferred("scroll_vertical",log_offset)
	btn(loc("Wie du übst"),55,789,334,69,go.bind("science"),"ghost",22,null,"science")
	if not items.is_empty():
		var rollup=studio.gates.tally(items)
		txt(loc("Getippt %d/%d    ·    Gewählt %d/%d    ·    Ausgelassen %d")%[rollup.typed_ok,rollup.typed,rollup.chosen_ok,rollup.chosen,rollup.skipped],409,782,733,75,22,PAPER,"strong",null,1)
	btn(loc("Zum Sprint   ›"),1159,789,379,69,go.bind("sprint"),"gold",23,null,"sprint")

func library_item(row):
	return memory.display_item(row)

func open_sprint_answer(row,sc=null):
	review_return=screen
	if sc!=null:log_offset=sc.scroll_vertical
	screen="answer"
	var data=library_item(row)
	var f=row.id.left(2)
	var skill=memory.profile.skills[row.id]
	page("map",.69)
	var p=panel(155,76,1290,748)
	tag((loc("Dauerlauf   /   ") if row.get("training",false) else "Sprint   /   ")+nice(row.day)+"    /    "+subject_name(f),42,28,875,p,ACC[f])
	txt(data[0],41,73,1203,125,34,PAPER,"strong",p)
	line(41,210,1200,p)
	tag((loc("Eigene Eingabe") if row.typed else loc("Deine Wahl"))+(loc("   ·   geraten") if row.guess else ""),42,230,563,p,MUTED)
	tag(loc("Lösung"),661,230,545,p,GREEN)
	txt(memory.display_answer(row),42,270,565,98,28,PAPER if row.correct else RED,"strong",p)
	txt(data[1],660,270,557,98,28,GREEN,"strong",p)
	var why=box(41,387,1208,131,PAPER,CLEAR,0,p)
	var explanation=data[4]
	if row.get("hint","")!="":explanation=memory.display_hint(row)+"  "+explanation
	txt(explanation,24,8,1155,111,25,INK,"strong",why)
	txt(loc("Vertiefung   /   ")+cards[row.id].title,43,536,1137,43,25,ACC[f],"strong",p)
	var note=loc("Erneut im Sprint vorgemerkt.") if skill.weak else loc("Nächste Wiederholung ab ")+nice(dt(skill.due))+"."
	var free=open_case(row.id) or due(row.id)
	if not free:note+=loc(" Der Stadtfall wird nach weiteren Siegeln frei.")
	txt(note,43,582,1190,48,21,MUTED,"body",p)
	btn(loc("‹   Zurück"),42,650,290,64,go.bind(review_return),"ghost",22,p,"back")
	studio.setup(self)
	var next=studio.gates.target(row)
	if next:btn(loc("Neue Zahlen   ›"),349,650,433,64,studio.retry.bind(next),"teal",23,p,"new_gate_task")
	if free:btn(loc("Fall vertiefen   ›"),799,650,449,64,enter.bind(row.id),"gold",23,p,"deepen")
	else:btn(loc("Zum Viertel   ›"),799,650,449,64,open_district.bind(f),"gold",23,p,"deepen")
