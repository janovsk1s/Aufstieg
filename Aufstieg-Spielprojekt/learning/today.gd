extends RefCounted

## Route to a concrete existing task. The sources keep their own scores.
const Evidence=preload("res://learning/practice_log.gd")
const Budget=preload("res://learning/budget.gd")
var g
var origin="home"

func setup(game):
	g=game

func add(list,why,title,action):
	list.append({"why":why,"title":title,"action":action})

func start_exam(k):
	g.exam_id=k
	g.go("exam")
	g.hall_resume()

func open_review(id):
	var topic=g.syllabus[int(id.get_slice("-",1))]
	g.praxis.open_from_today(topic,true)

func mixed():
	g.go("drills")
	g.studio.choose("mix")

func workshop(i):
	g.go("blitz")
	if g.s.blitz.round.is_empty():g.blitz_start(i,i)

func flight(track,level):
	g.go("flight")
	var controller=g.activities.flight
	var math=controller.logic
	if math.race.is_empty():
		# One untimed review leaves the player's usual race settings intact.
		math.prepare({"timer":0,"level":level,"track":track})
		math.deal()
		math.set_phase("solve")
		g.save_game()
	controller.action("start")

func items():
	g.studio.setup(g)
	var tasks=[]
	var exam=g.hall_running()
	if not exam.is_empty():
		add(tasks,g.loc("Prüfsaal   /   Fortsetzen"),g.loc(g.H_NAME[exam]),start_exam.bind(exam))
	for slot in g.timing.profile.saved:
		if g.timing.valid_saved(slot):
			add(tasks,g.loc("Zurückgestellt   /   Entwurf"),g.timing.display_title(slot),g.timing.open_saved.bind(slot))
			break
	var due=Evidence.due(g)
	if not due.is_empty():
		var id=due[0]
		add(tasks,g.loc("Späterer Abruf   /   %d fällig")%due.size(),g.syllabus[int(id.get_slice("-",1))].topic,open_review.bind(id))
	for id in g.s.get("essays",{}):
		var essay=g.s.essays[id]
		var complete=true
		for i in 2:
			if essay.texts[i].strip_edges().is_empty() or essay.scores[i].min()<0:complete=false
		if not complete and id in g.studio.by_id:
			add(tasks,g.loc("Deutsch   /   Entwurf fortsetzen"),g.studio.title(id),g.studio.retry.bind(id))
			break
	var cfg=Budget.config(g)
	var hand=Budget.hand_in(g,cfg)
	if hand>=0 and not cfg.handbook:
		add(tasks,g.loc("BWRW   /   Drei Wochen ab Anmeldung"),g.loc("Handbuch spätestens am ")+g.nice(g.dt(hand)),g.go.bind("budget"))
	elif not cfg.admitted and g.dnum("2027-01-01")<=g.stamp and g.stamp<=g.dnum("2027-03-05"):
		add(tasks,g.loc("VBS   /   Anmeldung 15.02.–05.03.2027"),g.loc("Zulassung vor der Anmeldung prüfen"),g.go.bind("budget"))
	var checks=g.s.get("mixed",{})
	var previous=checks.get("history",[])
	var last=g.activities.flight.logic.profile.last
	if not checks.get("current",{}).is_empty():
		add(tasks,g.loc("Alltagscheck   /   Fortsetzen"),g.loc("Sieben Rechnungen ohne Auswahl"),mixed)
	elif last.get("day","")!="" and g.dnum(last.day)<g.stamp and (previous.is_empty() or g.stamp-previous.back().day>=7):
		add(tasks,g.loc("Nach dem Ringflug   /   Ohne Auswahl"),g.loc("Sieben neue Alltagssituationen"),mixed)
	var recover=g.studio.gates.suggest(g.memory.profile.history,g.s.get("studio",{}).get("items",{}))
	if recover:
		add(tasks,g.loc("Sprint   /   Mit anderen Zahlen lösen"),g.studio.title(recover),g.studio.retry.bind(recover))
	var practice=g.studio.pending()
	if practice:
		add(tasks,g.loc("Prüfungstraining   /   %d fällig")%practice.size(),g.studio.title(practice[0]),g.studio.retry.bind(practice[0]))
	var cases=g.candidates()
	for id in cases:
		if id in g.s.sessions or g.due(id):
			add(tasks,g.loc("Stadtfall   /   Weiter") if id in g.s.sessions else g.loc("Stadtfall   /   Abruf fällig"),g.cards[id].title,g.enter.bind(id))
			break
	for id in g.memory.profile.skills:
		var sk=g.memory.profile.skills[id]
		if id in g.cards and sk.weak and id not in g.s.sessions:
			add(tasks,g.loc("Fehler am Tor   /   Im Fall anwenden"),g.cards[id].title,g.enter.bind(id))
			break
	var b=g.s.get("blitz",{})
	if not b.get("round",{}).is_empty():
		add(tasks,g.loc("Rechenwerkstatt"),g.loc("Deine fünf Rechnungen"),g.go.bind("blitz"))
	else:
		for k in b.get("skills",{}):
			var sk=b.skills[k]
			if sk.n>0 and (sk.miss or sk.due<=g.stamp):
				add(tasks,g.loc("Rechenwerkstatt   /   Noch üben") if sk.miss else g.loc("Rechenwerkstatt   /   Abruf fällig"),g.loc(g.BLITZ_NAMES[int(k)]),workshop.bind(int(k)))
				break
	var math=g.activities.flight.logic
	if not math.race.is_empty():
		add(tasks,g.loc("Ringflug"),g.loc("Weiterfliegen"),g.go.bind("flight"))
	else:
		var choice=""
		for k in math.profile.skills:
			var sk=math.profile.skills[k]
			if sk.trouble or sk.due<=g.stamp:
				if choice=="" or sk.trouble:choice=k
				if sk.trouble:break
		if choice:
			var track=int(choice.get_slice("-",0))
			var level=int(choice.get_slice("-",1))
			add(tasks,g.loc("Ringflug   /   Neue Zahlen ohne Uhr"),g.loc(math.TRACKS[track])+"   ·   "+g.loc(math.LEVELS[level]),flight.bind(track,level))
	if g.memory.outstanding()>0:
		add(tasks,g.loc("Dauerlauf   /   Auswahl prüfen"),g.loc("Schwierige Themen wiederholen"),g.go.bind("training"))
	for i in g.s.proof.size():
		var old=g.s.proof[g.s.proof.size()-1-i]
		if old.get("action","")!="":
			add(tasks,g.loc("Prüfsaal   /   Dein nächster Schritt"),old.action,g.go.bind("exam"))
			break
	var selected=null
	var first=g.stamp-(g.stamp+3)%7
	for f in g.CODES:
		var rows=g.weekly_slice(f,first,first+6,g.topics(f,true))
		for row in rows:
			if row.id not in g.s.get("practice_review",{}).get("items",{}):
				selected=row
				break
		if selected!=null:break
	if selected!=null:
		add(tasks,g.loc("Wochenziel   /   Praxisprobe"),selected.topic,g.praxis.open_from_today.bind(selected,false))
	if not cases.is_empty() and not g.due(cases[0]) and cases[0] not in g.s.sessions:
		add(tasks,g.loc("Nächster Stadtfall"),g.cards[cases[0]].title,g.enter.bind(cases[0]))
	add(tasks,g.loc("BRP   /   Auf Papier oder laut"),g.loc("Prüfungsformate trainieren"),g.go.bind("drills"))
	return tasks

