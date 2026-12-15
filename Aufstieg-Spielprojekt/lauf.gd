extends "res://zentrale.gd"

const ENGINE=preload("res://sprint/laufwerk.gd")
const WALL=GAMEPLAY.WALL
const RAMP=GAMEPLAY.RAMP
const LOW=GAMEPLAY.LOW
const HIGH=GAMEPLAY.HIGH
const SHADE=Color("11141df5")
var dash_ui={}
var hud_fx
var launch_debounce=0.

func prepare_city():
	if not is_instance_valid(city):
		city=TOWN.new()
		city.language=lang
		city.name="Wien2091"
		add_child(city)
		for i in 6:city.build_block(i)
	city.landscape.select(city,region_index())
	city.season.select(city,season_index())
	city.visible=true
	city.cam.environment=city.env
	city.cam.current=true

func start_sprint(long_run:=false):
	prepare_city()
	# The overhead lane signs are cached across language and binding changes.
	for lane in 3:
		var legend=bindings.pick(lane)
		for row in city.gates:
			if row[lane][1].text!=legend:city.write_sign(row[lane][1],legend)
	screen="sprint"
	runner=ENGINE.new()
	runner.language=lang
	runner.create(self,city,long_run)
	update_music(true)
	launch_debounce=.12
	sprint_hud()

func end_sprint():
	if screen=="chase":
		flux.end()
		return
	runner.snapshot()
	if runner.continuous:
		memory.next_block(runner.lap)
		start_sprint(true)
		launch_debounce=0.
		runner.shout(loc("RUNDE  %02d")%(runner.lap.blocks+1),SUN,1.3)
		return
	memory.finish_run(runner.lap)
	save_game()
	go("results")

func _process(delta):
	super(delta)
	if screen=="flux":flux.tick(delta)
	if screen not in ["sprint","chase"] or not runner:return
	launch_debounce=maxf(.0,launch_debounce-delta)
	if runner.paused:return
	if launch_debounce<=0.:runner.run_frame(minf(.16,delta))
	if screen in ["sprint","chase"]:update_hud()

func sprint_hud():
	page("run")
	dash_ui={}
	hud_fx=Control.new()
	hud_fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(hud_fx,0,0,1600,900)
	hud_fx.draw.connect(draw_speed.bind(hud_fx))
	if screen=="chase":
		flux.race_hud()
		return
	if runner.paused:
		pause_view()
		return
	match runner.phase:
		"ready":ready_view()
		"run","launch","finish":drive_view()
		"think":question_view()
		"choice":choice_gate_view()
		"feedback":review_gate_view()
	var b=btn("",1503,31,61,57,pause_sprint,"dark",24,null,"pause_run")
	glyph("cog" if runner.phase in ["think","choice"] else "pause",18,16,25,25,PAPER,b)
	b.tooltip_text=loc("Pause und Einstellungen   /   Esc")
	update_hud()

func draw_speed(n):
	if not is_instance_valid(n) or not moving or runner.paused:return
	var pace=runner.speed
	var screen_center=Vector2(800.,402.)
	var dash=runner.dash_trail
	if screen=="chase":dash=maxf(dash,.35*smoothstep(27.,48.,pace))
	if pace>13.:
		var quantity=int(17+dash*39.)
		var gain=clampf((pace-13.)/17.,0.,1.)
		for i in quantity:
			var u=fposmod(i*.3162-runner.timer*(1.9+.3*(i%4)),1.)
			var a=i*2.400162
			var axis=Vector2(cos(a)*972.,sin(a)*580.)
			var pos=screen_center+axis*(.61+u*.44+.15*(1.-dash))
			var col=Color(GOLD if dash>.6 and i%3==0 else PAPER,.47*gain*(1.-u))
			n.draw_line(pos,pos+axis*(.045+dash*.154),col,1.3+(i%3)*.65,true)
	if runner.damage>0.:
		for side in [0,1]:
			for i in 7:
				var p=0 if side==0 else 1600
				n.draw_line(Vector2(p,0),Vector2(p,900),Color(ORANGE,runner.damage*.14),35.+i*26.)
	if runner.phase=="finish":
		n.draw_rect(Rect2(0,0,1600,900),Color(PAPER,smoothstep(.35,1.08,runner.elapsed)))
	elif runner.flash>.2:
		n.draw_rect(Rect2(0,0,1600,900),Color(GOLD,(runner.flash-.2)*.24))

