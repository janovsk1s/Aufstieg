extends RefCounted

const L=preload("res://flux/strecken.gd")
const Runner=preload("res://flux/jagd.gd")
const Infinite=preload("res://flux/endlos.gd")
const Survival=preload("res://flux/endlos_ui.gd")
const Fleet=preload("res://flux/flotte.gd")
const League=preload("res://flux/liga.gd")
var league_return="levels"
const BG=preload("res://flux/blende.gdshader")
const DARK=Color("0c101bfa")
const HOT=Color("ff654d")
const BLUE=Color("71faff")
const CODE=[KEY_F,KEY_L,KEY_U,KEY_X]
var g
var world=preload("res://flux/welt.gd").new()
var records=preload("res://flux/rekorde.gd").new()
var progress=0
var index=0
var menu="levels"
var visible_tips=true
var name_return="levels"
var nickname
var result={}
var normal_music
var theme
var skip=0.
var stats={}
var shade

func secret(e):
	if e.ctrl_pressed or e.alt_pressed or e.meta_pressed:
		progress=0
		return false
	if e.keycode==KEY_SHIFT:return false
	if e.keycode==CODE[progress]:
		progress+=1
		if progress==CODE.size():
			progress=0
			return true
	else:progress=1 if e.keycode==CODE[0] else 0
	return false

func enter(game):
	if not g:
		g=game
		records.setup(g.dir,"--testlauf" not in OS.get_cmdline_user_args() or "--weiter" in OS.get_cmdline_user_args())
		index=records.unlocked
		normal_music=g.sprint_music.stream
		theme=load("res://art/audio/flux.ogg")
		if theme:theme.loop=true
	g.prepare_city()
	if theme:g.sprint_music.stream=theme
	g.music_volume=-14.
	g.sprint_music.volume_db=-14.
	g.update_music(true)
	g.play("unseal",-1.)
	show_menu(index,false)

func leave():
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	g.update_music(false)
	g.sprint_music.stream=normal_music
	g.sprint_music.pitch_scale=1.
	g.sprint_music.volume_db=-11.
	g.gate_mix=false
	g.music_volume=-16.
	g.weather_volume=-60.
	g.runner=null
	menu=""
	progress=0

func show_menu(id,click=true):
	g.screen="flux"
	menu="levels"
	index=posmod(id,L.LEVELS.size())
	g.gate_mix=true
	g.music_volume=-14.
	g.weather_volume=-60.
	g.sprint_music.pitch_scale=1.
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	if click:g.play("hoover",-3.,.84+index*.077)
	world.menu(g.city,index,g.moving)
	display()

func pick_level(id):
	if id==index and id<=records.unlocked:
		start(id)
		return
	show_menu(id)
	if g.keys.keyboard and index<=records.unlocked:g.keys.select(g.hooks.flux_start)

func next_level():
	if index+1<L.LEVELS.size():start(index+1)
	else:show_menu(0)

func start(id):
	if id>records.unlocked or id<0 or id>=L.LEVELS.size():return
	index=id
	menu=""
	result.clear()
	g.screen="chase"
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	g.sprint_music.pitch_scale=1.025+index*.016
	g.runner=Runner.new()
	g.runner.language=g.lang
	g.runner.create_trial(g,g.city,index,visible_tips)
	g.launch_debounce=0.
	g.sprint_hud()

func start_infinite(seed_value:=0):
	menu=""
	result.clear()
	g.screen="chase"
	g.sprint_music.stream_paused=false
	g.wind.stream_paused=false
	g.sprint_music.pitch_scale=1.03
	g.gate_mix=false
	g.music_volume=-11.
	g.weather_volume=-24.
	g.runner=Infinite.new()
	g.runner.language=g.lang
	g.runner.create_infinite(g,g.city,visible_tips,records.turbo,seed_value)
	g.launch_debounce=0.
	g.sprint_hud()

func retry():
	if g.runner.endless:
		if g.runner.phase=="crash" and not g.runner.closed:records.finish_endless(g.runner)
		start_infinite()
	else:start(index)

func end():
	var r=g.runner
	g.screen="flux"
	menu="result"
	skip=.18
	g.gate_mix=true
	g.music_volume=-15.
	g.weather_volume=-60.
	g.city.runner.hide()
	if r.endless:
		menu="survived"
		g.sprint_music.stream_paused=false
		g.wind.stream_paused=false
		result=records.finish_endless(r)
		if result.record:g.play("unseal",-2.,1.14)
	elif r.won:
		result=records.complete(index,r.result_ms,r.score,r.hits==0,r.echo.pack(),r.counters)
		g.play("unseal",-2.,1.14)
		if g.moving:g.sparkle=1.65
	world.menu(g.city,index,g.moving)
	var last_attack=r.barrier
	if last_attack.get("shell",0)>0 and not r.won and (not r.endless or not r.banked):
		world.exhibit(last_attack.shell-1,g.moving)
	display()

