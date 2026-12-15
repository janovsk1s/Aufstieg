extends "res://laden.gd"

const Practice=preload("res://sprint/dauerlauf.gd")
var history_origin="study"
var studio=preload("res://learning/studio.gd").new()
var today=preload("res://learning/today.gd").new()
const LEARN=preload("res://sprint/gedaechtnis.gd")
const TOWN=preload("res://sprint/stadt.gd")
const GAMEPLAY=preload("res://sprint/kurs.gd")
const Terrain=preload("res://sprint/landschaft.gd")
var memory=LEARN.new()
var flux=preload("res://flux/spiel.gd").new()
var city
var runner
var review_return="home"
var launch_page="home"
var log_offset=0

func load_sprint():
	memory.setup(self,lang)

func region_index():
	return clampi(int(s.get("landscape",2 if season_index()==Seasons.WINTER else 1)),0,Terrain.NAMES.size()-1)

func region_name():
	return loc(Terrain.NAMES[region_index()])

func region_button(x,y,w,h):
	var b=btn("B    /    "+region_name().to_upper()+"     ⇄",x,y,w,h,cycle_region,"dark",22,null,"landscape")
	b.tooltip_text=loc("Landschaft für Sprint und FLUX Run wechseln")

func cycle_region():
	s.landscape=(region_index()+1)%Terrain.NAMES.size()
	save_game()
	play("hoover",-3.,1.16)
	if screen=="flux":
		city.landscape.select(city,region_index())
		flux.world.light(city,flux.index)
		flux.display()
		if keys.keyboard and hooks.has("flux_start") and not hooks.flux_start.disabled:keys.select(hooks.flux_start)
	else:
		no_anim=true
		go(screen)

var home_section=""

