extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Authentic prompts remain in German whichever menu language is selected.
## Controlled rewrites and free writing deliberately have different evidence.
const Practice=preload("res://learning/grammar_practice.gd")
const Desk=preload("res://learning/german_desk.gd")
const INK_RED=Color("ff957c")
const DARK_PANEL=Color("202733")
const SYMBOLS="äöüß"
var g
var profile={}
var bank=[]
var by_id={}
var selected={}
var origin="home"
var view="menu"
var rng=RandomNumberGenerator.new()
var writer=Desk.new()
var editor
var message
var draft=""
var previous=""
var current={}
var card={}
var last_id=""

func t(de,en):
	return en if g.english else de

func today():
	if not g.auto:
		g.day=Time.get_date_string_from_system()
		g.stamp=g.dnum(g.day)
	return g.stamp

func date(n):
	return g.nice(g.dt(n))

func open(game):
	g=game
	if bank.is_empty():
		rng.randomize()
		bank=Practice.bank()
		for s in bank:by_id[s.id]=s
	profile=Practice.profile(g.s)
	writer.setup(self)
	menu()

func select(key):
	if g.keys.keyboard and key in g.hooks:g.keys.select(g.hooks[key])

func head(title,caption,back):
	g.page("flat")
	var b=g.btn("",55,43,65,63,back,"ghost",22,null,"back")
	g.glyph("back",15,14,34,34,g.SUN,b,3.)
	g.tag(caption,148,31,1237,null,INK_RED)
	g.txt(title.to_upper(),145,61,1289,86,59,g.PAPER,"race")
	g.glyph("logo",1463,39,78,76,g.SUN)
	g.line(55,163,1488)
	if not g.saved_ok:g.txt(t("Speichern fehlgeschlagen. Prüfe den Speicherort.","Save failed. Check your save location."),371,0,894,31,18,g.RED,"strong",null,1)

func menu():
	view="menu"
	var stats=Practice.count(g.s,today())
	head("Deutsch    /    "+t("Grammatik","Grammar"),t("C1–C2    /    Sicher formulieren","C1–C2    /    Write with precision"),g.go.bind(origin))
	var box=g.box(55,192,831,485,DARK_PANEL,g.CLEAR,1)
	g.box(0,0,831,6,INK_RED,g.CLEAR,0,box)
	g.tag(t("Vier Sätze    /    Erst selbst schreiben","Four sentences    /    Try without help"),34,28,750,box,INK_RED)
	var line=t("Was würdest du ändern?","What would you change?")
	if stats.paused:line=t("Deine Runde läuft","Your set is in progress")
	elif stats.checks:line=t("Neue Sätze sind fällig","Fresh checks are due")
	elif stats.due:line=t("Zeit zum Wiederholen","Time to revisit")
	g.txt(line,32,72,771,91,46,g.PAPER,"title",box)
	var sub=t("Forme ganze Sätze um. Vergleiche deinen Text mit der Zielform und versuche es noch einmal aus dem Kopf. Schwierige Regeln kommen früher zurück.","Rewrite whole sentences. Compare your wording with the target and try again from memory. Rules you struggle with return sooner.")
	if stats.paused:sub=t("Du machst mit der gespeicherten Aufgabe weiter. Entwürfe einzelner Sätze bleiben nur bis zum Schließen des Spiels erhalten.","Continue the saved task. Unsubmitted sentence drafts last until you close the game.")
	g.txt(sub,34,170,759,127,25,g.PAPER,"body",box)
	g.txt(t("%d von %d begonnen    /    %d fällig    /    %d neue Satzproben","%d of %d started    /    %d due    /    %d fresh checks")%[stats.begun,bank.size(),stats.due,stats.checks],34,308,764,53,22,g.GREEN,"strong",box)
	var start_text=t("Fortsetzen","Resume") if stats.paused else t("Gemischt starten","Start mixed practice")
	g.btn(start_text+"    /    Enter    ›",34,378,761,77,start,"gold",25,box,"de_start")
	var links=[
		["R",t("Regeln & Beispiele","Rules & examples"),t("16 Themen mit Einzelübungen","16 topics with focused drills"),library,"de_topics"],
		["W",t("Schreibwerkstatt","Writing desk"),t("Stellung nehmen, präzisieren, überarbeiten","State your case, clarify and revise"),writer.menu,"de_desk"],
		["V",t("Späterer Abruf","Delayed recall"),t("Neue Sätze nach 7, 30 und 90 Tagen","Fresh sentences after 7, 30 and 90 days"),history,"de_progress"]]
	for i in links.size():
		var a=links[i]
		var b=g.btn("",906,192+166*i,636,153,a[3],"ghost",23,null,a[4])
		var key=g.box(24,28,46,46,INK_RED,g.CLEAR,2,b)
		g.txt(a[0],0,-1,46,46,23,g.INK,"strong",key,1)
		g.txt(a[1],94,15,497,68,31,g.PAPER,"title",b)
		g.txt(a[2],95,76,487,68,21,g.MUTED,"body",b)
		g.glyph("chev",585,37,22,25,INK_RED,b)
	g.txt(t("Das Ziel ist sicheres Schreiben im österreichischen Standarddeutsch. Die Aufgaben messen einzelne Formen. Für eine Niveaueinschätzung brauchst du auch freie Texte und Rückmeldung.","The aim is confident writing in Austrian Standard German. These tasks check individual forms. A level assessment also needs independent writing and feedback."),57,706,966,147,22,g.MUTED,"body")
	g.btn(t("Ganze BRP-Texte","Full BRP writing")+"   ›",1074,743,467,78,exam_texts,"teal",23,null,"de_brp")
	select("de_start")

