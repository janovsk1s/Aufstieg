extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Each decision requires a quantity AND a choice. On a later visit
## the same principle is tested under a different constraint.
const SetPractice=preload("res://learning/recall_set.gd")
const ACCENT=Color("78e5ce")
var g
var profile={}
var bank=[]
var view=""
var origin="home"
var field
var message
var index=-1
var case_index=-1
var order=[]
var task={}
var topic={}
var review={}

func t(de,en):
	return en if g.english else de

func line(pair):
	return pair[int(g.english)]

func open(game):
	g=game
	if bank.is_empty():bank=JSON.parse_string(FileAccess.get_file_as_string("res://learning/decisions.json"))
	profile=SetPractice.init(g.s.get("decisions",{}))
	g.s.decisions=profile
	if not profile.has("plans"):profile.plans=[]
	menu()

func header(title,desc,back):
	g.page("flat")
	g.btn(g.loc("‹   Zurück"),54,44,177,57,back,"ghost",21,null,"back")
	g.tag(t("Entscheiden","Decisions")+"    /    "+desc,268,58,1054,null,ACCENT)
	g.glyph("logo",1463,30,77,77,g.SUN)
	g.txt(title.to_upper(),51,112,1501,110,80,g.PAPER,"race")

func menu():
	view="menu"
	header(t("Was würdest du tun?","What would you do?"),t("Alltag","Everyday practice"),g.go.bind(origin))
	var summary=SetPractice.summary(profile,g.stamp)
	var p=g.box(54,245,700,592,Color("202733"),g.CLEAR,0)
	g.box(0,0,700,6,ACCENT,g.CLEAR,0,p)
	g.tag(t("12 Werkzeuge    /    24 Fälle","12 skills    /    24 cases"),32,30,640,p,ACCENT)
	g.txt(t("Erst rechnen. Dann entscheiden.","Calculate first. Then decide."),30,77,650,75,43,g.PAPER,"title",p)
	g.txt(t("Die Zahl legst du fest, bevor du die Optionen siehst. Beim nächsten Mal ändert sich der Fall. Wie gut hält deine Entscheidung?","Commit to a number before you see the options. Next time the situation changes. Does your decision still hold?"),33,166,638,110,25,g.PAPER,"body",p)
	g.line(33,297,635,p)
	g.txt(t("%d von 12 geübt   ·   %d fällig","%d of 12 tried   ·   %d due")%[summary.seen,summary.due],33,312,640,54,30,g.PAPER,"strong",p)
	g.txt(t("Später beides richtig    %d / %d","Both correct on later checks    %d / %d")%[summary.hit,summary.late],33,370,629,46,22,g.MUTED,"body",p)
	var pending=profile.pending
	var label=t("Weiter","Continue") if pending else t("Nächster Fall","Next case")
	g.btn(label+"    /    Enter    ›",30,460,639,94,start,"gold",26,p,"decision_start")
	var q=g.box(777,245,768,466,Color("181e29"),g.CLEAR,0)
	g.tag(t("Selbst wählen","Pick a skill"),26,19,673,q,g.SUN)
	for i in bank.size():
		var entry=bank[i]
		var status=profile.items.get(entry.id,{})
		var due=not status.is_empty() and status.due<=g.stamp
		var b=g.btn("",23+(i%2)*368,68+int(i/2)*65,355,56,start.bind(i),"teal" if due else "ghost",22,q,"topic"+str(i))
		g.txt("%02d"%(i+1),14,2,41,49,20,ACCENT if status else g.MUTED,"strong",b)
		g.txt(line(entry.title),62,0,280,54,21,g.PAPER,"strong",b)
		b.disabled=not pending.is_empty() and int(pending.index)!=i
	var n=outstanding(profile,g.stamp)
	var caption=t("Meine Alltagsversuche","My field tests")
	if n>0:caption+=t("    ·    %d offen","    ·    %d due")%n
	g.btn(caption+"    ›",777,733,768,104,journal,"teal",26,null,"journal")
	if g.keys.keyboard:g.keys.select(g.hooks.decision_start)

