extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## A case is scored only after the learner locks two source lines and
## decides. Later observations are private, unscored self-reports.
const AREAS={
	"terms":["Angebote und Bedingungen","Offers and terms"],
	"claims":["Quellen und KI-Aussagen","Sources and AI claims"],
	"planning":["Projekte planen","Project planning"],
	"message":["Klar kommunizieren","Clear communication"],
	"tradeoffs":["Entscheiden unter Unsicherheit","Decisions under uncertainty"]
}
const HOTKEYS=[KEY_Q,KEY_W,KEY_E,KEY_R,KEY_T]
const ACCENT=Color("78e5ce")
const PANEL=Color("202733")
var g
var bank=[]
var rows={}
var rng=RandomNumberGenerator.new()
var view=""
var task={}
var row={}
var next_index=0
var count=-1

static func due(plan,now):
	return plan.has("forecast") and not plan.has("observed") and int(plan.day)<now and int(plan.get("resume",0))<=now

static func summary(state:Dictionary,now:int):
	var result={"attempts":0,"done":0,"due":0}
	for item in state.get("fieldwork",{}).get("items",{}).values():
		result.attempts+=int(item.get("attempts",0))
		var plan=item.get("plan",{})
		if due(plan,now):result.due+=1
		elif plan.has("observed") and int(plan.checked)>int(plan.day):result.done+=1
	return result

func t(de,en):
	return en if g.english else de

func line(pair):
	return pair[int(g.english)]

func open(game):
	g=game
	if bank.is_empty():
		bank=JSON.parse_string(FileAccess.get_file_as_string("res://learning/fieldwork.json"))
		rng.randomize()
	if not g.s.has("fieldwork"):g.s.fieldwork={"items":{}}
	if not g.s.fieldwork.has("items"):g.s.fieldwork.items={}
	rows=g.s.fieldwork.items
	# JSON round trips store indices as floats. Restore selection identity.
	for item in rows.values():
		for key in ["last","pending"]:
			if item.has(key):item[key].picked=item[key].picked.map(func(v):return int(v))
	menu()

func header(title,desc,back):
	g.page("flat")
	g.btn(g.loc("‹   Zurück"),54,44,177,57,back,"ghost",21,null,"back")
	g.tag(t("Praxiseinsätze","Fieldwork")+"    /    "+desc,268,58,1120,null,ACCENT)
	g.glyph("logo",1463,30,77,77,g.SUN)
	g.txt(title.to_upper(),51,110,1501,110,80,g.PAPER,"race")

func status(item):
	var plan=item.get("plan",{})
	if due(plan,g.stamp):return t("Beobachtung fällig","Observation due")
	if item.has("pending"):return t("Fortsetzen","Continue")
	if plan.has("observed"):return t("Beobachtet","Reviewed")
	if plan:return t("Ab morgen","From tomorrow")
	if item.has("last"):return t("Auswertung","Review case")
	return t("Neu","New")

func next_case():
	# First the oldest follow-up. Mix domains before trying a second
	# example of any one skill. Always leave the whole board accessible.
	var pending=-1
	var unseen=-1
	var trial=-1
	var oldest=-1
	var first_day=g.stamp
	for offset in bank.size():
		var i=(offset%5)*3+int(offset/5)
		var item=rows.get(bank[i].id,{})
		var plan=item.get("plan",{})
		if due(plan,g.stamp) and int(plan.day)<first_day:
			oldest=i
			first_day=int(plan.day)
		if pending<0 and item.has("pending"):pending=i
		if unseen<0 and not item:unseen=i
		if trial<0 and not plan:trial=i
	for i in [oldest,pending,unseen,trial]:
		if i>=0:return i
	return 0

