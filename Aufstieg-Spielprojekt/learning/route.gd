extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## A daily schedule puzzle with an unexpected change. Only the day's
## first board is logged. Practice never edits rankings, reaction or BRP.
const Board=preload("res://learning/route_board.gd")
const Seasons=preload("res://sprint/jahreszeit.gd")
const POINTS={"S":Vector2(411,294),"Q":Vector2(411,65),"W":Vector2(86,441),"E":Vector2(736,441)}
const ICE=[Color("67edcb"),Color("8ee8ff"),Color("ffa7cb"),Color("ffe480"),Color("ff993a")]
var g
var profile={}
var view=""
var current={}
var tint
var season=0
var editor
var hint
var mark_ms=0
var interrupted=false
var daily=false
var choice=""
var results={}
var backdrop
var cells=[]
var pins=[]
var jump
var undo
var pass_id=0
var base

func t(de,en):
	return en if g.english else de

func open(game):
	g=game
	season=g.season_index()
	tint=ICE[season]
	profile=g.s.get("seasonal",{"history":[],"active":{}})
	g.s.seasonal=profile
	menu()

func caption():
	return g.loc(Board.THEMES[season])

func header(title,desc,back):
	g.page("flat")
	g.btn(g.loc("‹   Zurück"),54,42,183,59,back,"ghost",21,null,"back")
	g.tag(caption()+"    /    "+desc,264,56,1127,null,tint)
	g.glyph("logo",1463,30,77,77,g.SUN)
	g.txt(title.to_upper(),50,107,1488,101,70,g.PAPER,"race")

func played():
	for row in profile.history:
		if int(row.day)==g.stamp:return row
	return {}

func image(p,x,y,w,h,opacity):
	var photo=g.image_at("home",x,y,w,h,p)
	match season:
		1:photo.texture=preload("res://art/horizon/lights.png")
		2:photo.texture=preload("res://art/horizon/fjord.png")
		3,4:photo.texture=preload("res://art/horizon/caldera.png")
		_:photo.texture=preload("res://art/horizon/fjord.png")
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var ink=Color("090e1e")
	ink.a=opacity
	g.box(x,y,w,h,ink,g.CLEAR,0,p)

func menu():
	view="menu"
	header(caption(),g.nice(g.day),g.go.bind("home"))
	var today=played()
	var resume=not profile.active.is_empty() and int(profile.active.day)==g.stamp and not today
	var p=g.box(54,225,829,606,Color("202733"),g.CLEAR,0)
	image(p,0,0,829,259,.16)
	g.box(0,254,829,5,tint,g.CLEAR,0,p)
	g.tag(t("Auftrag des Tages","Daily dispatch"),32,282,756,p,tint)
	var challenge=t("Drei Stationen, ein Wetterumschwung.","Three stops and a change of weather.") if season in [1,2,4] else t("Drei Stationen, eine Umleitung.","Three stops and a detour.")
	g.txt(challenge,30,320,771,70,42,g.PAPER,"title",p)
	g.txt(t("Plane die schnellste pünktliche Route. Dann ändert sich eine Fahrzeit. Kannst du umplanen und den letzten Puffer berechnen?","Find the fastest route that meets every deadline. Then a travel time changes. Can you replan and calculate the final margin?"),32,397,761,103,23,g.PAPER,"body",p)
	var label=t("Weiter","Continue") if resume else (t("Heutige Route erneut","Replay today") if today else t("Tagesroute starten","Start daily route"))
	g.btn(label+"    /    Enter    ›",30,513,769,72,start.bind(true),"gold",25,p,"daily")
	var r=g.box(904,225,641,606,Color("19212c"),g.CLEAR,0)
	g.tag(g.bindings.labels(1)+t("    /    Reihenfolge","    /    Stop order"),27,25,590,r,g.SUN)
	g.txt(t("Starte bei S. Besuche jeden Ort genau einmal, ohne Rückfahrt. Eine Ankunft genau zur Frist zählt. Alle Wege funktionieren in beide Richtungen.","Start at S. Visit each stop once, with no return trip. Arriving exactly on time counts. All roads work in both directions."),27,67,588,160,25,g.PAPER,"strong",r)
	g.line(27,251,585,r)
	if today:
		g.txt(t("Heute    %d / 3","Today    %d / 3")%today.points,29,273,579,64,43,tint,"title",r)
		g.txt(t("Nur der erste Versuch zählt. Für einen Vergleich könnt ihr dieselbe Tagesroute noch einmal spielen.","Only the first attempt counts. Take turns replaying the daily board to compare decisions."),28,347,578,111,22,g.MUTED,"body",r)
	else:
		g.txt(t("Ohne Countdown","No countdown"),28,271,572,61,40,tint,"title",r)
		g.txt(t("Nur der erste Versuch pro Tag wird gewertet. Bei drei Treffern siehst du die Zeit für deine Planung. Eine Pause setzt die Zeitwertung aus.","The first attempt of the day is recorded. Score three out of three to see your planning time. Pausing discards the time."),29,342,570,133,22,g.MUTED,"body",r)
	g.btn(t("Neue Übungsroute","New practice route")+"    /    P",27,513,584,72,start.bind(false),"teal",24,r,"practice")
	if g.keys.keyboard:g.keys.select(g.hooks.daily)