func tick(dt):
	skip=maxf(0.,skip-dt)
	world.preview(dt,g.moving)

func panel(which):
	if which=="name":name_return=menu if menu in ["infinite","league"] else "levels"
	if which=="infinite" and menu in ["levels","survived"]:world.exhibit(0,g.moving)
	if which=="levels" and menu!="levels":world.exhibit(Fleet.card_for(L.LEVELS[index].foe),g.moving)
	menu=which
	display()

func open_league():
	league_return=menu
	panel("league")

func cycle_enemy():
	g.play("hoover",-3.,1.+.037*world.card)
	world.exhibit(world.card+1,g.moving)
	display()
	if g.keys.keyboard:
		if g.hooks.has("flux_start") and not g.hooks.flux_start.disabled:g.keys.select(g.hooks.flux_start)
		else:g.keys.select(g.hooks.flux_hangar)

func hangar_button(wide:bool):
	var spec=Fleet.CARDS[world.card]
	var title=g.loc(Fleet.label(spec[0],spec[1],spec[2]))
	var width=517 if wide else 348
	var top=655 if wide else 543
	var left=1540-width
	var button=g.btn("",left,top,width,77,cycle_enemy,"dark",20,null,"flux_hangar")
	g.box(0,0,6,77,BLUE,g.CLEAR,0,button)
	g.txt("M    /    "+g.loc("GEGNER"),19,4,width-74,29,18,BLUE,"strong",button)
	g.txt(title,19,27,width-74,46,32,g.PAPER,"title",button)
	g.glyph("arrow",width-55,23,31,31,g.SUN,button)
	button.tooltip_text=g.loc(spec[3])
	if wide:
		var tip=g.box(left,top+80,width,99,DARK,g.CLEAR,0)
		g.txt(g.loc(spec[3]),19,4,width-39,90,22,g.PAPER,"body",tip)

func last_attacker(r):
	if r.barrier.get("shell",0)>0:return g.loc(Fleet.title(r.barrier))
	return g.loc(r.last_hit)

func last_advice(r):
	if r.barrier.get("shell",0)>0 and r.barrier.enemy==L.TWINS:
		return g.loc("Zwei Spuren sind blockiert. Folge dem grünen Haken.")
	return r.advice

func double_result():
	return g.loc("SWITCH    /    %d von %d Doppelangriffen abgewehrt")%[world.fleet.doubles,world.fleet.attempts]

func backdrop_view():
	g.page("run")
	shade=ColorRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader=ShaderMaterial.new()
	shader.shader=BG
	shade.material=shader
	g.place(shade,0,0,1600,900)

func display():
	backdrop_view()
	match menu:
		"levels":level_select()
		"league":League.show(self)
		"name":name_view()
		"board","archive":ranking()
		"rules":rules()
		"result":scorecard()
		"infinite","distance","survived":Survival.show(self)
	if not records.ok:
		var b=g.box(434,7,732,44,g.INK,g.RED,2)
		g.txt(g.loc("FLUX konnte die Zeiten nicht speichern."),7,0,718,43,22,g.RED,"strong",b,1)

func logo():
	g.glyph("logo",55,40,50,50,g.SUN)
	if menu in ["levels","infinite"]:g.region_button(120,37,266,58)
	else:g.txt(g.region_name().to_upper()+"    /    2091",122,36,318,55,26,g.PAPER,"strong")

func badge(text,x,y,w,c):
	var b=g.box(x,y,w,42,c,g.CLEAR,0)
	g.txt(text,4,-1,w-8,43,20,g.INK,"strong",b,1)
	return b

func little(text,x,w,fn,k):
	return g.btn(text,x,37,w,58,fn,"dark",20,null,k)

func gem(parent,x,y,on,size=16):
	var a=g.box(x,y,size,size,g.SUN if on else g.INK,g.SUN if on else g.MUTED,1,parent,0,2)
	a.pivot_offset=Vector2.ONE*size*.5
	a.rotation=PI*.25

func toggle_turbo():
	records.choose(not records.turbo)
	records.save()
	g.play("full" if records.turbo else "hoover",-3.,1.16)
	display()
	if g.keys.keyboard and index<=records.unlocked:g.keys.select(g.hooks.flux_start)

