extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Independent checks. Opening a menu never allocates a question. A page
## change, language switch or ordinary practice cannot redraw a locked form.
const R=preload("res://learning/retention.gd")
const Bank=preload("res://learning/check_bank.gd")
const LV=preload("res://learning/latvian.gd")
const Field=preload("res://learning/fieldwork.gd")
const Report=preload("res://learning/check_report.gd")
const ACCENTS=[Color("d4ff30"),Color("ff957c"),Color("7edaff"),Color("d1acff"),Color("ffa7cd"),Color("65efc3"),Color("ffcd77"),Color("a8ceff"),Color("a3f5eb")]
const ICONS=["bolt","book","sound","flag","book","routes","rush","time","bolt"]
const LIMIT=32
var g
var origin="home"
var view="menu"
var domain="ma"
var rng=RandomNumberGenerator.new()
var banks={}
var editor
var hint
var current={}
var skill={}
var started=-1
var clock_blocked=false
var picked={}
var detail=0
var recorded={}
var draft={}
var metric_phase=""
var metric_start=-1
var returning=false

func t(de,en):
	return en if g.english else de

func name_of(id):
	return R.title(id,g.english)

func phase(id):
	return R.phase_name(id,g.english)

func date(n):
	return g.nice(g.dt(n))

func tint(id):
	return ACCENTS[R.DOMAINS.find(id)]

func today():
	if not g.auto:
		g.day=Time.get_date_string_from_system()
		g.stamp=g.dnum(g.day)
	return g.stamp

func lookup(english):
	if not banks.has(english):
		var rows=Bank.all(english)+Bank.all(english,"res://learning/judgement.json")
		var by_id={}
		var by_skill={}
		for s in rows:
			by_skill[s.id]=s
			for form in s.variants:by_id[form.id]=form
		banks[english]={"all":rows,"forms":by_id,"skills":by_skill}
	return banks[english]

func open(game):
	g=game
	rng.randomize()
	if returning:
		returning=false
		overview(domain)
	else:menu()

func launch(game,id):
	game.go("checks")
	overview(id)

func select(key):
	if g.keys.keyboard and key in g.hooks:g.keys.select(g.hooks[key])

func head(title,caption,back):
	g.page("flat")
	var b=g.btn("",55,43,65,63,back,"ghost",22,null,"back")
	g.glyph("back",15,14,34,34,g.SUN,b,3.)
	g.tag(caption,148,32,1158,null,g.GREEN)
	g.txt(title.to_upper(),145,60,1224,89,65,g.PAPER,"race")
	g.glyph("logo",1463,39,78,76,g.SUN)
	g.line(55,166,1488)

func menu():
	view="menu"
	var now=today()
	var jobs=R.queue(g.s,now)
	var begun=0
	for d in R.DOMAINS:
		if R.sessions(g.s,d):begun+=1
	head(t("MEINE CHECKS","PERSONAL CHECKS"),t("Meine Startwerte","My baselines")+"    /    %d %s 9"%[begun,t("von","of")],g.go.bind(origin))
	var field=Field.summary(g.s,now)
	var label=t("Alltagseinsatz","Fieldwork")
	if field.due>0:label+="   ·   "+str(field.due)
	g.btn("G   /   "+label,1068,50,337,62,g.go.bind("fieldwork"),"teal",22,null,"fieldwork")
	g.txt(t("Wähle einen Bereich. Nach 7, 30 und 90 Tagen prüfst du mit neuen Aufgaben, was noch sitzt.","Pick a skill. Come back after 7, 30 and 90 days to check it again on fresh tasks."),56,183,1466,52,25,g.PAPER,"body")
	for i in R.DOMAINS.size():
		var id=R.DOMAINS[i]
		var status=R.status(g.s,id,now)
		var x=55+502*(i%3)
		var y=254+174*int(i/3)
		var active=status.pending or status.due
		var b=g.btn("",x,y,483,157,overview.bind(id),"blue" if active else "ghost",23,null,"check_"+id)
		var ink=g.PAPER if active else tint(id)
		g.box(0,0,5,157,ink,g.CLEAR,0,b)
		var cap=g.box(24,21,39,39,ink,g.CLEAR,2,b)
		g.txt(str(i+1),0,-1,39,39,23,g.INK,"strong",cap,1)
		g.txt(name_of(id),80,9,355,61,33,g.PAPER,"title",b)
		g.glyph("chev",436,28,21,24,ink,b,2.7)
		var line=description(id)
		var note=t("Startwert ermitteln","Set a baseline")
		if status.history:
			var last=status.history.back()
			line=short_score(id,last)
			note=t("Nächster Check   ","Next check   ")+date(status.next) if status.next>=0 else t("Verlauf ansehen","View history")
			if status.can_apply:note=t("Neuer Fall verfügbar","New context available")
		if status.due:note=phase(status.phase)+t("   /   Jetzt fällig","   /   Due now")
		if status.pending:note=phase(status.phase)+t("   /   Weiter","   /   Resume")
		g.txt(line,25,72,434,34,20,g.PAPER if active else g.MUTED,"body",b)
		g.txt(note,25,107,434,37,21,ink,"strong",b)
	g.txt(t("Kleine Stichproben für deinen eigenen Vergleich. Die Ergebnisse sind keine Prüfungsnoten.","Small samples for your own comparison. These results are not exam grades."),56,798,1051,52,21,g.MUTED,"body")
	g.btn("V    /    "+t("Fortschritt","Progress"),1162,792,380,67,g.go.bind("progress"),"dark",22,null,"progress")
	select("check_"+(jobs[0].domain if jobs else domain))