func exam_texts():
	g.go("drills")
	g.studio.choose("de")

func library():
	view="library"
	head(t("Regeln & Beispiele","Rules & examples"),t("Deutsch    /    Thema wählen","German    /    Pick a topic"),menu)
	for col in 2:
		var x=55+752*col
		g.tag(["Formen und Satzbau","Sätze verbinden und verdichten"][col],x,183,721,null,g.GREEN)
		for j in 8:
			var idx=col*8+j
			if idx>=bank.size():break
			var entry=bank[idx]
			var row=profile.items.get(entry.id,{})
			var due=Practice.checkpoint(row,g.stamp)>0 or int(row.get("due",g.stamp+1))<=g.stamp
			var b=g.btn("",x,228+j*76,733,66,focus_skill.bind(entry.id),"teal" if due else "ghost",22,null,"rule"+str(idx))
			g.txt("%02d"%(idx+1),17,0,54,66,28,INK_RED,"race",b,1)
			g.txt(entry.title,82,1,584,64,22,g.PAPER,"strong",b)
			g.glyph("chev",683,21,21,24,INK_RED,b)
	select("rule0")

func focus_skill(id):
	if id not in by_id:
		library()
		return
	view="rule"
	selected=by_id[id]
	head(selected.title,t("Deutsch    /    Regel und Beispiel","German    /    Rule and example"),library)
	var row=profile.items.get(id,{})
	var sealed=Practice.checkpoint(row,today())>0
	if not sealed:
		Practice.note_help(profile,id,g.stamp)
		g.save_game()
	var left=g.box(55,198,857,501,DARK_PANEL,g.CLEAR,0)
	g.tag(t("Regel","Rule"),32,30,770,left,INK_RED)
	var note=selected.rule
	if sealed:note=t("Heute ist ein neuer Satz fällig. Versuche ihn zuerst ohne Regel und Beispiel. Danach kannst du beides hier nachlesen.","A fresh sentence is due. Try it without the rule or example first. Both are available here afterwards.")
	g.txt(note,32,75,788,212,27,g.PAPER,"body",left)
	g.line(33,299,787,left)
	g.tag(t("Beispiel","Example"),32,323,747,left,g.GREEN)
	g.txt(t("Nach dem Check verfügbar","Available after the check") if sealed else selected.model,32,361,786,115,24,g.PAPER,"strong",left)
	var right=g.box(932,198,610,501,Color("19222c"),g.CLEAR,0)
	g.tag(t("Deine Satzproben","Your fresh checks"),27,29,546,right,g.SUN)
	for i in 3:
		var day=Practice.DAYS[i]
		var result=deadline(row,day)
		g.txt(t("Tag ","Day ")+str(day),26,84+79*i,143,69,26,g.PAPER,"strong",right)
		g.txt(result,173,85+79*i,406,67,22,g.GREEN,"strong",right,2)
	g.line(26,340,554,right)
	var warning=t("Wenn du die Regel vorher liest, zählt die Übung heute als unterstützt. Die späteren Proben bleiben getrennt.","Reading the rule first marks today’s practice as assisted. Later checks remain separate.")
	if profile.pending:warning=t("Du hast noch eine Runde offen. Beende sie zuerst. Danach kannst du jedes Thema einzeln üben.","You have a set in progress. Finish it first, then practise any topic individually.")
	g.txt(warning,26,357,549,127,22,g.MUTED,"body",right)
	g.btn(t("Alle Regeln","All rules"),55,755,428,83,library,"ghost",23,null,"de_library")
	g.btn(t("Im Text üben","Use in writing"),501,755,393,83,writer.for_skill.bind(id),"teal",23,null,"de_use")
	var cta=t("Offene Runde","Resume set") if profile.pending else t("Diesen Satztyp üben","Practise this structure")
	g.btn(cta+"    /    Enter   ›",912,755,630,83,start.bind(id),"gold",24,null,"de_one")
	select("de_one")

