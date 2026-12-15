extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Practice clock and cue cards. A timer can observe elapsed time only.
## Neither the words spoken nor the presence of a partner can be inferred.
const CHAPTERS=["Buchungssätze","Jahresabschluss","Kostenrechnung","Personalverrechnung","Kaufvertrag","Management & Personal","Einkauf und Lager","Marketing","Bilanz, Finanzierung, Investition"]
const DURATIONS=[240,180,120]
var owner
var hub:
	get:return owner.get_ref()
var g
var english=false
var bank=[]
var chapter=0
var drawn=[]
var row={}
var stage=""
var paused=false
var phase_time=0.
var follow_start=0.
var total=0.
var prep=0.
var speech=0.
var repeat_index=0
var compare_points=false
var follow=0
var questions=[]
var clock
var phase_label
var partner=false
var challenges={}
var observer=-1
var reply_seconds=0.
var focus=-1

func open(studio,subject):
	owner=weakref(studio)
	g=studio.g
	english=subject=="en"
	bank=hub.speeches if english else hub.cases
	if english and challenges.is_empty():
		for card in hub.read_bank("english_changes"):challenges[card.id]=card
	menu()

func menu():
	paused=false
	stage="select"
	drawn=[]
	if english:topics()
	else:chapter_menu(chapter)

func back():
	if stage=="select":hub.menu()
	elif stage=="draw":menu()
	elif stage=="review":menu()
	elif paused:resume()
	else:pause()

func topics():
	hub.header(g.loc("ENGLISCH   /   SPRECHEN"),"B2   /   10 TOPICS",hub.menu)
	for i in bank.size():
		var r=bank[i]
		var b=g.btn("",49+(i%2)*762,156+int(i/2)*94,742,82,start.bind(r),"ghost",22,null,"topic"+str(i))
		g.txt("%02d"%(i+1),21,0,50,82,24,g.ACC.en,"title",b)
		g.txt(r.topic,86,0,463,82,25,g.PAPER,"strong",b)
		g.txt(hub.label(r.id),546,0,170,82,20,g.MUTED,"strong",b,2)
	g.tag(g.loc("Eine Aufgabe pro Thema   /   alle Quellen und Daten sind erfunden"),52,651,940,null,g.ACC.en)
	g.txt(g.loc("Ziehe zwei Themen und wähle eines. Bereite dich mit Papier vor. Sprich vier Minuten frei zur Grafik und zum Text. Bitte dann eine zweite Person um spontane Nachfragen."),52,700,932,129,24,g.PAPER)
	g.btn(g.loc("Zwei Themen ziehen   ›"),1012,699,539,92,draw_two,"gold",26,null,"draw_topics")
	if g.keys.keyboard:g.keys.select(g.hooks.draw_topics)

func draw_two():
	drawn=bank.duplicate()
	drawn.shuffle()
	drawn.resize(2)
	stage="draw"
	hub.header(g.loc("WÄHLE EIN THEMA"),"B2    /    ENGLISH",menu)
	for i in 2:
		var b=g.btn("",49+762*i,200,739,407,start.bind(drawn[i]),"ghost",24,null,"draw"+str(i))
		g.box(0,0,739,6,g.ACC.en,g.CLEAR,0,b)
		g.tag(g.loc("Thema")+"    /    "+str(i+1),35,38,650,b,g.ACC.en)
		g.txt(drawn[i].topic,33,90,660,194,54,g.PAPER,"title",b)
		g.glyph("arrow",636,318,49,49,g.ACC.en,b)
	g.txt(g.loc("Plane bis zu 30 Minuten zum Lesen und Vorbereiten ein. Die Uhr dient zur Orientierung. Es gibt keine Tonaufnahme."),53,656,1267,125,27,g.MUTED)
	if g.keys.keyboard:g.keys.select(g.hooks.draw0)

