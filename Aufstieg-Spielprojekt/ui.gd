extends Control

const INK=Color("111318")
const DARK=Color("11141afb")
const GOLD=Color("d4ff30")
const SUN=Color("d0ff19")
const PAPER=Color("faf9f2")
const MUTED=Color("b8bfca")
const GREEN=Color("68f6c6")
const TEAL=Color("114850")
const RED=Color("ff957c")
const ORANGE=Color("fc491a")
const BLUE=Color("2755eb")
const BORDER=Color("444955")
const CLEAR=Color.TRANSPARENT
const GLYPH=preload("res://zeichen.gd")
# Number keys remain available for numeric answers. The last two sentence
# fragments in Funkverkehr sit below the first row, just like A and S.
const PICK=[KEY_Q,KEY_W,KEY_E]
const FRAGMENTS=[KEY_Q,KEY_W,KEY_E,KEY_A,KEY_S]
const GAME_KEYS=[KEY_Q,KEY_W,KEY_E,KEY_R]
const LETTERS=["Q","W","E","A","S"]
const FIELDS=["flight","press","radio","market"]
const GAMES=["Ringflug","Druckschluss","Funkverkehr","Nachtmarkt"]
const GAME_TASKS=["Rechnen auf Zeit","Texte redigieren","Anrufe lösen","Handel treiben"]
const PLAN_VIEWS=["plan","dates","course","shifts","sources"]
const CODES=["ma","de","en","bw"]
const NAMES={"ma":"Mathematik","de":"Deutsch","en":"Englisch","bw":"BWRW"}
const SPOTS={"ma":"Druckerei","de":"Redaktion","en":"Bahnhof","bw":"Handelshaus"}
const PEOPLE={"ma":"Mira","de":"Otto","en":"Sam","bw":"Greta"}
const ACC={"ma":Color("d2ff1e"),"de":Color("ff8466"),"en":Color("75d9ff"),"bw":Color("c69cff")}
var lang=preload("res://i18n/language.gd").new()
var english:bool:
	get:return lang.english

var bindings=preload("res://action_keys.gd").new()
var keys=preload("res://tastatur.gd").new()
var timing=preload("res://zeit.gd").new()
var face={}
var art={}
var stage:Control
var back:TextureRect
var fx:Control
var music:AudioStreamPlayer
var tts_id=""
var current_bg=""
var screen="map"
var play_origin="map"
var hub_origin="map"
var mode_origin="games"
var t=0.0
var sparkle=0.0
var moving=true
var sound=true
var show_music=true
var hooks={}
var msg:Label
var status:Label
var clock_lbl:Label
var deadline=0
var auto=false
var warning=""
var qa_names=[]
var knobs=[]
var ui_boxes=[]
var edits=[]
var no_anim=false
var lamp_counts=[0,0,0,0]

var wind:AudioStreamPlayer
var sprint_music:AudioStreamPlayer
var sounds={}
var song_filter:AudioEffectLowPassFilter
var home_return="home"
var music_volume=-16.
var weather_volume=-60.
var gate_mix=false
var mix_bus="Kurierfunk"

func loc(source:String) -> String:
	return lang.text(source)

func decimal(formatted:String) -> String:
	return formatted if english else formatted.replace(".",",")

func subject_name(code:String) -> String:
	return loc(NAMES[code])