func fragments(bad):
	if not moving or auto or not is_instance_valid(stage):return
	var burst=Control.new()
	burst.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(burst,0,0,1600,900)
	var count=45 if bad else 64
	for j in count:
		var a=Vector2.from_angle(2.401*j+runner.timer)
		var from=Vector2(800,431)+a*randf_range(85.,377.)
		var col=[ORANGE,INK,PAPER][j%3] if bad else [GOLD,BLUE,ORANGE,PAPER][j%4]
		var piece=box(from.x,from.y,randf_range(5.,14.),randf_range(11.,36.),col,CLEAR,0,burst)
		piece.rotation=randf_range(0.,TAU)
		var tw=piece.create_tween().set_parallel()
		tw.tween_property(piece,"position",from+a*randf_range(352.,961.)+Vector2(0,123.),.56).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(piece,"rotation",piece.rotation+randf_range(-6.,6.),.54)
		tw.tween_property(piece,"modulate:a",0.,.61)
	var tw=burst.create_tween()
	tw.tween_interval(.67)
	tw.tween_callback(burst.queue_free)

func fly_cell(world_point,points):
	if not moving or auto or screen not in ["sprint","chase"] or runner.phase!="run":return
	var pos=Vector2(800,510)
	if not city.cam.is_position_behind(world_point):
		pos=city.cam.unproject_position(world_point)
		pos.x=clampf(pos.x,505.,1095.)
		pos.y=clampf(pos.y,357.,580.)
	var center=Vector2(800,478)
	pos=pos.lerp(center,.73)+Vector2(62,-31)
	var txt_node=txt("+"+str(points),pos.x,pos.y,104,51,37,SUN,"race")
	rim(txt_node,6)
	# These short-lived labels are never part of a static layout audit.
	ui_boxes.pop_back()
	var tw=txt_node.create_tween().set_parallel()
	tw.tween_property(txt_node,"position",pos+Vector2(20,-85),.41).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(txt_node,"modulate:a",.0,.25).set_delay(.16)
	tw.chain().tween_callback(txt_node.queue_free)

func rim(label,width=6):
	label.add_theme_constant_override("outline_size",width)
	label.add_theme_color_override("font_outline_color",Color("11141ddd"))

func ready_view():
	var cap=box(46,45,424,64,INK,CLEAR,0)
	glyph("logo",14,8,47,47,SUN,cap)
	txt((region_name()+"   /   "+loc(Terrain.ROUTES[region_index()][0])).to_upper(),80,0,329,61,31,PAPER,"title",cap)
	box(43,616,1514,241,Color("10131bf9"),CLEAR,1)
	var desc=loc("Du läufst von selbst. Sammle grüne Zellen und wähle an fünf Toren die richtige Antwort.")
	if runner.assist_on:desc=loc("Die Laufhilfe übernimmt die Strecke. Die fünf Entscheidungen gehören dir.")
	txt(loc("LIEFERUNG 01"),76,632,506,75,58,SUN,"race")
	txt(desc,80,719,526,103,23,PAPER,"body")
	var commands=[["A   D",loc("Spur")],[loc("LEER"),loc("Sprung")],["SHIFT","Slide"]]
	if bindings.codes[0]!=bindings.DEFAULTS[0]:
		commands[0][0]=bindings.label(0,0)+"   "+bindings.label(0,1)
		commands[1][0]=bindings.label(0,2)
		commands[2][0]=bindings.label(0,3)
	for i in commands.size():
		var pair=commands[i]
		var b=box(650+i*146,672,123,76,Color("282d37"),BORDER,2)
		txt(pair[0],0,0,123,74,34,PAPER,"title",b,1)
		txt(pair[1],0,83,123,46,22,MUTED,"strong",b,1)
	var start=btn("",1123,664,390,90,runner.launch,"gold",28,null,"launch")
	txt(loc("LOSLAUFEN"),21,0,281,85,46,INK,"race",start)
	glyph("rush",310,21,56,48,INK,start)
	txt(loc("Leertaste oder Klick"),1123,764,390,44,21,PAPER,"strong",null,1)