func start(which=-1):
	if profile.pending.is_empty():
		var sorted=SetPractice.order(bank,profile,g.stamp)
		if which<0:which=sorted.front()
		var row=profile.items.get(bank[which].id,{})
		var ids=[0,1,2]
		ids.shuffle()
		profile.pending={"index":which,"variant":SetPractice.variant(row,bank[which].cases.size()),"order":ids,"number":"","fixed":false}
		g.save_game()
	var data=profile.pending
	index=int(data.index)
	case_index=int(data.variant)
	topic=bank[index]
	task=topic.cases[case_index]
	order=data.order.map(func(v):return int(v))
	if data.fixed:choose()
	else:calculate()

func story(second):
	header(line(topic.title),t("Schritt %d von 2","Step %d of 2")%(2 if second else 1),menu)
	var p=g.box(54,248,709,586,Color("222b39"),g.CLEAR,0)
	g.box(0,0,709,6,ACCENT,g.CLEAR,0,p)
	g.tag(t("Situation","Situation")+"    /    %02d %s"%[index+1,"AB"[case_index]],31,28,639,p,ACCENT)
	g.txt(line(task.brief),32,82,645,254,31,g.PAPER,"strong",p)
	g.line(31,366,645,p)
	g.txt(line(task.ask),32,391,644,154,26,g.PAPER,"body",p)

func calculate():
	view="number"
	Trace.begin(g,"decision/%s/%d"%[topic.id,case_index])
	story(false)
	g.tag(t("Deine Rechnung","Your calculation"),820,280,604,null,g.SUN)
	field=g.field(817,357,669,105,t("Ergebnis ohne Einheit","Number only"),profile.pending.number)
	field.max_length=14
	field.keep_editing_on_text_submit=true
	field.add_theme_font_size_override("font_size",34)
	field.text_changed.connect(func(value):
		profile.pending.number=value
		g.delay_save())
	field.text_submitted.connect(func(_value):commit())
	message=g.txt(t("Rechne in deinem Tempo. Nach dem Bestätigen bleibt diese Zahl für die Entscheidung stehen.","Take your time. You’ll decide using the number you commit to here."),820,485,669,121,25,g.MUTED,"body")
	g.btn(t("Festlegen","Commit")+"    /    Enter    ›",815,690,678,93,commit,"gold",26,null,"commit")
	field.grab_focus()
	field.caret_column=field.text.length()

func commit():
	if view!="number":return
	var n=field.text.strip_edges().replace(",",".").replace("−","-")
	if not n.is_valid_float() or not is_finite(n.to_float()):
		message.text=t("Gib eine Zahl ohne Einheit ein.","Enter a number without units.")
		message.add_theme_color_override("font_color",g.RED)
		field.grab_focus()
		return
	profile.pending.number=field.text.strip_edges()
	Trace.mark(g,"decision/%s/%d"%[topic.id,case_index],is_equal_approx(n.to_float(),solve(task.calc).number))
	profile.pending.fixed=true
	g.save_game()
	choose()

func choose():
	view="choose"
	Trace.begin(g,"decision/%s/%d/choice"%[topic.id,case_index])
	story(true)
	g.tag(t("Dein Ergebnis","Your result")+"    /    "+profile.pending.number,808,267,669,null,ACCENT)
	g.txt(t("Wie gehst du jetzt vor?","What would you do next?"),806,319,680,68,38,g.PAPER,"title")
	for i in 3:
		var b=g.btn("",808,417+128*i,731,115,decide.bind(i),"ghost",22,null,"decide"+str(i))
		g.txt(g.bindings.pick(i),18,19,68,77,39,g.SUN,"race",b,1)
		g.txt(line(task.options[order[i]]),110,7,594,100,24,g.PAPER,"strong",b)

static func solve(calc):
	var total=float(calc[0])
	var steps=PackedStringArray()
	for i in range(1,calc.size(),2):
		var prev=total
		var rhs=float(calc[i+1])
		match calc[i]:
			"+":total+=rhs
			"-":total-=rhs
			"×":total*=rhs
			"/":total/=rhs
		steps.append("%d %s %d = %d"%[prev,"÷" if calc[i]=="/" else calc[i],rhs,total])
	return {"number":total,"steps":"     ·     ".join(steps) if steps else str(int(total))}