func level_select():
	var info=L.settings(index,records.turbo)
	logo()
	g.language_button(455,37,218,58)
	little("N    /    "+runner_name(records.user),684,248,panel.bind("name"),"flux_name")
	little(g.loc("T    /    Bestzeiten"),943,215,panel.bind("board"),"flux_times")
	little(g.loc("F1    /    Regeln"),1169,171,panel.bind("rules"),"flux_help")
	little(g.loc("Esc    /    Zurück"),1351,196,g.go.bind("home"),"flux_exit")
	var title=g.txt("FLUX RUN",49,98,675,171,127,g.PAPER,"race")
	title.autowrap_mode=TextServer.AUTOWRAP_OFF
	g.glyph("rush",552,143,97,76,g.SUN,null,4.)
	var place=info.place if g.region_index()==0 else g.Terrain.ROUTES[g.region_index()][index]
	var label=(g.loc("VOLLGAS    /    ") if records.turbo else "")+"LEVEL %02d    /    "%(index+1)+g.loc(place).to_upper()
	g.tag(label,62,282,659,null,g.SUN)
	g.txt(g.loc(info.name).to_upper(),56,306,687,89,72,g.PAPER,"race")
	g.txt(g.bindings.advice(g.loc(info.hint)),64,406,522,97,24,g.PAPER,"body")
	var can=index<=records.unlocked
	var tag_text=g.loc("STARTEN") if can else g.loc("LEVEL %02d NÖTIG")%index
	var start_button=g.btn("",62,524,471,78,start.bind(index),"gold" if can else "off",20,null,"flux_start")
	g.txt(tag_text,21,-1,322,76,45,g.INK if can else g.MUTED,"race",start_button)
	if can:
		g.txt("ENTER",321,0,84,76,20,g.INK,"strong",start_button,2)
		g.glyph("arrow",418,22,32,32,g.INK,start_button)
	var fast=g.btn("",549,524,294,78,toggle_turbo,"teal" if records.turbo else "dark",21,null,"flux_turbo")
	g.txt(g.loc("V   /   VOLLGAS")+("   ✓" if records.turbo else ""),5,4,284,39,27,g.SUN if records.turbo else g.PAPER,"strong",fast,1)
	g.txt(g.loc("+15 % Tempo   /   1 Leben"),5,40,284,32,19,g.PAPER if records.turbo else g.MUTED,"strong",fast,1)
	var endless_button=g.btn("",859,524,313,78,panel.bind("infinite"),"dark",21,null,"flux_infinite")
	g.txt(g.loc("I   /   ENDLOS"),5,4,303,39,27,BLUE,"strong",endless_button,1)
	g.txt(g.loc("Reaktion und Bestweite"),5,40,303,32,19,g.PAPER,"strong",endless_button,1)
	var rank=records.personal(index)
	var note=g.loc("Zielzeit  ")+L.short_time(info.par,g.english) if rank.is_empty() else g.loc("Deine Bestzeit    ")+L.clock(rank.ms,g.english)
	if records.turbo:note+=g.loc("     /     %d Konter")%L.COUNTERS[index]
	g.txt(g.loc("%d m     /     %d Leben     /     ")%[info.end-info.start,info.armor]+note,62,610,795,43,21,g.MUTED,"strong")
	hangar_button(false)
	League.launch(self,1192,627,348)
	for i in L.LEVELS.size():
		var a=L.LEVELS[i]
		var unlocked=i<=records.unlocked
		var sel=i==index
		var tile=g.btn("",61+248*i,692,234,120,pick_level.bind(i),"ghost" if not sel else "light",21,null,"level"+str(i))
		var fg=g.INK if sel else (g.PAPER if unlocked else g.MUTED)
		g.box(0,0,234,6,g.SUN if sel else (BLUE if unlocked else g.BORDER),g.CLEAR,0,tile)
		g.txt("%02d"%(i+1),14,11,81,53,35,fg,"race",tile)
		if not unlocked:g.txt(g.loc("GESPERRT"),85,15,134,48,17,fg,"strong",tile,2)
		else:
			for m in 3:
				var active=records.stars[i]&(1<<m)
				var mark=g.box(142+27*m,29,14,14,g.INK if sel else (g.SUN if active else g.INK),fg if not active else g.CLEAR,1,tile,0,2)
				if sel and not active:mark.self_modulate=Color(1.,1.,1.,.22)
				mark.rotation=PI*.25
		g.txt(g.loc(a.name),14,61,213,50,31,fg,"title",tile)
	g.txt(g.loc("←   →     Level wählen"),63,831,516,49,21,g.PAPER,"strong")
	if has_echo():
		var state=g.loc("Geist    /    ")+runner_name(records.boards[index][0].name) if records.show_echo else g.loc("Geist ausgeschaltet")
		g.btn("G    /    "+state,578,833,449,48,toggle_echo,"teal" if records.show_echo else "ghost",20,null,"flux_echo")
	g.txt(g.loc("MEDAILLEN    %02d / 18")%records.total(),1102,829,435,51,21,g.SUN,"strong",null,2)

func has_echo():
	if g.screen=="chase" and g.runner.endless:return false
	var board=records.boards[index]
	return not board.is_empty() and not board[0].get("trace","").is_empty()