func drive_view():
	var segment=runner.stage_id if screen=="chase" else mini(5,runner.section)
	var label=runner.info.name if screen=="chase" else Terrain.ROUTES[region_index()][segment]
	var head=box(34,31,341,73,SHADE,CLEAR,0)
	var number=box(0,0,73,73,GOLD,CLEAR,0,head)
	dash_ui.wave=txt("%02d"%(segment+1) if segment<5 or screen=="chase" else loc("Z"),1,-2,67,73,48,INK,"race",number,1)
	txt(loc(label).to_upper(),91,-1,241,70,34,PAPER,"title",head)
	dash_ui.point=txt("",1188,29,281,68,54,PAPER,"race",null,2)
	rim(dash_ui.point,9)
	dash_ui.chain=txt("",1180,88,288,49,32,GOLD,"race",null,2)
	rim(dash_ui.chain,7)
	var progress=box(533,34,535,58,SHADE,CLEAR,1)
	dash_ui.bars=[]
	for i in 5:
		box(15+i*102,12,95,6,Color("626974"),CLEAR,0,progress)
		dash_ui.bars.append(box(15+i*102,12,95,6,SUN,CLEAR,0,progress))
	dash_ui.next=txt("",18,19,498,36,19,PAPER,"strong",progress,1)
	var data=box(37,782,236,80,SHADE,CLEAR,1)
	dash_ui.velocity=txt("",7,-1,120,75,58,PAPER,"race",data,2)
	txt("KM/H",140,14,86,54,24,MUTED,"strong",data)
	box(0,76,236,4,BLUE,CLEAR,0,data)
	var fuel=box(1245,771,319,91,SHADE,CLEAR,0)
	glyph("bolt",13,11,45,46,SUN,fuel)
	dash_ui.boost=txt("",68,4,191,54,30,PAPER,"race",fuel)
	txt(bindings.label(0,4) if bindings.custom else loc("STRG"),220,7,82,47,19,GOLD,"strong",fuel,2)
	dash_ui.pips=[]
	for i in 6:
		dash_ui.pips.append(box(18+i*48,62,43,13,GOLD,CLEAR,0,fuel))
	dash_ui.instruction=box(580,722,440,76,SHADE,CLEAR,0)
	dash_ui.hot=box(8,8,131,60,GOLD,CLEAR,0,dash_ui.instruction)
	dash_ui.hint_key=txt("",0,0,131,58,27,INK,"strong",dash_ui.hot,1)
	dash_ui.hint=txt("",152,1,280,71,34,PAPER,"title",dash_ui.instruction,1)
	dash_ui.window=box(0,74,440,4,GOLD,CLEAR,0,dash_ui.instruction)
	dash_ui.toast=txt("",446,143,708,68,44,SUN,"race",null,1)
	rim(dash_ui.toast,9)
	if runner.racing:
		var race_strip=box(34,116,341,49,SHADE,CLEAR,0)
		box(0,0,9,49,ORANGE,CLEAR,0,race_strip)
		dash_ui.race=txt("",26,1,307,45,24,PAPER,"strong",race_strip)
	if runner.assist_on:
		var auto_box=box(35,178 if runner.racing else 119,189,39,INK,CLEAR,1)
		txt(loc("LAUFHILFE"),0,-2,189,40,19,GREEN,"strong",auto_box,1)

func update_hud():
	if runner.paused or not is_instance_valid(hud_fx):return
	hud_fx.queue_redraw()
	match runner.phase:
		"crash":
			if screen=="chase":flux.update()
		"run","launch","finish":
			if not dash_ui.has("velocity"):return
			dash_ui.velocity.text=str(roundi(runner.speed*3.6))
			dash_ui.point.text="%05d"%runner.score+loc(" PKT")
			dash_ui.chain.text=(loc("KOMBO  ×%d")%runner.combo if runner.combo>=2 else "")
			if screen!="chase":
				dash_ui.next.text=(loc("TOR %02d   /   05      ·      %d M")%[runner.section+1,ceili(runner.gate_d-runner.distance)] if runner.section<5 else loc("ZIEL      ·      %d M")%maxi(0,ceili(GAMEPLAY.FINISH-runner.distance)))
				if runner.continuous:
					var counter=loc("RUNDE %02d    /    ")%(runner.lap.blocks+1)
					if runner.section<5:counter+=loc("TOR %02d")%(runner.lap.blocks*5+runner.section+1)
					else:counter+=loc("WEITER")
					dash_ui.next.text=counter+loc("    /    %d RICHTIG")%runner.lap.solved
				var relative=runner.distance/GAMEPLAY.LENGTH
				for i in 5:
					dash_ui.bars[i].scale.x=clampf(relative-i,.0,1.)
			for j in 6:
				dash_ui.pips[j].self_modulate=Color.WHITE if runner.charge>j else Color(.295,.32,.45)
			dash_ui.boost.text="BOOST" if runner.buff>0. else (loc("BEREIT") if runner.charge>=6 else "%d / 6"%runner.charge)
			if runner.phase=="finish":dash_ui.boost.text=loc("WEITER") if screen=="sprint" and runner.continuous else loc("ZIEL")
			dash_ui.toast.text=runner.message if runner.message_left>0. else ""
			dash_ui.toast.add_theme_color_override("font_color",runner.message_color)
			dash_ui.toast.modulate.a=clampf(runner.message_left*5.,0.,1.)
			if runner.racing and dash_ui.has("race"):
				var gap=runner.fox_m-runner.distance
				dash_ui.race.text=loc("FUCHS   /   %d M VOR DIR")%ceili(gap) if gap>0 else loc("VORSPRUNG   /   %d M")%ceili(-gap)
				dash_ui.race.add_theme_color_override("font_color",PAPER if gap>0 else GOLD)
			if screen=="chase":flux.update()
			else:check_hint()
		"think":
			if dash_ui.has("preview"):
				dash_ui.preview.scale.x=clampf((runner.gate_d-runner.distance-GAMEPLAY.STOP)/(GAMEPLAY.APPROACH-GAMEPLAY.STOP),0.,1.)