func decide(slot):
	if view!="choose":return
	view="feedback"
	var solution=solve(task.calc)
	var raw=profile.pending.number
	var right=is_equal_approx(raw.replace(",",".").replace("−","-").to_float(),solution.number)
	var choice=order[slot]
	Trace.mark(g,"decision/%s/%d/choice"%[topic.id,case_index],choice==0,null,false,{"choice":choice})
	var both=right and choice==0
	review=SetPractice.record(profile,topic.id,case_index,g.stamp,both)
	profile.pending={}
	var row=profile.items[topic.id]
	row.last={"number":raw,"numeric":right,"choice":choice,"variant":case_index}
	g.save_game()
	header(t("Beides richtig","Both correct") if both else t("Noch mal hinsehen","Take a closer look"),t("Auswertung","Review"),menu)
	var p=g.box(54,241,728,469,Color("222b39"),g.CLEAR,0)
	g.tag(t("Deine Zahl","Your number")+"    "+raw,28,20,664,p,g.GREEN if right else g.RED)
	g.txt(solution.steps,27,61,668,89,29,g.PAPER,"strong",p)
	g.line(28,171,668,p)
	g.tag(t("Deine Entscheidung","Your decision"),28,193,664,p,g.GREEN if choice==0 else g.RED)
	g.txt(line(task.options[choice]),27,236,667,83,27,g.PAPER,"strong",p)
	g.txt((t("Passend wäre    ","A better fit    ")+line(task.options[0])) if choice else t("Deine Entscheidung passt zur Situation.","Your decision fits the situation."),27,338,666,90,24,g.GREEN,"body",p)
	var q=g.box(801,241,743,469,Color("19212c"),g.CLEAR,0)
	g.tag(t("Warum?","Why?"),30,20,670,q,ACCENT)
	g.txt(line(task.why),30,59,677,174,26,g.PAPER,"strong",q)
	g.txt(line(topic.principle),30,247,676,113,24,g.MUTED,"body",q)
	g.line(27,378,677,q)
	var badge=t("Wiederholung","Repeat") if not review.first else (t("Späterer Test","Delayed check") if review.delayed else t("Übung","Practice"))
	g.txt(badge+t("    ·    Nächster Fall am ","    ·    Next case due ")+g.nice(g.dt(review.due)),29,391,679,58,22,g.SUN,"strong",q)
	g.btn(t("Im Alltag testen","Try this in real life")+"    ›",54,739,728,98,new_plan.bind(index),"teal",24,null,"plan")
	g.btn(t("Nächster Fall","Next case")+"    /    Enter    ›",801,739,743,98,start,"gold",25,null,"decision_next")

static func outstanding(data,now):
	var count=0
	for plan in data.get("plans",[]):
		if plan.get("done","")=="" and int(plan.date)<now:count+=1
	return count

func journal():
	view="journal"
	header(t("Alltagsversuche","Field tests"),t("Eigene Beobachtungen","Personal observations"),menu)
	var p=g.box(54,245,584,589,Color("202733"),g.CLEAR,0)
	g.tag(t("Ohne Punkte","No points"),30,31,525,p,ACCENT)
	g.txt(t("Was willst du morgen anders machen?","What will you do differently tomorrow?"),28,87,525,134,44,g.PAPER,"title",p)
	g.txt(t("Wähle einen kleinen Versuch mit einem sichtbaren Ergebnis. Morgen erinnert dich „Heute“ daran. Beschreibe auch, was gegen deine Idee spricht.","Pick a small experiment with an observable result. Today will include a reminder tomorrow. Look for something that could disprove your idea too."),30,241,520,189,25,g.MUTED,"body",p)
	g.btn(t("Neuer Versuch","New test")+"    ›",30,463,521,89,new_plan.bind(-1),"gold",25,p,"new_plan")
	var count=profile.plans.size()
	if count==0:
		g.txt(t("Hier landen deine Versuche. Nur du beurteilst das Ergebnis.","Your tests will appear here. You assess the results yourself."),722,351,728,245,32,g.MUTED,"strong")
		return
	var list=g.scrollarea(663,245,880,592,maxi(591,count*114))
	for i in count:
		var j=count-1-i
		var plan=profile.plans[j]
		var due=int(plan.date)<g.stamp and plan.done==""
		var btn=g.btn("",2,114*i+2,841,102,view_plan.bind(j),"teal" if due else "ghost",24,list,"plan"+str(j))
		var state=t("Beobachtet","Reviewed") if plan.done else (t("Ergebnis ergänzen","Record result") if due else t("Ab morgen","From tomorrow"))
		g.tag(g.nice(g.dt(plan.date))+"    /    "+state,20,7,790,btn,ACCENT)
		g.txt(plan.text.left(73)+("…" if plan.text.length()>73 else ""),21,39,798,51,23,g.PAPER,"strong",btn)

