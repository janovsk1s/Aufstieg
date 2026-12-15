extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Transfer practice. It has its own RNG and no access to the race clock,
## answer history or score. Values are chosen so every answer is integral.
const Language=preload("res://i18n/language.gd")
const Math=preload("res://arcade/rechnen.gd")
const KEYS=[KEY_Q,KEY_W,KEY_E]
var random=RandomNumberGenerator.new()
var problem={}
var draft=""
var visible=false
var options_seen=false
var picked=-1
var submitted=""
var pending=preload("res://tippen.gd").new()

func _init():
	random.randomize()

func open(row,lang=Language.new()):
	pending.cancel()
	var old=problem.get("question","")
	for attempt in 12:
		problem=make(row,lang)
		if problem.question!=old:break
	draft=""
	visible=false
	options_seen=false
	picked=-1
	submitted=""

func close():
	pending.cancel()
	problem={}
	draft=""
	visible=false
	picked=-1
	submitted=""

func make(row,lang=Language.new()):
	var kind=int(row.type)
	var mode=int(row.get("variant",0))
	var x=random.randi_range(3,8)
	var y=random.randi_range(9,15)
	var z=random.randi_range(2,5)
	var correct=random.randi_range(0,2)
	var title=""
	var question=""
	var unit="€"
	var numbers=[]
	var reasons=[]
	var solution=""
	match kind:
		1:
			var start=4*y
			if mode:
				title=lang.text("Guthaben auf der Festkarte")
				question=lang.text("Du hast %d € auf der Karte. Du bezahlst %d € fürs Essen und bekommst %d € Pfand zurück. Wie viel bleibt auf der Karte?")%[start,y,x]
				numbers=[start-y+x,start-y-x,start-y]
				reasons=[lang.text("Das Pfand kommt zurück und erhöht dein Guthaben."),lang.text("Die Rückzahlung fehlt noch.")]
				solution=lang.text("%d − %d + %d = %d €. Die Ausgabe ziehst du ab, die Rückzahlung zählst du dazu.")%[start,y,x,numbers[0]]
			else:
				title=lang.text("Zwei Schichten")
				unit=lang.text("Minuten")
				question=lang.text("Du arbeitest zuerst %d Minuten und später weitere %d Minuten. Zwischen den Schichten hast du %d Minuten Pause. Wie lange hast du gearbeitet?")%[start,y,x]
				numbers=[start+y,start+y+x,start+y-x]
				reasons=[lang.text("Die Pause gehört zur freien Zeit."),lang.text("Die Pause liegt zwischen den Schichten. Du musst sie nicht noch einmal abziehen.")]
				solution=lang.text("%d + %d = %d Minuten. Addiere nur die Zeiten, in denen du gearbeitet hast.")%[start,y,numbers[0]]
		2:
			if mode:
				title=lang.text("Gleich große Pakete")
				unit=lang.text("Pakete")
				question=lang.text("Ihr verpackt alle %d Programmhefte. In jedes Paket kommen genau %d Hefte. Wie viele Pakete entstehen?")%[x*y,y]
				numbers=[x,y,x*y-y]
				reasons=[lang.text("Das ist die Zahl der Hefte pro Paket."),lang.text("So viele Hefte bleiben nach nur einem Paket übrig.")]
				solution=lang.text("%d ÷ %d = %d Pakete. Zur Probe ergeben %d Pakete mit je %d Heften wieder %d Hefte.")%[x*y,y,x,x,y,x*y]
			else:
				title=lang.text("Sitzplätze fürs Konzert")
				unit=lang.text("Plätze")
				question=lang.text("Im Saal gibt es %d Reihen mit je %d Plätzen. Wie viele Personen können dort sitzen?")%[x,y]
				numbers=[x*y,x+y,y]
				reasons=[lang.text("Die Reihen sind gleich groß. Du brauchst die Plätze aus jeder Reihe."),lang.text("Das ist nur eine Reihe.")]
				solution=lang.text("%d × %d = %d Plätze. Jede der %d Reihen bringt %d Plätze dazu.")%[x,y,x*y,x,y]
		3:
			var percent=[10,20,25][x%3]
			var price=y*20
			var saving=int(percent*price/100)
			if row.ask=="Grundwert x":
				title=lang.text("Der alte Preis")
				question=lang.text("Ein Rabatt von %d %% spart dir %d €. Wie teuer war der Artikel vor dem Rabatt?")%[percent,saving]
				numbers=[price,price-saving,saving]
				reasons=[lang.text("Das ist der neue Preis nach dem Rabatt."),lang.text("Der gesparte Betrag entspricht nur einem Teil des Preises.")]
				solution=lang.text("%d € entsprechen %d %%. Teile durch %d und nimm das Ergebnis mal 100. Der ursprüngliche Preis war %d €.")%[saving,percent,percent,price]
			else:
				title=lang.text("An der Kasse")
				question=lang.text("Ein Rucksack kostet %d €. An der Kasse gibt es %d %% Rabatt. Wie viel zahlst du?")%[price,percent]
				numbers=[price-saving,saving,price+saving]
				reasons=[lang.text("Du hast den Rabatt berechnet. Wie viel bleibt zu zahlen?"),lang.text("Ein Rabatt macht den Kauf günstiger.")]
				solution=lang.text("%d %% von %d € sind %d €. Ziehe den Rabatt ab. Du zahlst %d − %d = %d €.")%[percent,price,saving,price,saving,price-saving]
		4:
			unit=lang.text("Liter")
			var whole=5*y
			if row.ask=="Ganzes x":
				title=lang.text("Größe des Wassertanks")
				question=lang.text("Ein Tank ist zu drei Fünfteln gefüllt. Darin sind %d Liter. Wie viele Liter passen insgesamt hinein?")%(3*y)
				numbers=[whole,y,2*y]
				reasons=[lang.text("Das ist ein Fünftel des Tanks."),lang.text("Das ist der noch freie Teil.")]
				solution=lang.text("Drei Teile enthalten %d Liter. Ein Fünftel fasst also %d Liter. Alle fünf Teile fassen %d Liter.")%[3*y,y,whole]
			else:
				title=lang.text("Vorrat für den Stand")
				question=lang.text("Im Fass waren %d Liter Saft. Zwei Fünftel davon sind verkauft. Wie viel Saft ist noch da?")%whole
				numbers=[3*y,2*y,y]
				reasons=[lang.text("Das ist die verkaufte Menge."),lang.text("Das ist erst ein Fünftel des Vorrats.")]
				solution=lang.text("Übrig sind drei Fünftel. Ein Fünftel sind %d ÷ 5 = %d Liter. Drei Fünftel sind %d Liter.")%[whole,y,3*y]
		5:
			unit=lang.text("Stunden")
			if row.get("numbers",[]).size()>2 and int(row.numbers[2])>0:
				title=lang.text("Zwei Fahrradverleihe")
				question=lang.text("A verlangt %d € pro Stunde. B verlangt einmalig %d € und zusätzlich %d € pro Stunde. Nach wie vielen Stunden kosten beide gleich viel?")%[z+x,x*y,z]
				numbers=[y,x*y,x]
				reasons=[lang.text("Das ist die einmalige Gebühr in Euro."),lang.text("So viele Euro ist A pro Stunde teurer.")]
				solution=lang.text("A kostet pro Stunde %d € mehr. Nach %d ÷ %d = %d Stunden gleicht das die Startgebühr von B aus.")%[x,x*y,x,y]
			else:
				title=lang.text("Stunden im Studio")
				question=lang.text("Für ein Studio bezahlst du einmalig %d € und zusätzlich %d € pro Stunde. Auf der Rechnung stehen %d €. Wie viele Stunden warst du dort?")%[2*y,y,(x+2)*y]
				numbers=[x,x+2,x+4]
				reasons=[lang.text("Du hast die Grundgebühr wie Stunden mitgezählt."),lang.text("Die Grundgebühr steckt schon im Gesamtbetrag.")]
				solution=lang.text("Ziehe zuerst die Grundgebühr ab. (%d − %d) ÷ %d = %d Stunden.")%[(x+2)*y,2*y,y,x]
		6:
			if row.ask=="Punkt vor Strich":
				title=lang.text("Bestellung fürs Team")
				question=lang.text("Ihr bestellt %d Shirts für je %d €. Für die ganze Lieferung fallen einmalig %d € Versand an. Wie viel kostet alles zusammen?")%[x,y,z]
				numbers=[x*y+z,x*(y+z),x*y]
				reasons=[lang.text("Der Versand fällt nur einmal an."),lang.text("Die Versandkosten fehlen noch.")]
				solution=lang.text("Erst die Shirts zusammenrechnen, dann einmal Versand dazu. %d × %d + %d = %d €.")%[x,y,z,numbers[0]]
			else:
				title=lang.text("Eintritt mit Garderobe")
				question=lang.text("Ihr seid %d Personen. Jede Person zahlt %d € Eintritt und %d € für die Garderobe. Wie viel zahlt die Gruppe?")%[x,y,z]
				numbers=[x*(y+z),x*y+z,y+z]
				reasons=[lang.text("Jede Person bezahlt die Garderobe."),lang.text("Das ist der Preis für eine Person.")]
				solution=lang.text("Pro Person sind es %d + %d = %d €. Für alle zusammen sind es %d × %d = %d €.")%[y,z,y+z,x,y+z,numbers[0]]
		7:
			if row.ask=="Mittlere Steigung":
				unit=lang.text("Liter")
				var rate=int(row.value)
				var minutes=3
				var now=80+y+x
				var previous=now-rate*minutes
				var later=2 if z<4 else 4
				title=lang.text("Wasserstand im Tank")
				question=lang.text("Im Tank waren %d Liter. Nach %d Minuten sind es %d Liter. Die Menge ändert sich gleichmäßig weiter. Wie viel ist nach weiteren %d Minuten im Tank?")%[previous,minutes,now,later]
				numbers=[now+later*rate,now-later*rate,now+rate]
				reasons=[lang.text("Die Wassermenge ")+(lang.text("sinkt weiter.") if rate<0 else lang.text("steigt weiter.")),lang.text("Das ist die Menge nach nur einer weiteren Minute.")]
				solution=lang.text("(%d − %d) ÷ %d = %d Liter pro Minute. Nach weiteren %d Minuten sind es %d%s = %d Liter.")%[now,previous,minutes,rate,later,now,Math.term(later*rate),numbers[0]]
			else:
				title=lang.text("Momentane Füllrate")
				unit=lang.text("Liter/min")
				question=lang.text("Nach t Minuten sind V(t) = %dt² + %dt Liter im Becken. Mit wie vielen Litern pro Minute füllt es sich genau bei t = %d?")%[z,y,x]
				numbers=[2*z*x+y,z*x+y,z*x*x+y*x]
				reasons=[lang.text("Das ist der Durchschnitt seit dem Start."),lang.text("Das ist der Inhalt in Litern zu diesem Zeitpunkt.")]
				solution=lang.text("Die Ableitung liefert die momentane Füllrate. V′(t) = %dt + %d. Bei t = %d sind das %d Liter pro Minute.")%[2*z,y,x,numbers[0]]
	var options=[]
	for i in 3:options.append(numbers[posmod(i-correct,3)])
	return {"evidence":Trace.instance_id("generator/daily/"+str(kind-1),[mode,x,y,z]),"title":title,"question":question,"unit":unit,"answer":numbers[0],"solution":solution,"reasons":reasons,"right":correct,"options":options}