func check_hint():
	var info=runner.barrier
	var v=dash_ui.instruction
	v.visible=false
	if runner.phase!="run" or info.is_empty() or not runner.option.signals or runner.assist_on:return
	var delta=info.d-runner.distance
	var x=runner.x
	var kind=info.what
	var aimed=absf(x-info.lane*GAMEPLAY.LANE)<1.55
	var horizon=maxf(32.,runner.speed*1.72)
	if delta>horizon or delta<=1.:return
	if kind==WALL and aimed:return
	if kind!=WALL and info.width==1 and not aimed:return
	if kind==LOW and runner.altitude>.24 or kind==HIGH and runner.duck>.25:return
	if kind==RAMP:return
	var caption={LOW:[loc("LEER"),loc("SPRINGEN")],HIGH:["SHIFT",loc("RUTSCHEN")],WALL:["A" if x>info.lane*GAMEPLAY.LANE else "D",loc("SPUR WECHSELN")]}[kind]
	v.visible=true
	dash_ui.hint_key.text=bindings.cue(caption[0])
	dash_ui.hint.text=caption[1]
	var reach=runner.cue_distance(kind) if screen=="chase" else runner.speed*.68
	var now=kind==WALL or delta<=reach+1.12
	var prepare=runner.early_action!=0 and kind!=WALL
	if now or prepare:
		dash_ui.hot.self_modulate=Color.WHITE
		dash_ui.hint_key.add_theme_color_override("font_color",INK)
		dash_ui.window.scale.x=clampf((delta-1.1)/(horizon if kind==WALL else reach),0.,1.)
		if prepare:dash_ui.hint.text=loc("BEREIT")
		elif kind!=WALL:dash_ui.hint.text=loc("JETZT SPRINGEN") if kind==LOW else loc("JETZT RUTSCHEN")
	else:
		dash_ui.hot.self_modulate=Color(.19,.21,.65)
		dash_ui.hint_key.add_theme_color_override("font_color",PAPER)
		dash_ui.window.scale.x=clampf(1.-(delta-reach-1.12)/maxf(1.,horizon-reach-1.12),0.,1.)
		dash_ui.hint.text=loc("HÜRDE VORAUS") if kind==LOW else loc("BALKEN VORAUS")

func question_header():
	var q=runner.lap.question
	var f=q.id.left(2)
	var head=box(126,21,1348,159,SHADE,CLEAR,0)
	box(0,0,9,159,ACC[f],CLEAR,0,head)
	var order=(loc("TOR %02d")%(runner.lap.blocks*5+runner.section+1)) if runner.continuous else ("%02d  /  05"%(runner.section+1))
	txt(order+"       %s     •     %s"%[subject_name(f).to_upper(),loc(q.cue).to_upper()],29,11,761,39,20,ACC[f],"strong",head)
	txt(memory.display_question(q).text,28,47,1291,97,32,PAPER,"strong",head)
	var label=loc(q.get("split",""))
	if english and label.begins_with("Fuchs war "):label=loc("Fuchs war %.1f m vorn")%label.get_slice(" ",2).replace(",",".").to_float()
	if label!="":txt(label,803,12,261,35,19,MUTED,"strong",head,2)
	var limit=preload("res://sprint/response_budget.gd").seconds(q)
	Journal.begin(self,"gate/"+q.id+"."+str(int(q.variant)))
	timing.mount(q,"gate",f,limit,Rect2(1206,24,259,45),lang.original_cards.get(q.id,cards[q.id]).title,q.id)
	return head