func setup_ui():
	timing.setup(self)
	face={
		"body":preload("res://art/fonts/Barlow-Medium.ttf"),
		"strong":preload("res://art/fonts/Barlow-Bold.ttf"),
		"title":preload("res://art/fonts/BarlowCondensed-Bold.ttf"),
		"race":preload("res://art/fonts/BarlowCondensed-BlackItalic.ttf")
	}
	var sheet=preload("res://art/horizon/equipment.png")
	for i in 4:
		var frame=AtlasTexture.new()
		frame.atlas=sheet
		var sz=sheet.get_size()*.5
		frame.region=Rect2(Vector2(sz.x*(i%2)+3,sz.y*int(i/2)+3),sz-Vector2(6,6))
		frame.filter_clip=true
		art[CODES[i]]=frame
	art.fox=art.ma
	art.fest=preload("res://art/horizon/lights.png")
	art.map=art.fest
	art.home=preload("res://art/horizon/departure.png")
	art.emblem=preload("res://art/flux.svg")
	back=TextureRect.new()
	back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	back.size=Vector2(1600,900)
	back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(back)
	fx=Control.new()
	fx.size=Vector2(1600,900)
	fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	fx.draw.connect(world)
	bindings.setup(self)
	keys.setup(self)
	setup_audio()
	if not auto: DisplayServer.window_set_min_size(Vector2i(960,540))
	Engine.max_fps=120

static func play_cap(refresh):
	if not is_finite(refresh) or refresh<=0:return 120
	return clampi(floori(refresh),120,240)

var last_render_screen=""
func match_display():
	if last_render_screen==screen or DisplayServer.get_name()=="headless":return
	last_render_screen=screen
	if screen in bindings.GAMES:
		var hz=DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
		Engine.max_fps=play_cap(hz)
	else:Engine.max_fps=120

func setup_audio():
	var idx=AudioServer.get_bus_index(mix_bus)
	if idx==-1:
		AudioServer.add_bus()
		idx=AudioServer.bus_count-1
		AudioServer.set_bus_name(idx,mix_bus)
		song_filter=AudioEffectLowPassFilter.new()
		song_filter.cutoff_hz=19000
		AudioServer.add_bus_effect(idx,song_filter)
	else:song_filter=AudioServer.get_bus_effect(idx,0)
	music=loop_sound("lounge",-18.)
	sprint_music=loop_sound("sprint",-11.)
	sprint_music.bus=mix_bus
	wind=loop_sound("wind",-60.)
	for key in ["cell","full","dash","move","touch","think","good","gate","jump","slide","hit","land","launch","slow","finish","step0","step1","hoover","press","stamp","radio","till","folio","clock","dodge","repel","out","lock","unseal","frost"]:
		sounds[key]=load("res://art/audio/"+key+".wav")
	if show_music and not auto:music.play()

func loop_sound(key,volume):
	var v=AudioStreamPlayer.new()
	v.stream=load("res://art/audio/"+key+".ogg")
	v.stream.loop=true
	v.volume_db=volume
	add_child(v)
	return v

func play(what="touch",volume=0.,pitch=1.):
	if not sound or auto or not sounds.has(what):return
	var v=AudioStreamPlayer.new()
	v.stream=sounds[what]
	v.volume_db=(-10 if what=="touch" else -7)+volume
	v.pitch_scale=pitch
	add_child(v)
	v.finished.connect(v.queue_free)
	v.play()

func update_music(in_run:bool):
	if not in_run:
		sprint_music.stop()
		wind.stop()
		if show_music and not auto and not music.playing:music.play()
		if not show_music:music.stop()
	else:
		music.stop()
		if show_music and not auto and not sprint_music.playing:sprint_music.play()
		if not show_music:sprint_music.stop()
		if sound and not auto and not wind.playing:wind.play()
		if not sound:wind.stop()

func stop_audio():
	if tts_id!="":
		DisplayServer.tts_stop()
		tts_id=""
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stream_paused=false
			child.stop()
			child.stream=null
	# Allow the audio server to release its decoders before quitting the tree.
	var end=Time.get_ticks_msec()+260
	while Time.get_ticks_msec()<end:
		await get_tree().process_frame