func start(today=true):
	daily=today and not played()
	var continuing=daily and not profile.active.is_empty() and int(profile.active.day)==g.stamp
	interrupted=continuing
	if continuing:current=profile.active
	else:
		var board
		if today:board=Board.daily(g.stamp)
		else:
			var rng=RandomNumberGenerator.new()
			rng.randomize()
			board=Board.puzzle(rng.randi())
			if not current.is_empty() and board.roads==current.board.roads:board=Board.puzzle(rng.randi())
		current={"board":board,"day":g.stamp,"order":"","first":"","revised":"","number":""}
		if daily:
			profile.active=current
			g.save_game()
	mark_ms=Time.get_ticks_msec()
	render()

func pause():
	if view!="puzzle":return
	interrupted=true
	if "answer_log" in g:g.answer_log.hold()
	view="paused"
	header(t("Pause","Paused"),caption(),menu)
	g.txt(t("Deine Entscheidungen bleiben erhalten. Die Zeit wird nicht gewertet.","Your choices are kept. This attempt won’t be timed."),56,265,1311,103,27,g.PAPER,"strong")
	g.btn(t("Weiter","Continue")+"    /    Enter    ›",55,467,687,89,render,"gold",24,null,"route_resume")
	g.btn(t("Zur Auswahl","Back to menu"),767,467,646,89,menu,"ghost",24,null,"route_menu")

func is_selected(e):
	var path="S"+choice
	return e in path or e.reverse() in path

func roads(node):
	for i in Board.EDGES.size():
		var pair=Board.EDGES[i]
		var a=POINTS[pair[0]]
		var b=POINTS[pair[1]]
		var picked=is_selected(pair)
		var hue=g.SUN if picked else Color("94aeca")
		if pass_id>0 and i==int(current.board.block):hue=Color("ff9c6f")
		node.draw_line(a,b,Color("0a1326ba"),17.,true)
		node.draw_line(a,b,hue,7. if picked else 3.5,true)
		if picked:
			var forward=pair in "S"+choice
			var dir=a.direction_to(b) if forward else b.direction_to(a)
			var pos=a.lerp(b,.72 if forward else .28)
			var side=dir.orthogonal()*10.
			node.draw_colored_polygon(PackedVector2Array([pos+dir*11.,pos-dir*8.+side,pos-dir*8.-side]),hue)
	for mark in ["S","Q","W","E"]:
		var at=POINTS[mark]
		var fill=g.SUN if mark in choice else (tint if mark=="S" else Color("f5f7fb"))
		node.draw_circle(at,41.,Color("101c2a"))
		node.draw_circle(at,34.,fill)