func question_view():
	var h=question_header()
	var q=runner.lap.question
	var number=q.has("number")
	var unit=memory.display_question(q).get("unit","")
	if not runner.instinct and not runner.typing:
		dash_ui.preview=box(9,155,1339,4,ACC[q.id.left(2)],CLEAR,0,h)
		var bar=box(403,717,794,100,SHADE,CLEAR,0)
		dash_ui.tip=txt(loc("Erst selbst lösen"),18,11,755,38,27,GOLD,"strong",bar,1)
		var instruction=loc("Zahl tippen") if unit=="" else loc("Zahl tippen (")+unit+")"
		var tip=(instruction+"    /    " if number else "")+loc("F  Tore verdeckt halten    /    Leertaste  Tore zeigen")
		txt(tip,18,49,755,38,21,PAPER,"strong",bar,1)
		btn("",400,714,800,106,reveal_on_click,"glass",19,null,"reveal")
		return
	if number:
		var b=box(365,403,870,264,SHADE,CLEAR,0)
		txt(loc("DEIN ERGEBNIS"),31,14,542,63,38,PAPER,"race",b)
		txt((loc("Einheit   ")+unit+loc("    /    Nur die Zahl") if unit!="" else loc("Nur die Zahl eingeben")),427,21,407,46,21,MUTED,"body",b,2)
		var v=field(30,93,461,68,loc("Ergebnis"),q.draft,b)
		v.add_theme_font_size_override("font_size",29)
		v.max_length=28
		v.text_changed.connect(func(value):
			if is_instance_valid(v) and v.is_visible_in_tree():typed_gate(value))
		v.caret_column=v.text.length()
		btn(loc("Eingabe prüfen    ›"),508,93,332,68,send_number,"gold",24,b,"send")
		msg=txt(loc("Richtige Zahlen zählen automatisch."),29,174,466,70,20,MUTED,"strong",b)
		btn(loc("Oder Tore zeigen"),508,181,332,54,reveal_on_click,"ghost",21,b,"reveal")
		v.grab_focus()
		dash_ui.field=v
	else:
		var b=box(376,587,848,202,SHADE,CLEAR,0)
		txt(loc("Was würdest du antworten?"),23,13,801,61,34,PAPER,"strong",b,1)
		txt(loc("Formuliere deine Lösung kurz im Kopf oder sprich sie aus."),33,67,781,51,22,MUTED,"body",b,1)
		btn(loc("Tore zeigen     /     Leertaste"),177,124,494,59,reveal_on_click,"gold",22,b,"reveal")

func refresh_think():
	if runner.phase=="think":sprint_hud()

func reveal_on_click():
	if runner.phase=="think":runner.reveal()

func typed_gate(value):
	if screen!="sprint" or not runner or runner.paused or timing.paused or runner.phase!="think":return
	var q=runner.lap.question
	runner.typing=true
	q.draft=value
	timing.watch_number(dash_ui.field,q.has("number") and LEARN.matches_number(value,q.number),accept_gate)
	delay_save()

func accept_gate():
	if screen!="sprint" or not runner or runner.paused or runner.phase!="think":return
	runner.auto_answer=true
	send_number()

func send_number():
	if runner.phase!="think" or not dash_ui.has("field"):return
	var value=dash_ui.field.text.strip_edges()
	if value.is_empty():
		setmsg(loc("Gib eine Zahl ein oder lass dir die Tore zeigen."))
		return
	runner.lap.question.draft=value
	runner.commit_answer(-1,value)

func choice_gate_view():
	question_header()
	var q=memory.display_question(runner.lap.question)
	dash_ui.choices=[]
	for i in 3:
		var b=btn("",249+i*372,388,358,175,choose_gate.bind(i),"blank",25,null,"gate"+str(i))
		var band=box(0,0,358,175,SHADE,PAPER,2,b,0,2)
		var label=txt(q.options[i],17,10,324,153,30,PAPER,"strong",b,1)
		var tab=box(131,177,96,39,INK,CLEAR,1,b)
		var key=txt(bindings.pick(i),0,-2,96,40,25,PAPER,"strong",tab,1)
		dash_ui.choices.append([band,label,tab,key])
		b.mouse_entered.connect(runner.select_lane.bind(i))
		b.focus_entered.connect(runner.select_lane.bind(i))
	update_select()
	var help=box(378,760,844,77,SHADE,CLEAR,0)
	txt(bindings.labels(1)+"    /    "+("Pick or click    ·    Space to confirm" if english else "Wählen oder klicken    ·    Leertaste bestätigt"),15,0,814,74,22,PAPER,"strong",help,1)

func choose_gate(i):
	if runner.phase=="choice":runner.commit_answer(i)

func update_select():
	if not dash_ui.has("choices"):return
	for i in dash_ui.choices.size():
		var pair=dash_ui.choices[i]
		var on=i==runner.selected
		pair[0].add_theme_stylebox_override("panel",style(SUN if on else SHADE,INK if on else PAPER,1,3))
		pair[1].add_theme_color_override("font_color",INK if on else PAPER)
		pair[2].add_theme_stylebox_override("panel",style(INK if on else PAPER,CLEAR,0))
		pair[3].add_theme_color_override("font_color",GOLD if on else INK)

