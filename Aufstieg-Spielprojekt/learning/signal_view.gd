extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## A stationary choice task. It has no access to the runner or its records.
const Task=preload("res://learning/signals.gd")
const LIVE=["waiting","release","presenting","live","feedback"]
var g
var origin="today"
var task=Task.new()
var logged_trial=-1
var cards=[]
var pad=[]
var cue
var note
var block_label
var counter
var progress
var saved=false
var benchmark=""
var layout="DFJK"
var active_keys=[KEY_D,KEY_F,KEY_J,KEY_K]

func start_check(step):
	benchmark=step
	origin="checks"
	start()

func open(game):
	g=game
	benchmark=""
	task.state="idle"
	task.ticket+=1
	menu()

func history():
	var selected=g.bindings.signal_layout(g)
	return g.s.get("signal_checks",[]).filter(func(r):return int(r.get("protocol",0))==Task.VERSION and r.get("device","")=="keyboard" and int(r.n)==Task.TOTAL and r.get("layout","DFJK")==selected)

func ms(n):
	return "—" if n<0 else str(roundi(n))+" ms"

func heading(title):
	g.page("flat")
	g.btn(g.loc("‹   Heute") if origin=="today" else g.loc("‹   Zurück"),53,39,185,59,g.go.bind(origin),"ghost",21,null,"back")
	g.tag(g.loc("Reaktion    /    Tastatur    /    01"),277,53,600,null,g.GREEN)
	g.glyph("logo",1471,35,75,69,g.SUN)
	g.txt(title,49,124,1455,117,89,g.PAPER,"race")

func menu():
	if benchmark:
		benchmark=""
		g.checks.return_metric("reaction")
		return
	task.state="idle"
	layout=g.bindings.signal_layout(g)
	heading(g.loc("SIGNALTEST"))
	var p=g.box(56,269,804,571,g.BLUE,g.CLEAR,0)
	g.tag(g.loc("Vier Felder    /    Vier Tasten"),37,32,710,p,g.PAPER)
	for i in 4:
		var tile=g.box(39+184*i,106,171,157,g.SUN if i==2 else g.INK,g.CLEAR,2,p)
		g.txt(layout[i],0,0,171,152,91,g.INK if i==2 else g.PAPER,"race",tile,1)
	g.txt(g.loc("Drücke die Taste des hellen Feldes. Nur der erste Druck zählt. Warte vor jedem Versuch auf das Signal."),40,294,720,122,28,g.PAPER,"strong",p)
	g.btn(g.loc("8 Proben starten    /    Enter    ›"),39,454,725,76,start,"gold",26,p,"signal_start")
	var r=g.box(883,269,659,571,Color("20242c"),g.CLEAR,0)
	g.tag(g.loc("Danach    /    2 × 24 Signale"),35,31,590,r,g.SUN)
	g.txt(("Place one finger on each key. The same key can repeat. You have 1.8 seconds per signal." if g.english else "Lege einen Finger auf jede Taste. Dieselbe Taste kann zweimal folgen. Du hast pro Signal 1,8 Sekunden."),35,85,586,144,24,g.PAPER,"body",r)
	g.line(36,245,584,r)
	var past=history()
	g.tag(("Last test" if g.english else "Letzter Test")+"    /    "+layout,35,268,595,r,g.GREEN)
	var text=g.loc("Dein erster Vergleichswert entsteht nach 48 Signalen.")
	if not past.is_empty():
		var last=past.back()
		text="%s      %d / %d      %s"%[g.nice(last.day),last.hit,last.n,ms(last.ms)]
	g.txt(text,35,309,588,69,26,g.PAPER,"strong",r)
	g.txt(g.loc("Vergleiche nur Tests am selben Gerät. Auch Übung mit diesen Tasten kann dich schneller machen."),35,375,586,78,20,g.MUTED,"body",r)
	g.btn(g.loc("Alle Tests   ›"),36,461,582,60,archive,"ghost" if past else "off",21,r,"signal_history")
	if g.keys.keyboard:g.keys.select(g.hooks.signal_start)