func render(run):
	var g=run.g
	var p=g.box(104,62,1392,776,Color("11141dfc"),g.CLEAR,0)
	var answered=picked!=-1
	if not answered:Trace.begin(g,problem.evidence)
	var ok=picked==problem.right
	g.box(0,0,9,776,g.GREEN,g.CLEAR,0,p)
	g.tag(g.loc("Im Alltag     /     ")+g.loc(Math.TRACKS[int(run.way_row().type)]),48,28,817,p,g.GREEN)
	g.txt(g.loc("Ohne Uhr    /    Keine Punkte"),855,23,488,43,21,g.MUTED,"strong",p,2)
	g.txt(problem.title,44,65,1298,95,64,g.PAPER,"title",p)
	g.line(48,176,1296,p)
	g.txt(problem.question,47,190,1296,142,36,g.PAPER,"strong",p)
	if answered:
		var col=g.SUN if ok else g.RED
		var text=g.loc("Stimmt!") if ok else g.loc("Noch einmal nachrechnen")
		var reply=g.box(47,357,1296,248,Color("202834"),g.CLEAR,0,p)
		g.box(0,0,7,248,col,g.CLEAR,0,reply)
		g.txt(text,29,14,710,64,39,col,"title",reply)
		g.txt(g.loc("Deine Antwort    ")+submitted+" "+problem.unit,761,12,504,65,25,g.PAPER,"strong",reply,2)
		var explanation=problem.solution
		if not ok and picked>=0:
			explanation=problem.reasons[posmod(picked-problem.right,3)-1]+" "+explanation
		g.txt(explanation,31,86,1238,135,29,g.PAPER,"body",reply)
		g.btn(g.loc("Zur Erklärung    /    Esc"),47,666,500,71,run.back_to_way,"ghost",24,p,"apply_back")
		g.btn(g.loc("Neues Beispiel    /    A"),562,666,370,71,run.try_example,"teal",22,p,"apply_another")
		g.btn(g.loc("Weiter    /    Enter    ›"),947,666,396,71,run.way_forward,"gold",24,p,"apply_done")
		return
	if visible:
		g.tag(g.loc("Wähle die passende Antwort"),47,363,1281,p,g.GREEN)
		for i in 3:
			var option=g.btn("",47+437*i,413,420,146,choose.bind(run,i),"ghost",23,p,"apply_"+str(i))
			g.tag(g.bindings.pick(i),21,15,345,option,g.GREEN)
			g.txt(str(problem.options[i])+" "+problem.unit,18,41,384,82,42,g.PAPER,"title",option,1)
		g.btn(g.loc("Selbst eingeben"),684,666,659,71,choices.bind(run,false),"teal",24,p,"apply_type")
	else:
		g.tag(g.loc("Deine Rechnung"),47,363,1281,p,g.GREEN)
		var plate=g.box(47,413,854,118,Color("202834"),g.CLEAR,0,p)
		run.hud.apply_number=g.txt(draft if draft!="" else "?",24,5,476,104,75,g.SUN,"title",plate)
		g.txt(problem.unit,516,14,305,90,35,g.PAPER,"strong",plate,2)
		g.btn(g.loc("Prüfen    /    Enter    ›"),917,413,426,118,check.bind(run),"gold",26,p,"apply_check")
		g.txt(g.loc("Tippe die Zahl. Ein Treffer zählt automatisch. Mit der Rücktaste korrigierst du deine Eingabe."),48,545,1290,63,23,g.MUTED,"body",p)
		g.btn(g.loc("Antworten zeigen    /    Leertaste"),684,666,659,71,choices.bind(run,true),"teal",24,p,"apply_choices")
	g.btn(g.loc("Zur Erklärung    /    Esc"),47,666,621,71,run.back_to_way,"ghost",24,p,"apply_back")