func chapter_menu(index):
	chapter=index
	hub.header("BWRW   /   FACHGESPRÄCH",g.loc("4 RW   /   5 BW   /   45 Fälle"),hub.menu)
	var p=g.box(49,153,507,699,Color("20242c"),g.CLEAR,3)
	for i in CHAPTERS.size():
		var b=g.btn("",17,19+i*65,473,57,chapter_menu.bind(i),"teal" if i==index else "dark",23,p,"chapter"+str(i))
		g.txt(("RW "+str(i+1)) if i<4 else ("BW "+str(i-3)),15,0,72,57,19,g.GREEN,"strong",b)
		g.txt(CHAPTERS[i],93,0,371,57,22,g.PAPER,"strong",b)
	g.btn(g.loc("Gemischt starten   ›"),18,617,470,62,mixed,"gold",23,p,"mix_cases")
	var right=g.box(577,153,973,699,Color("191d25"),g.CLEAR,3)
	g.tag(g.loc("Sprich zwei Minuten. Dann ändert sich der Fall."),28,26,900,right,g.ACC.bw)
	for i in 5:
		var r=bank[index*5+i]
		var b=g.btn("",25,80+i*94,920,82,start.bind(r),"ghost",22,right,"case"+str(i))
		g.txt("%02d"%(i+1),23,0,63,82,23,g.ACC.bw,"title",b)
		g.txt(r.title,89,0,588,82,25,g.PAPER,"strong",b)
		g.txt(hub.label(r.id),693,0,188,82,20,g.MUTED,"strong",b,2)
	g.txt("Fiktive Fälle. Nutze für Rechtsfragen, Abgaben und Belege aktuelle Fachunterlagen.",29,558,515,117,21,g.MUTED,"body",right)
	g.btn("Projektauftrag   ›",574,573,367,80,preload("res://learning/project_review.gd").brief.bind(g,chapter_menu.bind(index)),"teal",22,right,"project_brief")
	if g.keys.keyboard:g.keys.select(g.hooks["chapter"+str(index)])

func mixed():
	var all=bank.duplicate()
	all.shuffle()
	start(all[hub.suggest(all)])

func start(item):
	row=item
	if not english:chapter=int(row.chapter)
	questions=row.questions.duplicate() if english else [row.change]
	if english:
		questions.shuffle()
		questions[2]=challenges[row.id].prompt
	observer=-1
	reply_seconds=0.
	follow=0
	total=0.
	prep=0.
	speech=0.
	compare_points=false
	repeat_index=0
	partner=false
	focus=-1
	change("prepare")

func change(next):
	stage=next
	phase_time=0.
	paused=false
	render()

func render():
	if stage=="review":
		review()
		return
	hub.header(row.title,row.topic if english else CHAPTERS[chapter],pause)
	if english:article()
	else:business()
	controls()
	if g.keys.keyboard:g.keys.select(g.hooks.oral_next)

func article():
	var left=g.box(49,149,782,578,Color("20242c"),g.CLEAR,3)
	g.box(0,0,782,5,g.ACC.en,g.CLEAR,0,left)
	g.tag("FIELD NOTES   /   FICTIONAL REPORT",28,21,721,left,g.ACC.en)
	g.txt(row.article,28,66,727,399,24,g.PAPER,"body",left)
	g.line(28,483,726,left)
	g.txt(row.terms,28,493,728,74,21,g.GREEN,"strong",left)
	var right=g.box(853,149,696,578,Color("191d25"),g.CLEAR,3)
	g.tag("FIG. 01   /   SAMPLE DATA",26,22,638,right,g.ACC.en)
	g.txt(row.chart,26,61,643,67,25,g.PAPER,"strong",right)
	var top=100. if "%" in row.chart or "out of 100" in row.chart else float(row.values.max())
	for i in 3:
		var y=139+i*57
		g.txt(row.labels[i],25,y,173,50,22,g.MUTED,"strong",right)
		g.box(205,y+14,325,24,g.BORDER,g.CLEAR,1,right)
		g.box(205,y+14,325*float(row.values[i])/top,24,g.ACC.en,g.CLEAR,1,right)
		g.txt(str(int(row.values[i]))+("%" if "%" in row.chart else ""),544,y,115,50,25,g.PAPER,"strong",right,2)
	g.line(25,329,640,right)
	var dialog=stage=="discuss"
	if dialog and follow==2 and repeat_index==0:Trace.begin(g,"challenge/"+row.id)
	g.tag("FOLLOW-UP   /   %d OF 3"%(follow+1) if dialog else "YOUR BRIEF",26,350,636,right,g.SUN)
	g.txt(questions[follow] if dialog else row.task,26,394,643,157,27,g.PAPER,"strong",right)