func start():
	layout=g.bindings.signal_layout(g,not benchmark.is_empty())
	for i in 4:active_keys[i]=layout.unicode_at(i)
	saved=false
	logged_trial=-1
	task.start(Time.get_ticks_usec())
	build()

func resume():
	task.ready(Time.get_ticks_usec())
	build()

func build():
	g.no_anim=true
	g.page("flat")
	task.held.clear()
	for i in 4:
		if Input.is_key_pressed(active_keys[i]):task.held[i]=true
	g.btn(g.loc("Pause    /    Esc"),1321,43,222,62,pause,"ghost",22,null,"signal_pause")
	g.glyph("logo",57,40,67,65,g.SUN)
	block_label=g.txt("",147,33,795,79,31,g.PAPER,"strong")
	counter=g.txt("",951,35,330,75,32,g.GREEN,"strong",null,2)
	g.box(58,132,1484,8,g.BORDER,g.CLEAR,0)
	progress=g.box(58,132,1,8,g.SUN,g.CLEAR,0)
	cards.clear()
	pad.clear()
	for i in 4:
		var x=172+313*i+(15 if i>=2 else 0)
		var stationary=g.box(x,343,294,286,Color("1d222b"),g.BORDER,3)
		g.txt(layout[i],0,0,294,268,142,Color("939eac"),"race",stationary,1)
		var active=g.box(x,343,294,286,g.SUN,g.CLEAR,3)
		g.txt(layout[i],0,0,294,268,142,g.INK,"race",active,1)
		g.box(36,251,222,7,g.INK,g.CLEAR,0,active)
		cards.append(active)
		pad.append(g.box(x+42,650,210,7,g.BORDER,g.CLEAR,0))
	cue=g.txt("",85,187,1430,105,66,g.PAPER,"race",null,1)
	note=g.txt("",110,730,1380,65,26,g.MUTED,"strong",null,1)
	refresh()

func refresh():
	if task.state=="feedback" and logged_trial!=task.index:
		logged_trial=task.index
		var r=task.last
		var phase="warm" if task.index<Task.WARM else "trial"
		var age=r.ms*.001 if r.ms>=0 else (Task.LIMIT_US*.000001 if r.outcome=="omitted" else null)
		Trace.mark(g,"signal/"+phase+"/"+str(r.key),r.outcome=="hit",age,false,
			{"step":task.index,"kind":"timeout" if r.outcome=="omitted" else "answer"})
	if task.state=="done":
		finish()
		return
	if task.state in ["paused","break"]:
		intermission()
		return
	var warm=task.index<Task.WARM
	block_label.text=g.loc("AUFWÄRMEN    /    Ohne Wertung") if warm else g.loc("SIGNALTEST    /    Block %d von 2")%(1+int((task.index-Task.WARM)/Task.HALF))
	var n=task.index if warm else task.index-Task.WARM
	var count=Task.WARM if warm else Task.TOTAL
	counter.text="%02d   /   %02d"%[n+1,count]
	progress.size.x=maxf(1.,1484.*(n+int(task.state=="feedback"))/count)
	for i in 4:
		cards[i].visible=task.state in ["presenting","live"] and task.deck[task.index].key==i
		pad[i].modulate=Color.WHITE
		pad[i].visible=cards[i].visible
	cue.add_theme_color_override("font_color",g.PAPER)
	cue.text="+"
	note.text=g.loc("Warte auf das helle Feld.")
	if task.state=="release":
		note.text=g.loc("Tasten loslassen") if not task.held.is_empty() else ""
	if task.state=="presenting":
		note.text=""
		RenderingServer.frame_post_draw.connect(presented.bind(task.ticket),CONNECT_ONE_SHOT)
	elif task.state=="feedback":
		var out=task.last.outcome
		cue.text={"hit":g.loc("TREFFER"),"wrong":g.loc("FALSCHE TASTE"),"early":g.loc("VOR DEM SIGNAL"),"fast":g.loc("ZU FRÜH"),"omitted":g.loc("ZEIT VORBEI")}[out]
		cue.add_theme_color_override("font_color",g.GREEN if out=="hit" else g.RED)
		note.text=ms(task.last.ms) if out=="hit" else g.loc("Gesucht war   ")+layout[task.last.key]
		if out in ["early","fast"]:note.text=g.loc("Warte auf das helle Feld.")
		pad[task.last.key].visible=out not in ["early","fast"]