func toggle_echo():
	records.show_echo=not records.show_echo
	records.save()
	if g.screen=="flux":display()
	else:
		g.runner.echo.enabled=records.show_echo
		g.runner.shout(g.loc("GEIST EIN") if records.show_echo else g.loc("GEIST AUS"),BLUE,.71)
		if g.runner.paused:g.sprint_hud()

func runner_name(value:String) -> String:
	# The anonymous slot has the same save key in both languages.
	return g.loc("GAST") if value=="GAST" else value

func name_view():
	g.box(0,0,1600,900,Color("070b15aa"),g.CLEAR,0)
	var p=g.panel(410,202,780,496)
	g.tag(g.loc("FLUX    /    Lokale Bestzeiten"),40,34,627,p)
	g.txt(g.loc("WER LÄUFT?"),36,73,700,94,71,g.PAPER,"race",p)
	g.txt(g.loc("Gib ein Kürzel mit bis zu zehn Zeichen ein. Jeder Name hat eigene Bestzeiten. Die offenen Level teilt ihr euch."),40,181,703,92,24,g.MUTED,"body",p)
	nickname=g.field(40,284,696,73,g.loc("GAST"),"" if g.english and records.user=="GAST" else records.user,p)
	nickname.max_length=10
	nickname.add_theme_font_size_override("font_size",32)
	nickname.text_submitted.connect(save_name)
	g.btn(g.loc("Abbrechen   /   Esc"),40,386,286,72,panel.bind(name_return),"ghost",22,p,"flux_cancel")
	g.btn(g.loc("Übernehmen    /    Enter"),341,386,395,72,apply_name,"gold",23,p,"flux_save")
	nickname.grab_focus()
	nickname.select_all()

func apply_name():save_name(nickname.text)
func save_name(raw):
	records.set_user(raw)
	g.play("good",-4.)
	panel(name_return)

func ranking():
	logo()
	var info=L.LEVELS[index]
	var archive=menu=="archive"
	g.txt(g.loc("ARCHIV   /   2.1") if archive else (g.loc("VOLLGAS") if records.turbo else g.loc("BESTZEITEN")),51,104,761,128,92,g.PAPER,"race")
	var metres=records.SHORT_METRES[index] if archive else int(info.end-info.start)
	var title="Level %02d   /   "%(index+1)+g.loc(info.name).to_upper()+"   /   %d M   /   "%metres
	g.tag(title+(g.loc("%d / 18 Medaillen")%records.total(true) if archive else g.loc("Top 5 auf diesem PC")),62,242,862,null,g.SUN)
	var b=g.box(59,305,781,435,DARK,g.BORDER,2)
	var board=records.old_boards[index] if archive else records.boards[index]
	if board.is_empty():
		g.txt(g.loc("NOCH FREI"),31,91,693,79,51,g.PAPER,"title",b)
		g.txt(g.loc("Auf der alten Strecke wurde keine Zeit gespeichert.") if archive else g.loc("Erreiche das Ziel und setze die erste Zeit."),34,190,694,96,26,g.MUTED,"body",b)
	else:
		g.tag(g.loc("Platz     Läufer"),28,16,334,b,g.MUTED)
		for j in 2:g.tag([g.loc("Punkte"),g.loc("Zeit")][j],390+178*j,16,170,b,g.MUTED).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		for i in mini(5,board.size()):
			var r=board[i]
			var col=g.SUN if r.name==records.user else g.PAPER
			var y=59+i*72
			g.line(26,y,723,b)
			g.txt("%02d"%(i+1),28,y,64,67,29,BLUE if i==0 else g.MUTED,"race",b)
			g.txt(runner_name(r.name),103,y,295,65,28,col,"strong",b)
			g.txt("%05d"%r.score,391,y,169,66,27,col,"strong",b,2)
			g.txt(L.clock(r.ms,g.english),566,y,174,66,33,col,"title",b,2)
	var pb=records.personal(index,archive)
	g.txt(runner_name(records.user)+"    /    "+(g.loc("Noch keine Zeit") if pb.is_empty() else L.clock(pb.ms,g.english)),65,749,746,55,24,g.SUN,"strong")
	g.btn(g.loc("‹   Levelwahl    /    Esc"),59,809,384,63,panel.bind("levels"),"ghost",22,null,"flux_back")
	g.btn(g.loc("Name wechseln    /    N"),457,809,382,63,panel.bind("name"),"gold",22,null,"flux_name")
	if not records.old_boards.is_empty():
		var title_button=g.loc("Neue Strecken    /    A") if archive else g.loc("Archiv 2.1    /    A")
		g.btn(title_button,855,809,326,63,panel.bind("board" if archive else "archive"),"dark",22,null,"flux_archive")