func home_view(section=""):
	home_section=section
	page("home")
	if season_index()==Seasons.WINTER:back.texture=preload("res://art/horizon/winter.png")
	Seasons.cover(stage,season_index(),moving)
	var x=82
	var p=memory.profile
	var continuing=not p.current.is_empty()
	if section=="":
		glyph("logo",x,54,60,60,INK)
		var title=txt("FLUX",x-12,112,565,228,212,INK,"race")
		title.scale.x=452./face.race.get_string_size("FLUX",HORIZONTAL_ALIGNMENT_LEFT,-1,212).x
		title.autowrap_mode=TextServer.AUTOWRAP_OFF
		glyph("rush",x+460,184,80,74,ORANGE,null,4.)
		var b=btn("",x,360,516,91,go.bind("sprint"),"blank",25,null,"sprint")
		box(4,5,516,91,INK,CLEAR,0,b)
		var plate=box(0,0,516,91,SUN,INK,0,b,0,2)
		glyph("play",25,28,33,33,INK,plate)
		txt(loc("WEITERLAUFEN") if continuing else loc("SPRINT STARTEN"),78,3,342,82,47,INK,"race",plate)
		glyph("enter",442,27,42,36,INK,plate)
		b.mouse_entered.connect(func():plate.position=Vector2(-2,-2);play("hoover",-7))
		b.mouse_exited.connect(func():plate.position=Vector2.ZERO)
		var setup=btn("",x,462,516,48,go.bind("setup"),"blank",23,null,"setup")
		glyph("sliders",3,11,27,26,INK,setup,2.4)
		var track=p.current.subject if continuing else memory.sprint_subject()
		var label=memory.subject_label(track)+"   /   "+loc(LEARN.PACE[int(p.config.pace)])
		if continuing:label+="   /   %d – 5"%p.current.results.size()
		txt(label,47,0,423,48,23,INK,"strong",setup)
		glyph("chev",486,14,18,18,INK,setup,2.6)
		var rows=[["ACADEMY","book","academy",go.bind("academy")],["TRAINING","flag","train_menu",open_section.bind("train")],["PLAY" if english else "SPIELEN","bolt","play_menu",open_section.bind("play")]]
		for i in rows.size():
			var r=rows[i]
			var y=545+i*70
			box(x,y,516,2,Color("14171c3a"),CLEAR,0)
			var line_btn=btn("",x,y+3,516,65,r[3],"blank",26,null,r[2])
			glyph(r[1],3,17,31,31,INK,line_btn,3.)
			txt(r[0],52,-1,364,65,41,INK,"title",line_btn)
			glyph("arrow",476,17,31,31,INK,line_btn,3.2)
			hover_line(line_btn)
		var agenda=btn("",x,803,327,55,go.bind("today"),"blank",20,null,"today")
		glyph("time",2,14,27,27,INK,agenda,2.7)
		txt("Today" if english else "Heute",42,0,250,55,23,INK,"strong",agenda)
		var controls=btn("",x+334,803,182,55,go.bind("guide"),"blank",21,null,"guide")
		txt("F1    /    "+("Controls" if english else "Tasten"),0,0,182,55,21,INK,"strong",controls,2)
	else:
		var close=btn("",x,48,221,61,open_section.bind(""),"blank",22,null,"drawer_back")
		glyph("back",1,16,30,30,INK,close,3.)
		txt("FLUX",51,0,142,61,37,INK,"race",close)
		var train=section=="train"
		txt("TRAINING" if train else ("PLAY" if english else "SPIELEN"),x-5,135,511,119,89,INK,"race")
		box(x,266,77,6,ORANGE,CLEAR,0)
		var rows=[]
		if train:
			rows=[
				["K",loc("BRP-Training"),"drills"],["P",loc("Praxisprobe"),"quick"],
				["N","German grammar" if english else "Deutsche Grammatik","grammar"],["C","Latviešu valoda","latvian"],
				["G","Fieldwork" if english else "Alltagseinsätze","fieldwork"],["A","Personal checks" if english else "Persönliche Checks","checks"],
				["",loc("Lernzentrale"),"study"]]
		else:
			rows=[
				["O","Aurora","aurora"],["",loc("Fachspiele"),"games"],["I",loc("Dauerlauf"),"training"],
				["M",loc("Gedächtnis"),"dispatch"],["S",loc("Reaktion"),"signals"],["D",loc("Entscheiden"),"decisions"],
				["J","Daily route" if english else "Tagesroute","route"],["",loc("Missionen"),"map"]]
			if flux.g!=null or (not auto and (FileAccess.file_exists(dir+"flux2.json") or FileAccess.file_exists(dir+"flux.json"))):
				rows.insert(1,["","FLUX Run","flux"])
		var step=60 if rows.size()>8 else 67
		for i in rows.size():
			var r=rows[i]
			var y=298+i*step
			var action=quick_practice if r[2]=="quick" else go.bind(r[2])
			var item=btn("",x,y,514,step-4,action,"blank",23,null,r[2])
			if r[0]:
				var cap=box(0,(step-38)/2.,34,34,INK,CLEAR,2,item)
				txt(r[0],0,-1,34,34,22,PAPER,"strong",cap,1)
			else:glyph("routes",1,(step-34)/2.,30,30,INK,item,2.6)
			txt(r[1],56,0,393,step-4,30,INK,"title",item)
			glyph("chev",486,(step-25)/2.,21,21,INK,item,3.)
			box(0,step-3,514,1,Color("14171c37"),CLEAR,0,item)
			hover_line(item)
	language_button(1215,43,173,56)
	var snd=btn("",1398,43,58,56,toggle_all_audio,"dark",20,null,"sound")
	glyph("sound" if sound or show_music else "mute",14,13,30,30,PAPER,snd)
	var opts=btn("",1466,43,58,56,go.bind("options"),"dark",22,null,"options")
	glyph("cog",14,13,30,30,PAPER,opts)
	snd.tooltip_text=loc("Ton umschalten")
	opts.tooltip_text=loc("Einstellungen")
	if restored:home_hint=loc("Sicherung geladen. Der letzte Spielstand war nicht lesbar.")
	show_hint()

func open_section(section):
	no_anim=true
	home_view(section)
	if keys.keyboard:keys.select(hooks[{"train":"drills","play":"aurora","":"sprint"}[section]])