func choices(run,show):
	if picked!=-1:return
	pending.cancel()
	visible=show
	options_seen=options_seen or show
	run.display()

func choose(run,index):
	if picked!=-1:return
	pending.cancel()
	Trace.mark(run.g,problem.evidence,index==problem.right,null,options_seen,{"instant_mode":true})
	picked=index
	submitted=str(problem.options[index]) if index>=0 else draft
	run.g.play("dash" if picked==problem.right else "think",-4.)
	run.display()

func check(run):
	if draft=="" or picked!=-1:return
	var index=problem.options.find(int(draft))
	choose(run,index if index>=0 else -2)

func handle(run,code):
	if code==KEY_ESCAPE:
		run.back_to_way()
		return true
	if picked!=-1:
		if code==KEY_A:run.try_example()
		elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:run.way_forward()
		else:return false
		return true
	if code==KEY_SPACE:
		choices(run,not visible)
		return true
	if visible:
		if not code in KEYS:return false
		choose(run,KEYS.find(code))
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		check(run)
		return true
	if code in [KEY_BACKSPACE,KEY_DELETE]:draft=draft.left(maxi(0,draft.length()-1))
	elif code>=KEY_0 and code<=KEY_9:
		if draft.length()<6:draft+=str(code-KEY_0)
	elif code>=KEY_KP_0 and code<=KEY_KP_9:
		if draft.length()<6:draft+=str(code-KEY_KP_0)
	else:return false
	pending.arm(draft,draft!="" and int(draft)==int(problem.answer))
	run.hud.apply_number.text=draft if draft!="" else "?"
	return true

func tick(run,dt):
	if pending.at>=0. and not visible and picked==-1 and pending.ready(draft,dt):check(run)
