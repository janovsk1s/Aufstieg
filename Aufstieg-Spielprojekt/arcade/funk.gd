extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Each call contains two branching exchanges followed by one utterance
## the player reconstructs. The caller responds specifically to each choice.
## The text is always available, even without an English voice on the system.
const Geo=preload("res://sprint/parts.gd")
const Rig=preload("res://arcade/buehne.gd")
var g
var world
var data=[]
var profile
var call
var row
var voices=[]
var paused=false
var needle
var signal_bars=[]
var pulse=.0
var note=""
var reveal_text=true
var compose=false
var compose_labels=[]
var compare_button
var reply_buttons=[]
var instruction
var compose_button
var dial

func setup(game):
	g=game
	data=JSON.parse_string(FileAccess.get_file_as_string("res://arcade/dialoge.json"))
	if not g.s.has("funk"):g.s.funk={"index":0,"calls":{},"best":{},"auto_voice":false,"listen_first":false}
	profile=g.s.funk
	profile.merge({"speak_first":false})
	if DisplayServer.get_name()!="headless":voices=DisplayServer.tts_get_voices_for_language("en")

func build(b):
	world=b
	b.backdrop_mat.albedo_color=Color(.81,.8,.86)
	b.env.ambient_light_color=Color("acc9ff")
	b.sunlight.rotation_degrees=Vector3(-36.,-21.,0.)
	b.sunlight.light_color=Color("d9faff")
	var anchor=b.fixture(320.,483.,4.)
	var v:=Geo.new()
	var led:=Geo.new()
	v.plate(Vector3(0,0,-38),Vector3(496,712,67),43,Rig.INK)
	v.plate(Vector3(0,0,-22),Vector3(473,685,51),31,Rig.SHELL)
	v.plate(Vector3(0,81,1),Vector3(427,486,23),19,Rig.INK)
	v.plate(Vector3(0,-242,0),Vector3(420,151,23),15,Rig.BLUE)
	for side in [-1,1]:
		for edge in [-1,1]:
			v.screw(Vector3(side*218.,edge*317.,4.),7.)
			v.screw(Vector3(side*193.,-241.+edge*57.,11.8),6.)
		v.rod(Vector3(side*247,-13,-31),Vector3(side*247,270,-31),20,Rig.INK,12)
		v.rod(Vector3(side*247,48,-31),Vector3(side*247,222,-31),21,Rig.ORANGE,12)
		v.rod(Vector3(side*159,337,-51),Vector3(side*161,432,-51),10,Rig.INK,10,6)
		for j in 9:
			v.box(Vector3(side*223.,-93.+j*44.,6.),Vector3(9.,19.,8.),Rig.GUNMETAL)
	v.grille(Vector3(-86.,-242.,15.),169.,71.,7)
	var meter:=Vector3(50.,-233.,17.)
	v.rod(meter,meter+Vector3.BACK*14.,30.,Rig.INK,24)
	led.hoop(meter+Vector3.BACK*15.,Vector3.RIGHT,Vector3.UP,26.,2.8,4.,Rig.CYAN,22)
	needle=Node3D.new()
	anchor.add_child(needle)
	needle.position=meter+Vector3.BACK*19.
	var small:=Geo.new()
	small.box(Vector3.UP*10.,Vector3(3.,21.,5.),Rig.SHELL)
	small.deploy(needle,b.neon,false)
	var pos:=Vector3(134.,-232.,16.)
	v.rod(pos,pos+Vector3.BACK*22.,44.,Rig.INK,24)
	for j in 21:
		var b0:=Basis(Vector3.BACK,PI*(j-10)*.071)
		v.box(pos+b0.y*51.,Vector3(1.85,8. if j%5==0 else 4.,3.),Rig.SHELL,b0)
	dial=Node3D.new()
	anchor.add_child(dial)
	dial.position=pos+Vector3.BACK*24.
	var knob:=Geo.new()
	knob.rod(Vector3.ZERO,Vector3.BACK*17.,36.,Rig.GUNMETAL,22)
	knob.rod(Vector3.BACK*17.,Vector3.BACK*23.,32.,Rig.ORANGE,22)
	for j in 16:
		var rot:=Basis(Vector3.BACK,TAU*j/16.)
		knob.box(rot.y*34.,Vector3(3.,4.,21.),Rig.INK,rot)
	knob.box(Vector3(0,19,24),Vector3(4.,22.,3.),Rig.SHELL)
	knob.deploy(dial,b.solid)
	signal_bars.clear()
	var peak:=Geo.new()
	peak.box(Vector3.ZERO,Vector3(6.,1.,3.),Rig.CYAN)
	var mesh=peak.mesh(b.neon)
	for j in 36:
		var bar:=MeshInstance3D.new()
		bar.mesh=mesh
		anchor.add_child(bar)
		bar.position=Vector3(-175.+j*10.,-94.,14.)
		signal_bars.append(bar)
	v.deploy(anchor,b.solid)
	led.deploy(anchor,b.neon,false)
	b.text3d(anchor,"FM",Vector3(-40,-194,17),18,Rig.SHELL)