func deadline(item,offset):
	if not item:return "—"
	for result in item.get("checks",[]):
		if result.offset==offset:
			var stamp=date(result.day)
			return stamp+("   "+t("Treffer","match") if result.hit else "   "+t("üben","review"))
	if offset<maxi(int(item.get("last_offset",0)),Practice.latest_offset(item,g.stamp)):return t("ausgelassen","missed")
	if offset==Practice.checkpoint(item,g.stamp):return t("jetzt fällig","due now")
	if int(item.baseline.day)+offset<=g.stamp:return t("ab morgen","from tomorrow")
	return date(int(item.baseline.day)+offset)

func history():
	view="history"
	var info=Practice.count(g.s,today())
	head(t("Späterer Abruf","Delayed recall"),t("Deutsch    /    Neue Sätze","German    /    New sentences"),menu)
	g.txt(t("Start ohne Hilfe    %d/%d      ·      Neue Sätze    %d/%d      ·      Erstversuche mit passender Zielform","Unaided baseline    %d/%d      ·      Fresh checks    %d/%d      ·      First attempts matching the target")%[info.base,info.base_n,info.hit,info.n],55,181,1469,67,25,g.PAPER,"strong")
	g.tag(t("Struktur","Structure"),76,266,472,null,g.GREEN)
	for i in 3:g.tag(t("Tag ","Day ")+str(Practice.DAYS[i]),659+i*279,266,243,null,g.GREEN)
	var scroll=g.scrollarea(53,311,1496,463,bank.size()*73)
	for i in bank.size():
		var row=bank[i]
		var b=g.btn("",3,i*73+3,1451,64,focus_skill.bind(row.id),"ghost",22,scroll,"history"+str(i))
		g.txt(row.title,22,0,556,63,21,g.PAPER,"strong",b)
		for k in 3:
			var value=deadline(profile.items.get(row.id,{}),Practice.DAYS[k])
			g.txt(value,600+279*k,0,268,63,20,g.MUTED,"strong",b)
	g.txt(t("Ab deinem ersten Versuch pro Thema. Fehlende Termine werden nicht nachträglich als Treffer gewertet.","From your first attempt at each topic. Missed dates never count as successes."),56,791,1466,59,21,g.MUTED,"body")
	select("history0")

func start(only=""):
	Practice.begin(bank,profile,today(),rng,only)
	g.save_game()
	present()