func rules():
	logo()
	hangar_button(true)
	g.txt(g.loc("SO LÄUFST DU"),51,105,884,123,89,g.PAPER,"race")
	var b=g.box(56,249,826,490,DARK,g.BORDER,1)
	var items=[["A   D",g.loc("Spur wechseln. Der Jäger markiert seine Zielspur rot.")],[g.loc("LEER"),g.loc("Spring über Hürden und den orangefarbenen Käfer.")],["SHIFT",g.loc("Rutsch unter blauen Balken und dem Segler durch.")],[g.loc("STRG"),g.loc("Sechs Zellen laden den Boost. Zünde ihn kurz vor dem Treffer, um zu kontern.")],["R    /    ESC",g.loc("Sofort neu starten oder den Lauf pausieren.")]]
	for i in items.size():
		var y=20+i*91
		var keycap=g.box(23,y+7,155,64,g.INK,g.BORDER,3,b)
		g.txt(g.bindings.cue(items[i][0]),0,-1,155,64,27,g.SUN,"strong",keycap,1)
		g.txt(items[i][1],201,y,598,79,23,g.PAPER,"body",b)
	var hint=g.loc("Kombiniere Spurwechsel und Sprung oder Slide. Hole Medaillen fürs Ziel, einen fehlerfreien Lauf und die Zielzeit.")
	if records.turbo:hint=g.loc("Vollgas gibt dir ein Leben und 15 % mehr Grundtempo. Hol dir Medaillen fürs Ziel, die geforderten Konter und die Zielzeit.")
	g.txt(hint,62,750,822,73,22,g.MUTED,"body")
	g.btn(g.loc("‹   Zurück zur Levelwahl    /    Esc"),57,827,527,56,panel.bind("levels"),"gold",22,null,"flux_back")

func scorecard():
	var r=g.runner
	var info=r.info
	var won=r.won
	var last=index==L.LEVELS.size()-1
	var title=(g.loc("GESCHAFFT") if not last else g.loc("FINALE GESCHAFFT")) if won else g.loc("ERWISCHT")
	var text=g.SUN if won else HOT
	logo()
	g.tag((g.loc("VOLLGAS   /   ") if r.turbo else "")+"Level %02d    /    "%(index+1)+g.loc(info.name).to_upper()+"    /    "+runner_name(records.user),62,136,820,null,text)
	g.txt(title,51,169,710,118,92,g.PAPER,"race")
	var caption=""
	if won:
		if result.unlocked:caption=g.loc("Level %02d freigeschaltet    /    ")%(index+2)+g.loc(L.LEVELS[index+1].name)
		elif last:caption=g.loc("Finale gemeistert    /    Alle sechs Level geschafft")
		else:caption=g.loc("Im Ziel    /    ")+(g.loc("Neue persönliche Bestzeit") if result.record else g.loc("Bestzeit  ")+L.clock(records.personal(index).ms,g.english))
	else:caption=g.loc("Treffer durch ")+last_attacker(r).capitalize()+"    /    "+str(ceili(info.end-r.distance))+g.loc(" m vor dem Ziel")
	g.txt(caption,62,288,749,62,26,text,"strong")
	var b=g.box(61,367,670,239,DARK,g.BORDER,2)
	g.tag(g.loc("Laufzeit") if not won else (g.loc("Persönlicher Rekord") if result.record else g.loc("Laufzeit")),26,18,332,b,g.MUTED)
	g.tag(g.loc("Punkte"),404,18,232,b,g.MUTED).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	g.txt(L.clock(r.result_ms,g.english),23,45,381,74,55,g.PAPER,"race",b)
	g.txt("%05d"%r.score,415,45,221,74,55,text,"race",b,2)
	g.line(27,128,610,b)
	g.txt(g.loc("%d / %d Gegner     ·     %d Konter     ·     %d Zellen")%[r.dodged+r.counters,r.enemies,r.counters,r.cells],26,143,617,65,23,g.PAPER,"strong",b)
	if won:
		for j in 3:
			var earned=result.medals&(1<<j)
			gem(g.stage,68+221*j,654,earned)
			g.txt([g.loc("Im Ziel"),g.loc("%d Konter")%L.COUNTERS[index] if r.turbo else g.loc("Fehlerfrei"),L.short_time(info.par,g.english)][j],101+221*j,633,177,55,22,g.SUN if earned else g.MUTED,"strong")
	else:g.txt(g.bindings.advice(last_advice(r)),64,618,666,90,25,g.PAPER,"strong")
	if world.fleet.attempts:g.txt(double_result(),64,700,745,46,21,BLUE,"strong")
	var next=g.loc("Nächstes Level") if not last else g.loc("Levelwahl")
	g.btn((next if won else g.loc("Nochmal"))+"     /     Enter    ›",61,754,405,85,next_level if won else start.bind(index),"gold",26,null,"flux_next")
	g.btn(g.loc("Neustart    /    R") if won else g.loc("Levelwahl    /    Esc"),481,754,305,85,start.bind(index) if won else show_menu.bind(index),"dark",22,null,"flux_again")
	if won:g.btn(g.loc("Levelwahl    /    Esc"),805,754,306,85,show_menu.bind(index),"dark",22,null,"flux_levels")