func presented(token):
	if g.screen!="signals" or g.focus_pending or task.state!="presenting" or token!=task.ticket:return
	task.presented(token,Time.get_ticks_usec())
	# A stalled draw can pause the task inside the render callback. The
	# regular tick no longer runs in that state, so replace the cue here.
	if task.state=="paused":show_stalled_pause.call_deferred(task.ticket)

func show_stalled_pause(token):
	if g.screen=="signals" and task.state=="paused" and token==task.ticket:intermission()

func tick():
	if task.state not in LIVE:return
	var prev=task.state
	task.advance(Time.get_ticks_usec())
	if task.state!=prev:refresh()

func pause():
	if task.state not in LIVE:return
	task.pause()
	refresh()

func intermission():
	g.page("flat")
	var p=g.box(256,165,1088,570,Color("20242c"),g.CLEAR,0)
	g.box(0,0,1088,10,g.SUN,g.CLEAR,0,p)
	g.tag(g.loc("Signaltest   /   %d von 48 gewertet")%task.rows.size(),51,42,970,p,g.GREEN)
	var waiting=task.state=="paused"
	var title=g.loc("PAUSE") if waiting else (g.loc("BEREIT?") if task.rows.is_empty() else g.loc("HALBZEIT"))
	g.txt(title,47,83,961,115,85,g.PAPER,"race",p)
	var line=g.loc("Das Aufwärmen zählt nicht. Es folgen zwei Blöcke mit je 24 Signalen. Achte auf den ersten Tastendruck.") if task.rows.is_empty() else g.loc("Lass die Finger kurz locker. Nach der Pause folgen 24 weitere Signale.")
	if waiting:line=g.loc("Eine Unterbrechung zählt nicht als Fehler. Nach einer Pause oder einem Bildaussetzer bekommst du ein frisches Signal.")
	g.txt(line,51,219,964,125,28,g.PAPER,"body",p)
	g.btn(g.loc("Test verwerfen"),51,417,351,81,menu,"ghost",23,p,"cancel_check")
	g.btn(g.loc("Weiter    /    Enter    ›"),422,417,608,81,resume,"gold",25,p,"resume_check")
	if g.keys.keyboard:g.keys.select(g.hooks.resume_check)

func input(e):
	if not e is InputEventKey:return false
	var key=active_keys.find(e.keycode)
	if task.state in LIVE:
		if e.keycode==KEY_ESCAPE and e.pressed and not e.echo:
			pause()
			return true
		if key>=0:
			var prev=task.state
			task.input(key,e.pressed,e.echo,Time.get_ticks_usec())
			if task.state!=prev:refresh()
			return true
		return e.keycode!=KEY_TAB and e.keycode not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if not e.pressed or e.echo:return false
	if e.keycode==KEY_ESCAPE:
		if task.state=="idle":g.go(origin)
		else:menu()
		return true
	if e.keycode in [KEY_ENTER,KEY_KP_ENTER] and not is_instance_valid(g.keys.owner()):
		if task.state=="idle":start()
		elif task.state in ["paused","break"]:resume()
		else:menu()
		return true
	return false