func present():
	var p=profile.pending
	if not p:
		menu()
		return
	card=p.queue[int(p.i)]
	selected=by_id[card.id]
	current=selected.cases[int(card.which)]
	if not card.offset and not p.checked and int(profile.get("read_on",{}).get(card.id,-1))==today():p.hint=true
	if last_id!=card.id+str(int(card.which)):
		draft=""
		previous=""
		last_id=card.id+str(int(card.which))
	if p.checked:feedback()
	else:compose()

func title_line():
	var p=profile.pending
	var line="Deutsch    /    %02d   –   %02d"%[int(p.i)+1,p.queue.size()]
	if card.offset:line+=t("    /    Neue Satzprobe   ·   Tag ","    /    Fresh check   ·   Day ")+str(int(card.offset))
	return line

func trace_id():
	return "edit/%s/%d"%[card.id,int(card.which)]

func compose(repair=false):
	view="repair" if repair else "edit"
	head(t("Noch einmal aus dem Kopf","Try again from memory") if repair else selected.title,title_line(),menu)
	var box=g.box(55,192,1487,251,DARK_PANEL,g.CLEAR,1)
	g.box(0,0,7,251,INK_RED,g.CLEAR,0,box)
	g.txt(current.cue,33,13,1414,93,26,INK_RED,"strong",box)
	g.line(34,112,1411,box)
	g.txt(current.source,33,121,1414,121,31,g.PAPER,"body",box)
	editor=g.field(55,471,1487,125,t("Den ganzen Satz mit Satzzeichen schreiben …","Write the whole German sentence, including punctuation …"),"" if repair else draft,null,true)
	editor.add_theme_font_size_override("font_size",26)
	editor.text_changed.connect(changed)
	editor.set_caret_column(editor.text.length())
	for i in SYMBOLS.length():
		g.btn(SYMBOLS[i],55+76*i,620,64,55,insert.bind(i),"ghost",23,null,"de_char"+str(i))
	g.txt(t("Alt + A O U S   /   Shift für Großbuchstaben","Alt + A O U S   /   Shift for capitals"),373,616,723,62,20,g.MUTED,"body")
	if not card.offset and not repair:
		g.btn(t("Regel ansehen","See rule")+"    /    F1",1167,615,375,65,hint,"ghost",21,null,"de_hint")
	message=g.txt(t("Gleiche Bedeutung und vorgegebene Wörter beibehalten. Nur die erste Eingabe zählt.","Preserve the meaning and specified words. Only the first submission counts."),56,687,1476,76,21,g.MUTED,"body")
	if not repair and not profile.pending.hint:Trace.confidence(g,trace_id(),526,780,343,72,null,editor)
	else:Trace.begin(g,trace_id())
	if repair:message.text=t("Nur Übung. Das erste Ergebnis bleibt erhalten.","Practice only. Your original result stays on record.")
	elif profile.pending.hint:message.text=t("Mit Hilfe. Das Ergebnis zählt als Übung.","Assisted. This is a practice attempt.")
	elif card.offset:message.text=t("Ohne Hinweis. Danach siehst du die Regel und die Auflösung.","No hints. The rule and worked answer follow your attempt.")
	g.btn(t("Zur Lösung","Back to answer") if repair else t("Weiß ich nicht","I don’t know"),55,780,449,72,feedback if repair else submit.bind(true),"ghost",22,null,"de_skip")
	g.btn(t("Satz prüfen","Check sentence")+"    /    Enter    ›",892,780,650,72,submit.bind(false),"gold",24,null,"de_check")
	editor.grab_focus()

func changed():
	if view=="edit":draft=editor.text

func insert(i,upper=false):
	if not is_instance_valid(editor):return
	editor.grab_focus()
	var letter=SYMBOLS[i]
	if upper or Input.is_key_pressed(KEY_SHIFT):letter="ẞ" if i==3 else letter.to_upper()
	editor.insert_text_at_caret(letter)