func display():
	g.layout_header(g.loc("HEUTE"),g.loc("Ein nächster Schritt aus deinen Entwürfen, Fehlern und fälligen Aufgaben."),origin)
	var tasks=items()
	var stats=Evidence.summary(g)
	var due=Evidence.due(g).size()
	g.tag(g.nice(g.day)+"    /    "+g.hfmt(g.s.week[(g.stamp+3)%7]*.5)+g.loc(" geplant"),1055,53,366,null,g.GREEN)
	var left=g.box(53,195,842,644,Color("14171dfb"),g.CLEAR,3)
	g.tag(g.loc("Deine Auswahl    /    Direkt starten"),31,20,752,left,g.SUN)
	var list=g.scrollarea(27,72,802,546,maxi(546,tasks.size()*111),left)
	for i in tasks.size():
		var job=tasks[i]
		var b=g.btn("",2,111*i+2,769,100,job.action,"gold" if i==0 else "ghost",24,list,"today"+str(i))
		var color=g.INK if i==0 else g.PAPER
		g.tag(job.why,23,9,678,b,g.INK if i==0 else g.GREEN)
		g.txt(job.title,23,40,667,51,25,color,"strong",b)
		g.glyph("arrow",705,34,32,32,color,b)
	var right=g.btn("",918,195,626,193,g.go.bind("evidence"),"blue",22,null,"evidence")
	g.glyph("arrow",552,23,37,37,g.PAPER,right)
	g.tag(g.loc("Praxisprobe   /   Ergebnisse ansehen"),28,16,543,right,g.PAPER)
	g.txt(g.loc("%d von 93 geübt   ·   %d fällig")%[stats.seen,due],27,51,568,58,33,g.PAPER,"title",right)
	var body=g.loc("%d Lernziele mit später richtig eingegebener Zahl. Begründungen und freie Antworten prüfst du selbst.")%stats.later
	if stats.seen==0:body=g.loc("Hier siehst du später, was du nach einer Pause noch lösen kannst.")
	g.txt(body,29,111,561,69,20,g.PAPER,"body",right)
	var links=[[g.loc("Prüfungstraining"),g.loc("Aufgaben in vier Fächern"),"drills","book"],[g.loc("Zeitbudget"),g.loc("Projekt und ganze Proben planen"),"budget","time"],[g.loc("Signaltest"),g.loc("Reaktion   /   D F J K"),"signals","bolt"],[g.loc("Lernplan"),g.loc("Woche, Lernziele und Termine"),"plan","routes"]]
	for i in links.size():
		var entry=links[i]
		var b=g.btn("",918,407+111*i,626,100,g.go.bind(entry[2]),"ghost",24,null,entry[2])
		g.glyph(entry[3],26,25,48,48,g.GOLD,b,3.)
		g.txt(entry[0],95,7,450,47,29,g.PAPER,"title",b)
		g.txt(entry[1],95,52,487,37,20,g.MUTED,"body",b)
		g.glyph("arrow",556,33,32,32,g.PAPER,b)
	if g.keys.keyboard:g.keys.select(g.hooks.today0)