func race_hud():
	var r=g.runner
	stats={}
	if r.paused:
		pause_view()
		return
	g.drive_view()
	var p=g.box(34,112,341,56,DARK,g.CLEAR,0)
	stats.life=[]
	for i in r.info.armor:
		var b=g.box(14+i*39,16,30,24,g.SUN,g.CLEAR,1,p)
		stats.life.append(b)
	if r.turbo:g.txt(g.loc("VOLLGAS"),53,0,96,55,19,g.SUN,"strong",p)
	if r.endless:
		var strip=g.box(34,176,341,45,DARK,g.CLEAR,0)
		stats.reaction=g.txt("",14,0,313,43,21,BLUE,"strong",strip,1)
	if not r.echo.rival.is_empty():
		stats.ghost=g.box(34,176,341,42,DARK,g.CLEAR,0)
		g.txt(runner_name(r.echo.leader),13,0,180,40,20,BLUE,"strong",stats.ghost)
		stats.delta=g.txt("",201,0,122,40,20,g.PAPER,"strong",stats.ghost,2)
	stats.clock=g.txt("",129,-1,193,54,30,g.PAPER,"title",p,2)
	var b=g.btn("",1503,31,61,57,g.pause_sprint,"dark",24,null,"pause_run")
	g.glyph("pause",18,16,25,25,g.PAPER,b)
	b.tooltip_text="Pause   /   Esc"
	stats.alert=g.box(568,632,464,67,DARK,g.CLEAR,1)
	stats.badge=g.box(0,0,9,67,HOT,g.CLEAR,0,stats.alert)
	stats.threat=g.txt("",25,1,253,62,30,g.PAPER,"title",stats.alert)
	stats.slots=[]
	for i in 3:
		var cell=g.box(264+64*i,11,55,45,Color("3c4656"),g.CLEAR,1,stats.alert)
		var sym=g.txt("",0,-2,55,46,30,g.INK,"strong",cell,1)
		stats.slots.append([cell,sym])
	stats.alert.hide()
	stats.last_pattern=""
	stats.counter=g.box(1263,847,283,6,BLUE,g.CLEAR,0)
	stats.counter.hide()
	g.update_hud()

func update():
	var r=g.runner
	var hud=g.dash_ui
	for i in stats.life.size():stats.life[i].self_modulate=Color.WHITE if i<r.lives else Color(.23,.18,.43)
	stats.clock.text=L.short_time(roundi(1000.*r.race_time),g.english)
	if stats.has("ghost"):
		stats.ghost.visible=r.echo.enabled
		stats.delta.text=g.decimal("%+.2f s"%r.echo.lead_time)
		stats.delta.add_theme_color_override("font_color",g.SUN if r.echo.lead_time<=.0 else g.PAPER)
	var left=0 if r.endless else maxi(0,ceili(r.info.end-r.distance))
	var progress=r.ratio()
	var sprinting=smoothstep(.745,.825,progress)
	var pitch=1.025+index*.016+progress*.043+sprinting*.045+(.036 if r.turbo else 0.)
	if r.endless:pitch=1.03+.16*r.intensity()+(.035 if r.turbo else 0.)
	if absf(g.sprint_music.pitch_scale-pitch)>.001:g.sprint_music.pitch_scale=pitch
	var prefix=g.loc("ENDSPURT   /   ") if r.surge else ""
	hud.next.text=prefix+g.loc("%d M   /   %d VON %d GEGNERN")%[left,r.dodged+r.counters,r.enemies]
	if r.turbo:
		var target=L.COUNTERS[index]
		var count="%d / %d"%[r.counters,target] if r.counters<target else "%d  ✓"%r.counters
		hud.next.text=prefix+g.loc("%d M   /   KONTER ")%left+count
	if r.endless:
		hud.wave.text="%02d"%r.wave
		hud.wave.add_theme_font_size_override("font_size",48 if r.wave<100 else (35 if r.wave<1000 else 24))
		hud.next.text=g.loc("%d M    /    WELLE %02d    /    %02d VON 12")%[r.total_metres(),r.wave,r.completed%12]
		stats.reaction.text="MEDIAN   "+r.reaction.time_label()+"    /    "+r.reaction.rate()
	if r.phase=="finish":hud.next.text=g.loc("ZIEL     /     ")+L.clock(r.result_ms,g.english)
	hud.next.add_theme_color_override("font_color",g.SUN if r.surge else g.PAPER)
	for i in 5:hud.bars[i].scale.x=clampf(progress*5.-i,0.,1.)
	stats.alert.visible=false
	hud.instruction.visible=false
	stats.counter.visible=r.phase=="run" and r.guard>0.
	if r.phase=="crash":
		hud.toast.text=g.loc("ERWISCHT")
		hud.toast.modulate.a=1.
		hud.toast.add_theme_color_override("font_color",HOT)
		hud.chain.text=""
		hud.boost.text=g.loc("AUS")
		show_input("R",g.loc("NEUSTART"),true,1.)
		return
	if r.phase!="run":return
	var b=r.barrier
	if r.guard>0.:
		hud.boost.text=g.loc("SCHUTZ")
		stats.counter.scale.x=r.guard/r.PARRY
	if b.is_empty():return
	var gap=maxf(0.,b.d-r.distance-1.12)
	var eta=gap/maxf(r.speed,1.)
	if r.charge==6 and r.buff<=0. and eta<=r.PARRY-.01 and r.threat():
		hud.boost.text=g.loc("KONTER!")
	if b.get("narrow",false):
		narrow_hint(r,b,gap/r.cue_distance(b.what))
		return
	if not b.has("enemy"):
		if b.what==g.WALL:
			# Respond to the requested lane immediately, even during the slide
			# of the camera across the road. Two taps can be queued together.
			var diff=b.lane-r.lane
			if r.option.signals and diff:
				var side="A" if diff<0 else "D"
				if abs(diff)>1:side+=" "+side
				show_input(side,g.loc("SPUR WECHSELN"),true,eta)
			return
		g.check_hint()
		return
	if not r.threat():return
	var kind=b.enemy
	var hint=r.instruction()
	var name=g.loc(Fleet.title(b))
	if b.get("beat",0):name+="   %d/2"%b.beat
	if b.boss:name+=("   /   %d" % mini(3,r.crown+1)) if r.endless else g.loc("   /   FINALE")
	var symbol="↑" if kind==L.RUNNER else "↓"
	if kind in [L.HUNTER,L.TWINS]:symbol="✓"
	show_lanes(r,b,name,symbol,kind==L.HUNTER)
	if not r.option.signals:return
	var vertical=kind in [L.GLIDER,L.RUNNER]
	var now=not vertical or gap<=r.cue_distance(b.what)
	var direction=hint[1]
	if vertical and g.english:direction+=" NOW" if now else " SOON"
	elif vertical:direction=(g.loc("JETZT ") if now else g.loc("GLEICH "))+direction
	show_input(hint[0],direction,now,gap/r.lock_distance)