func review_gate_view():
	var q=memory.display_question(runner.lap.question)
	var result=runner.lap.feedback
	var right=result.correct
	var color=GOLD if right and not result.guess else RED
	var b=box(251,187,1098,528,Color("10131cfb"),CLEAR,0)
	box(0,0,1098,7,color,CLEAR,0,b)
	var badge=box(36,36,68,68,color,CLEAR,0,b)
	glyph("check" if right else "cross",12,12,44,44,INK,badge,4.)
	var top_line=loc("GUT GELÖST") if right else loc("FÜR SPÄTER GEMERKT")
	if result.guess:top_line=loc("ZUM ÜBEN VORGEMERKT")
	elif right and result.later:top_line=loc("SPÄTER ERINNERT")
	txt(top_line,124,21,774,86,56,color,"race",b)
	txt(loc("+%d PKT")%int(result.awarded) if right else loc("TOR %02d")%int(runner.section+1),834,26,225,69,34,PAPER,"title",b,2)
	var compare=q.options[int(q.correct)]
	txt(loc("Lösung    /    ")+compare,38,132,1022,74,34,PAPER,"strong",b)
	txt(q.why,40,210,1019,106,27,PAPER,"body",b)
	var note=loc("Nächster Abruf ab ")+nice(dt(result.due))+"." if right else loc("Deine Antwort    /    ")+memory.display_answer(result)
	if result.get("slow",false) and right:note=loc("Richtig. Wir üben das Tempo mit einem anderen Beispiel.")
	if result.guess:note=loc("Das Thema kommt mit einer anderen Aufgabe wieder.")
	if not right and result.get("hint","")!="":note+="    ·    "+memory.display_hint(result)
	txt(note,40,316,1012,72,21,MUTED,"body",b)
	line(38,399,1022,b)
	if result.has("pace"):
		var split=box(589,110,422,56,SHADE,CLEAR,0)
		txt(loc("Aktiv   ")+timing.split(result.pace),2,0,418,54,24,RED if result.pace.extended else PAPER,"strong",split,1)
	if right:
		btn(loc("Geraten   /   G") if not result.guess else loc("Vorgemerkt"),37,426,350,68,runner.guess,"ghost" if not result.guess else "off",22,b,"guess")
	else:txt(loc("Wir üben das mit einem neuen Beispiel."),40,423,452,65,21,RED,"strong",b)
	btn(loc("Weiter    /    Leertaste     ›"),555,426,504,68,runner.advance,"gold",24,b,"next_gate")

func pause_sprint():
	if not runner or runner.paused or runner.closed or runner.phase in ["finish","crash"]:return
	answer_log.hold()
	runner.paused=true
	if screen=="chase" and runner.endless:runner.reaction.pause_cue()
	sprint_music.stream_paused=true
	wind.stream_paused=true
	if wait_save:save_game()
	sprint_hud()

func resume_sprint():
	if not runner or not runner.paused:return
	answer_log.resume()
	runner.paused=false
	sprint_music.stream_paused=false
	wind.stream_paused=false
	launch_debounce=0. if screen=="chase" else .16
	sprint_hud()

func pause_view():
	box(0,0,1600,900,Color("060919aa"),CLEAR,0)
	var p=panel(354,42,892,816)
	txt(loc("PAUSE"),38,20,568,84,66,GOLD,"race",p)
	txt(loc("ESC   /   Weiter"),558,38,290,51,22,MUTED,"strong",p,2)
	txt(bindings.directions(english),39,107,813,52,21,PAPER,"strong",p)
	line(38,172,807,p)
	txt(loc("Tempo"),40,196,217,58,25,PAPER,"strong",p)
	for i in 3:
		btn(loc(LEARN.PACE[i]),310+i*182,192,171,61,pause_setting.bind("pace",i),"gold" if i==runner.option.pace else "ghost",21,p,"pace"+str(i))
	for i in 5:
		var o=[[loc("Laufhilfe"),runner.assist_on,"assist"],[loc("Tore zuerst verdecken"),runner.option.recall,"recall"],[loc("Kamerabewegung"),moving,"motion"],[loc("Musik"),show_music,"music"],[loc("Toneffekte"),sound,"sound"]][i]
		txt(o[0],40,269+i*68,534,58,23,PAPER,"strong",p)
		btn(loc("Ein") if o[1] else loc("Aus"),590,273+i*68,254,52,pause_setting.bind(o[2],not o[1]),"teal" if o[1] else "ghost",22,p,o[2])
	var text=loc("Deine Antworten sind gespeichert. Vom Startmenü geht es am letzten Tor weiter.")
	if runner.phase=="ready" or (runner.section==0 and runner.phase=="run"):text=loc("Vor dem ersten Tor startest du beim Wiedereinstieg am Anfang der Strecke.")
	if runner.continuous:text=loc("Dauerlauf    /    %d Tore    /    ")%runner.lap.n+Practice.percent(runner.lap)+loc(" richtig    /    Ø ")+Practice.speed(runner.lap,english)+loc(" pro Treffer")
	txt(text,39,611,803,75,21,MUTED,"body",p)
	btn(loc("Speichern & zum Dauerlauf") if runner.continuous else loc("Zum Startmenü"),41,709,367,71,leave_track,"ghost",22,p,"exit_run")
	btn(loc("Weiterlaufen   ›"),428,709,418,71,resume_sprint,"gold",25,p,"resume")