func description(id):
	return {
		"ma":t("4 Fälle mit Rechnung und Begründung","4 calculations with reasoning"),
		"de":t("4 Sprachaufgaben mit Begründung","4 language tasks with reasoning"),
		"en":t("4 Situationen auf Englisch","4 situations in English"),
		"bw":t("4 betriebliche Entscheidungen","4 business decisions"),
		"lv":t("4 Aufgaben auf Lettisch","4 tasks in Latvian"),
		"judgement":t("4 Entscheidungen mit Zahlen","4 decisions using numbers"),
		"arithmetic":t("16 Rechnungen   /   Treffer und Zeit","16 calculations   /   accuracy and time"),
		"memory":t("3 Aufträge   /   je 4 Angaben","3 handovers   /   4 details each"),
		"reaction":t("48 Signale   /   ","48 signals   /   ")+g.bindings.signal_layout(g,true)
	}[id]

func short_score(id,row):
	var hits="%d / %d"%[row.hit,row.n]
	if id=="memory":return t("%s direkt   ·   %d/%d später","%s now   ·   %d/%d later")%[hits,row.late,row.late_n]
	if id in ["arithmetic","reaction"]:return hits+"    ·    "+time_text(id,row)
	return t("%s komplett   ·   %s","%s complete   ·   %s")%[hits,date(row.day)]

func time_text(id,row):
	if row.get("ms",-1)<0:return t("ohne Zeit","no timing")
	if id=="reaction":return "%d ms"%roundi(row.ms)
	return g.decimal("%.1f s"%(row.ms/1000.))

func instructions():
	if domain=="arithmetic":
		return t("Löse je vier Additionen, Subtraktionen, Multiplikationen und Divisionen. Enter bestätigt deinen ersten Versuch. Es gibt kein Zeitlimit. Wir messen die Zeit nur bei richtigen Antworten.","Solve four additions, subtractions, multiplications and divisions each. Enter locks your first attempt. No deadline. We time correct answers only.")
	if domain=="reaction":
		return t("Drücke die Taste des hellen Felds. Nach 8 Proben zählen 48 Signale. Für Vergleiche bleiben die Tasten des ersten Tests fest. Nutze dieselbe Tastatur und denselben Bildschirm.","Press the lit key. After 8 warm-ups, 48 trials count. This series keeps the initial keys for comparison. Use the same keyboard and display.")
	if domain=="memory":
		return t("Merke dir in bis zu 15 Sekunden vier Angaben. Rechne eine Änderung ein und tippe den neuen Stand. Nach zwei weiteren Aufträgen brauchst du den ersten noch einmal. Eine Pause beendet die Wertung.","Memorise four details in up to 15 seconds. Apply one update and type the new details. Recall the first job again after two others. A pause voids this result.")
	return t("Löse vier neue Fälle ohne Hilfe. Tippe erst deine Antwort, dann wähle eine Begründung. Ein Fall zählt, wenn beides stimmt. Lösungen siehst du erst am Ende.","Solve four new cases without help. Type your answer first, then choose a reason. Both must be right to earn the point. Solutions appear after the whole set.")