func new_plan(which):
	view="new_plan"
	header(t("Ein kleiner Versuch","One small test"),t("Eigener Plan","Personal plan"),journal)
	var idea=line(bank[which].habit) if which>=0 else t("Wenn ich morgen in den Zug steige, erkläre ich mir einen Rechenweg ohne Unterlagen. Anschließend prüfe ich die erste Lücke.","When I get on the train tomorrow, I’ll explain a calculation without notes, then check where I first got stuck.")
	g.tag(t("Vorschlag","Suggestion"),59,244,1260,null,ACCENT)
	g.txt(idea,58,286,1415,126,33,g.PAPER,"strong")
	message=g.txt(t("Wann? Was probierst du aus? Woran wirst du den Unterschied erkennen?","When? What will you try? How will you know whether it helped?"),59,423,1457,73,24,g.MUTED,"body")
	field=g.field(56,512,1486,125,t("Wenn …, dann …   /   Ich prüfe …","When …, I’ll …   /   I’ll check …"),profile.get("draft",""),null,true)
	field.text_changed.connect(func():
		profile.draft=field.text
		g.delay_save())
	g.btn(t("Für morgen merken","Remind me tomorrow")+"    ›",811,729,728,92,save_plan,"gold",26,null,"remember")
	field.grab_focus()

func save_plan():
	if view!="new_plan":return
	var note=field.text.strip_edges()
	if not note or note.length()>600:
		message.text=t("Schreib deinen Versuch in 1 bis 600 Zeichen auf.","Describe your test in 1 to 600 characters.")
		return
	profile.plans.append({"text":note,"date":g.stamp,"done":"","draft":""})
	profile.draft=""
	g.save_game()
	journal()

func view_plan(i):
	view="plan"
	var plan=profile.plans[i]
	header(t("Deine Beobachtung","Your observation"),g.nice(g.dt(plan.date)),journal)
	var note=g.field(54,253,1490,181,"",plan.text,null,true)
	note.editable=false
	g.tag(t("Was ist passiert? Was würdest du ändern?","What happened? What would you change?"),56,473,1400,null,ACCENT)
	field=g.field(54,531,1490,148,t("Ein konkretes Beispiel …","One concrete example …"),plan.done if plan.done else plan.draft,null,true)
	field.editable=plan.done.is_empty()
	if plan.done:
		g.tag(g.nice(g.dt(plan.closed))+t("   /   selbst beurteilt","   /   self-assessed"),57,726,970,null,g.MUTED)
		g.btn(t("Neuer Versuch","New test")+"    ›",962,728,578,91,new_plan.bind(-1),"gold",24,null,"again")
	else:
		field.text_changed.connect(func():
			plan.draft=field.text
			g.delay_save())
		if int(plan.date)<g.stamp:
			g.btn(t("Beobachtung speichern","Save observation")+"    ›",820,728,721,91,complete_plan.bind(i),"gold",25,null,"close_plan")
		else:
			g.txt(t("Bis morgen als Entwurf gespeichert. Schau dann noch einmal darauf.","Saved as a draft until tomorrow. Come back then to review it."),55,707,1390,75,25,g.MUTED,"body")

func complete_plan(i):
	if view!="plan" or int(profile.plans[i].date)>=g.stamp:return
	var note=field.text.strip_edges()
	if not note:
		field.grab_focus()
		return
	var plan=profile.plans[i]
	plan.done=note
	plan.draft=""
	plan.closed=g.stamp
	g.save_game()
	journal()

func input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	if e.keycode==KEY_ESCAPE:
		match view:
			"menu":g.go(origin)
			"plan","new_plan":journal()
			_:menu()
		return true
	if view=="number" and e.keycode in [KEY_ENTER,KEY_KP_ENTER] and not g.keys.owner():
		commit()
		return true
	if view=="choose" and e.keycode in g.PICK:
		decide(g.PICK.find(e.keycode))
		return true
	if not g.keys.owner() and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		if view in ["menu","feedback"]:start()
		else:return false
		return true
	return false
