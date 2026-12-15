extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Seven generated applications, one for each Ring Flight skill. No course
## label or feedback until all seven decisions have been committed.
const Flight=preload("res://arcade/rechnen.gd")
const VERSION=1
const SIZE=7
var owner
var hub:
	get:return owner.get_ref()
var g
var patterns=[]
var rng=RandomNumberGenerator.new()
var profile
var current={}
var stage="select"
var timer
var entry
var warning
var shown={}
var form=0
var lang="de"

func open(studio):
	owner=weakref(studio)
	g=studio.g
	if not patterns:patterns=hub.read_bank("mixed")
	if not g.s.has("mixed"):g.s.mixed={"history":[],"current":{}}
	profile=g.s.mixed
	current=profile.current
	rng.randomize()
	menu()

static func build(skill,x,y,z):
	# A row stores the exact parameters used, never a translated solution.
	var args=[]
	var key=0
	var work=[]
	match skill:
		1:
			args=[y*4+z,y,x]
			key=args[0]-y+x
			work=args+[key]
		2:
			args=[x*y,y]
			key=x
			work=args+[key]
		3:
			var rate=[10,20,25][z%3]
			key=20*y
			args=[rate,int(key*(100-rate)/100)]
			work=[rate,100-rate,args[1],100-rate,key]
		4:
			args=[5*y]
			key=y*3
			work=[5*y,y,key]
		5:
			args=[y,x,x*z+y]
			key=z
			work=[args[2],y,x,key]
		6:
			args=[x,y,z]
			key=x*(y+z)
			work=args+[key]
		7:
			var h=8*y+z
			args=[h,z,h-x*z]
			key=-x
			work=[args[2],h,z,key]
	return {"skill":skill,"args":args,"work":work,"key":key}

func question(r,page,language):
	var bank=patterns[int(r.skill)-1][language]
	var variant=bank[int(page)]
	return {"text":variant[0]%r.args,"unit":variant[1],"explanation":bank[2]%r.work}

func generate(logs):
	var rows=[]
	for skill in range(1,SIZE+1):
		var recent=[]
		for i in mini(3,logs.size()):
			var block=logs[logs.size()-1-i]
			for r in block.rows:
				if int(r.skill)==skill:recent.append(int(r.key))
		# Each skill has at least five distinct answers. Do not repeat a
		# recent answer for that skill even if the story changes.
		var q={}
		for i in 64:
			q=build(skill,rng.randi_range(3,9),rng.randi_range(11,19),rng.randi_range(2,7))
			if q.key not in recent:break
		if q.key in recent:
			for n in 6:
				q=build(skill,3+n,11+n,2+n)
				if q.key not in recent:break
		rows.append(q)
	for i in range(SIZE-1,0,-1):
		var pos=rng.randi_range(0,i)
		var prev=rows[i]
		rows[i]=rows[pos]
		rows[pos]=prev
	return rows

func menu():
	stage="select"
	shown={}
	hub.header(g.loc("ALLTAGSCHECK"),g.loc("Mathe    /    7 Situationen"),hub.menu)
	var p=g.box(50,165,721,680,Color("20242c"),g.CLEAR,3)
	g.box(0,0,721,6,g.SUN,g.CLEAR,0,p)
	g.tag(g.loc("Ohne Auswahl   /   Rückmeldung am Ende"),32,33,643,p,g.SUN)
	g.txt(g.loc("Welcher Weg passt?"),32,93,649,115,53,g.PAPER,"title",p)
	g.txt(g.loc("Sieben neue Rechnungen in zufälliger Reihenfolge. Wähle selbst den Rechenweg. Erst Enter gibt die Zahl ab. Überspringen zählt als Fehler."),33,226,650,164,27,g.PAPER,"body",p)
	g.txt(g.loc("Wiederhole den Check an einem anderen Tag. Die Situationen wechseln zwischen zwei Formen. Auch das Lesen und Tippen kostet Zeit."),33,402,649,129,23,g.MUTED,"body",p)
	var label=g.loc("Check starten   ›") if current.is_empty() else g.loc("Fortsetzen   /   %d von 7")%int(current.pos)
	g.btn(label,31,570,653,80,begin,"gold",26,p,"mixed_start")
	var q=g.box(792,165,756,680,Color("191d25"),g.CLEAR,3)
	g.tag(g.loc("Eigene Versuche   /   Zeit richtiger Antworten"),27,28,693,q,g.GREEN)
	if profile.history.is_empty():
		g.txt(g.loc("Dein erster Durchgang dient als Ausgangspunkt. Vergleiche Treffer und Tempo innerhalb derselben Sprache. Der Check gibt keine Prüfungsnote."),32,139,698,331,28,g.MUTED,"body",q)
	else:
		var list=g.scrollarea(18,86,727,552,maxi(552,profile.history.size()*88),q)
		for i in profile.history.size():
			var past=profile.history[profile.history.size()-1-i]
			var b=g.btn("",6,4+88*i,684,76,results.bind(past),"ghost",22,list,"mixrun"+str(i))
			g.txt(g.nice(g.dt(past.day))+"    /    "+past.lang.to_upper()+"  "+("A" if int(past.form)==0 else "B"),19,0,274,76,21,g.PAPER,"strong",b)
			g.txt("%d / 7"%past.hits,303,0,101,76,25,g.GREEN,"title",b)
			g.txt("Median   "+seconds(past.median),413,0,205,76,21,g.MUTED,"strong",b,2)
			g.glyph("chev",638,27,19,21,g.PAPER,b)
	if g.keys.keyboard:g.keys.select(g.hooks.mixed_start)