func hint():
	if card.offset or view!="edit":return
	Practice.note_help(profile,card.id,today())
	g.save_game()
	view="hint"
	head(selected.title,t("Deutsch    /    Hilfe","German    /    Hint"),compose)
	g.tag(t("Regel","Rule"),56,217,1419,null,INK_RED)
	g.txt(selected.rule,55,260,1438,171,31,g.PAPER,"body")
	g.line(55,487,1484)
	g.tag(t("Beispiel mit anderen Wörtern","Example with different wording"),56,524,1439,null,g.GREEN)
	g.txt(selected.model,55,558,1475,131,29,g.PAPER,"strong")
	g.btn(t("Zur Aufgabe","Return to task")+"    /    Enter   ›",797,764,744,79,compose,"gold",23,null,"de_return")
	select("de_return")

func submit(skip):
	if view not in ["edit","repair"]:return
	var raw=editor.text.strip_edges()
	if not skip and not raw:
		message.text=t("Schreib zuerst deinen Satz oder wähle „Weiß ich nicht“.","Write a sentence or choose “I don’t know”.")
		message.add_theme_color_override("font_color",g.RED)
		editor.grab_focus()
		return
	var good=not skip and Practice.matches(raw,current.answers)
	if view=="repair":
		Trace.mark(g,trace_id(),good,null,true,{"kind":"correction","language":"de"})
		Trace.begin(g,trace_id())
		if good:
			profile.pending.results.back().fixed=true
			g.save_game()
			feedback()
		else:
			var shape=Practice.contrast(raw,current.answers)
			message.text=t("Prüfe diese Stelle    /    ","Look closely at this part    /    ")+shape.snippet
			message.add_theme_color_override("font_color",INK_RED)
			editor.grab_focus()
		return
	previous=raw if not skip else ""
	draft=""
	var res=Practice.record(profile,today(),good,skip)
	if not res:return
	Trace.mark(g,trace_id(),good,null,res.assisted,{"kind":"skip" if skip else "answer","offset":card.offset,
		"lag_days":today()-int(profile.items[card.id].baseline.day),"language":"de"})
	g.save_game()
	if res.hit:g.play("good",-4.)
	feedback()

func feedback():
	view="feedback"
	var r=profile.pending.results.back()
	# A saved answer can be reopened on its next checkpoint day.
	if Practice.note_feedback(profile,today()):g.save_game()
	var label=t("Zielform getroffen","Target matched") if r.match else t("Form vergleichen","Compare the forms")
	if r.assisted:label+=t("   /   mit Hilfe","   /   with help")
	if r.fixed:label=t("Selbst korrigiert","Corrected on retry")
	head(label,title_line(),menu)
	var left=g.box(55,195,745,528,DARK_PANEL,g.CLEAR,0)
	var right=g.box(818,195,724,528,Color("19222c"),g.CLEAR,0)
	var show_entry=previous!=""
	var own=previous if show_entry else current.source
	g.tag(t("Dein erster Versuch","Your first attempt") if show_entry else t("Ausgangssatz","Source sentence"),26,19,682,left,g.MUTED)
	var field=g.field(25,63,695,150,"",own,left,true)
	field.editable=false
	var best=Practice.contrast(previous,current.answers)
	g.tag(t("Eine passende Zielform","One matching target"),26,232,681,left,g.GREEN)
	g.txt(best.answer,25,271,691,153,23,g.PAPER,"strong",left)
	var tip=t("Auch andere Formulierungen können korrekt sein.","Other phrasings may also be correct.")
	if not r.match and show_entry and best.snippet:
		tip=t("Prüfe die Stelle   /   ","Check this part   /   ")+best.snippet
	g.txt(tip,26,431,680,80,20,INK_RED if not r.match else g.MUTED,"body",left)
	g.tag(t("Warum?","Why?"),27,19,661,right,INK_RED)
	g.txt(current.why,27,60,661,179,23,g.PAPER,"strong",right)
	g.line(27,253,664,right)
	g.tag(t("Regel","Rule"),27,271,659,right,g.GREEN)
	g.txt(selected.rule,27,309,667,201,22,g.PAPER,"body",right)
	g.txt(t("Wiederholen ab   ","Review from   ")+date(r.due),54,769,438,77,21,g.MUTED,"body")
	g.btn(t("Ohne Vorlage","Try from memory")+"   /   R",508,768,417,78,compose.bind(true),"ghost",22,null,"de_repair")
	g.btn(t("Weiter","Next")+"    /    Enter    ›",942,768,600,78,advance,"gold",24,null,"de_next")
	select("de_next")