func show_input(key,title,now,window):
	var hud=g.dash_ui
	hud.instruction.show()
	hud.hint_key.text=g.bindings.cue(key)
	hud.hot.self_modulate=Color.WHITE if now else Color(.19,.21,.65)
	hud.hint_key.add_theme_color_override("font_color",g.INK if now else g.PAPER)
	hud.hint.text=title
	hud.window.scale.x=clampf(window,0.,1.)

func show_lanes(r,b,name,symbol,invert=false):
	stats.alert.show()
	# Redraw three panel styles on a new attack or lane, never per frame.
	var pattern=name+symbol+str(b.lane)+str(r.lane)
	if pattern==stats.last_pattern:return
	stats.last_pattern=pattern
	stats.threat.text=name
	var accent=g.SUN if symbol=="✓" else (BLUE if symbol=="↓" else Color("ffae4a"))
	stats.badge.self_modulate=Color.WHITE if symbol=="✓" else (Color(.37,.76,1.) if symbol=="↓" else Color(1.,.75,.4))
	for j in 3:
		var pair=stats.slots[j]
		var passable=b.width==3 or ((j-1==b.lane)!=invert)
		var color=accent if passable else HOT
		pair[0].add_theme_stylebox_override("panel",g.style(color,g.PAPER if j==r.lane+1 else g.CLEAR,1,3))
		pair[1].text=symbol if passable else "×"

func narrow_hint(r,b,remaining):
	var jump=b.what==g.LOW
	show_lanes(r,b,g.loc("ENGPASS"),"↑" if jump else "↓")
	if not r.option.signals:return
	var key=g.loc("LEER") if jump else "SHIFT"
	var action=g.loc("SPRINGEN") if jump else g.loc("RUTSCHEN")
	var diff=b.lane-r.lane
	if diff!=0:
		var side="A" if diff<0 else "D"
		if abs(diff)>1:side+=" "+side
		if remaining>1. or abs(diff)>1:
			show_input(side,(g.loc("UND ")+action) if remaining<=1. else g.loc("ZUR LÜCKE"),true,remaining)
			return
		key=side+" + "+key
	elif remaining>1.:action=action+" SOON" if g.english else "GLEICH "+action
	show_input(key,action,remaining<=1.,remaining)