func begin():
	if current.is_empty():
		lang="en" if g.english else "de"
		form=0
		for i in profile.history.size():
			var old=profile.history[profile.history.size()-1-i]
			if old.lang==lang:
				form=1-int(old.form)
				break
		current={"version":VERSION,"rows":generate(profile.history),"lang":lang,"form":form,"pos":0,"started":g.stamp,"elapsed":0.}
		profile.current=current
		g.save_game()
	else:
		form=int(current.form)
		lang=current.lang
	ask()

func seconds(value):
	if value<0:return "—"
	return g.decimal("%.1f"%value)+" s"

func ask():
	stage="answer"
	var i=int(current.pos)
	var item=question(current.rows[i],form,lang)
	var r=current.rows[i]
	Trace.begin(g,Trace.instance_id("mixed/%d/%d"%[int(r.skill)-1,form],r.args))
	hub.header(g.loc("ALLTAGSCHECK"),"%s    /    %02d   /   07"%[lang.to_upper(),i+1],pause)
	for j in SIZE:g.box(52+214*j,155,201,7,g.SUN if j==i else g.GREEN if j<i else g.BORDER,g.CLEAR,0)
	var p=g.box(50,198,1498,395,Color("20242c"),g.CLEAR,3)
	g.tag(g.loc("Ohne Hilfe    /    Zahl ohne Einheit"),43,38,807,p,g.GREEN)
	timer=g.txt("",1014,21,431,67,30,g.PAPER,"strong",p,2)
	g.txt(item.text,64,102,1360,232,44,g.PAPER,"title",p,1)
	entry=g.field(51,630,470,97,"?",current.get("draft",""))
	entry.max_length=14
	entry.add_theme_font_size_override("font_size",39)
	entry.text_changed.connect(edit_number)
	g.txt(item.unit,546,630,259,97,30,g.MUTED,"strong")
	g.btn(g.loc("Überspringen"),841,634,290,90,submit.bind(true),"ghost",23,null,"mixed_skip")
	g.btn(g.loc("Abgeben    /    Enter   ›"),1152,634,393,90,submit.bind(false),"gold",23,null,"mixed_commit")
	warning=g.txt(g.loc("Die Uhr läuft nur beim Antworten. Sie setzt kein Zeitlimit."),53,766,1157,72,22,g.MUTED,"body")
	g.btn(g.loc("Pause"),1277,769,267,71,pause,"ghost",22,null,"mixed_pause")
	entry.grab_focus()
	entry.caret_column=entry.text.length()
	refresh()

func edit_number(value):
	current.draft=value if value.replace("−","-").replace(",",".").is_valid_float() or value in ["-","−","+"] else ""

func refresh():
	timer.text="%d:%02d"%[int(current.elapsed)/60,int(current.elapsed)%60]

func tick(delta):
	if stage=="answer":
		var old=int(current.elapsed)
		current.elapsed+=delta
		if old!=int(current.elapsed):refresh()

func submit(skip):
	if stage!="answer":return
	var n=g.LEARN.numeric(entry.text)
	if not skip and (n==null or not g.LEARN.matches_number(entry.text,n) or abs(n)>9999999):
		warning.text=g.loc("Gib eine vollständige Zahl ein.")
		warning.add_theme_color_override("font_color",g.RED)
		return
	var r=current.rows[int(current.pos)]
	r.answer=null if skip else n
	r.correct=not skip and abs(n-r.key)<.00001
	r.seconds=current.elapsed
	Trace.mark(g,Trace.instance_id("mixed/%d/%d"%[int(r.skill)-1,form],r.args),r.correct,r.seconds,false,{"kind":"skip" if skip else "answer","language":lang})
	current.pos=int(current.pos)+1
	current.elapsed=0.
	current.erase("draft")
	if current.pos==SIZE:
		finish()
	else:
		g.save_game()
		ask()

func finish():
	var times=[]
	for r in current.rows:
		if r.correct:times.append(r.seconds)
	current.hits=times.size()
	current.median=Flight.median(times)
	current.day=g.stamp
	profile.history.append(current)
	while profile.history.size()>40:profile.history.pop_front()
	current={}
	profile.current=current
	g.save_game()
	results(profile.history.back())