func advance():
	if view!="feedback":return
	draft=""
	last_id=""
	previous=""
	var done=Practice.advance(profile)
	g.save_game()
	if done:summary()
	else:present()

func summary():
	view="summary"
	var rows=profile.last
	var n=rows.filter(func(r):return r.hit).size()
	head(t("%d von %d ohne Hilfe","%d of %d without help")%[n,rows.size()],t("Deutsch    /    Erster Versuch","German    /    First attempt"),menu)
	g.txt(t("Öffne eine Regel oder übertrage sie in einen eigenen Text. Korrekturen bleiben von Erstversuchen getrennt.","Open a rule or use it in your own text. Corrections are separate from first attempts."),55,186,1460,83,24,g.MUTED,"body")
	var target=rows[0].id
	for i in rows.size():
		var r=rows[i]
		var b=g.btn("",55,286+103*i,1487,89,focus_skill.bind(r.id),"ghost",24,null,"de_row"+str(i))
		var label=t("Treffer","Match") if r.hit else t("Üben","Practise")
		if r.assisted:label=t("Mit Hilfe","With help")
		if r.fixed and not r.hit:label=t("Korrigiert","Revised")
		if not r.hit:target=r.id
		g.txt(by_id[r.id].title,25,0,752,88,26,g.PAPER,"strong",b)
		g.txt(label,780,1,289,86,23,g.GREEN if r.hit else INK_RED,"strong",b)
		g.txt(date(r.due),1112,0,255,88,23,g.MUTED,"body",b,2)
		g.glyph("arrow",1423,30,30,30,g.SUN,b)
	g.btn(t("Zur Übersicht","Overview"),55,768,371,77,menu,"ghost",23,null,"de_home")
	g.btn(t("Vier weitere Sätze","Four more")+"    ›",444,768,472,77,start,"teal",23,null,"de_again")
	g.btn(t("Im Text anwenden","Use it in writing")+"    /    W   ›",934,768,608,77,writer.for_skill.bind(target),"gold",23,null,"de_write")
	select("de_write")

func input(e):
	if not (e is InputEventKey and e.pressed):return false
	var k=e.keycode
	if e.echo:return k in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE] and view!="desk"
	if view=="desk":return writer.input(e)
	if k==KEY_ESCAPE:
		match view:
			"menu":g.go(origin)
			"rule":library()
			"repair":feedback()
			"hint":compose()
			_:menu()
		return true
	if view in ["edit","repair"]:
		if k==KEY_F1 and view=="edit":
			hint()
			return true
		if g.keys.owner()==editor:
			if e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed and k in [KEY_A,KEY_O,KEY_U,KEY_S]:
				insert([KEY_A,KEY_O,KEY_U,KEY_S].find(k),e.shift_pressed)
				return true
			if k in [KEY_ENTER,KEY_KP_ENTER]:
				submit(false)
				return true
		return false
	if view=="menu" and k in [KEY_W,KEY_R,KEY_V]:
		if k==KEY_W:writer.menu()
		elif k==KEY_R:library()
		else:history()
		return true
	if view=="summary" and k==KEY_W:
		g.hooks.de_write.pressed.emit()
		return true
	if view=="feedback" and k==KEY_R:
		compose(true)
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER] and not g.keys.owner():
		match view:
			"menu":start()
			"rule":start(selected.id)
			"feedback":advance()
			"hint":compose()
			"summary":menu()
			_:return false
		return true
	return false