func menu():
	view="menu"
	header(t("Praxiseinsätze","Fieldwork"),t("Alltag    /    frei spielbar","Everyday life    /    free practice"),g.go.bind("checks"))
	next_index=next_case()
	var next=bank[next_index]
	var item=rows.get(next.id,{})
	var total=summary(g.s,g.stamp)
	var tried=0
	var right=0
	for entry in rows.values():
		if entry.has("first"):
			tried+=1
			if entry.first:right+=1
	var p=g.box(54,235,526,606,PANEL,g.CLEAR,0)
	g.box(0,0,526,6,ACCENT,g.CLEAR,0,p)
	g.tag(t("15 erfundene Fälle","15 fictional cases"),28,27,474,p,ACCENT)
	g.txt(t("Finde zwei Belege. Entscheide, was du tun würdest. Teste danach eine kleine Idee im Alltag.","Find two pieces of evidence. Make a decision. Then try one small experiment in real life."),27,73,472,130,29,g.PAPER,"strong",p)
	g.line(28,220,470,p)
	g.txt(t("Beides beim ersten Mal richtig","Both right on the first attempt"),28,238,371,45,21,g.PAPER,"body",p)
	g.txt("%d / %d"%[right,tried] if tried else "–",400,238,97,45,24,ACCENT,"strong",p,2)
	g.txt(t("Beobachtet    ·    noch %d fällig","Observed    ·    %d still due")%total.due,28,287,389,45,21,g.PAPER,"body",p)
	g.txt("%d"%total.done,421,287,76,45,24,ACCENT,"strong",p,2)
	g.line(28,351,470,p)
	g.tag(status(item)+"    /    "+line(AREAS[next.topic]),28,376,474,p,g.SUN)
	g.txt(line(next.title),26,418,474,57,38,g.PAPER,"title",p)
	g.btn(t("Weiter","Continue")+"    /    Enter    ›",27,495,472,84,visit.bind(next_index),"gold",25,p,"fw_start")
	for i in bank.size():
		var entry=bank[i]
		var y=229+int(i/3)*124
		if i%3==0:g.tag(line(AREAS[entry.topic]),608,y,900,null,ACCENT)
		var data=rows.get(entry.id,{})
		var active=due(data.get("plan",{}),g.stamp)
		var b=g.btn("",607+(i%3)*317,y+35,304,76,visit.bind(i),"teal" if active else "ghost",22,null,"fw_case"+str(i))
		g.txt(line(entry.title),16,4,272,36,23,g.PAPER,"strong",b)
		g.txt(status(data),16,39,272,29,18,ACCENT if active else g.MUTED,"body",b)
	if g.keys.keyboard:g.keys.select(g.hooks.fw_start)

func visit(i):
	task=bank[i]
	row=rows.get(task.id,{})
	rows[task.id]=row
	if due(row.get("plan",{}),g.stamp):trial()
	elif row.has("pending"):exercise()
	elif row.has("last"):feedback()
	else:begin()