func overview(id):
	domain=id
	view="details"
	var status=R.status(g.s,id,today())
	var past=status.history
	head(name_of(id),t("Meine Checks","Personal checks")+"    /    "+description(id),menu)
	var p=g.box(55,199,689,558,Color("202733"),g.CLEAR,1)
	var color=tint(id)
	g.box(0,0,689,6,color,g.CLEAR,0,p)
	g.tag(t("Dein nächster Schritt","Your next step"),32,30,613,p,color)
	var title=phase(status.phase)
	if status.pending:title+=t("   /   Weiter","   /   Resume")
	if status.phase=="" and status.next>=0:title=date(status.next)
	g.txt(title,29,69,633,81,54,g.PAPER,"race",p)
	g.txt(instructions(),32,162,626,186,25,g.PAPER,"body",p)
	var note=t("Starte vor dem Üben. An späteren Terminen wechseln die Aufgaben.","Start before practising. Later checks use different tasks.")
	if id=="reaction":note=t("Die Zeit gilt für diese Tasten und enthält auch die Verzögerung des Geräts.","Times apply to these keys and include device latency.")
	elif id=="memory":note=t("Der zweite Abruf liegt in derselben Runde. An späteren Tagen kommen neue Aufträge.","The second recall is in this session. Future dates use fresh jobs.")
	elif status.phase=="apply":note=t("Optional nach dem Üben. Der neue Fall verschiebt keinen Termin.","Optional after practice. A new context does not move your dates.")
	elif status.next>=0 and status.phase=="":note=t("Bis zum nächsten Termin kannst du einzelne Fehler gezielt üben.","You can practise individual errors until your next check.")
	elif status.due:note=t("Am besten vor dem heutigen Üben. Das tatsächliche Datum wird gespeichert.","Try this before today’s practice. The actual date will be recorded.")
	if status.pending:note=t("Gleiche Aufgaben und Reihenfolge. Unterbrochene Zeiten werden ausgelassen.","Same tasks and order. Interrupted timings are excluded.")
	g.txt(note,32,350,620,92,21,g.MUTED,"body",p)
	var cta=t("Check starten","Start check") if not status.pending else t("Fortsetzen","Resume")
	if status.phase=="":cta=t("Letztes Ergebnis","Latest result")
	g.btn(cta+"    /    Enter    ›",31,457,627,72,begin,"gold",24,p,"begin_check")
	var q=g.box(762,199,781,558,Color("191f2a"),g.CLEAR,1)
	g.tag(t("Termine    /    Ergebnisse öffnen","Schedule    /    Open a result"),29,27,715,q,g.GREEN)
	var phases=R.PHASES.duplicate()
	if id not in R.FIELDS:phases.erase("apply")
	for i in phases.size():
		var step=phases[i]
		var result=R.find_phase(past,step)
		var b=g.btn("",26,78+82*i,727,72,show_result.bind(result),"ghost" if result else "off",20,q,"phase_"+step)
		var when=t("ab Start","from baseline")
		if step=="base":when=t("Heute","Today")
		elif step=="apply":when=t("optional","optional")
		elif past:when=date(int(past[0].day)+int(step.substr(1)))
		var note_line=""
		if step in status.missed:note_line=t("ausgelassen","missed")
		if step==status.phase:
			if status.pending:note_line=t("begonnen","in progress")
			elif status.due:note_line=t("fällig","due")
			elif step=="apply":note_line=t("bereit","ready")
		if result:
			when=date(result.day)
			note_line="%d / %d"%[result.hit,result.n]
			if id in ["arithmetic","reaction"]:note_line+="   ·   "+time_text(id,result)
			if id=="memory":note_line+="   +   %d / %d"%[result.late,result.late_n]
			g.glyph("chev",682,23,22,25,color,b,2.7)
		g.txt(phase(step),18,2,217,68,23,color if step==status.phase else g.PAPER,"strong",b)
		g.txt(when,236,2,164,68,21,g.MUTED,"body",b)
		g.txt(note_line,400,2,257,68,22,g.GREEN if result else g.MUTED,"strong",b,2)
	g.txt(t("Die Termine zählen ab dem Startwert. Verpasste Checks werden nicht gestapelt.","Dates count from baseline. Missed checks don’t stack."),28,491,717,59,19,g.MUTED,"body",q)
	g.btn(t("Üben","Practise")+"    /    P",55,784,335,69,practise,"teal",23,null,"practice_check")
	if id=="de":
		g.btn(t("Grammatik   /   C1–C2","Grammar   /   C1–C2"),409,784,425,69,g.go.bind("grammar"),"ghost",23,null,"grammar")
	elif id in R.FIELDS:
		g.txt(t("Vier Teilkompetenzen. Kein Nachweis für das ganze Fach.","Four skills sampled. This does not cover the whole subject."),424,786,1117,66,22,g.MUTED,"body")
	select("begin_check")