func hover_line(b):
	var bar=box(0,b.size.y-4,0,4,INK,CLEAR,0,b)
	b.mouse_entered.connect(home_line.bind(bar,b,true))
	b.mouse_exited.connect(home_line.bind(bar,b,false))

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
	if code==KEY_L and flux.progress!=2:
		go("academy")
		return true
	if code in [KEY_1,KEY_2]:
		open_section("train" if code==KEY_1 else "play")
		return true
	var direct={KEY_O:"aurora",KEY_A:"checks",KEY_G:"fieldwork",KEY_N:"grammar",KEY_J:"route",KEY_C:"latvian",KEY_K:"drills",KEY_M:"dispatch",KEY_D:"decisions",KEY_S:"signals"}
	if code in direct:
		go(direct[code])
		return true
	if code==KEY_Y:
		cycle_season()
		return true
	if code==KEY_B:
		cycle_region()
		return true
	if code==KEY_I:
		go("training")
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		var f=get_viewport().gui_get_focus_owner()
		if is_instance_valid(f) and f is Button and f.is_visible_in_tree():f.pressed.emit()
		elif hooks.has("sprint"):hooks.sprint.pressed.emit()
		else:hooks["drills" if home_section=="train" else "aurora"].pressed.emit()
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
	region_button(1140,39,266,61)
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
	layout_header(loc("SO SPIELST DU"),loc("Bring die Sendung durch fünf Tore ins Ziel. Grün lädt deinen Boost."),launch_page)
	var keys=[["A   D",loc("Spur wechseln"),loc("Mit A und D oder den Pfeiltasten weichst du den roten Sperren aus.")],
		[loc("LEER"),loc("Springen"),loc("Spring über orange Hürden. W, Pfeil nach oben oder ein Linksklick gehen auch.")],
		["SHIFT",loc("Rutschen"),loc("Mit Shift rutschst du unter blauen Balken durch. S, Pfeil nach unten oder Rechtsklick gehen auch.")],
		[loc("STRG"),"Boost",loc("Sammle sechs grüne Zellen. Mit Strg zündest du den Boost. Sprungfelder heben dich ab.")],
		["Q W E",loc("Tor wählen"),loc("Q links, W Mitte, E rechts. F hält die Tore verdeckt. Richtige Zahlen zählen nach einer kurzen Tipp-Pause.")],
		["ESC","Pause",loc("Du kannst jederzeit langsamer werden oder die Laufhilfe einschalten. Eine Kollision beendet keinen Lauf.")]]
	if bindings.custom:
		keys[0][0]=bindings.cue("A   D")
		keys[0][2]=("Change lanes with these keys or the arrows." if english else "Mit diesen Tasten oder den Pfeiltasten wechselst du die Spur.")
		for i in range(1,4):keys[i][0]=bindings.label(0,i+1)
		keys[1][2]="Jump over orange obstacles. Up or a left click works too." if english else "Springe über orange Hürden. Pfeil nach oben oder Linksklick geht auch."
		keys[2][2]="Slide under blue bars. Down or a right click works too." if english else "Rutsche unter blauen Balken durch. Pfeil nach unten oder Rechtsklick geht auch."
		keys[3][2]="Collect six green cells. Use this key to boost." if english else "Sammle sechs Zellen, dann zünde mit dieser Taste den Boost."
		keys[4][0]=bindings.labels(1," ")
		keys[4][2]="Pick left, middle or right in this order. F hides the options." if english else "Wähle in dieser Reihenfolge links, Mitte oder rechts. F hält die Tore verdeckt."
	for i in 6:
		var item=keys[i]
		var b=box(54+i%2*756,204+int(i/2)*164,732,151,Color("1c212bf9"),CLEAR,0)
		var k=box(22,25,125,98,INK,BORDER,3,b)
		txt(item[0],1,0,123,98,38,SUN,"title",k,1)
		txt(item[1],175,14,541,45,33,PAPER,"title",b)
		txt(item[2],176,58,521,79,22,MUTED,"body",b)
	txt("Tab or arrows to navigate, Enter to confirm. From home, L opens Academy, 1 Training, 2 Play and I Endless. In Sprint, F8 pauses a question and G marks a guess." if english else "Im Menü Tab oder Pfeile, dann Enter. Am Start öffnet L die Academy, 1 Training, 2 Spielen und I den Dauerlauf. Im Sprint pausiert F8 die Frage. G markiert einen geratenen Treffer.",55,704,912,143,23,PAPER,"body")
	btn("Game keys   ›" if english else "Spieltasten   ›",1041,688,498,61,bindings.open.bind(self),"teal",22,null,"keymap")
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