func world():
	if not moving:return
	if current_bg=="home":
		for i in 17:
			var u=fposmod(i*.1823+t*(.24+.043*(i%3)),1.)
			var pt=Vector2(1690.-872.*u,18.+fposmod(313.*i,760.)+113.*u)
			var col=Color([ORANGE,PAPER,SUN][i%3],.47*sin(u*PI))
			fx.draw_line(pt,pt+Vector2(1,-.28)*(i%7+1)*3.,col,1.3+(i%3),true)
	if current_bg=="fest":
		for i in 51:
			var pt=Vector2(fposmod(209.*i+t*14.,1600.),fposmod(41.*i-t*23.,900.))
			fx.draw_circle(pt,2.+i%3,Color("ffe881aa"))
	if sparkle>0.:
		for i in 80:
			var r=(1.65-sparkle)*(165+6*(i%20))
			var p=Vector2(800,470)+Vector2.from_angle(2.4*i)*r+Vector2(0,100*pow(1.65-sparkle,2))
			fx.draw_line(p,p+Vector2.from_angle(i+t*6.)*12,Color([GOLD,ORANGE,PAPER][i%3],min(1,sparkle*2)),3.,true)

func _process(delta):
	if is_instance_valid(sprint_music) and sprint_music.playing:
		sprint_music.volume_db=move_toward(sprint_music.volume_db,music_volume,delta*34.)
		song_filter.cutoff_hz=lerpf(song_filter.cutoff_hz,1050. if gate_mix else 19200.,1.-exp(-9.*delta))
	if is_instance_valid(wind) and wind.playing:
		wind.volume_db=move_toward(wind.volume_db,weather_volume,delta*74.)
	t+=delta
	if moving:
		sparkle=max(0.0,sparkle-delta)
		fx.queue_redraw()
	if is_instance_valid(clock_lbl):
		var rem=int(deadline-Time.get_unix_time_from_system())
		clock_lbl.text=("%02d:%02d" % [rem/60,rem%60]) if rem>0 else loc("Zeit abgelaufen")
		if rem<=30: clock_lbl.add_theme_color_override("font_color",RED)

func page(bg="map",dim=.0):
	match_display()
	timing.detach()
	if tts_id!="" and screen!="radio":
		DisplayServer.tts_stop()
		tts_id=""
	fx.queue_redraw()
	if is_instance_valid(stage):
		stage.hide()
		stage.queue_free()
	stage=Control.new()
	stage.size=Vector2(1600,900)
	add_child(stage)
	hooks.clear()
	knobs.clear()
	edits.clear()
	ui_boxes.clear()
	msg=null
	clock_lbl=null
	status=null
	current_bg=bg
	back.visible=bg!="run"
	back.texture=null
	back.position=Vector2.ZERO
	back.size=Vector2(1600,900)
	back.stretch_mode=TextureRect.STRETCH_SCALE
	back.scale=Vector2.ONE
	back.modulate=Color.WHITE
	if bg=="run":
		pass
	elif bg=="home" or bg=="fest":
		back.texture=art[bg]
	elif bg=="map":
		back.texture=art.map
		back.modulate=Color(.47,.52,.62)
	elif bg=="flat":
		box(0,0,1600,900,INK,CLEAR,0)
	else:
		back.texture=art.map
		back.modulate=Color(.26,.3,.38)
		if screen in ["district","play","praxis"]:
			var w=645. if screen=="district" else 553.
			var actor=image_at(bg,0,0,w,900)
			actor.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			box(w,0,6,900,ACC.get(bg,ORANGE),CLEAR,0)
			box(w+6,0,1600-w-6,900,Color("10131a"),CLEAR,0)
			dim=0.
	if moving and not auto and not no_anim and bg!="run":
		stage.modulate.a=.6
		stage.create_tween().tween_property(stage,"modulate:a",1.0,.13)
	if dim>0:box(0,0,1600,900,Color(.03,.04,.07,dim),CLEAR,0)
	no_anim=false

func style(fill,outline=CLEAR,rad=12,weight=1,shadow=0):
	var s=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=outline
	if outline.a>0:s.set_border_width_all(weight)
	s.set_corner_radius_all(rad if rad>=23 else mini(rad,3))
	if shadow>0:
		s.shadow_size=shadow
		s.shadow_color=Color(0,0,0,.32)
		s.shadow_offset=Vector2(0,3)
	return s

func place(n,x,y,w,h,par=null):
	(par if par!=null else stage).add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	return n

