extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Proofreading on a rolling proof. Words are real focusable controls. The
## printed sheet, press, rollers, motors and feed are three-dimensional.
const Geo=preload("res://sprint/parts.gd")
const Rig=preload("res://arcade/buehne.gd")
var g
var world
var data=[]
var profile
var draft
var row
var tokens=[]
var targets=[]
var buttons=[]
var cursor=-1
var selected=-1
var order=[]
var tip=""
var reply=""
var tone=Color.WHITE
var paused=false
var rollers=[]
var ticket
var basis_y=0.
var newsprint=[]
var ejection=0.
var state=""
var details=[]
var cursor_bar
var nav_visible=false
var line_count=0

func setup(game):
	g=game
	data=JSON.parse_string(FileAccess.get_file_as_string("res://arcade/meldungen.json"))
	if not g.s.has("druck"):g.s.druck={"index":0,"issues":{},"best":{},"sent":0}
	profile=g.s.druck

func build(b):
	world=b
	b.backdrop_mat.albedo_color=Color(.68,.68,.68)
	b.sunlight.rotation_degrees=Vector3(-32.,26.,0.)
	b.sunlight.light_color=Color("ffefde")
	b.env.ambient_light_color=Color("e0edff")
	b.env.ambient_light_energy=.55
	var table=b.fixture(551.,487.,4.7)
	var base:=Geo.new()
	var led:=Geo.new()
	base.plate(Vector3(0,0,-66),Vector3(947,764,116),27,Rig.INK)
	base.plate(Vector3(0,0,-17),Vector3(838,677,16),21,Rig.GUNMETAL)
	for side in [-1,1]:
		var at:=Vector3(425*side,0.,0.)
		base.plate(at,Vector3(53,713,61),12,Rig.ORANGE)
		base.plate(at+Vector3.BACK*29.,Vector3(28.,612.,17.),6,Rig.INK)
		for j in 17:
			var p:=at+Vector3(0,j*32-255,40.)
			base.box(p,Vector3(21,8,7),Rig.SHELL)
			if j%4==0:led.box(p+Vector3.BACK*4.,Vector3(22,9,3),Rig.GREEN)
		for v in [-1,1]:
			var p:=at+Vector3(0,316.*v,23.)
			base.grille(Vector3(side*462.,v*204.,-7.),12.,92.,9)
			base.plate(p,Vector3(73.,84.,51.),14,Rig.ORANGE)
			base.rod(p+Vector3.BACK*23.,p+Vector3.BACK*38.,24.,Rig.INK,18)
			base.rod(p+Vector3.BACK*39.,p+Vector3.BACK*46.,15.,Rig.SHELL,6)
			base.rod(p+Vector3.BACK*46.,p+Vector3.BACK*49.,8.,Rig.GUNMETAL,6)
	base.deploy(table,b.solid)
	led.deploy(table,b.neon,false)
	rollers.clear()
	for side in [-1,1]:
		var roller:=Node3D.new()
		table.add_child(roller)
		roller.position=Vector3(0,side*320.,27.)
		var casing:=Geo.new()
		casing.rod(Vector3(-422,0,0),Vector3(422,0,0),29.,Rig.GUNMETAL,32)
		casing.rod(Vector3(-384,0,0),Vector3(384,0,0),30.,Rig.SHELL,36)
		for end in [-1,1]:
			for j in 4:
				var x:float=end*(387.+j*3.1)
				casing.rod(Vector3(x,0,0),Vector3(x+1.6,0,0),29.8,Rig.INK,32)
		for j in 6:
			var x:=float(j-3)*128.
			casing.rod(Vector3(x,0,0),Vector3(x+2,0,0),30.6,Rig.INK,26)
		for i in 2:
			var rot:=Basis(Vector3.RIGHT,PI*i)
			casing.box(rot.z*29.7,Vector3(768,8,1.3),Color("8b96a3"),rot)
			for k in 6:casing.box(rot.z*30.4+rot.y*4.+Vector3.RIGHT*(-352.+22.*k),Vector3(14,10,1.2),Rig.ORANGE,rot)
		casing.deploy(roller,b.solid)
		rollers.append(roller)
	ticket=Node3D.new()
	table.add_child(ticket)
	var sheet:=Geo.new()
	sheet.box(Vector3(0,0,0),Vector3(798,657,2),Color("fff9e9"))
	for j in 23:
		for side in [-1,1]:
			sheet.box(Vector3(385.*side,float(j-11)*24.,1.15),Vector3(4.,8.,2.),Color("c7c3b9"))
	sheet.deploy(ticket,b.neon,false)
	basis_y=ticket.position.y