func begin():
	if view!="details":return
	var status=R.status(g.s,domain,today())
	if status.phase=="":
		if status.history:show_result(status.history.back())
		return
	if domain in ["memory","reaction"]:
		metric_phase=status.phase
		metric_start=g.stamp
		if domain=="reaction":
			g.go("signals")
			g.signals.start_check(metric_phase)
		else:
			g.go("dispatch")
			g.dispatch.start_check(metric_phase)
		return
	var pending=R.begin(g.s,domain,g.stamp,g.english,lookup(g.english).all,rng)
	if not pending:
		unavailable()
		return
	# Persist the whole assignment before revealing anything, including
	# the order of the hidden choices and the chosen language.
	if status.pending:
		pending.split=true
		clock_blocked=true
	else:clock_blocked=false
	g.save_game()
	present()

func unavailable():
	view="unavailable"
	head(name_of(domain),t("Meine Checks","Personal checks"),menu)
	g.txt(t("Diese Aufgaben konnten nicht geladen werden. Dein bisheriger Verlauf bleibt erhalten.","These tasks could not be loaded. Your existing results are safe."),60,240,1360,135,31,g.PAPER,"strong")
	g.btn(t("Zurück","Back"),58,715,488,79,menu,"gold",24,null,"check_menu")

func pending_run():
	return R.track(g.s,domain).get("pending",{})

func trace_id(slot,reason):
	return ("arithmetic/" if domain=="arithmetic" else ("reason/" if reason else "check/"))+slot.id

func trace_stage(p,kind):
	var idx=["base","apply","d7","d30","d90"].find(p.phase)
	var meta={"stage":idx,"kind":kind,"split":p.split,"interrupted":clock_blocked,"offset":[0,0,7,30,90][maxi(0,idx)],
		"language":domain if domain in ["de","en","lv"] else ("en" if p.en else "de")}
	var past=R.sessions(g.s,domain)
	if past:meta.lag_days=today()-int(past[0].day)
	return meta