func animate_scene(b,dt):
	pulse=maxf(0.,pulse-dt)
	var speak=g.tts_id!="" and DisplayServer.tts_is_speaking()
	var level=1. if speak or pulse>.02 else .19
	if not g.moving:level=.27
	var t=b.anim*12.
	for j in signal_bars.size():
		var a=absf(sin(.5*t+.8*j)+sin(t+j*.31)+.63*cos(t*1.6-j*.13))
		signal_bars[j].scale.y=6.+29.*a*level
	dial.rotation.z=(int(profile.index)%12-6)*-.44
	needle.rotation.z=-level*absf(sin(t*.6))*1.93+.83

func open():
	world=g.theatre
	world.enter("funk",self)
	load_call(int(profile.index),true)

func shuffle():
	var a=[0,1,2]
	a.shuffle()
	call.order=a
	call.tried=[]
	call.follow=""

func load_call(n,play_voice=false):
	if not profile.auto_voice or not voice_available():g.play("radio",-3.)
	profile.index=posmod(n,data.size())
	row=data[profile.index]
	var id=str(profile.index)
	if not profile.calls.has(id):
		call={"turn":0,"tried":[],"turns":[],"errors":0,"parts":[],"built":[],"follow":"","hint":false}
		profile.calls[id]=call
		shuffle()
	else:call=profile.calls[id]
	for key in ["order","built","tried","parts"]:
		for i in call[key].size():call[key][i]=int(call[key][i])
	call.turn=int(call.turn)
	g.save_game()
	refresh(play_voice)

func inbound():
	return row[4][0][2*int(call.turn)] if call.turn<3 else row[8]

func voice():
	return voices[int(profile.index)%voices.size()] if not voices.is_empty() else ""

func voice_available():
	return g.sound and not voices.is_empty()

func silence():
	if g.tts_id!="":
		DisplayServer.tts_stop()
		g.tts_id=""

func say(words,interrupt=false):
	if not voice_available() or g.auto:return
	if not interrupt and DisplayServer.tts_is_speaking():
		silence()
		return
	g.tts_id=voice()
	DisplayServer.tts_speak(words,g.tts_id,93,1.0,.95,0,true)
	pulse=1.6

func voice_mode():
	if not voice_available():return
	profile.auto_voice=not profile.auto_voice
	if not profile.auto_voice:profile.listen_first=false
	g.save_game()
	refresh(profile.auto_voice)

func transcript():
	reveal_text=not reveal_text
	profile.listen_first=not reveal_text
	if profile.listen_first:profile.auto_voice=true
	g.save_game()
	display()
	if not reveal_text:say(inbound(),true)

func toggle_compose():
	profile.speak_first=not profile.speak_first
	compose=profile.speak_first
	g.delay_save()
	paint_choices()

func show_options():
	compose=false
	paint_choices()

# Both states keep their controls. Only the visible buttons belong to
# the keyboard map, so free recall never exposes the hidden alternatives.
func paint_choices():
	if not is_instance_valid(compose_button) or not is_instance_valid(compare_button):return
	instruction.text="Antworte zuerst laut. Du entscheidest, wann du vergleichst." if compose else "Antwort wählen    /    "+g.bindings.labels(1)
	g.button_state(compose_button,"teal" if profile.speak_first else "ghost")
	compose_button.get_child(0).text="Erst frei sprechen   ·   "+("Ein" if profile.speak_first else "Aus")
	for label in compose_labels:label.visible=compose
	var move_focus=compare_button.has_focus() and not compose
	compare_button.visible=compose
	if compose:g.hooks.compare=compare_button
	else:g.hooks.erase("compare")
	for i in reply_buttons.size():
		var b=reply_buttons[i]
		var key="reply"+str(i)
		move_focus=move_focus or (compose and b.has_focus())
		b.visible=not compose
		if compose:g.hooks.erase(key)
		else:g.hooks[key]=b
	if move_focus:g.keys.select(compare_button if compose else reply_buttons[0])