func animate_scene(b,dt):
	if not is_instance_valid(ticket):return
	var flow=float(ejection)/.79 if ejection>0. and g.moving else 0.
	for roller in rollers:roller.rotation.x=-flow*19.+.031*sin(b.anim*2.)
	# The roll stays threaded between both cylinders. Two consecutive impressions
	# move together through the opening, one page length per publishing action.
	var progress=smoothstep(.0,1.,1.-flow)
	ticket.position.y=basis_y+11.*sin(progress*TAU*13.)
	if state=="printing":
		for i in newsprint.size():
			if is_instance_valid(newsprint[i]):newsprint[i].position.y=-191.+(progress-i)*608.

func open():
	world=g.theatre
	world.enter("druck",self)
	read_issue(int(profile.index))

func read_issue(i):
	profile.index=posmod(i,data.size())
	var key=str(profile.index)
	row=data[profile.index]
	if not profile.issues.has(key):profile.issues[key]={"fixed":[],"false_alarms":[],"slips":0,"help":[],"published":false}
	draft=profile.issues[key]
	for group in ["fixed","false_alarms","help"]:
		for j in draft[group].size():draft[group][j]=int(draft[group][j])
	draft.slips=int(draft.slips)
	state="done" if draft.published else "read"
	tokens=Array(row[2].split(" "))
	targets=[]
	for j in tokens.size():
		if tokens[j].begins_with("*"):
			tokens[j]=tokens[j].trim_prefix("*")
			targets.append(j)
	for n in draft.fixed:tokens[targets[int(n)]]=row[3][int(n)][0]
	g.sparkle=0.
	selected=-1
	cursor=-1
	tip=""
	reply=""
	nav_visible=false
	ejection=0.
	g.save_game()
	display()

func display():
	g.page("run")
	buttons.clear()
	newsprint.clear()
	world.tick(.0)
	g.btn("‹   "+g.nav_title(g.mode_origin),36,35,212,61,g.go.bind(g.mode_origin),"dark",22,null,"back")
	var title=g.box(266,35,596,61,g.INK,g.CLEAR,0)
	g.txt("DRUCKSCHLUSS",19,0,322,59,39,g.PAPER,"race",title)
	g.txt("DEUTSCH",345,1,222,58,22,g.RED,"strong",title,2)
	var tally=g.box(1123,35,432,61,g.INK,g.CLEAR,0)
	g.txt("AUSGABEN   %02d / %02d"%[profile.best.size(),data.size()],15,0,400,60,24,g.PAPER,"strong",tally,1)
	if state=="read":
		g.timing.mount(draft,"issue","de",105,Rect2(877,35,231,61),row[0],str(profile.index))
	elif state=="done" and draft.has("clocks"):
		var score=g.box(877,35,231,61,g.INK,g.CLEAR,0)
		g.txt(g.timing.split(draft.clocks.issue),4,0,223,60,25,g.PAPER,"title",score,1)
	if state!="printing":proof()
	if state=="done":edition()
	elif state=="printing":
		var window=g.box(156,191,790,595,g.CLEAR,g.CLEAR,0)
		window.clip_contents=true
		for i in 2:
			var page=g.box(-156,-191-i*608,1050,900,g.CLEAR,g.CLEAR,0,window)
			newsprint.append(page)
			proof(page)
			g.box(175,781,754,2,Color("c7c3b9"),g.CLEAR,0,page)
		var plate=g.box(1053,285,500,304,g.INK,g.CLEAR,0)
		g.txt("IM DRUCK",23,37,455,119,71,g.SUN,"race",plate,1)
		g.txt(row[0],26,179,446,71,29,g.PAPER,"strong",plate,1)
	else:editor()