func draw_board():
	base=g.box(54,222,823,564,Color("202733"),g.CLEAR,0)
	image(base,0,0,823,564,.8)
	var canvas=Control.new()
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.place(canvas,0,0,823,564,base)
	canvas.draw.connect(roads.bind(canvas))
	pins=[]
	cells=[]
	backdrop=canvas
	for i in Board.EDGES.size():
		var pair=Board.EDGES[i]
		var mid=POINTS[pair[0]].lerp(POINTS[pair[1]],.5)
		var v=Board.cost(current.board,i,pass_id>0)
		var changed=pass_id>0 and i==int(current.board.block)
		var plate=g.box(mid.x-31,mid.y-22,62,44,Color("fe955a") if changed else Color("131a28"),Color("ffaf61") if changed else Color("86a4c4"),6,base,0,2)
		g.txt(str(v),1,0,60,44,25,g.INK if changed else g.PAPER,"strong",plate,1)
	for mark in ["S","Q","W","E"]:
		var at=POINTS[mark]
		if mark=="S":
			g.txt("S",at.x-34,at.y-34,68,66,33,g.INK,"race",base,1)
			continue
		var b=g.btn("",at.x-34,at.y-34,68,68,add.bind(mark),"blank",22,base,"stop_"+mark)
		g.txt(mark,1,1,66,65,33,g.INK,"race",b,1)
		b.disabled=pass_id==2
		pins.append(b)
		var x=at.x+53 if mark=="Q" else (12 if mark=="W" else 566)
		var y=at.y-23 if mark=="Q" else at.y+48
		var label=g.loc(Board.STATIONS[season][Board.KEYS.find(mark)])
		g.txt(label,x,y,243,50,24,g.PAPER,"strong",base,0 if mark!="E" else 2)
	g.tag(t("Fahrzeit in Min.","Minutes per road"),22,20,293,base,tint)
	if pass_id>0:
		var v=int(current.board.block)
		g.tag("%s    +%d min"%[Board.EDGES[v],current.board.extra],20,66,230,base,g.RED)

func render():
	if view=="paused" and "answer_log" in g:g.answer_log.resume()
	view="puzzle"
	pass_id=2 if current.revised else (1 if current.first else 0)
	Trace.begin(g,route_id())
	choice=current.order if pass_id<2 else current.revised
	var titles=[t("Schnellste Route","Fastest route"),t("Neu planen","Replan"),t("Puffer am letzten Ort","Final margin")]
	header(titles[pass_id],("%02d / 03    ·    "%(pass_id+1))+(t("Erster Versuch","First attempt") if daily else t("Übung","Practice")),pause)
	draw_board()
	g.txt(t("Start bei S    ·    Kein Rückweg    ·    Alle Zeiten ab Start","Start at S    ·    No return leg    ·    All times from departure"),55,800,819,54,21,g.MUTED,"body")
	var right=g.box(896,222,649,621,Color("1b2331"),g.CLEAR,0)
	var update=t("Alle drei Orte pünktlich erreichen. Wähle die schnellste Reihenfolge.","Reach all three stops on time. Choose the fastest order.")
	if pass_id>0:
		var board=current.board
		var e=Board.EDGES[int(board.block)]
		update=g.loc(Board.EVENTS[season])+"    /    "+e[0]+" ↔ "+e[1]+"    +%d min"%board.extra
		if pass_id==1:update+="\n"+t("Die Karte zeigt schon die neue Zeit.","The map already shows the new time.")
		else:update+="\n"+t("Deine letzte Route","Your revised route")+"    S → "+pretty(current.revised)
	g.txt(update,24,16,601,100,26,tint if pass_id==0 else g.RED,"strong",right)
	for i in 3:
		var y=134+i*63
		var p=g.box(24,y,599,56,Color("283344"),g.CLEAR,0,right)
		g.txt(Board.KEYS[i],10,0,53,54,28,g.SUN,"race",p,1)
		g.txt(g.loc(Board.STATIONS[season][i]),81,0,242,54,22,g.PAPER,"strong",p)
		g.txt(t("bis Minute %d","by minute %d")%current.board.close[i],317,0,260,54,22,g.PAPER,"body",p,2)
	if pass_id<2:
		for i in 3:
			var b=g.btn("",24+i*204,344,191,85,add.bind(Board.KEYS[i]),"ghost",23,right,"route_"+Board.KEYS[i])
			g.txt(Board.KEYS[i],16,7,66,67,42,g.PAPER,"title",b,1)
			if g.bindings.pick(i)!=Board.KEYS[i]:g.txt(g.bindings.pick(i),143,4,36,32,19,g.GREEN,"strong",b,1)
			cells.append(g.txt("",91,12,76,61,24,g.SUN,"strong",b,1))
		hint=g.txt("",24,445,599,50,23,g.PAPER,"strong",right)
		undo=g.btn("‹    "+t("Zurück","Undo"),24,514,192,79,erase,"ghost",21,right,"undo")
		jump=g.btn(t("Festlegen","Commit")+"    /    Enter    ›",230,514,393,79,accept,"gold",22,right,"lock")
		refresh()
	else:
		hint=g.txt(t("Frist am letzten Ort minus Ankunft. Bei Verspätung mit Minuszeichen antworten.","Last deadline minus your arrival. Use a negative number if you are late."),24,334,602,85,23,g.PAPER,"strong",right)
		editor=g.field(25,439,596,67,t("Minuten","Minutes"),current.number,right)
		editor.max_length=5
		editor.keep_editing_on_text_submit=true
		editor.text_changed.connect(func(value):
			current.number=value
			if daily:g.delay_save())
		editor.text_submitted.connect(func(_value):accept())
		g.btn(t("Auswertung","Review")+"    /    Enter    ›",24,526,598,73,accept,"gold",23,right,"lock")
		editor.grab_focus()
		editor.caret_column=editor.text.length()