func box(x,y,w,h,fill=DARK,edge=CLEAR,rad=12,par=null,depth=0,weight=1):
	var n=Panel.new()
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.add_theme_stylebox_override("panel",style(fill,edge,rad,weight,depth))
	return place(n,x,y,w,h,par)

func panel(x,y,w,h,par=null):
	var p=box(x,y,w,h,DARK,Color("414650"),3,par)
	box(0,0,minf(w*.16,80.),4,GOLD,CLEAR,0,p)
	return p

func glyph(kind,x,y,w,h,color=PAPER,par=null,weight=2.5,detail=ORANGE):
	var n=GLYPH.new()
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.kind=kind
	n.ink=color
	n.detail=detail
	n.weight=weight
	return place(n,x,y,w,h,par)

func txt(text,x,y,w,h,px=23,color=PAPER,font="body",par=null,align=0):
	var n=Label.new()
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.add_theme_font_override("font",face[font])
	n.add_theme_font_size_override("font_size",px)
	n.add_theme_color_override("font_color",color)
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment=align
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.text=str(text)
	place(n,x,y,w,h,par)
	while n.get_minimum_size().y>h+3 and px>15:
		px-=1
		n.add_theme_font_size_override("font_size",px)
	n.size=Vector2(w,h)
	ui_boxes.append([n,h])
	return n

func tag(text,x,y,w,par=null,col=GOLD):
	return txt(text.to_upper(),x,y,w,30,18,col,"strong",par)

func image_at(k,x,y,w,h,par=null):
	var n=TextureRect.new()
	n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	n.texture=art[k]
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return place(n,x,y,w,h,par)

func btn(text,x,y,w,h,fn,kind="dark",px=22,par=null,key=""):
	var b=Button.new()
	b.focus_mode=Control.FOCUS_ALL
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var fg=button_state(b,kind)
	place(b,x,y,w,h,par)
	if text!="":txt(text,10,2,w-20,h-4,px,fg,"strong",b,1)
	if kind not in ["off","glass","blank"] and not auto:
		b.pivot_offset=Vector2(w*.5,h*.5)
		b.mouse_entered.connect(lift_button.bind(b,1.009))
		b.mouse_exited.connect(lift_button.bind(b,1.0))
	b.pressed.connect(func():
		if b.disabled or not b.is_visible_in_tree():return
		play()
		fn.call())
	if key!="":hooks[key]=b
	b.tooltip_text=""
	return b

# Repaint an existing choice without replacing the input tree or focus.
func button_state(b,kind):
	b.disabled=kind=="off"
	var fill=DARK
	var edge=BORDER
	var fg=PAPER
	match kind:
		"gold":
			fill=SUN
			fg=INK
			edge=SUN
		"light":
			fill=PAPER
			fg=INK
			edge=PAPER
		"teal":
			fill=TEAL
			edge=GREEN
		"ghost":
			fill=Color("242934")
			edge=Color("414856")
		"bad":
			fill=Color("682f2a")
			edge=RED
		"glass","blank":
			fill=CLEAR
			edge=CLEAR
		"blue":
			fill=BLUE
			edge=BLUE
		"off":
			fill=Color("1a1d26")
			edge=Color("303741")
			fg=Color("8996a9")
			b.disabled=true
	for k in ["normal","disabled","focus","pressed","hover","hover_pressed"]:
		var hc=k in ["hover","pressed","hover_pressed"]
		var f=(fill.lightened(.13) if kind!="glass" else Color("ffffee27")) if hc else fill
		if k=="focus" or kind=="blank": f=CLEAR
		b.add_theme_stylebox_override(k,style(f,GOLD if (hc and kind!="blank") or k=="focus" else edge,3,2 if hc or k=="focus" else 1,0))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for child in b.get_children():
		if child is Label:child.add_theme_color_override("font_color",fg)
	return fg