func proof(parent=null):
	var ink=Color("141723")
	var light=Color("9b9b93")
	g.txt("WIEN KOMPAKT",188,198,508,53,43,ink,"race",parent)
	g.txt("AUSGABE  %02d"%(int(profile.index)+1),677,202,233,46,19,ink,"strong",parent,2)
	g.box(188,260,725,4,ink,g.CLEAR,0,parent)
	g.txt(row[0],186,272,731,79,49,ink,"title",parent)
	var x=185.
	var y=370.
	var size=32
	var h=57
	var max_line=0
	for j in tokens.size():
		var word=tokens[j]
		var width=ceilf(g.face.body.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)+10.
		if x+width>923.:
			x=185.
			y+=h
		var b=g.btn("",x,y,width,h-4,select_word.bind(j),"blank",21,parent,"word"+str(j))
		var slot=targets.find(j)
		var repaired=slot!=-1 and slot in draft.fixed
		var active=selected!=-1 and targets[selected]==j
		var suggested=slot!=-1 and slot in draft.help and not repaired
		var bg=Color("c8edbf") if repaired else (Color("ffd3ad") if active or suggested else g.CLEAR)
		var mark=g.box(0,0,width,h-5,bg,g.CLEAR,0,b)
		var line=g.box(2,h-7,width-4,3,g.ORANGE,g.CLEAR,0,b)
		line.visible=j==cursor and nav_visible
		var label=g.txt(word,5,-1,width,52,size,ink,"body",b)
		label.autowrap_mode=TextServer.AUTOWRAP_OFF
		label.size.x=width
		if j in draft.false_alarms and not repaired:label.modulate=Color(.65,.78,.85,.67)
		if state=="read":
			b.mouse_entered.connect(func():line.show())
			b.mouse_exited.connect(func():line.visible=j==cursor and nav_visible)
		else:
			b.mouse_filter=Control.MOUSE_FILTER_IGNORE
			b.focus_mode=Control.FOCUS_NONE
		buttons.append([b,line,mark])
		x+=width
		max_line=y+h
	line_count=max_line
	if max_line<=592:
		var photo=g.image_at(["funk","druck","handel","flug"][int(profile.index)%4],189,max_line+17,724,665-max_line,parent)
		photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var tint=ShaderMaterial.new()
		tint.shader=preload("res://arcade/druckbild.gdshader")
		photo.material=tint
		g.box(189,678,106,7,g.ORANGE,g.CLEAR,0,parent)
	g.box(189,704,724,2,light,g.CLEAR,0,parent)
	g.txt("REDAKTION    /    DONAUKANAL",190,713,502,47,19,ink,"strong",parent)
	g.txt("KORRIGIERT   %d / 3"%draft.fixed.size(),635,713,278,47,19,ink,"strong",parent,2)

func editor():
	var p=g.box(1053,136,502,711,Color("141722fa"),g.CLEAR,1)
	g.box(0,0,502,6,g.ORANGE,g.CLEAR,0,p)
	g.tag("Auftrag    /    Fakten & Sprache",26,23,452,p,g.RED)
	g.txt(row[1],26,60,452,136,24,g.PAPER,"strong",p)
	g.line(26,214,449,p)
	if selected!=-1:
		Trace.begin(g,"press/%d/%d"%[int(profile.index),selected])
		var options=row[3][selected]
		g.txt("Ersetze „"+tokens[targets[selected]]+"“",24,231,453,67,30,g.PAPER,"title",p)
		for j in 3:
			var t=options[int(order[j])]
			g.btn(g.bindings.pick(j)+"     "+t,27,306+j*71,446,61,correct.bind(j),"ghost",23,p,"choice"+str(j))
		g.txt(reply if reply!="" else "Auswahl    /    "+g.bindings.labels(1),25,519,446,77,21,tone if reply!="" else g.MUTED,"body",p)
		g.btn("Andere Stelle wählen",27,620,446,61,cancel,"dark",22,p,"cancel")
		return
	var fixed=draft.fixed.size()
	var header="FINDE DREI FEHLER" if fixed==0 else ("DRUCKBEREIT" if fixed==3 else "%d / 3 KORRIGIERT"%fixed)
	g.txt(header,24,232,452,76,45,g.SUN if fixed==3 else g.PAPER,"race",p)
	var hint=reply
	if hint=="":hint="Markiere im Artikel ein falsches Wort oder Satzzeichen mit den Pfeiltasten und Enter. Wähle dann eine Korrektur."
	g.txt(hint,27,315,446,137,23,tone if reply!="" else g.MUTED,"body",p)
	if fixed<3:
		g.btn("Hinweis holen    /    H",27,478,446,63,help,"ghost",22,p,"tip")
	else:g.btn("Ausgabe drucken    /    Enter",27,476,446,68,publish,"gold",23,p,"publish")
	g.txt("←  →   Wort wählen     /     Enter   prüfen",27,556,450,43,19,g.MUTED,"body",p,1)
	g.btn("‹   Zurück",26,620,170,61,read_issue.bind(int(profile.index)-1),"ghost",20,p,"prev")
	g.btn("Andere Ausgabe   ›",208,620,265,61,read_issue.bind(int(profile.index)+1),"ghost",20,p,"next")

func select_word(index):
	if state!="read":return
	cursor=index
	var slot=targets.find(index)
	nav_visible=true
	selected=-1
	if slot==-1:
		if not index in draft.false_alarms:draft.false_alarms.append(index)
		reply="„"+tokens[index]+"“ passt hier. Vergleiche die übrigen Wörter mit dem Auftrag."
		tone=g.RED
		g.play("think",-5.)
	elif slot in draft.fixed:
		reply=row[3][slot][3]
		tone=g.GREEN
	else:
		selected=slot
		order=[0,1,2]
		order.shuffle()
		reply=""
	g.save_game()
	display()