func finish():
	var result=task.summary()
	result.layout=layout
	if result.n!=Task.TOTAL:return
	if benchmark:
		if saved:return
		saved=true
		var final=g.checks.record_check("reaction",benchmark,result)
		benchmark=""
		g.checks.return_metric("reaction",final)
		return
	if not saved:
		result.day=g.day
		if not g.s.has("signal_checks"):g.s.signal_checks=[]
		g.s.signal_checks.append(result)
		while g.s.signal_checks.size()>100:g.s.signal_checks.pop_front()
		g.save_game()
		saved=true
	show_result(g.s.signal_checks.back())

func show_result(result):
	task.state="done"
	heading(g.loc("TREFFER & REAKTION"))
	var p=g.box(56,271,1485,308,Color("20242c"),g.CLEAR,0)
	var spread="—" if result.q1<0 else "%d–%d ms"%[roundi(result.q1),roundi(result.q3)]
	var values=[[g.loc("Richtig beim ersten Druck"),"%d / %d"%[result.hit,result.n],g.SUN],[g.loc("Median der Treffer"),ms(result.ms),g.PAPER],[g.loc("Mittlere 50 % der Treffer"),spread,g.GREEN]]
	for i in 3:
		var x=38+480*i
		g.tag(values[i][0],x,36,455,p,values[i][2])
		g.txt(values[i][1],x,76,448,103,71,values[i][2],"race",p)
	g.line(38,192,1407,p)
	g.txt(g.loc("%d falsch    /    %d vor Signal    /    %d unter 100 ms    /    %d verpasst    /    %d unterbrochen")%[result.wrong,result.early,result.fast,result.omitted,result.invalid],37,214,1410,60,24,g.PAPER,"strong",p)
	var line=g.loc("Vergleiche zuerst die Trefferzahl. Ein schnellerer Median bei mehr Fehlern ist kein sicherer Fortschritt.")
	var past=history()
	var idx=past.find(result)
	if idx>0:
		var before=past[idx-1]
		line=g.loc("Voriger Test   %d/48   ·   ")%before.hit+ms(before.ms)+"     /     "+line
	g.txt(line,60,598,1479,79,25,g.PAPER,"strong")
	g.txt(g.loc("Nur richtige Erstreaktionen zählen zur Zeit. Tastatur und Bildschirm beeinflussen diese Softwaremessung. Sie gilt für diese Aufgabe."),60,681,1470,57,20,g.MUTED,"body")
	g.btn(g.loc("Alle Tests   ›"),56,772,439,77,archive,"ghost",24,null,"signal_history")
	g.btn(g.loc("Noch einmal"),510,772,438,77,start,"teal",24,null,"again")
	g.btn(g.loc("Zurück zu Heute   ›") if origin=="today" else g.loc("Zurück"),966,772,575,77,g.go.bind(origin),"gold",24,null,"signal_exit")

func archive():
	task.state="archive"
	heading(g.loc("SIGNALTEST    /    VERLAUF"))
	var runs=history()
	g.txt(g.loc("Bis zu 100 Tests auf diesem PC   ·   Treffer vor Tempo   ·   Immer dieselben Tasten und 48 Versuche"),59,238,1470,52,22,g.MUTED,"body")
	var list=g.scrollarea(57,319,1480,430,maxi(430,88*runs.size()))
	for i in runs.size():
		var r=runs[runs.size()-1-i]
		var b=g.btn("",2,88*i,1427,76,show_result.bind(r),"ghost",22,list,"signal_row"+str(i))
		g.txt("%02d    /    "%(runs.size()-i)+g.nice(r.day),32,0,380,76,24,g.PAPER,"strong",b)
		g.txt(g.loc("%d von 48 richtig")%r.hit,450,0,373,76,24,g.SUN,"strong",b)
		g.txt("Median   "+ms(r.ms),950,0,350,76,24,g.GREEN,"strong",b)
		g.glyph("arrow",1363,24,27,27,g.PAPER,b)
	g.btn(g.loc("Zum Signaltest   ›"),56,777,465,72,menu,"gold",23,null,"signal_menu")