func business():
	var left=g.box(49,149,762,578,Color("20242c"),g.CLEAR,3)
	g.box(0,0,762,5,g.ACC.bw,g.CLEAR,0,left)
	g.tag("A    /    AUSGANGSLAGE",31,32,678,left,g.ACC.bw)
	g.txt(row.brief,32,85,689,298,32,g.PAPER,"strong",left)
	g.line(32,415,687,left)
	g.txt("Welche Belege oder Annahmen brauchst du? Erkläre deinen Weg und begründe die Entscheidung für den Betrieb.",32,443,688,106,23,g.MUTED,"body",left)
	var p=g.box(834,149,716,578,Color("191d25"),g.CLEAR,3)
	if stage=="discuss":
		g.tag("B    /    GEÄNDERTE ANNAHME",34,33,650,p,g.SUN)
		g.txt(row.change,33,95,643,317,31,g.PAPER,"strong",p)
		g.txt("Was bleibt gleich, was ändert sich? Antworte zuerst ohne Musterlösung.",34,445,639,94,23,g.GREEN,"body",p)
	else:
		g.tag("GESPRÄCHSPLAN",34,33,640,p,g.GREEN)
		for i in 3:
			var prompts=["Benenne die konkrete Frage und eine passende Fachidee.","Zeige deinen Rechenweg oder begründe deine nächsten Schritte.","Erkläre eine Grenze und beziehe den Fall auf dein Projekt."]
			g.txt("%02d"%(i+1),34,88+i*119,71,99,27,g.ACC.bw,"title",p)
			g.txt(prompts[i],111,88+i*119,565,99,25,g.PAPER,"strong",p)
		g.line(35,455,646,p)
		g.txt("Die Nachfrage wird erst nach deinem Vortrag sichtbar.",35,472,645,86,22,g.MUTED,"body",p)

func limit():
	if stage=="prepare" and english:return 1800
	if stage=="speak":return DURATIONS[repeat_index] if english else 120
	return 0

func controls():
	phase_label=g.tag("",55,758,268,null,g.GREEN)
	clock=g.txt("",54,787,258,73,46,g.PAPER,"title")
	update_clock()
	var prompt=g.loc("Notizen auf Papier. Du kannst früher beginnen.")
	var next=g.loc("Vortrag starten   ›")
	if stage=="speak":
		prompt=g.loc("Sprich frei und ohne Unterbrechung. Kein Mikrofon.")
		next=g.loc("Zur Nachfrage   ›")
	elif stage=="discuss":
		prompt=g.loc("Lass dein Gegenüber weitere Fragen stellen. Antworte spontan.")
		next=g.loc("Nächste Frage   ›") if follow<questions.size()-1 else g.loc("Vergleichen   ›")
	g.txt(prompt,302,749,561,103,23,g.MUTED,"body")
	g.btn(g.loc("Pause    /    P"),898,766,226,79,pause,"ghost",22,null,"oral_pause")
	g.btn(next,1144,766,402,79,advance,"gold",24,null,"oral_next")

func update_clock():
	var left=limit()-int(phase_time)
	var late=limit()>0 and left<=0
	phase_label.text=g.loc({"prepare":"Vorbereitung","speak":"Vortrag","discuss":"Dialog"}[stage]).to_upper()
	if limit()>0:phase_label.text+="    /    %d MIN"%(limit()/60)
	clock.text=("+" if late else "")+format_time(abs(left))
	clock.add_theme_color_override("font_color",g.SUN if late else g.PAPER)

static func format_time(sec):
	return "%d:%02d"%[int(sec)/60,int(sec)%60]

func timing():
	return stage in ["prepare","speak","discuss"]