func present():
	var p=pending_run()
	if not p:return
	var pos=p.rows.size()
	if pos>=p.deck.size():
		complete()
		return
	var slot=p.deck[pos]
	var short=domain=="arithmetic"
	if short:
		current={"id":slot.id,"prompt":"%d   %s   %d"%[slot.a,slot.skill,slot.b],"kind":"number","answers":[str(int(slot.value))]}
		skill={}
	else:
		current=lookup(p.en).forms.get(slot.id,{})
		skill=lookup(p.en).skills.get(slot.skill,{})
		if not current or not skill:
			unavailable()
			return
	var reason=not p.locked.is_empty()
	view="reason" if reason else "write"
	g.no_anim=true
	head(name_of(domain),t("Meine Checks","Personal checks")+"    /    "+phase(p.phase)+"    /    "+("EN" if p.en else "DE"),suspend)
	var color=tint(domain)
	g.txt("%02d   /   %02d"%[pos+1,p.deck.size()],1113,52,288,76,45,color,"race",null,2)
	var w=(1488.-(p.deck.size()-1)*6.)/p.deck.size()
	for i in p.deck.size():g.box(55+i*(w+6),162,w,7,color if i<=pos else g.BORDER,g.CLEAR,0)
	var label=t("Antwort festgelegt","Answer locked") if reason else t("Ohne Hilfe   /   Erster Versuch","No help   /   First attempt")
	if short:label=t("Ohne Zeitlimit   /   Jeder erste Versuch zählt","No deadline   /   Every first attempt counts")
	if not g.saved_ok:label=t("Speichern fehlgeschlagen   /   Speicherplatz prüfen","Save failed   /   Check free space")
	g.tag(label,59,193,1420,null,color if g.saved_ok else g.RED)
	if reason:
		Trace.begin(g,trace_id(slot,true))
		g.txt(current.prompt,58,224,1471,157,25,g.PAPER,"body")
		g.txt(current.ask,57,394,1471,86,28,color,"strong")
		for i in 3:
			var option=int(slot.order[i])
			var b=g.btn("",55,498+i*113,1486,101,choose.bind(option),"ghost",22,null,"reason"+str(i))
			var cap=g.box(22,22,57,57,color,g.CLEAR,2,b)
			g.txt(g.LETTERS[i],0,0,57,57,28,g.INK,"strong",cap,1)
			g.txt(current.options[option],107,4,1321,93,25,g.PAPER,"strong",b)
		g.txt(t("Wähle die passendste Antwort. Die Auflösung folgt am Ende.","Choose the best answer. Solutions come after the set."),57,827,1474,51,20,g.MUTED,"body")
		return
	g.txt(current.prompt,56,237,1476,192,103 if short else 30,g.PAPER,"race" if short else "strong",null,1 if short else 0)
	g.line(55,458,1485)
	var numeric=current.kind=="number"
	var placeholder=t("Zahl eingeben","Enter a number") if numeric else t("Antwort eingeben","Type your answer")
	var last=draft.get(slot.id,"")
	editor=g.field(55,501,930,92,placeholder,last)
	editor.max_length=LIMIT
	editor.add_theme_font_size_override("font_size",37)
	editor.text_submitted.connect(func(_value):commit(false))
	editor.text_changed.connect(func(value):draft[slot.id]=value)
	editor.caret_column=last.length()
	g.btn(t("Festlegen","Lock answer")+"    /    Enter    ›",1005,501,536,92,commit.bind(false),"gold",26,null,"check_commit")
	var help=t("Komma oder Punkt erlaubt. Einheit weglassen.","Use a decimal comma or point. Leave out units.") if numeric else t("Achte auf Großschreibung, Zeichen und Wortlaut.","Match capitalisation, punctuation and wording.")
	if short:help=t("Enter bestätigt. Die Zeit läuft ab Anzeige bis zur Eingabe.","Enter confirms. Timing runs from display to submission.")
	hint=g.txt(help,58,603,1467,59,21,g.MUTED,"body")
	if not numeric and domain in ["de","lv"]:
		var letters=LV.LETTERS if domain=="lv" else "äöüß"
		for i in letters.length():
			var sym=letters[i]
			g.btn(sym,55+i*72,679,64,55,insert.bind(sym,false),"ghost",24,null,"sym"+str(i))
		g.txt(t("Alt + Grundbuchstabe   /   Shift für Großbuchstaben","Alt + base letter   /   Shift for capitals"),902,676,641,58,20,g.MUTED,"body")
	g.btn(t("Weiß ich nicht","I don’t know"),55,783,376,68,commit.bind(true),"dark",22,null,"check_skip")
	Trace.confidence(g,trace_id(slot,false),455,783,360,68,null,editor)
	g.txt(t("Auslassen zählt als Fehler. Esc speichert die Stelle.","Skipping counts as a miss. Esc saves your place."),830,782,699,69,20,g.MUTED,"body",null,2)
	editor.grab_focus()
	started=Time.get_ticks_msec()

func insert(sym,upper):
	if view!="write" or not is_instance_valid(editor):return
	editor.grab_focus()
	editor.insert_text_at_caret(sym.to_upper() if upper or Input.is_key_pressed(KEY_SHIFT) else sym)

func commit(skip):
	if view!="write":return
	var p=pending_run()
	if not p or not p.locked.is_empty():return
	var slot=p.deck[p.rows.size()]
	var answer=editor.text.strip_edges()
	if not skip and answer=="":
		hint.text=t("Antworte zuerst oder wähle „Weiß ich nicht“.","Enter an answer or choose “I don’t know”.")
		hint.add_theme_color_override("font_color",g.RED)
		editor.grab_focus()
		return
	# Save correctness, never the typed response. Keep it only for feedback
	# in this process and discard the draft as soon as the answer is locked.
	draft.erase(slot.id)
	if not skip:recorded[slot.id]=answer
	p.locked={"skill":slot.skill,"id":slot.id,"first":not skip and R.correct(answer,current),
		"skip":skip,"ms":-1 if skip or clock_blocked else maxi(0,Time.get_ticks_msec()-started)}
	Trace.mark(g,trace_id(slot,false),p.locked.first,null,false,trace_stage(p,"skip" if skip else "answer"))
	if domain=="arithmetic":
		for key in ["a","b","value"]:p.locked[key]=slot[key]
	if skip or domain=="arithmetic":
		save_row(-1)
		return
	g.save_game()
	present()