func correct(index):
	if selected<0 or state!="read":return
	var actual=int(order[index])
	Trace.mark(g,"press/%d/%d"%[int(profile.index),selected],actual==0,null,selected in draft.help,{"choice":actual})
	if actual!=0:
		draft.slips=int(draft.slips)+1
		tone=g.RED
		reply="Das passt noch nicht. Lies den Auftrag noch einmal."
		g.play("think",-3.)
	else:
		var fix=row[3][selected]
		tokens[targets[selected]]=fix[0]
		draft.fixed.append(selected)
		reply=fix[3]
		tone=g.GREEN
		nav_visible=false
		selected=-1
		g.play("stamp")
		g.play("good",-5.)
	g.save_game()
	display()

func cancel():
	selected=-1
	reply=""
	display()

func help():
	if selected!=-1 or state!="read" or draft.fixed.size()==3:return
	for i in 3:
		if i in draft.fixed:continue
		if not i in draft.help:draft.help.append(i)
		cursor=targets[i]
		nav_visible=true
		reply="Die orange markierte Stelle passt noch nicht zum Auftrag. Prüfe „"+tokens[cursor]+"“."
		tone=g.SUN
		break
	g.save_game()
	display()

func points():
	return maxi(0,300-25*draft.false_alarms.size()-30*int(draft.slips)-35*draft.help.size())

func publish():
	if state!="read" or draft.fixed.size()!=3 or draft.published:return
	g.timing.finish("hit" if points()==300 else ("miss" if draft.slips or not draft.false_alarms.is_empty() else "help"))
	draft.published=true
	profile.sent=int(profile.sent)+1
	var id=str(int(profile.index))
	profile.best[id]=maxi(int(profile.best.get(id,0)),points())
	state="printing"
	ejection=.79
	g.save_game()
	g.play("press",0.)
	g.play("gate",-7.)
	display()
	if not g.moving:tick(1.)

func edition():
	var p=g.box(1053,136,502,711,Color("141722fa"),g.CLEAR,1)
	g.tag("Ausgabe   %02d    /    veröffentlicht"%(int(profile.index)+1),27,21,446,p,g.GREEN)
	g.txt("IM UMLAUF",23,65,461,99,62,g.SUN,"race",p)
	g.txt("%d / 300 PKT"%points(),26,170,450,71,41,g.PAPER,"title",p)
	g.txt("3 Stellen korrigiert   ·   "+str(draft.false_alarms.size())+" Fehlalarme   ·   "+str(int(draft.slips))+" Fehlversuche   ·   "+str(draft.help.size())+" Tipps",28,255,449,95,22,g.MUTED,"body",p)
	g.line(28,364,444,p)
	g.txt("Vergleiche die markierten Änderungen im fertigen Text mit dem Auftrag.",26,382,451,94,23,g.PAPER,"body",p)
	g.btn("Nächste Ausgabe   ›",27,496,446,74,advance,"gold",23,p,"next")
	g.btn("Noch einmal",26,600,446,66,replay,"ghost",22,p,"again")

func advance():
	for i in range(1,data.size()+1):
		var next=posmod(int(profile.index)+i,data.size())
		if not profile.best.has(str(next)):
			read_issue(next)
			return
	read_issue(int(profile.index)+1)

func replay():
	profile.issues.erase(str(int(profile.index)))
	read_issue(int(profile.index))

func tick(dt):
	if state=="printing":
		ejection=maxf(0.,ejection-dt)
		if ejection<=0.:
			state="done"
			display()
			if g.moving:g.sparkle=1.65

func handle(code):
	var enter=code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if code==KEY_ESCAPE:
		if selected>=0:cancel()
		else:g.go(g.mode_origin)
		return true
	if state=="printing":return true
	if state=="done":
		if enter:advance()
		else:return false
	elif selected>=0:
		if code in g.PICK:correct(g.PICK.find(code))
		else:return false
	elif code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		if cursor>=0:buttons[cursor][1].hide()
		var direction=-1 if code in [KEY_LEFT,KEY_A] else 1
		cursor=posmod(cursor+direction,tokens.size()) if cursor>=0 else 0
		nav_visible=true
		buttons[cursor][1].show()
		g.play("hoover",-7.)
	elif enter:
		if draft.fixed.size()==3:publish()
		elif cursor>=0:select_word(cursor)
		else:return false
	elif code==KEY_H:help()
	else:return false
	return true