func tick(delta):
	if paused or not timing():return
	var previous=int(phase_time)
	phase_time+=delta
	total+=delta
	if int(phase_time)!=previous:update_clock()

func advance():
	if paused:return
	match stage:
		"prepare":
			prep=phase_time
			change("speak")
		"speak":
			var id="talk/"+row.id if english else "case/"+row.id+"/0"
			Trace.mark(g,id,null,phase_time,null,{"kind":"open","step":repeat_index,"language":"en" if english else "de"})
			speech=phase_time
			follow_start=0.
			change("discuss")
		"discuss":
			var follow_id="follow/"+row.id+"/"+str(row.questions.find(questions[follow])) if english else "case/"+row.id+"/1"
			if english and follow==2 and repeat_index==0:
				follow_id="challenge/"+row.id
				reply_seconds=phase_time-follow_start
			Trace.mark(g,follow_id,null,phase_time-follow_start,null,{"kind":"open","step":repeat_index,"language":"en" if english else "de"})
			follow_start=phase_time
			if follow+1<questions.size():
				follow+=1
				render()
			else:change("review")

func pause():
	if paused or not timing():return
	paused=true
	hub.header(g.loc("PAUSE"),row.title,resume)
	g.txt(g.loc("Die Uhr steht. Beim Verlassen wird dieser Versuch verworfen."),182,269,1236,150,35,g.PAPER,"strong",null,1)
	g.btn(g.loc("Übung verlassen"),278,539,497,91,menu,"ghost",25,null,"oral_leave")
	g.btn(g.loc("Fortsetzen   ›"),809,539,501,91,resume,"gold",26,null,"oral_resume")
	if g.keys.keyboard:g.keys.select(g.hooks.oral_resume)

func resume():
	paused=false
	render()