func choose(choice):
	if view!="reason" or choice not in [0,1,2]:return
	save_row(choice)

func save_row(choice):
	var p=pending_run()
	if not p or not p.locked:return
	var row=p.locked
	if choice>=0:
		var info=trace_stage(p,"answer")
		info.choice=choice
		Trace.mark(g,trace_id(row,true),choice==0,null,false,info)
	row.reason=choice
	row.hit=row.first and (choice==0 or domain=="arithmetic")
	p.rows.append(row)
	p.locked={}
	clock_blocked=false
	if p.rows.size()==p.deck.size():complete()
	else:
		g.save_game()
		present()

func complete():
	var result=R.finish(g.s,domain,today())
	if not result:return
	g.save_game()
	show_result(result)

func suspend():
	if view not in ["reason","write"]:return
	if "answer_log" in g:g.answer_log.clear()
	var p=pending_run()
	if p:
		p.split=true
		if p.locked:p.locked.ms=-1
	g.save_game()
	overview(domain)

func show_result(result):
	if not result:return
	picked=result
	view="result"
	Report.summary(self)

func inspect(i):
	if i<0 or i>=picked.get("rows",[]).size():return
	detail=i
	view="review"
	Report.detail(self)

func practise():
	if view=="review" and domain in R.FIELDS:
		var id=picked.rows[detail].skill
		var target=lookup(picked.en).skills[id].target
		if domain=="lv":
			g.go("latvian")
			for i in g.latvian.bank.size():
				if g.latvian.bank[i].id==target:
					g.latvian.start([i])
					break
			return
		if domain in g.CODES:
			var index=int(target.get_slice("-",1))
			if index>=0 and index<g.syllabus.size() and g.syllabus[index].id==target:
				g.praxis.open_from_today(g.syllabus[index],false)
				return
	match domain:
		"reaction":g.go("signals")
		"memory":g.go("dispatch")
		"arithmetic":g.go("flight")
		"lv":g.go("latvian")
		"judgement":g.go("fieldwork")
		_:
			g.go("drills")
			g.studio.choose(domain)

func record_check(id,step,run):
	domain=id
	var result=R.record_metric(g.s,id,today(),step,g.english,run,metric_start)
	if result:g.save_game()
	return result

func return_metric(id,result={}):
	domain=id
	returning=true
	g.go("checks")
	if result:show_result(result)

func input(e):
	if not (e is InputEventKey and e.pressed):return false
	var k=e.keycode
	if e.echo:return k in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE] or (view=="reason" and k in g.PICK)
	if k==KEY_ESCAPE:
		match view:
			"menu":g.go(origin)
			"result":overview(domain)
			"review":show_result(picked)
			"write","reason":suspend()
			_:menu()
		return true
	if view=="write":
		if k in [KEY_ENTER,KEY_KP_ENTER] and (g.keys.owner()==editor or not g.keys.owner()):
			commit(false)
			return true
		if e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed and current.kind=="text" and domain in ["lv","de"]:
			var bases=LV.BASE if domain=="lv" else "AOUS"
			var pos=bases.find(OS.get_keycode_string(k))
			if pos>=0:
				insert((LV.LETTERS if domain=="lv" else "äöüß")[pos],e.shift_pressed)
				return true
		return false
	if view=="menu":
		var index=k-KEY_KP_1 if k>=KEY_KP_1 and k<=KEY_KP_9 else k-KEY_1
		if index>=0 and index<R.DOMAINS.size():overview(R.DOMAINS[index])
		elif k==KEY_G:g.go("fieldwork")
		elif k==KEY_V:g.go("progress")
		else:return false
		return true
	if view=="reason" and k in g.PICK:
		g.hooks["reason"+str(g.PICK.find(k))].pressed.emit()
		return true
	if view in ["result","details","review"] and k==KEY_P:
		practise()
		return true
	if view=="result" and k>=KEY_1 and k<=KEY_4 and domain in R.FIELDS:
		inspect(k-KEY_1)
		return true
	if view=="review" and k in [KEY_PAGEUP,KEY_PAGEDOWN]:
		inspect(posmod(detail+(1 if k==KEY_PAGEDOWN else -1),picked.rows.size()))
		return true
	if not g.keys.owner() and k in [KEY_ENTER,KEY_KP_ENTER]:
		if view=="details":begin()
		elif view=="result":overview(domain)
		elif view=="review":show_result(picked)
		else:return false
		return true
	return false