func back():
	match stage:
		"select":hub.menu()
		"answer":pause()
		"paused":ask()
		"results":menu()
		"detail":results(shown)

func pause():
	if stage!="answer":return
	stage="paused"
	g.save_game()
	hub.header(g.loc("PAUSE"),g.loc("Alltagscheck"),ask)
	g.txt(g.loc("Die Uhr steht. Deine abgegebenen Antworten bleiben gespeichert. Du kannst dieselbe Runde später fortsetzen."),186,267,1228,151,35,g.PAPER,"strong",null,1)
	g.btn(g.loc("Später fortsetzen"),287,540,470,85,menu,"ghost",24,null,"mixed_later")
	g.btn(g.loc("Fortsetzen   ›"),784,540,512,85,ask,"gold",26,null,"mixed_resume")
	if g.keys.keyboard:g.keys.select(g.hooks.mixed_resume)

func input(e):
	if stage!="answer" or not (e is InputEventKey and e.pressed):return false
	if e.keycode==KEY_ESCAPE:
		if not e.echo:pause()
		return true
	if e.keycode in [KEY_ENTER,KEY_KP_ENTER] and entry.has_focus():
		if not e.echo:submit(false)
		return true
	return false

func results(set_data):
	shown=set_data
	stage="results"
	hub.header(g.loc("ALLTAGSCHECK"),g.nice(g.dt(shown.day))+"    /    "+shown.lang.to_upper(),menu)
	var p=g.box(51,164,543,678,Color("20242c"),g.CLEAR,3)
	g.box(0,0,543,5,g.SUN,g.CLEAR,0,p)
	g.tag(g.loc("Erster Versuch"),27,28,488,p,g.SUN)
	g.txt("%d / 7"%shown.hits,28,78,474,130,97,g.PAPER,"race",p)
	g.txt("Median    "+seconds(shown.median),29,210,481,66,33,g.GREEN,"title",p)
	g.line(29,305,479,p)
	g.txt(g.loc("Die Zeit berücksichtigt nur richtige Antworten. Wenn die Trefferzahl sinkt, kann der Median trotzdem schneller aussehen."),29,335,482,177,24,g.PAPER,"body",p)
	g.txt(g.loc("Wähle eine Zeile für den Rechenweg. Übe ihn später an einer anderen Aufgabe."),29,521,478,127,22,g.MUTED,"body",p)
	for i in SIZE:
		var r=shown.rows[i]
		var b=g.btn("",616,164+98*i,931,87,detail.bind(i),"ghost",22,null,"mixed_row"+str(i))
		var label=g.loc("Richtig") if r.correct else (g.loc("Ausgelassen") if r.answer==null else g.loc("Fehler"))
		g.txt("%02d"%(i+1),22,0,57,87,22,g.MUTED,"strong",b)
		g.txt(g.loc(Flight.TRACKS[int(r.skill)]),98,0,353,87,26,g.PAPER,"strong",b)
		g.txt(label,474,0,233,87,22,g.GREEN if r.correct else g.RED,"strong",b)
		g.txt(seconds(r.seconds),689,0,162,87,22,g.PAPER,"strong",b,2)
		g.glyph("arrow",870,30,27,27,g.PAPER,b)
	if g.keys.keyboard:g.keys.select(g.hooks.mixed_row0)

func detail(i):
	stage="detail"
	var r=shown.rows[i]
	var item=question(r,shown.form,shown.lang)
	hub.header(g.loc(Flight.TRACKS[int(r.skill)]),g.loc("Rechenweg")+"    /    "+str(i+1),back)
	var p=g.box(50,160,1499,543,Color("20242c"),g.CLEAR,3)
	g.txt(item.text,43,22,1410,154,33,g.PAPER,"strong",p)
	g.line(43,193,1406,p)
	var typed=g.decimal(str(r.answer).trim_suffix(".0"))+" "+item.unit if r.answer!=null else g.loc("Ausgelassen")
	g.txt(g.loc("Deine Antwort    ")+typed,43,215,782,79,29,g.PAPER,"strong",p)
	g.txt(g.loc("Richtig")+"    "+str(int(r.key))+" "+item.unit,856,215,579,79,32,g.GREEN,"title",p,2)
	g.txt(item.explanation,44,322,1405,168,31,g.PAPER,"body",p)
	g.btn(g.loc("Zur Auswertung"),50,752,515,85,back,"ghost",25,null,"mixed_results")
	g.btn(g.loc("Nächster Rechenweg   ›"),592,752,956,85,detail.bind((i+1)%SIZE),"gold",25,null,"mixed_next")
	if g.keys.keyboard:g.keys.select(g.hooks.mixed_next)