func refresh(play_voice=false):
	silence()
	compose=profile.speak_first and call.turn<2 and call.follow==""
	reveal_text=not voice_available() or not profile.listen_first or call.turn==3 or call.follow!=""
	note=""
	pulse=2.1
	display()
	if play_voice and profile.auto_voice and voice_available():
		say(inbound() if call.follow=="" else call.follow,true)

func call_id():
	return "call/%d/%d"%[int(profile.index),int(call.turn)]

func display():
	if call and int(call.turn)<3:Trace.begin(g,call_id())
	g.page("run")
	world.tick(.0)
	g.btn("‹   "+g.nav_title(g.mode_origin),39,34,214,65,g.go.bind(g.mode_origin),"dark",22,null,"back")
	var title=g.box(270,34,573,65,g.INK,g.CLEAR,0)
	g.txt("FUNKVERKEHR",18,0,350,62,41,g.PAPER,"race",title)
	g.txt("ENGLISCH",342,1,206,60,21,g.ACC.en,"strong",title,2)
	var count=g.box(1103,34,442,65,g.INK,g.CLEAR,0)
	g.txt("GESPRÄCHE   %02d / %02d"%[profile.best.size(),data.size()],15,0,412,62,25,g.PAPER,"strong",count,1)
	if call.turn<3:
		g.timing.mount(call,"turn"+str(call.turn),"en",50 if call.turn==2 else 35,Rect2(859,34,228,65),row[0]+"   /   "+str(call.turn+1),str(profile.index))
	else:
		var times=g.box(859,34,228,65,g.INK,g.CLEAR,0)
		var total=0.
		for v in call.get("clocks",{}).values():total+=v.seconds
		g.txt(g.timing.clock(total)+" aktiv" if total>0. else "Erledigt",4,0,220,63,26,g.PAPER,"title",times,1)
	var frame=g.box(120,182,390,286,g.INK,g.CLEAR,0)
	frame.clip_contents=true
	var photo=g.image_at(row[2],0,-60 if row[2]!="en" else -55,390,585,frame)
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var band=g.box(120,412,390,56,Color("11141df5"),g.CLEAR,0)
	g.txt(row[1].to_upper(),13,0,175,54,33,g.PAPER,"race",band)
	g.txt("KANAL   %02d"%(int(profile.index)+1),179,0,193,52,20,g.ACC.en,"strong",band,2)
	var sound=voice_available()
	g.btn("Anhören   /   R" if sound else ("Ton aus" if not g.sound else "Keine EN-Stimme"),127,481,184,55,say.bind(inbound()),"gold" if sound else "off",20,null,"speak")
	g.btn(("Auto   ·   "+("Ein" if profile.auto_voice else "Aus")) if sound else "Text aktiv",323,481,182,55,voice_mode,"ghost" if sound else "off",20,null,"voice")
	g.btn("‹",127,641,84,53,load_call.bind(int(profile.index)-1,true),"dark",28,null,"previous")
	g.btn("Anderer Anruf   ›",221,641,285,53,load_call.bind(int(profile.index)+1,true),"ghost",20,null,"other")
	var p=g.box(620,130,925,712,Color("11141df9"),g.CLEAR,0)
	g.box(0,0,925,6,g.ACC.en,g.CLEAR,0,p)
	g.tag(row[0]+"     /     "+("Erledigt" if call.turn==3 else "Schritt %d von 3"%(int(call.turn)+1)),33,26,833,p,g.ACC.en)
	if call.turn==3:
		summary(p)
		return
	g.txt(row[3],33,71,845,63,29,g.PAPER,"strong",p)
	if voice_available():
		g.btn("Text ausblenden" if reveal_text else "Text zeigen",666,23,224,45,transcript,"ghost",18,p,"script")
	var message=inbound() if reveal_text else "Hör zu. Mit R kannst du den Funkspruch wiederholen."
	var block=g.box(33,150,857,149,Color("202e40"),g.CLEAR,1,p)
	g.txt(message,19,10,817,126,27,g.PAPER,"body",block)
	if call.turn<2:replies(p)
	else:assembly(p)