func shuffled(n):
	# A private stream keeps challenge draws independent of the runner.
	var order=range(n)
	for i in range(n-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=order[j]
		order[j]=order[i]
		order[i]=tmp
	return order

func begin():
	if not row.has("pending"):
		row.pending={"lines":shuffled(5),"actions":shuffled(3),"picked":[],"locked":false}
		g.save_game()
	exercise()

func source_panel(data):
	var p=g.box(54,237,750,600,Color("19212c"),g.CLEAR,0)
	g.tag(line(task.source),21,19,709,p,ACCENT)
	for i in 5:
		var id=int(data.lines[i])
		var picked=id in data.picked
		var label="QWERT"[i]
		var parent
		var y=66+104*i
		if view=="evidence":
			parent=g.btn("",17,y,716,93,toggle.bind(i),"teal" if picked else "ghost",22,p,"fw_line"+str(i))
		else:
			var fill=PANEL
			if view=="feedback":
				if id<2:fill=Color("12413f")
				elif picked:fill=Color("512b2e")
			elif picked:fill=Color("12413f")
			parent=g.box(17,y,716,93,fill,g.CLEAR,0,p)
		var mark=label
		var color=g.SUN
		if view=="feedback":
			mark=t("fehlt","missed") if id<2 and not picked else ("+" if id<2 else ("×" if picked else "·"))
			color=ACCENT if id<2 else (g.RED if picked else g.MUTED)
		elif picked:
			mark=label+" +"
			color=ACCENT
		g.txt(mark,7,10,75,72,19 if mark.length()>3 else 30,color,"strong",parent,1)
		g.txt(line(task.lines[id]),93,5,604,83,23,g.PAPER,"strong" if picked else "body",parent)
	if view=="feedback":
		g.txt(t("+ gewählt und relevant    /    × unnötig    /    fehlt = auch relevant","+ selected and relevant    /    × unnecessary    /    missed = also relevant"),18,576,711,24,17,g.MUTED,"body",p)

func exercise():
	var data=row.pending
	view="action" if data.locked else "evidence"
	Trace.begin(g,"field/"+task.id+("" if data.locked else "/lines"))
	header(line(task.title),line(AREAS[task.topic])+"    /    "+t("Fallbeispiel","Fictional case"),menu)
	source_panel(data)
	if data.locked:
		g.tag(t("02    /    Triff deine Entscheidung","02    /    Make your decision"),840,246,696,null,g.SUN)
		g.txt(line(task.prompt),839,289,701,146,29,g.PAPER,"strong")
		for i in 3:
			var b=g.btn("",839,461+129*i,706,116,decide.bind(i),"ghost",22,null,"fw_action"+str(i))
			g.txt("QWE"[i],12,14,66,87,37,g.SUN,"race",b,1)
			g.txt(line(task.options[int(data.actions[i])]),87,5,599,106,23,g.PAPER,"strong",b)
		return
	g.tag(t("01    /    Quellen prüfen","01    /    Check the evidence"),840,250,689,null,g.SUN)
	g.txt(line(task.brief),838,300,697,208,34,g.PAPER,"strong")
	g.line(840,537,697)
	g.txt(t("Wähle genau zwei Zeilen. Drücke die Taste erneut, um eine Markierung zu entfernen.","Pick exactly two lines. Press a key again to remove a selection."),839,564,697,88,24,g.MUTED,"body")
	g.tag("Q   W   E   R   T      /      "+t("%d von 2 markiert","%d of 2 marked")%data.picked.size(),840,668,695,null,ACCENT)
	var ready=data.picked.size()==2
	g.btn(t("Auswahl festlegen","Lock evidence")+"    /    Enter    ›",839,737,706,98,lock_lines,"gold" if ready else "off",25,null,"fw_lock")

func toggle(slot):
	if view!="evidence":return
	var data=row.pending
	var id=int(data.lines[slot])
	if id in data.picked:data.picked.erase(id)
	elif data.picked.size()<2:data.picked.append(id)
	else:return
	g.delay_save()
	g.no_anim=true
	exercise()
	if g.keys.keyboard:
		if data.picked.size()==2:g.keys.select(g.hooks.fw_lock)
		else:g.keys.select(g.hooks["fw_line"+str(slot)])

func lock_lines():
	if view!="evidence" or row.pending.picked.size()!=2:return
	Trace.mark(g,"field/"+task.id+"/lines",0 in row.pending.picked and 1 in row.pending.picked)
	row.pending.locked=true
	g.save_game()
	exercise()

func decide(slot):
	if view!="action":return
	var data=row.pending
	var id=int(data.actions[slot])
	var relevant=int(0 in data.picked)+int(1 in data.picked)
	Trace.mark(g,"field/"+task.id,id==0,null,false,{"choice":id})
	row.last={"picked":data.picked,"lines":data.lines,"relevant":relevant,"action":id}
	row.attempts=int(row.get("attempts",0))+1
	if row.attempts==1:row.first=relevant==2 and id==0
	row.erase("pending")
	g.save_game()
	feedback()

func feedback():
	view="feedback"
	var last=row.last
	var answer=int(last.action)
	var both=int(last.relevant)==2 and answer==0
	header(line(task.title),t("Auswertung    /    Versuch %d","Review    /    Attempt %d")%int(row.attempts),menu)
	source_panel(last)
	g.tag(t("%d / 2 Belege","%d / 2 sources")%int(last.relevant)+"    /    "+(t("Entscheidung passt","Decision fits") if answer==0 else t("Entscheidung prüfen","Revisit your decision")),839,238,700,null,ACCENT if both else g.SUN)
	g.txt(line(task.prompt),839,274,700,95,24,g.PAPER,"strong")
	g.tag(t("Deine Wahl","Your choice"),839,381,694,null,g.MUTED)
	g.txt(line(task.options[answer]),839,411,700,81,22,g.PAPER,"body")
	g.line(839,502,697)
	var body=line(task.why)
	if answer!=0:
		body=line(task.traps[answer-1])+" "+body
	g.txt(body,839,514,699,132,22,g.PAPER,"body")
	g.txt((t("Passend wäre    ","A better fit    ")+line(task.options[0])) if answer else t("Prüfe, welche zwei Zeilen deine Wahl begründen.","Check which two lines support your choice."),839,654,700,79,22,ACCENT,"strong")
	var label=t("Im Alltag testen","Try it in real life")
	if row.has("plan"):
		label=t("Zum Versuch","View experiment")
	g.btn(t("Erneut","Replay"),839,751,199,83,begin,"ghost",22,null,"fw_replay")
	g.btn(label+"    /    Enter    ›",1052,751,493,83,trial,"gold",23,null,"fw_trial")
	if g.keys.keyboard:g.keys.select(g.hooks.fw_trial)

func trial():
	count=-1
	var plan=row.get("plan",{})
	view="forecast"
	if plan.has("observed"):view="recorded"
	elif due(plan,g.stamp):view="observation"
	elif plan:view="waiting"
	trial_page()

func trial_page():
	var plan=row.get("plan",{})
	header(line(task.title),t("Freiwilliger Alltagsversuch","Optional real-life experiment"),menu)
	var p=g.box(54,237,750,600,PANEL,g.CLEAR,0)
	g.box(0,0,750,6,ACCENT,g.CLEAR,0,p)
	g.tag(t("Deine Aufgabe","Your experiment"),29,27,685,p,ACCENT)
	g.txt(line(task.trial),28,76,687,163,29,g.PAPER,"strong",p)
	g.line(29,258,687,p)
	g.tag(t("Was du zählst","What to count"),29,283,685,p,g.SUN)
	g.txt(line(task.measure),28,322,686,124,27,g.PAPER,"strong",p)
	g.line(29,466,687,p)
	g.txt(t("Bleibt lokal. FLUX merkt sich hier nur deine Auswahl, Zahlen und Tage. Behalte deine Notizen für dich.","Stays on this device. FLUX saves only choices, counts and dates here. Keep your notes private."),28,482,684,98,22,g.MUTED,"body",p)
	match view:
		"forecast","observation":
			var before=view=="forecast"
			g.tag(t("Vorher    /    Schätzung","Before    /    Prediction") if before else t("Später    /    Eigene Beobachtung","Later    /    Self-report"),840,245,702,null,g.SUN)
			g.txt(t("Was erwartest du?","What do you expect?") if before else t("Was hast du gezählt?","What did you count?"),839,290,701,83,42,g.PAPER,"title")
			g.txt(t("Schätze zuerst. Probiere es dann aus und trage frühestens morgen ein, was du beobachtet hast.","Predict first. Then try the task. Come back tomorrow or later to record what you observed.") if before else t("Zähle nur, was du wirklich beobachtet hast. Noch nicht ausprobiert? Verschiebe die Erinnerung auf morgen.","Count only what you actually observed. Haven’t tried it yet? Move the reminder to tomorrow."),839,381,701,112,25,g.MUTED,"body")
			for i in 4:
				var active=i==count
				g.btn(str(i),839+i*180,526,166,100,select_count.bind(i),"gold" if active else "ghost",38,null,"fw_count"+str(i))
			g.tag(t("Tasten 0 bis 3    /    ohne Punkte","Keys 0 to 3    /    unscored"),840,642,696,null,ACCENT)
			if before:
				g.btn(t("Schätzung merken","Save prediction")+"    /    Enter    ›",839,737,706,98,save_count,"gold" if count>=0 else "off",24,null,"fw_save")
			else:
				g.btn(t("Erst morgen","Tomorrow"),839,737,211,98,remind_tomorrow,"ghost",22,null,"fw_later")
				g.btn(t("Beobachtung speichern","Save observation")+"    /    Enter    ›",1064,737,481,98,save_count,"gold" if count>=0 else "off",23,null,"fw_save")
		"waiting","recorded":
			var done=view=="recorded"
			var date=int(plan.checked) if done else maxi(int(plan.day)+1,int(plan.get("resume",0)))
			g.tag((t("Beobachtet am    ","Observed on    ") if done else t("Eintrag ab    ","Return on    "))+g.nice(g.dt(date)),839,245,700,null,ACCENT)
			g.txt(t("Geschätzt    %d","Predicted    %d")%int(plan.forecast),839,297,704,73,42,g.PAPER,"title")
			if done:
				var difference=int(plan.observed)-int(plan.forecast)
				g.txt(t("Gezählt    %d    /    Differenz    %+d","Observed    %d    /    Difference    %+d")%[int(plan.observed),difference],839,380,703,76,32,ACCENT,"strong")
				g.txt(line(task.reflect),839,473,698,122,27,g.PAPER,"body")
				g.txt(t("Eigene Beobachtung. Ein Versuch zeigt noch keinen Trend.","Self-reported. A single experiment cannot establish a trend."),839,618,701,73,22,g.MUTED,"body")
			else:
				g.txt(t("Jetzt bist du dran. Probiere die Aufgabe aus. Ab morgen findest du sie oben auf deiner Übersicht.","Your turn. Try the experiment. From tomorrow you’ll find it on your board for review."),839,403,702,169,30,g.PAPER,"strong")
				g.txt(t("Dein Ergebnis im Fall bleibt davon unabhängig.","This experiment is separate from your case score."),839,608,700,74,23,g.MUTED,"body")
			g.btn(t("Auswertung","Review case"),839,739,246,95,feedback,"ghost",23,null,"fw_review")
			g.btn(t("Zur Übersicht","Case board")+"    /    Enter    ›",1098,739,446,95,menu,"gold",23,null,"fw_menu")
			if g.keys.keyboard:g.keys.select(g.hooks.fw_menu)

func select_count(n):
	if view not in ["forecast","observation"] or n<0 or n>3:return
	count=n
	g.no_anim=true
	trial_page()
	if g.keys.keyboard:g.keys.select(g.hooks.fw_save)

func remind_tomorrow():
	if view!="observation" or not due(row.plan,g.stamp):return
	row.plan.resume=g.stamp+1
	g.save_game()
	menu()

func save_count():
	if count<0 or count>3:return
	if view=="forecast" and not row.has("plan"):
		row.plan={"day":g.stamp,"forecast":count}
	elif view=="observation" and due(row.get("plan",{}),g.stamp):
		row.plan.observed=count
		row.plan.checked=g.stamp
		row.plan.erase("resume")
	else:return
	g.save_game()
	trial()

func input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	var key=e.keycode
	if key==KEY_ESCAPE:
		if view=="menu":g.go("checks")
		else:menu()
		return true
	if view=="evidence" and key in HOTKEYS:
		toggle(HOTKEYS.find(key))
		return true
	if view=="action" and key in g.PICK:
		decide(g.PICK.find(key))
		return true
	if view in ["forecast","observation"]:
		if key>=KEY_0 and key<=KEY_3:
			select_count(key-KEY_0)
			return true
		if key>=KEY_KP_0 and key<=KEY_KP_3:
			select_count(key-KEY_KP_0)
			return true
	if key in [KEY_ENTER,KEY_KP_ENTER] and not g.keys.owner():
		match view:
			"menu":visit(next_index)
			"evidence":lock_lines()
			"feedback":trial()
			"forecast","observation":save_count()
			"waiting","recorded":menu()
			_:return false
		return true
	return false