func pause_setting(key,value):
	match key:
		"motion":moving=value
		"music":show_music=value
		"sound":sound=value
		"assist":
			runner.assist_on=value
			runner.option.assist=value
			if value:runner.lap.assist=true
		"pace":
			runner.option.pace=value
			if value!=2:
				runner.racing=false
				city.fox.hide()
				city.fox.flags.hide()
			elif runner.phase=="ready" or (runner.phase=="run" and runner.distance-runner.section*GAMEPLAY.LENGTH<1.):
				runner.begin_race()
		_:runner.option[key]=value
	save_game()
	update_music(true)
	sprint_music.stream_paused=true
	wind.stream_paused=true
	sprint_hud()

func leave_track():
	sprint_music.stream_paused=false
	wind.stream_paused=false
	save_game()
	go("training" if runner.continuous else "home")

func sprint_input(e):
	if not runner:return false
	if e is InputEventMouseButton and e.pressed and not runner.paused:
		if e.position.y<120. and e.position.x>1468.:return false
		if runner.phase=="run":
			if e.button_index==MOUSE_BUTTON_MIDDLE:runner.dash()
			elif e.button_index==MOUSE_BUTTON_LEFT:runner.try_move(LOW)
			elif e.button_index==MOUSE_BUTTON_RIGHT:runner.try_move(HIGH)
			elif e.button_index==MOUSE_BUTTON_WHEEL_UP:runner.move_lane(1)
			elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:runner.move_lane(-1)
			return true
		return false
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	var code=e.keycode
	if code in [KEY_ESCAPE,KEY_P] and not (code==KEY_P and runner.typing):
		if runner.paused:resume_sprint()
		else:pause_sprint()
		return true
	if runner.paused:return false
	var enter=code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	var left=code in [KEY_A,KEY_LEFT]
	var right=code in [KEY_D,KEY_RIGHT]
	match runner.phase:
		"ready":
			if enter or code in [KEY_W,KEY_UP]:runner.launch()
			else:return false
		"run":
			if left:runner.move_lane(-1)
			elif right:runner.move_lane(1)
			elif code in [KEY_SPACE,KEY_UP,KEY_W]:runner.try_move(LOW)
			elif code in [KEY_SHIFT,KEY_S,KEY_DOWN]:runner.try_move(HIGH)
			elif code in [KEY_CTRL,KEY_E]:runner.dash()
			elif code==KEY_F:pause_sprint()
			else:return false
		"think":
			if code==KEY_F and not runner.instinct:
				runner.hold()
			elif code==KEY_SPACE:
				runner.reveal()
			elif code in [KEY_ENTER,KEY_KP_ENTER]:
				if dash_ui.has("field") and not dash_ui.field.text.strip_edges().is_empty():send_number()
				else:runner.reveal()
			elif not dash_ui.has("field") and runner.lap.question.has("number"):
				var initial=""
				if code>=KEY_0 and code<=KEY_9:initial=str(code-KEY_0)
				elif code>=KEY_KP_0 and code<=KEY_KP_9:initial=str(code-KEY_KP_0)
				elif code in [KEY_MINUS,KEY_KP_SUBTRACT]:initial="-"
				if initial=="":return false
				runner.typing=true
				runner.lap.question.draft=initial
				runner.hold()
				typed_gate(initial)
			else:return false
		"choice":
			if code in PICK:choose_gate(PICK.find(code))
			elif left:runner.move_lane(-1)
			elif right:runner.move_lane(1)
			elif enter:choose_gate(runner.selected)
			else:return false
		"feedback":
			if code in [KEY_ENTER,KEY_KP_ENTER] and runner.auto_answer and runner.elapsed<.25:return true
			if enter:runner.advance()
			elif code==KEY_G:runner.guess()
			else:return false
		_:return false
	return true