func pause_view():
	g.box(0,0,1600,900,Color("050512b8"),g.CLEAR,0)
	var p=g.panel(370,93,860,712)
	g.tag(g.loc("FLUX     /     ENDLOS     /     WELLE %02d")%g.runner.wave if g.runner.endless else "FLUX     /     LEVEL %02d     /     "%(index+1)+g.loc(L.LEVELS[index].name),43,29,770,p)
	g.txt(g.loc("PAUSE"),38,65,760,103,80,g.PAPER,"race",p)
	g.txt(g.bindings.directions(g.english),44,176,766,56,22,g.MUTED,"strong",p)
	g.line(43,251,770,p)
	g.btn(g.loc("Weiterlaufen      /      Esc"),43,278,771,74,g.resume_sprint,"gold",26,p,"flux_resume")
	g.btn(g.loc("Neu starten      /      R"),43,366,771,68,retry,"ghost",23,p,"flux_retry")
	g.btn(g.loc("Tastenhinweise    ·    ")+(g.loc("Ein") if visible_tips else g.loc("Aus")),43,448,385 if has_echo() else 771,68,toggle_hints,"ghost",23,p,"flux_tips")
	if has_echo():g.btn(g.loc("G    /    Geist    ·    ")+(g.loc("Ein") if records.show_echo else g.loc("Aus")),441,448,373,68,toggle_echo,"ghost",22,p,"flux_echo")
	if g.runner.endless:g.btn(g.loc("Lauf werten"),43,553,371,81,g.runner.bank,"teal",22,p,"flux_bank")
	else:g.btn(g.loc("Zur Levelwahl"),43,553,371,81,show_menu.bind(index),"ghost",22,p,"flux_levels")
	g.btn(g.loc("Zum Startmenü"),428,553,386,81,g.go.bind("home"),"ghost",22,p,"flux_exit")
	var rule=g.loc("Vollgas    /    Ein Treffer beendet den Lauf.    /    %d Konter für die Medaille")%L.COUNTERS[index] if g.runner.turbo else g.loc("Strg kurz vor dem Treffer löst einen Konter aus.")
	if g.runner.endless:rule=g.loc("Lauf werten speichert die Bestweite. Neustart verwirft den Lauf.")
	g.txt(rule,44,643,768,47,19,g.MUTED,"body",p,1)

func toggle_hints():
	visible_tips=not visible_tips
	g.runner.option.signals=visible_tips
	g.sprint_hud()

func key(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	var k=e.keycode
	if k==KEY_G and (g.screen=="chase" or menu=="levels") and has_echo():
		toggle_echo()
		return true
	if g.screen=="chase":
		if k==KEY_R:
			if g.runner.phase!="finish":retry()
			return true
		return false
	if menu=="name" and k==KEY_ESCAPE:
		panel(name_return)
		return true
	if g.keys.owner() is LineEdit:return false
	if menu in ["levels","infinite"] and k==KEY_B:
		g.cycle_region()
		return true
	if menu in ["levels","infinite","rules"] and k==KEY_M:
		cycle_enemy()
		return true
	if menu in ["levels","infinite"] and k==KEY_K:
		open_league()
		return true
	if menu=="league" and k in [KEY_ESCAPE,KEY_K,KEY_N]:
		panel("name" if k==KEY_N else league_return)
		return true
	if k==KEY_ESCAPE:
		if menu=="levels":g.go("home")
		elif menu=="result":show_menu(index)
		elif menu in ["survived","distance"]:panel("infinite")
		else:panel("levels")
		return true
	var accept=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if menu=="levels" and k==KEY_I:panel("infinite")
	elif menu in ["infinite","distance"] and k==KEY_V:Survival.toggle(self)
	elif menu in ["infinite","survived"] and k==KEY_T:panel("distance")
	elif menu=="infinite" and k==KEY_N:panel("name")
	elif menu=="survived" and k==KEY_R:start_infinite()
	elif menu=="result" and k==KEY_R:start(index)
	elif menu in ["levels","board","archive"] and k==KEY_N:panel("name")
	elif menu in ["board","archive"] and k==KEY_A and not records.old_boards.is_empty():
		panel("board" if menu=="archive" else "archive")
	elif menu=="levels" and k==KEY_V:toggle_turbo()
	elif menu=="levels" and k==KEY_T:panel("board")
	elif menu=="levels" and k==KEY_F1:panel("rules")
	elif menu=="levels" and k in [KEY_LEFT,KEY_RIGHT] and (g.keys.owner()==null or g.keys.owner()==g.hooks.flux_start):
		show_menu(index+(1 if k==KEY_RIGHT else -1))
	elif accept and g.keys.owner()==null:
		if menu in ["infinite","survived"]:
			if menu=="infinite" or skip<=0.:start_infinite()
		elif menu=="distance":panel("infinite")
		elif menu=="levels":
			if index<=records.unlocked:start(index)
			else:g.play("think",-4.)
		elif menu=="result":
			if skip<=0.:
				if g.runner.won:next_level()
				else:start(index)
		else:panel("levels")
	else:return false
	return true
