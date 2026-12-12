extends RefCounted

## Canvas items stay at native display resolution. A request to draw
## fewer pixels in fullscreen affects only the world behind the HUD.
const HEIGHTS=[720,900,1080,1440,2160]
const FILTER=preload("res://art/pulse/klar.gdshader")
const AA=["Aus","2×","4×","8×"]
const DEFAULT={"window":0,"limit":0,"aa":2,"sharp":true}
var g
var cfg={}
var sharpen
var readout

static func pixels(y:int):
	return Vector2i(roundi(y*16./9.),y)

static func content(size:Vector2i):
	return pixels(floori(minf(size.y,float(size.x)*9./16.)))

static func dimension(size:Vector2i):
	return "%d × %d"%[size.x,size.y]

static func pick_window(wanted:int,space:Vector2i):
	var ideal=pixels(wanted) if wanted in HEIGHTS else Vector2i.ZERO
	if ideal.y and ideal.x<=space.x-18 and ideal.y<=space.y-52:return ideal
	var choice=Vector2i(960,540)
	for h in HEIGHTS:
		var candidate=pixels(h)
		if candidate.x<=space.x*.86 and candidate.y<=space.y*.86:choice=candidate
	return choice

static func scale_for(height:int,limit:int):
	if height<1 or limit not in HEIGHTS:return 1.
	return clampf(float(limit)/height,.25,1.)

func setup(game):
	g=game
	if not g.s.get("display") is Dictionary:g.s.display={}
	cfg=g.s.display
	cfg.merge(DEFAULT)
	for k in ["window","limit"]:
		cfg[k]=int(cfg[k]) if typeof(cfg[k]) in [TYPE_FLOAT,TYPE_INT] and int(cfg[k]) in HEIGHTS else 0
	cfg.aa=clampi(int(cfg.aa),0,3) if typeof(cfg.aa) in [TYPE_FLOAT,TYPE_INT] else 2
	cfg.sharp=cfg.sharp==true
	sharpen=ShaderMaterial.new()
	sharpen.shader=FILTER
	g.get_window().size_changed.connect(refresh)
	if not g.auto:
		if g.s.get("full",false):DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:resize()
	refresh()

func fullscreen():
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func monitor():
	if g.auto:return Vector2i(3840,2160)
	return DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())

func usable():
	if g.auto:return Rect2i(Vector2i.ZERO,Vector2i(3840,2112))
	return DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())

func resize():
	if g.auto or fullscreen():return
	var room=usable()
	var requested=pick_window(cfg.window,room.size)
	DisplayServer.window_set_size(requested)
	DisplayServer.window_set_position(room.position+(room.size-requested)/2)

func refresh():
	var root=g.get_window()
	if not is_instance_valid(root):return
	var output=content(root.size)
	var scale_factor=scale_for(output.y,cfg.limit) if fullscreen() else 1.
	root.scaling_3d_scale=scale_factor
	root.msaa_3d=cfg.aa
	g.back.material=sharpen if cfg.sharp and output.x>1800 else null
	if g.screen=="display" and is_instance_valid(readout) and readout.is_visible_in_tree():
		var world=pixels(roundi(output.y*scale_factor))
		readout.text=g.loc("Ausgabe   ")+dimension(output)+"     /     3D   "+dimension(world)

func set_mode(full:bool,persist:=true):
	if not g.auto:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
		if not full:resize()
	if persist:
		g.s.full=full
		g.save_game()
	refresh()
	if g.screen=="display":display()

func select_height(y:int):
	var fits=usable().size
	if fullscreen():
		cfg.limit=y
	elif y>0 and (pixels(y).x>fits.x-18 or y>fits.y-52):
		# A desktop-sized decorated window would lose its title bar.
		cfg.limit=0 if content(monitor()).y==y else y
		set_mode(true)
		return
	else:
		cfg.window=y
		resize()
	g.save_game()
	display()

func change(k,value):
	cfg[k]=value
	g.save_game()
	display()

func display():
	g.no_anim=true
	g.layout_header(g.loc("BILD & AUFLÖSUNG"),g.loc("Vollbild übernimmt die Auflösung deines Monitors. F11 wechselt jederzeit zwischen Fenster und Vollbild."),"options")
	var full=fullscreen()
	var screen_size=content(monitor())
	var left=g.box(54,201,1490,650,g.DARK,g.CLEAR,0)
	g.tag(g.loc("Anzeige    /    Monitor   ")+dimension(monitor()),35,26,650,left,g.GREEN)
	readout=g.txt("",706,20,743,48,23,g.PAPER,"strong",left,2)
	g.txt(g.loc("Modus"),35,88,337,68,31,g.PAPER,"title",left)
	g.btn(g.loc("Fenster"),387,88,347,65,set_mode.bind(false),"ghost" if full else "gold",23,left,"window")
	g.btn(g.loc("Vollbild   /   F11"),750,88,347,65,set_mode.bind(true),"gold" if full else "ghost",23,left,"fullscreen")
	g.btn(g.loc("Nativ   /   ")+str(screen_size.y)+"p",1113,88,340,65,native,"teal",22,left,"native")
	g.txt(g.loc("3D-Auflösung") if full else g.loc("Fenstergröße"),35,182,339,66,31,g.PAPER,"title",left)
	var selected=cfg.limit if full else cfg.window
	var options=[0]+HEIGHTS
	for i in options.size():
		var h=options[i]
		var available=h<=screen_size.y
		var text=g.loc("Nativ") if full else "Auto"
		if h:text="4K UHD" if h==2160 else str(h)+"p"
		var btn=g.btn(text,387+i*180,182,166,65,select_height.bind(h),"off" if not available else ("gold" if h==selected else "ghost"),22,left,"resolution"+str(h))
		btn.tooltip_text=dimension(pixels(h)) if h else (g.loc("Volle Auflösung") if full else g.loc("Passt zum Arbeitsbereich"))
	var tip=g.loc("Die Menüs bleiben scharf, auch wenn du die 3D-Auflösung für mehr Bilder pro Sekunde reduzierst.") if full else g.loc("Wähle die Fenstergröße. Passt sie nur ohne Rahmen auf den Monitor, wechselt das Spiel ins Vollbild.")
	g.txt(tip,389,257,1052,68,22,g.MUTED,"body",left)
	g.line(35,341,1418,left)
	g.txt(g.loc("Kantenglättung"),35,369,338,64,31,g.PAPER,"title",left)
	for i in AA.size():g.btn(AA[i],387+157*i,369,143,64,change.bind("aa",i),"gold" if cfg.aa==i else "ghost",23,left,"aa"+str(i))
	g.txt(g.loc("Mehr Glättung braucht mehr Grafikleistung."),1028,360,411,79,21,g.MUTED,"body",left)
	g.txt(g.loc("Illustrationen"),35,459,338,60,31,g.PAPER,"title",left)
	g.btn(g.loc("Nachschärfen    /    ")+(g.loc("Ein") if cfg.sharp else g.loc("Aus")),387,459,388,60,change.bind("sharp",not cfg.sharp),"teal" if cfg.sharp else "ghost",22,left,"sharp")
	g.txt(g.loc("Verstärkt feine Kanten in vergrößerten Menübildern."),805,449,632,75,21,g.MUTED,"body",left)
	g.btn(g.loc("Zurück zu den Einstellungen    /    Esc"),36,550,1416,67,g.go.bind("options"),"ghost",23,left,"settings")
	refresh()

func native():
	cfg.limit=0
	set_mode(true)