func result_screen():
	page("map",.66)
	var data=memory.profile.last
	if data.is_empty():
		go("home")
		return
	var f=data.subject
	var col=ACC.get(f,GOLD)
	var heading=box(56,44,1489,160,Color("11141af4"),CLEAR,0)
	glyph("logo",37,33,96,96,col,heading)
	txt(loc("SENDUNG ZUGESTELLT"),162,12,900,93,76,PAPER,"race",heading)
	tag(region_name()+"    /    "+memory.subject_label(f)+(loc("    /    Mit Laufhilfe") if data.assist else "")+"    /    "+str(int(data.cells))+loc(" Zellen    /    Beste Kombo ×")+str(int(data.chain)),167,110,968,heading,MUTED)
	txt(loc("%05d PKT")%int(data.score),996,20,444,83,63,SUN,"race",heading,2)
	txt(loc("Neuer Bestwert") if data.record else loc("Bestwert  %05d")%int(memory.profile.best),984,101,454,44,22,MUTED,"strong",heading,2)
	var detail=box(56,225,923,603,Color("0d1119fa"),CLEAR,0)
	txt(loc("DEINE TORE"),32,13,735,73,53,PAPER,"race",detail)
	txt("Details   ›",722,28,165,49,22,MUTED,"strong",detail,2)
	for i in data.results.size():
		var r=data.results[i]
		var code=r.id.left(2)
		var b=btn("",35,100+i*97,851,85,open_sprint_answer.bind(r),"ghost",22,detail,"result"+str(i))
		var success=r.correct and not r.guess
		var shade=GREEN if success else RED
		glyph("check" if success else "cross",18,24,34,34,shade,b,3.8)
		txt(subject_name(code),76,6,473,34,19,ACC[code],"strong",b)
		txt(cards[r.id].title,75,38,494,41,23,PAPER,"strong",b)
		var tag_name=loc("Geraten") if r.guess else (loc("Wiederholen") if not success else (loc("Später gelöst") if r.later else loc("Richtig")))
		txt(tag_name,561,2,218,41,21,shade,"strong",b,2)
		if r.has("pace"):txt(timing.split(r.pace),539,40,240,35,20,RED if r.pace.extended else MUTED,"strong",b,2)
		glyph("chev",797,30,22,22,PAPER,b)
	var side=box(1001,225,544,603,Color("11141afd"),CLEAR,0)
	txt("%d / 5"%int(data.solved),31,9,443,102,86,SUN,"race",side)
	var timed=data.results.filter(func(v):return v.has("pace") and v.pace.goal>0)
	var swift=timed.filter(func(v):return v.correct and not v.guess and timing.on_time(v.pace)).size()
	var label=loc("Richtig ohne Raten")
	if not timed.is_empty():label+=loc("    ·    %d/%d im Ziel")%[swift,timed.size()]
	txt(label,36,111,467,52,25,PAPER,"strong",side)
	var note=loc("Morgen geht es mit neuen Beispielen weiter.") if data.solved==5 else loc("Unsichere Themen kommen mit neuen Beispielen wieder.")
	if data.get("races",0)>0:
		note=loc("Fuchs in %d von %d Abschnitten überholt.")%[data.wins,data.races]
	for i in range(1,4):
		if int(memory.profile.runs)==LEARN.TARGETS[i]:
			note+=loc(" Jacke „")+loc(LEARN.SKINS[i])+loc("“ freigeschaltet.")
	txt(note,36,167,469,102,22,MUTED,"body",side)
	line(35,283,472,side)
	var recommended=memory.follow_up(data.results)
	var subject=cards[recommended].f
	tag(loc("Vertiefen    /    ")+subject_name(subject),36,304,475,side,ACC[subject])
	btn(cards[recommended].title+"    ›",36,345,469,61,enter.bind(recommended),"ghost",21,side,"deepen")
	btn(loc("Nächster Sprint   ›"),36,430,469,66,go.bind("sprint"),"gold",25,side,"sprint")
	btn(loc("Startmenü"),36,510,222,60,go.bind("home"),"ghost",21,side,"home")
	btn(loc("Anpassen"),271,510,234,60,go.bind("setup"),"ghost",21,side,"setup")
	txt(loc("Für Stadtsiegel und Prüfungsnachweise zählen die eigenständigen Anwendungen in den Missionen und im Prüfsaal."),59,839,1426,46,19,PAPER,"strong")