func science_view(advanced=false,everyday=false):
	layout_header(loc("WIE DU ÜBST"),loc("Die Quellen erklären Methoden und Lernziele. Wie gut du mit FLUX lernst, wurde bisher nicht in einer Studie gemessen."),play_origin)
	btn(loc("‹   Üben und Wiederholen") if everyday else loc("Sprache und Alltag   ›"),994,42,405,62,science_view.bind(false,not everyday),"ghost",22,null,"skill_studies")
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
	if everyday:
		principles=[
			["13",loc("Aufträge behalten"),loc("Merke dir den ersten Auftrag und ändere die Angaben im Kopf. Du rufst sie nach zwei weiteren Aufträgen ab. Das Ergebnis gilt für diese Aufgabe."),"Melby-Lervåg et al.  ·  2016","https://pubmed.ncbi.nlm.nih.gov/27474138/"],
			["14",loc("Später neu entscheiden"),loc("Rechne erst selbst und triff dann eine Entscheidung. Prüfe dieselbe Regel später mit veränderten Angaben. Ein geübter Fall kann dir bekannt vorkommen."),"IES  ·  2007","https://ies.ed.gov/ncee/wwc/PracticeGuide/1"],
			["15",loc("Im Alltag nachprüfen"),loc("Schätze etwa deinen Weg zum Bahnsteig. Miss die Zeit beim nächsten Mal und notiere den Unterschied. Passt die Regel auch in dieser Situation?"),"Pan & Rickard  ·  2018","https://pubmed.ncbi.nlm.nih.gov/29733621/"],
			["16",loc("Einen Satz überarbeiten"),loc("Vergleiche das Beispiel, ändere deinen Text und begründe die Änderung. Diese Methode stammt aus einer Handreichung für die Sekundarstufe."),"IES  ·  2016","https://ies.ed.gov/ncee/wwc/PracticeGuide/22"],
			["17",loc("Auf Lettisch schreiben"),loc("Begründe eine Wahl in mindestens 150 Wörtern oder schreibe einen Forumsbeitrag mit mindestens 200. Die Vorlagen orientieren sich am C1-Muster."),"VIAA  ·  2026","https://www.viaa.gov.lv/lv/media/27369/download?attachment="],
			["18",loc("Stil und Genauigkeit"),loc("Lass einen neuen Text gegenlesen. Frage nach Aufbau, Wortwahl und Fehlern. Die Übung mit einzelnen Sätzen kann dein Sprachniveau nicht bestimmen."),"Council of Europe  ·  2020","https://rm.coe.int/cefr-companion-volume-with-new-descriptors-2020/16809ea0d4#page=132"]]
	for i in principles.size():
		var v=principles[i]
		var linebox=box(56,188+i*102,1484,96,Color("1c212b"),CLEAR,2)
		txt(v[0],26,1,80,94,49,SUN,"race",linebox)
		txt(v[1],113,1,309,94,31,PAPER,"title",linebox)
		txt(v[2],430,2,698,92,21,MUTED,"body",linebox)
		btn(v[3]+"   ↗",1150,14,306,68,link_to.bind(v[4]),"ghost",20,linebox,"research"+str(i))
	txt(loc("Die Links öffnen die Quellen online. Laufpunkte und Schnellantworten ersetzen keine Prüfung und vergeben keine Siegel."),57,805,1038,71,20,PAPER,"strong")
	btn(loc("‹   Abruf und Übung") if advanced else loc("Mathe und Reaktion   ›"),1123,812,415,64,science_view.bind(not advanced,false),"teal",22,null,"more_studies")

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