static func pretty(path):
	var stops=PackedStringArray()
	for ch in path:stops.append(ch)
	return " → ".join(stops)

func refresh():
	for i in 3:
		var j=choice.find(Board.KEYS[i])
		cells[i].text="·" if j<0 else "#"+str(j+1)
	backdrop.queue_redraw()
	undo.disabled=choice.is_empty()
	jump.disabled=choice.length()!=3
	jump.modulate.a=.46 if jump.disabled else 1.
	hint.text="S → "+pretty(choice) if choice else t("Reihenfolge   /   ","Stop order   /   ")+g.bindings.labels(1)+"    →    Q W E"
	current.order=choice
	if daily:g.delay_save()

func add(key):
	if view!="puzzle" or pass_id==2:return
	if key in choice:choice=choice.replace(key,"")
	else:choice+=key
	g.play("cell",-9.,.92+.111*choice.length())
	refresh()

func erase():
	if view!="puzzle" or pass_id==2 or choice.is_empty():return
	choice=choice.left(-1)
	refresh()

func route_id():
	return Trace.instance_id("route/"+str(pass_id),current.board)

func accept():
	if view!="puzzle" or choice not in Board.ROUTES:return
	if pass_id<2:
		Trace.mark(g,route_id(),choice==Board.best(current.board,pass_id==1).code,null,false,{"interrupted":interrupted})
		if pass_id==0:current.first=choice
		else:current.revised=choice
		current.order=""
		if daily:g.save_game()
		g.play("lock",-4.,1.+pass_id*.11)
		render()
		return
	var raw=editor.text.strip_edges().replace("−","-")
	if not raw.is_valid_int():
		hint.text=t("Antworte in ganzen Minuten. Verspätungen zählen negativ.","Enter whole minutes. Use a negative number for a late arrival.")
		editor.grab_focus()
		return
	current.number=raw
	results=Board.assess(current.board,current.first,current.revised,int(raw))
	Trace.mark(g,route_id(),bool(results.math),null,false,{"interrupted":interrupted})
	results.points=results.initial+results.replan+results.math
	if results.points==3:g.play("frost" if season==Seasons.WINTER else "good",-2.)
	results.seconds=(Time.get_ticks_msec()-mark_ms)*.001 if results.points==3 and not interrupted else -1.
	if daily:
		var row=results.duplicate()
		row.day=current.day
		row.season=season
		profile.history.append(row)
		while profile.history.size()>42:profile.history.pop_front()
		profile.active={}
		g.save_game()
	review()

func schedule(path):
	var times=PackedStringArray()
	for i in 3:times.append(path.code[i]+"   "+str(path.times[i]))
	return "     /     ".join(times)