func replies(p):
	compose_labels=[]
	reply_buttons=[]
	compose_button=null
	compare_button=null
	if call.follow!="":
		g.txt(row[1]+"   /   "+call.follow,34,308,857,86,22,g.RED,"strong",p)
	else:
		instruction=g.txt("Antworte zuerst laut. Du entscheidest, wann du vergleichst." if compose else "Antwort wählen    /    "+g.bindings.labels(1),34,309,545,82,21,g.MUTED,"body",p)
		compose_button=g.btn("Erst frei sprechen   ·   "+("Ein" if profile.speak_first else "Aus"),594,323,295,58,toggle_compose,"teal" if profile.speak_first else "ghost",20,p,"compose")
		compose_labels.append(g.txt("DU BIST DRAN",32,400,850,91,65,g.ACC.en,"race",p))
		compose_labels.append(g.txt("Formuliere deine eigene Antwort auf Englisch. Du brauchst kein Mikrofon. Es wird nichts aufgenommen.",36,491,839,97,24,g.PAPER,"body",p))
		compare_button=g.btn("Antworten vergleichen    /    Leertaste    ›",34,607,856,71,show_options,"gold",24,p,"compare")
	for i in 3:
		var variant=int(call.order[i])
		var text=row[4][variant][(1 if variant==0 else 0)+2*int(call.turn)]
		var disabled=variant in call.tried
		var b=g.btn("",33,404+i*92,857,79,reply.bind(i),"off" if disabled else "ghost",24,p,"reply"+str(i))
		var cap=g.box(13,14,54,49,g.BORDER if disabled else g.ACC.en,g.CLEAR,0,b)
		g.txt(g.bindings.pick(i),0,-1,54,48,27,g.INK,"title",cap,1)
		g.txt(text,85,5,754,68,24,g.MUTED if disabled else g.PAPER,"strong",b)
		reply_buttons.append(b)
	if call.follow=="":paint_choices()

func reply(index):
	if call.turn>=2 or compose:return
	var value=int(call.order[index])
	if value in call.tried:return
	Trace.mark(g,call_id(),value==0,null,not call.tried.is_empty(),{"first":call.tried.is_empty(),"choice":value})
	if value==0:
		g.timing.finish("hit" if call.tried.is_empty() else "miss")
		call.turns.append(call.tried.size()==0)
		call.turn+=1
		shuffle()
		g.play("good",-2.)
		if call.turn==2:
			call.parts=[0,1,2,3,4]
			call.parts.shuffle()
			if call.parts.slice(0,4)==[0,1,2,3]:call.parts.reverse()
	else:
		call.tried.append(value)
		call.errors=int(call.errors)+1
		call.follow=row[4][value][1+call.turn*2]
		g.play("think",-3.)
	g.save_game()
	refresh(true)

func chunk(n):
	return row[5][n] if int(n)<4 else row[6]

func sentence():
	var words=[]
	for i in call.built:words.append(chunk(i))
	return " ".join(words)

func assembly(p):
	var length=call.built.size()
	var instruction="Baue den letzten Funkspruch. Ein Baustein bleibt übrig."
	if note!="":instruction=note
	elif call.hint:instruction="Beginne mit „"+row[5][0]+"“. Achte auf die Wortstellung."
	g.txt(instruction,36,305,858,53,21,g.RED if note!="" else g.ACC.en,"strong",p)
	var text=sentence() if length>0 else g.bindings.labels(1)+"   /   A S      Satzteile in der richtigen Reihenfolge wählen"
	var entry=g.box(35,365,855,86,g.PAPER,g.CLEAR,1,p)
	g.txt(text,14,4,822,77,25,g.INK,"strong",entry)
	for i in 5:
		var k=int(call.parts[i])
		var used=k in call.built
		var x=33+(i%3)*289
		var y=463+int(i/3)*68
		var b=g.btn("",x,y,279,60,add.bind(i),"off" if used or length==4 else "ghost",22,p,"part"+str(i))
		g.txt(g.bindings.pick(i),8,0,33,58,21,g.ACC.en,"strong",b,1)
		g.txt(chunk(k),46,4,225,53,22,g.MUTED if used else g.PAPER,"strong",b)
	g.btn("Zurück   /   ⌫",611,531,279,60,undo,"ghost" if length>0 else "off",20,p,"undo")
	g.btn("Tipp",34,613,175,67,hint,"ghost" if not call.hint else "off",21,p,"hint")
	g.btn("Neu",219,613,156,67,clear_parts,"ghost" if length>0 else "off",21,p,"clear")
	g.btn("Senden   /   Enter",391,613,498,67,transmit,"gold" if length==4 else "off",23,p,"send")