func lift_button(b,k):
	if not moving or b.disabled:return
	if b.has_meta("lift"):
		var tw=b.get_meta("lift")
		if is_instance_valid(tw) and tw.is_valid():tw.kill()
	var tween=b.create_tween()
	b.set_meta("lift",tween)
	tween.tween_property(b,"scale",Vector2.ONE*k,.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func line(x,y,w,par=null):
	box(x,y,w,1,Color("67728495"),CLEAR,0,par)

func field(x,y,w,h,placeholder,value,par=null,multi=false):
	var v
	if multi:
		v=TextEdit.new()
		v.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
		v.scroll_fit_content_height=false
	else:
		v=LineEdit.new()
		v.clear_button_enabled=true
	v.placeholder_text=placeholder
	v.add_theme_font_override("font",face.body)
	v.add_theme_font_size_override("font_size",22)
	v.add_theme_color_override("font_color",INK)
	v.add_theme_color_override("font_readonly_color",INK)
	v.add_theme_color_override("font_placeholder_color",Color("5c6471"))
	v.add_theme_color_override("caret_color",TEAL)
	v.add_theme_color_override("selection_color",Color("c5df70"))
	for k in ["normal","focus","read_only"]:
		var s=style(PAPER if k!="read_only" else Color("e2e8ec"),GOLD if k=="focus" else Color("808999"),8,2)
		s.content_margin_left=12
		s.content_margin_right=12
		s.content_margin_top=7
		s.content_margin_bottom=7
		v.add_theme_stylebox_override(k,s)
	place(v,x,y,w,h,par)
	v.text=str(value)
	edits.append(v)
	return v

func slider(x,y,w,low,high,val,fn,par=null):
	var s=HSlider.new()
	s.min_value=low
	s.max_value=high
	s.step=1
	s.value=val
	s.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for st in ["slider","grabber_area","grabber_area_highlight"]:
		var fill=style({"slider":Color("505b69"),"grabber_area":GOLD,"grabber_area_highlight":PAPER}[st],CLEAR,5)
		fill.content_margin_top=5
		fill.content_margin_bottom=5
		s.add_theme_stylebox_override(st,fill)
	place(s,x,y,w,32,par)
	s.value_changed.connect(fn)
	knobs.append(s)
	return s

func scrollarea(x,y,w,h,content,par=null):
	var sc=ScrollContainer.new()
	sc.focus_mode=Control.FOCUS_ALL
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	place(sc,x,y,w,h,par)
	var inner=Control.new()
	inner.custom_minimum_size=Vector2(w-20,content)
	sc.add_child(inner)
	return inner

func gauge(x,y,w,ratio,c,par=null):
	box(x,y,w,8,Color("39424f"),CLEAR,4,par)
	if ratio>0:
		var a=box(x,y,max(6,ratio*w),8,c,CLEAR,4,par)
		if moving and not auto:
			a.scale.x=.01
			a.create_tween().tween_property(a,"scale:x",1,.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func setmsg(s):
	if is_instance_valid(msg):msg.text=s

func euro(v):
	return ("%.2f €" % v).replace(".",",")

func display_euro(value):
	return "€%.2f"%value if english else euro(value)

func nav_title(dest):
	return {"today":loc("Heute"),"evidence":loc("Ergebnisse"),"plan":loc("Lernplan"),"games":loc("Fachspiele"),"study":loc("Lernzentrale"),"timing":loc("Zeiten"),"later":loc("Entwürfe"),"map":loc("Stadtplan"),"district":loc("Viertel"),"setup":"Sprint","options":loc("Menü"),"flight":loc("Ringflug"),"home":loc("Start")}.get(dest,loc("Zurück"))

# F2 is available wherever this control is visible. Rebuild only the
# menu that owns it, keeping active attempts and their clocks untouched.
func language_button(x,y,w,h,par=null):
	var b=btn("Deutsch    /    F2" if english else "English    /    F2",x,y,w,h,change_language,"dark",20,par,"language")
	b.tooltip_text="Deutsche Menüs und Lerninhalte" if english else "English menus and math. Other subjects keep their original language."
	return b

func change_language():pass
func go(_target):pass
func save_game():pass