func review():
	view="result"
	var board=current.board
	var kind=t("Erster Versuch","First attempt") if daily else t("Übung","Practice")
	if results.seconds>=0:kind+="    /    "+g.decimal("%.1f s"%results.seconds)
	header(t("Tour beendet","Route complete")+"    %d / 3"%results.points,kind,menu)
	for i in 2:
		var route=Board.evaluate(board,current.first if i==0 else current.revised,i==1)
		var best=Board.best(board,i==1)
		var p=g.box(54+754*i,219,735,345,Color("202733"),g.CLEAR,0)
		var good=best.code==route.code
		g.tag(t("01    /    Plan","01    /    Plan") if i==0 else t("02    /    Änderung","02    /    Change"),25,17,551,p,tint)
		g.txt("1 / 1" if good else "0 / 1",575,11,132,46,26,g.GREEN if good else g.RED,"strong",p,2)
		g.txt(t("Deine Route","Your route")+"    S → "+pretty(route.code),24,71,685,53,31,g.PAPER,"title",p)
		g.txt(schedule(route)+"    min",25,134,676,45,24,g.MUTED,"strong",p)
		var assessment=t("Alle Orte pünktlich.","All deadlines met.")
		for j in 3:
			if route.spare[j]<0:
				assessment=t("%s ist %d min zu spät. Frist bei %d min.","%s is %d min late. Deadline at %d min.")%[route.code[j],-route.spare[j],route.times[j]+route.spare[j]]
				break
		g.txt(assessment,26,182,675,51,21,g.GREEN if route.ok else g.RED,"body",p)
		g.line(26,242,678,p)
		g.txt(t("Schnellste Lösung","Fastest valid order")+"    "+pretty(best.code)+"    /    %d min"%best.time,25,258,689,59,23,g.SUN,"strong",p)
	var actual=Board.evaluate(board,current.revised,true)
	var deadline=actual.spare.back()+actual.time
	var card=g.box(54,581,1489,148,Color("1a2331"),g.CLEAR,0)
	g.tag(t("03    /    Dein letzter Puffer","03    /    Your final margin")+"    ·    "+t("Eingabe    ","Entry    ")+current.number+"    /    "+str(results.math)+" / 1",23,14,1404,card,g.GREEN if results.math else g.RED)
	var math="%d − (%d + %d + %d) = %d min"%[deadline,actual.legs[0],actual.legs[1],actual.legs[2],results.spare]
	g.txt(math,22,55,704,72,37,g.PAPER,"title",card)
	g.txt(t("Prüfe bei einer Planänderung jeden Termin einzeln. Eine frühe Ankunft am Ziel kann eine verpasste Zwischenfrist verdecken.","When plans change, check every stop. An early finish can hide a missed deadline along the way."),745,32,713,104,22,g.MUTED,"body",card)
	g.btn(t("Alle Wege vergleichen","Compare all routes")+"    ›",54,753,730,89,compare,"teal",24,null,"compare_routes")
	g.btn(t("Neue Übungsroute","New practice route")+"    /    R    ›",806,753,738,89,start.bind(false),"gold",24,null,"another")

func compare():
	view="compare"
	header(t("Was hat sich geändert?","What changed?"),t("Vergleich","Compare"),review)
	var board=current.board
	var k=int(board.block)
	var message=g.loc(Board.EVENTS[season])+"    /    "+Board.EDGES[k]+"    %d → %d min"%[board.roads[k],Board.cost(board,k,true)]
	g.txt(message,57,208,1476,66,29,g.RED,"strong")
	var labels=[t("Reihenfolge","Order"),t("Vorher","Before"),t("Nachher","After")]
	for i in 3:g.tag(labels[i],[78,399,984][i],291,463,null,tint)
	for i in Board.ROUTES.size():
		var p=g.box(54,329+66*i,1491,61,Color("202733"),g.CLEAR,0)
		var route=Board.ROUTES[i]
		g.txt(pretty(route),24,0,289,61,26,g.PAPER,"strong",p)
		for j in 2:
			var option=Board.evaluate(board,route,j==1)
			var best=Board.best(board,j==1)
			var text=schedule(option)+"    min"
			if option.code==best.code:text+="    ★"
			elif not option.ok:text+="    !"
			var c=g.RED if not option.ok else (g.SUN if option.code==best.code else g.PAPER)
			g.txt(text,343+585*j,0,551,61,24,c,"strong",p)
	g.txt(t("! Frist verpasst. ★ Schnellste Lösung. Fristen","! Missed deadline. ★ Fastest valid route. Deadlines")+"   Q %d  ·  W %d  ·  E %d"%board.close,57,756,1102,82,21,g.MUTED,"body")
	g.btn(t("Auswertung","Review")+"    ›",1159,757,383,79,review,"gold",23,null,"review_route")

func input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	var k=e.keycode
	if k==KEY_ESCAPE:
		match view:
			"menu":g.go("home")
			"puzzle":pause()
			"paused":render()
			"compare":review()
			_:menu()
		return true
	if view=="puzzle" and pass_id<2:
		if k in g.PICK:
			if g.keys.owner():g.keys.owner().release_focus()
			add(Board.KEYS[g.PICK.find(k)])
			return true
		if k==KEY_BACKSPACE:
			erase()
			return true
	if view=="menu" and k==KEY_P or view=="result" and k==KEY_R:
		start(false)
		return true
	if not g.keys.owner() and k in [KEY_ENTER,KEY_KP_ENTER]:
		match view:
			"menu":start(true)
			"puzzle":accept()
			"paused":render()
			"result":compare()
			"compare":review()
			_:return false
		return true
	return false