func input(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_P and timing():
		if not e.echo:
			if paused:resume()
			else:pause()
		return true
	return false

func toggle_points():
	compare_points=not compare_points
	review()
	if g.keys.keyboard:g.keys.select(g.hooks.oral_compare)

func review():
	hub.header(g.loc("RÜCKBLICK"),row.title,menu)
	var p=g.box(49,151,817,578,Color("20242c"),g.CLEAR,3)
	if english:
		g.btn("‹   Partner criteria" if compare_points else "Compare key points   ›",439,15,344,52,toggle_points,"teal",20,p,"oral_compare")
		g.tag("KEY POINTS" if compare_points else "DISCUSS WITH A PARTNER",31,23,404,p,g.ACC.en)
		var criteria=["Content   /   Did I link the report to two chart values, name a limitation and defend a clear recommendation?","Fluency   /   Could a listener follow my argument from opening to conclusion? Where did I get stuck?","Interaction   /   Did I respond to a new detail, check what the speaker meant and give a specific example?"]
		if repeat_index==0:
			criteria[2]="Listener   /   "+challenges[row.id].check
		if compare_points:
			var guide=preload("res://learning/open_guides.gd")
			criteria[0]=guide.get_note("talk/"+row.id)
			for index in 2:
				var pos=row.questions.find(questions[index])
				criteria[index+1]=guide.get_note("follow/"+row.id+"/"+str(pos))
		for i in 3:
			g.txt("%02d"%(i+1),31,71+i*126,58,115,26,g.ACC.en,"title",p)
			g.txt(criteria[i],101,71+i*126,681,115,22,g.PAPER,"body",p)
		if compare_points:
			var last=challenges[row.id].check if repeat_index==0 else preload("res://learning/open_guides.gd").get_note("follow/"+row.id+"/"+str(row.questions.find(questions[2])))
			g.txt("Last reply   /   "+last,31,452,750,113,22,g.GREEN,"body",p)
		elif partner and repeat_index==0:
			g.txt("Ask for the exact sentence. Optional listener response.",31,437,755,54,20,g.GREEN,"strong",p)
			for i in 2:
				g.btn(["03   /   Try again","03   /   Criterion met"][i],32+i*380,493,369,62,rate_reply.bind(i),"teal" if observer==i else "ghost",21,p,"listener"+str(i))
		else:g.txt("Ask for one exact sentence to improve. Say it again in your own words.",32,482,754,68,21,g.GREEN,"strong",p)
	else:
		g.tag("A    /    VERGLEICH",31,25,748,p,g.ACC.bw)
		g.txt(row.solution,31,66,748,195,25,g.PAPER,"body",p)
		g.line(31,281,750,p)
		g.tag("B    /    NEUE ANNAHME",31,302,748,p,g.GREEN)
		g.txt(row.reason,31,349,749,199,25,g.PAPER,"body",p)
	var right=g.box(887,151,662,578,Color("191d25"),g.CLEAR,3)
	g.tag(g.loc("Uhr im Vortrag    /    keine Sprachbewertung"),27,20,605,right,g.GREEN)
	g.txt(format_time(speech)+"    /    "+format_time(DURATIONS[repeat_index] if english else 120),27,58,602,78,42,g.PAPER,"title",right)
	g.btn(g.loc("Mit zweiter Person verglichen") if partner else g.loc("Selbst verglichen"),25,143,610,64,toggle_partner,"teal" if partner else "ghost",22,right,"oral_partner")
	g.tag(g.loc("Was willst du als Nächstes verbessern?"),26,232,607,right)
	var goals=[g.loc("Inhalt und Belege"),g.loc("Verständlich und flüssig sprechen"),g.loc("Spontan auf Nachfragen eingehen")]
	if not english:goals=[g.loc("Fachbegriff und Rechenweg"),g.loc("Entscheidung begründen"),g.loc("Neue Annahme berücksichtigen")]
	for i in 3:
		g.btn(goals[i],25,281+76*i,610,66,select_focus.bind(i),"teal" if focus==i else "ghost",22,right,"oral_focus"+str(i))
	var note=g.loc("Nur Zeit, Auswahl und Übung werden gespeichert.")
	if english and repeat_index==0:note="The listener’s optional choice stays on this device. No recording or B2 grade."
	g.txt(note,27,505,607,61,19,g.MUTED,"body",right)
	g.btn(g.loc("Ohne Eintrag zurück"),49,766,394,78,menu,"ghost",22,null,"oral_leave")
	if not english and row.has("link"):
		g.btn(row.authority+"   ↗",462,766,545,78,g.link_to.bind(row.link),"ghost",21,null,"case_source")
	if english and repeat_index<2:
		g.btn(g.loc("Speichern + %d Min. wiederholen")%(DURATIONS[repeat_index+1]/60),462,766,545,78,finish.bind(true),"teal" if focus>=0 else "off",22,null,"oral_repeat")
	g.btn(g.loc("Eintrag speichern   ›"),1029,766,520,78,finish.bind(false),"gold" if focus>=0 else "off",24,null,"oral_save")
	if g.keys.keyboard:g.keys.select(g.hooks.oral_partner)

func rate_reply(index):
	if stage!="review" or not partner or not english or repeat_index!=0:return
	observer=-1 if observer==index else index
	g.no_anim=true
	review()
	if g.keys.keyboard:g.keys.select(g.hooks["listener"+str(index)])

func toggle_partner():
	partner=not partner
	observer=-1
	g.no_anim=true
	review()

func select_focus(index):
	focus=index
	g.no_anim=true
	review()
	if g.keys.keyboard:g.keys.select(g.hooks.oral_save)

func finish(again):
	if stage!="review" or focus<0:return
	var target=DURATIONS[repeat_index] if english else 120
	var extra={"prep_s":int(prep),"talk_s":int(speech),"target_s":target,"partner":partner,"focus":focus}
	if english and repeat_index==0 and partner and observer in [0,1]:
		extra.listener_check=observer
		extra.reply_s=int(reply_seconds)
	hub.record(row.id,"talk","en" if english else "de",total,extra)
	if again and english and repeat_index<2:
		compare_points=false
		repeat_index+=1
		follow=0
		observer=-1
		questions=row.questions.duplicate()
		questions.shuffle()
		focus=-1
		prep=0.
		total=0.
		change("speak")
	else:menu()