func add(index):
	if call.turn!=2 or call.built.size()>=4:return
	var k=int(call.parts[index])
	if k in call.built:return
	call.built.append(k)
	note=""
	g.play("cell",-9.,1.+.13*call.built.size())
	g.save_game()
	display()

func undo():
	if call.built.is_empty():return
	call.built.pop_back()
	note=""
	g.save_game()
	display()

func clear_parts():
	call.built=[]
	note=""
	g.save_game()
	display()

func hint():
	call.hint=true
	g.save_game()
	display()

func transmit():
	if call.turn!=2 or call.built.size()!=4:return
	Trace.mark(g,call_id(),call.built==[0,1,2,3],null,call.hint,{"first":not call.get("assembly_error",false)})
	if call.built!=[0,1,2,3]:
		call.errors=int(call.errors)+1
		call.hint=true
		call.assembly_error=true
		var idx=0
		while idx<4 and int(call.built[idx])==idx:idx+=1
		note="Prüfe Teil %d. Hier passt „%s“."%[idx+1,row[5][idx]]
		call.built=call.built.slice(0,idx)
		g.play("think",-3.)
		g.save_game()
		display()
		return
	g.timing.finish("miss" if call.get("assembly_error",false) else ("help" if call.hint else "hit"))
	call.turn=3
	call.turns.append(not call.hint)
	var key=str(profile.index)
	profile.best[key]=maxi(int(profile.best.get(key,0)),call.turns.count(true))
	g.save_game()
	g.play("gate")
	if g.moving:g.sparkle=1.65
	refresh(true)

func summary(p):
	g.txt("VERBINDUNG STEHT",31,69,857,78,56,g.SUN,"race",p)
	g.txt(row[1]+"    /    "+row[8],37,158,845,89,27,g.PAPER,"strong",p)
	g.line(33,259,855,p)
	g.tag("Dein Funkspruch",35,275,833,p,g.ACC.en)
	g.txt(sentence(),34,312,858,85,30,g.PAPER,"strong",p)
	g.txt(row[7],34,402,852,108,24,g.MUTED,"body",p)
	g.txt("%d / 3 direkt gelöst    ·    %d Korrekturen"%[call.turns.count(true),int(call.errors)],37,529,839,56,23,g.GREEN,"strong",p)
	g.btn("Wiederholen",34,611,349,67,again,"ghost",22,p,"again")
	g.btn("Nächster Anruf   ›",399,611,490,67,next_call,"gold",24,p,"next")

func again():
	profile.calls.erase(str(profile.index))
	load_call(int(profile.index),true)

func next_call():
	for i in range(1,data.size()+1):
		var n=posmod(int(profile.index)+i,data.size())
		if not profile.best.has(str(n)):
			load_call(n,true)
			return
	load_call(int(profile.index)+1,true)

func tick(_dt):
	pass

func handle(code):
	if code==KEY_ESCAPE:g.go(g.mode_origin)
	elif code==KEY_R:say(inbound())
	elif code==KEY_T and voice_available() and call.turn!=3:transcript()
	elif code==KEY_F and call.turn<2 and call.follow=="":toggle_compose()
	elif compose and code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:show_options()
	elif call.turn==3 and code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:next_call()
	elif call.turn==2 and code in [KEY_ENTER,KEY_KP_ENTER]:transmit()
	elif call.turn==2 and code==KEY_BACKSPACE:undo()
	elif call.turn==2 and code==KEY_H:hint()
	else:
		var index=g.FRAGMENTS.find(code) if call.turn==2 else g.PICK.find(code)
		if index<0 or call.turn==3:return false
		if call.turn==2:add(index)
		elif index<=2:reply(index)
	return true
