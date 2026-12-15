extends RefCounted

## Shared economy with Mein Laden. This first-person view places one physical
## notebook for each copy the player has in stock or orders for the next sale.
const Rig=preload("res://arcade/buehne.gd")
const Geo=preload("res://sprint/parts.gd")
const DARK=Color("11141df8")
const PALETTE=[Color("f63b0c"),Color("c68eff"),Color("d4ff14"),Color("2460e7"),Color("197877"),Color("fdb84c")]
var g
var world
var a
var paused=false
var selected=-1
var books=[]
var labels={}
var holder
var price
var lamp
var bar
var flick=0.
var anim_count=0
var remaining=0
var register_age=0.
var preview=false

func setup(game):
	g=game

func build(b):
	world=b
	b.sunlight.rotation_degrees=Vector3(-47.,32.,-9.)
	b.sunlight.light_color=Color("ffcca9")
	b.sunlight.light_energy=1.
	b.env.ambient_light_color=Color("c4bfff")
	b.env.ambient_light_energy=.66
	b.backdrop_mat.albedo_color=Color(.92,.9,1.)
	var table=b.fixture(477.,678.,4.7)
	var tray:=Geo.new()
	var led:=Geo.new()
	var rot:=Basis(Vector3.RIGHT,.29)
	tray.box(Vector3(0,-37,-16),Vector3(1047,53,385),Color("322841"),rot)
	var planks:=Geo.new()
	planks.uvs=true
	for j in 17:
		var strip:Vector3=rot.x*(-487+j*60)+rot.y*(-13.)
		tray.box(strip,Vector3(59.,23.,370.),Color("976040").lightened(.05*(j%3)),rot)
		var top:=strip+rot.y*11.74
		var x:=rot.x*29.5
		var z:=rot.z*185.
		var uv:=Vector2(j*.157,j*.237)
		planks.quad(top-x+z,top+x+z,top+x-z,top-x-z,Color.WHITE,uv,uv+Vector2(.146,.93))
		for side in [-1,1]:tray.screw(top+rot.z*169.*side,2.7,rot.y)
	var timber=StandardMaterial3D.new()
	timber.albedo_texture=preload("res://art/surface/fine_grained_wood_col_1k.jpg")
	timber.normal_enabled=true
	timber.normal_texture=preload("res://art/surface/fine_grained_wood_nor_gl_1k.jpg")
	timber.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	timber.roughness=.54
	planks.deploy(table,timber,false)
	tray.plate(Vector3(0,-109,161),Vector3(1061,94,34),15,Rig.INK)
	tray.box(Vector3(0,-84,180),Vector3(1039,15,12),Color("ffaf32"))
	for j in 26:
		led.box(Vector3((j-12.5)*40,-87,188),Vector3(28.,6.,5.),Rig.SHELL)
	var post:=Vector3(263.,116.,-135.)
	tray.box(post,Vector3(34,264,31),Rig.INK)
	tray.box(post+Vector3.BACK*16.,Vector3(9,247,11),Rig.SHELL)
	var tag:=post+Vector3.UP*129.
	tray.plate(tag,Vector3(218.,124.,34.),15,Rig.INK)
	tray.plate(tag+Vector3.BACK*14.,Vector3(199.,104.,15.),12,Rig.SHELL)
	tray.plate(tag+Vector3.BACK*22.,Vector3(183.,90.,6.),10,Color("1a1629"))
	price=b.text3d(table,"7 €",tag+Vector3.BACK*30.,58.,Rig.GREEN)
	tray.deploy(table,b.solid)
	led.deploy(table,b.neon,false)
	holder=Node3D.new()
	table.add_child(holder)
	holder.basis=rot.scaled_local(Vector3(.92,.97,.94))
	holder.position.x=29.
	var meshes=[]
	for j in 6:
		var cover:=Geo.new()
		var tint:Color=PALETTE[j]
		var paper=Color("fff1d2")
		cover.box(Vector3(0,5,0),Vector3(113.,8.6,125.),paper)
		for y in [0.,10.]:
			cover.box(Vector3(0,y,0),Vector3(117.,2.8,130.),tint)
		cover.rod(Vector3(-56.,5.,-65.),Vector3(-56.,5.,65.),6.9,tint.darkened(.16),8)
		cover.box(Vector3(40.,5.6,0),Vector3(6.,13.4,132.),Rig.INK)
		for k in 3:
			var off=Vector3(-30.+k*13.,11.91,-8.)
			cover.box(off,Vector3(8.,1.,45.),Rig.SHELL if j!=2 else Rig.INK,Basis(Vector3.UP,-.56))
		cover.box(Vector3(-7.,11.97,42.),Vector3(74.,.7,12.),Rig.INK)
		for k in 7:cover.box(Vector3(-36.+8.*k,12.41,42.),Vector3(4.,.54,8.2),Rig.SHELL)
		meshes.append(cover.mesh(b.solid))
	books.clear()
	for i in 156:
		var column:=i%6
		var level:=int(i/6)
		var item:=MeshInstance3D.new()
		item.mesh=meshes[(column+int(level/3))%6]
		holder.add_child(item)
		item.visible=false
		item.position=Vector3((column-2.5)*126.,level*12.59+4.,24.+sin(i*2.7)*7.)
		item.rotation.y=sin(i*227.13)*.062
		books.append(item)
	lamp=Node3D.new()
	table.add_child(lamp)
	var signboard:=Geo.new()
	signboard.box(Vector3(-213.,124.,-160.),Vector3(31.,257.,35.),Rig.SHELL)
	signboard.plate(Vector3(-207.,256.,-151.),Vector3(270.,109.,19.),13,Rig.ORANGE)
	signboard.plate(Vector3(-207.,256.,-140.),Vector3(256.,99.,17.),10,Rig.INK)
	for j in 8:
		signboard.box(Vector3(-308.+j*29.,293.,-129.),Vector3(19.,7.,6.),Rig.GREEN)
	signboard.deploy(lamp,b.solid)
	b.text3d(lamp,"HEFTE",Vector3(-207.,246.,-121.),48.,Rig.SHELL)
	lamp.hide()

func animate_scene(b,dt):
	if not is_instance_valid(holder):return
	if g.moving and flick>0.:flick=maxf(0.,flick-dt*3.)
	price.rotation.z=.034*sin(b.anim*1.35)+flick*.09
	if register_age>0.:
		register_age=maxf(0.,register_age-dt)
		var u=1.-register_age/1.17
		var show=remaining+ceili(anim_count*(1.-smoothstep(.0,.95,u)))
		for i in mini(books.size(),anim_count+remaining):
			var node=books[i]
			node.visible=i<show
			if i>=remaining and node.visible:
				var fall=smoothstep(0.,.09,smoothstep(.0,.95,u)-float(remaining+anim_count-i)/maxf(1.,anim_count)+.09)
				node.position.y=int(i/6)*12.59+4.+fall*135.
				node.rotation.z=.33*fall
		if register_age==0.:stock(remaining,true)

func stock(value,reset=false):
	for i in books.size():
		var b=books[i]
		var on=i<value
		if reset or b.visible!=on:
			b.visible=on
			b.rotation.z=0.
			b.position.y=int(i/6)*12.59+4.

func open():
	g.shop_load()
	a=g.s.shop
	world=g.theatre
	world.enter("handel",self)
	selected=-1
	preview=false
	register_age=0.
	display()

func display():
	g.page("run")
	labels={}
	g.btn("‹   "+g.nav_title(g.mode_origin),38,33,210,63,g.go.bind(g.mode_origin),"dark",22,null,"back")
	var title=g.box(267,33,470,63,g.INK,g.CLEAR,0)
	g.txt("NACHTMARKT",17,0,350,61,40,g.PAPER,"race",title)
	g.txt("BWRW",297,1,150,60,21,g.ACC.bw,"strong",title,2)
	if a.phase=="open":
		g.shop_watch(a)
		g.timing.mount(a,"day"+str(a.index),"bw",60,Rect2(751,33,237,63),g.shop_names[a.market]+"   /   Tag "+str(a.index+1))
	elif a.phase=="receipt" and a.history.back().has("pace"):
		var times=g.box(751,33,237,63,g.INK,g.CLEAR,0)
		g.txt(g.timing.split(a.history.back().pace),2,0,233,62,27,g.PAPER,"title",times,1)
	var selector=g.btn("",1002,33,549,63,choose_market,"dark",22,null,"location")
	g.glyph("routes",20,15,35,35,g.ACC.bw,selector)
	g.txt(g.shop_names[a.market],68,2,245,58,25,g.PAPER,"strong",selector)
	g.txt("Stand wechseln    ›",305,3,226,57,20,g.MUTED,"body",selector,2)
	var data=g.box(40,132,861,116,DARK,g.CLEAR,0)
	for j in 2:
		var value=int(a.cash if j==0 else a.sold)
		var target=g.shop_goal if j==0 else g.shop_sales
		var x=23+j*417
		var c=g.GREEN if value>=target else (g.SUN if j==0 else g.ACC.bw)
		g.txt("Kasse" if j==0 else "Verkauft",x,11,166,60,24,g.PAPER,"strong",data)
		g.txt("%d / %d "%[value,target]+("€" if j==0 else "Hefte"),x+120,9,260,65,33,c,"title",data,2)
		g.gauge(x,82,379,clampf(float(value)/target,0.,1.),c,data)
	if a.phase=="open":
		controls()
	elif a.phase=="receipt":receipt()
	else:closing()
	world.tick(.0)

func controls():
	var p=g.box(945,130,608,724,DARK,g.CLEAR,0)
	var i=int(a.index)
	g.box(0,0,608,6,g.ACC.bw,g.CLEAR,0,p)
	g.tag("Tag %d von 5    /    "%(i+1)+g.shop_titles[i],26,25,553,p,g.ACC.bw)
	g.txt("WÄHLE DEINEN PREIS",24,65,557,61,42,g.PAPER,"race",p)
	for j in 3:
		var col=g.INK if a.price==j else g.PAPER
		var b=g.btn("",26+j*188,140,177,102,set_price.bind(j),"gold" if a.price==j else "ghost",26,p,"price"+str(j))
		g.txt(g.bindings.pick(j),9,9,38,39,22,col,"strong",b,1)
		g.txt(str(g.shop_prices[j])+" €",0,6,177,48,35,col,"title",b,1)
		var want=g.shop_markets[a.market][i][j+1]+(4 if a.sign or a.choose else 0)
		g.txt("%d Anfragen"%want,3,56,171,37,19,col,"strong",b,1)
	var sign_note="Schild gekauft    /    +4 Anfragen täglich" if a.sign else "Schild   +4 täglich   /   30 € einmalig"
	if a.choose:sign_note="✓  Schild für 30 € eingeplant   /   +4 täglich"
	g.btn(sign_note,27,263,553,53,toggle_sign,"off" if a.sign or a.cash<50 else ("teal" if a.choose else "ghost"),20,p,"sign")
	g.line(27,342,552,p)
	g.txt("Druckmenge",27,360,232,54,30,g.PAPER,"title",p)
	labels.amount=g.txt("",220,361,353,53,27,g.SUN,"strong",p,2)
	g.btn("−",27,430,68,57,adjust.bind(-1),"ghost",27,p,"minus")
	bar=g.slider(114,442,380,0,g.shop_maximum(),a.buy,quantity,p)
	g.btn("+",512,430,68,57,adjust.bind(1),"ghost",26,p,"plus")
	g.btn("Nach Bedarf",26,503,224,52,match_stock,"ghost",20,p,"match")
	g.btn("Maximum",261,503,156,52,max_stock,"ghost",20,p,"max")
	g.btn("Prognose",429,503,151,52,forecast,"teal" if preview else "ghost",20,p,"forecast")
	labels.cost=g.txt("",26,559,559,60,21,g.MUTED,"body",p)
	g.btn("Stand öffnen    /    Enter    ›",26,630,555,69,sell,"gold",24,p,"sell")
	var info=g.box(40,731,862,123,DARK,g.CLEAR,0)
	labels.hint=g.txt("",22,6,819,54,24,g.PAPER,"strong",info)
	labels.next=g.txt("",22,58,814,53,21,g.MUTED,"body",info)
	var summary=g.box(40,282,394,79,DARK,g.CLEAR,1)
	labels.stock=g.txt("",16,6,362,65,26,g.PAPER,"strong",summary,1)
	refresh()

func refresh():
	var r=g.shop_quote()
	stock(int(a.stock+a.buy))
	lamp.visible=a.sign or a.choose
	price.text=str(g.shop_prices[a.price])+" €"
	labels.amount.text="%d Hefte    /    %d €"%[a.buy,4*a.buy]
	labels.stock.text="%d im Lager   +   %d neu"%[a.stock,a.buy]
	labels.cost.text="%d € nach Druck und Miete"%r.after+(" inkl. Schild" if a.choose else "")
	var today=g.shop_markets[a.market][a.index]
	var note="Druck   4 € je Heft    /    Miete   20 € täglich    /    Limit heute   %d"%today[0]
	var then="Letzter Tag. Alle übrigen Hefte werden nach dem Verkauf gespendet."
	if a.index<4:
		var next=g.shop_markets[a.market][a.index+1]
		var count=next[a.price+1]+(4 if a.sign or a.choose else 0)
		then="Morgen kannst du %d Hefte drucken. Bei %d € erwarten wir %d Anfragen."%[next[0],r.price,count]
	if preview:
		note="Prognose    /    %d Verkäufe    ·    %d € am Abend    ·    %d übrig"%[r.sold,r.cash,r.rest]
		then="Rohertrag   %d × (%d € − 4 €) = %d €. Davon gehen heute %d € Standkosten ab."%[r.sold,r.price,r.gross,r.fees]
	labels.hint.text=note
	labels.next.text=then

func adjust(n):
	if a.phase=="open":bar.value=clampi(int(a.buy)+n,0,g.shop_maximum())

func quantity(value):
	if a.phase!="open":return
	if int(a.buy)!=roundi(value):g.play("folio",-7.,1.+.005*float(value))
	a.buy=clampi(roundi(value),0,g.shop_maximum())
	refresh()
	g.delay_save()

func match_stock():
	bar.value=clampi(g.shop_quote().want-int(a.stock),0,g.shop_maximum())

func max_stock():
	bar.value=g.shop_maximum()

func set_price(n):
	if a.phase!="open":return
	if a.price==n:return
	var was=int(a.price)
	a.price=n
	flick=1.
	g.button_state(g.hooks["price"+str(was)],"ghost")
	g.button_state(g.hooks["price"+str(n)],"gold")
	refresh()
	g.delay_save()

func toggle_sign():
	if a.phase!="open" or a.sign or a.cash<50:return
	a.choose=not a.choose
	a.buy=mini(g.shop_maximum(),int(a.buy))
	g.save_game()
	display()

func forecast():
	preview=not preview
	display()

func sell():
	if a.phase!="open" or selected>=0:return
	if not g.shop_book():return
	var r=a.history.back()
	g.play("till" if r.sold>0 else "stamp")
	remaining=int(r.rest)
	anim_count=int(r.sold)
	register_age=1.17 if g.moving and anim_count>0 else 0.
	display()

func receipt():
	var p=g.box(945,130,608,724,g.PAPER,g.CLEAR,1)
	var r=a.history.back()
	var dark=g.INK
	var last=a.index==4 or a.cash<20
	g.box(0,0,608,10,g.ORANGE,g.CLEAR,0,p)
	g.txt("KASSENBON",27,32,556,78,59,dark,"race",p)
	g.txt("TAG  %02d   /   "%(int(a.index)+1)+g.shop_titles[a.index].to_upper(),30,113,548,44,21,dark,"strong",p)
	var lines=[["Start",r.start],["Miete"+(" + Schild" if r.sign else ""),-r.fees],["Druck   "+str(int(r.buy))+" × 4 €",-4*r.buy],["Verkauf   %d × %d €"%[r.sold,r.price],r.revenue],["Abendkasse",r.cash]]
	for j in lines.size():
		var pair=lines[j]
		var y=181+56*j
		if j==4:g.box(25,y-4,552,3,dark,g.CLEAR,0,p)
		g.txt(pair[0],29,y,377,53,24,dark,"strong" if j==4 else "body",p)
		g.txt("%d €"%pair[1],386,y,192,53,27,dark,"strong",p,2)
	g.txt("Rohertrag   %d × %d € = %d €"%[r.sold,int(r.price)-4,r.gross],28,478,546,57,29,g.INK,"title",p)
	g.txt("Nach Standkosten bleiben %d € vor einer möglichen Spende."%[r.gross-r.fees],29,531,545,77,22,Color("3c424c"),"body",p)
	g.btn("Abschluss   ›" if last else "Tag %d planen    ›"%(a.index+2),27,628,554,70,next_day,"dark",24,p,"next")
	var info=g.box(40,727,862,127,DARK,g.CLEAR,0)
	g.txt("%d von %d Anfragen erfüllt    /    %d Hefte übrig"%[r.sold,r.want,r.rest],21,4,816,51,25,g.PAPER,"strong",info)
	var msg="Vorrat und Nachfrage haben heute genau zusammengepasst."
	if r.lost>0:msg="%d Personen gehen leer aus. Bei diesem Preis entgehen dir %d € Rohertrag."%[r.lost,r.lost*(r.price-4)]
	elif r.rest>0:msg="%d € stecken im Vorrat für morgen. Behalte das Drucklimit im Blick."%[4*r.rest]
	if last and r.rest>0:msg="Heute übrig gebliebene Hefte im Einkaufswert von %d € gehen als Spende an die Lernwerkstatt."%[4*r.rest]
	if a.cash<20 and a.index<4:msg="Du hast weniger als 20 €. Das reicht nicht für die nächste Standmiete."
	g.txt(msg,22,53,816,67,21,g.MUTED,"body",info)
	stock(int(r.rest+r.sold) if register_age>0. else int(r.rest),true)
	lamp.visible=a.sign
	price.text=str(int(r.price))+" €"

func next_day():
	if selected>=0 or not g.shop_close_day():return
	register_age=0.
	preview=false
	stock(a.stock,true)
	display()

func closing():
	stock(0,true)
	price.text="–"
	lamp.visible=a.sign
	var p=g.box(945,130,608,724,DARK,g.CLEAR,1)
	g.tag("Abschluss    /    "+str(a.wins)+" Erfolge",29,24,541,p,g.ACC.bw)
	g.txt("FEST FINANZIERT" if a.won else "LADENSCHLUSS",26,63,562,79,51,g.PAPER,"race",p)
	var gross=0
	var fees=0
	for r in a.history:
		gross+=int(r.gross)
		fees+=int(r.fees)
	var rows=[["Startkasse",160],["Rohertrag",gross],["Standkosten",-fees],["Spende aus dem Lager",-4*int(a.donation)],["Schlusskasse",a.cash]]
	for i in rows.size():
		var pair=rows[i]
		var y=148+i*54
		g.txt(pair[0],27,y,349,50,23,g.PAPER,"body",p)
		g.txt("%d €"%pair[1],364,y,213,50,26,g.SUN if i==4 else g.PAPER,"strong",p,2)
	g.line(28,424,550,p)
	var hint="Beide Ziele erreicht. Schaffst du es auch an einem anderen Stand?"
	if a.index<4:hint="Halte 20 € für den nächsten Tag frei. Verkaufe zuerst die vorhandenen Hefte."
	elif a.sold<g.shop_sales:hint="Dein Absatz war zu niedrig. Prüfe, wann ein niedrigerer Preis mehr Käufer bringt."
	elif a.cash<g.shop_goal:hint="Deine Kasse reicht noch nicht. Vermeide Restbestände am letzten Tag."
	g.txt(hint,30,432,549,89,22,g.MUTED,"body",p)
	g.btn("Gleicher Standort   ›",27,553,555,63,begin_market.bind(a.market),"gold",23,p,"again")
	g.btn("Andere Stände",27,630,273,61,choose_market,"ghost",21,p,"change")
	g.btn(g.nav_title(g.mode_origin),313,630,269,61,g.go.bind(g.mode_origin),"ghost",21,p,"done")
	var info=g.box(40,731,862,123,DARK,g.CLEAR,0)
	g.txt("%d Hefte gespendet    ·    Beste Schlusskasse   %d €"%[a.donation,a.best],24,8,810,55,26,g.SUN,"strong",info)
	g.txt("Übungsbetrieb mit vorgegebener Nachfrage und ohne Steuern.",24,65,813,43,20,g.MUTED,"body",info)

func choose_market():
	selected=int(a.market)
	select_view()

func select_view():
	g.page("run")
	g.box(0,0,1600,900,Color("0c122191"),g.CLEAR,0)
	var p=g.panel(291,150,1018,598)
	g.txt("STAND WECHSELN",34,19,947,91,67,g.PAPER,"race",p)
	g.txt("Starte mit 160 €. Verkaufe in fünf Tagen 123 Hefte und erreiche 425 € in der Kasse. Die Anfragen und Druckgrenzen sind an jedem Stand anders.",38,125,939,112,25,g.MUTED,"body",p)
	for i in 3:
		g.btn(g.shop_names[i],40+315*i,261,301,75,pick.bind(i),"gold" if i==selected else "ghost",23,p,"stand"+str(i))
	var warning="Der aktuelle Versuch wird beendet. Abgeschlossene Partien bleiben erhalten." if a.phase!="end" else "Geschaffte Ziele und frühere Erfolge bleiben erhalten."
	g.txt(warning,42,357,933,84,24,g.RED if a.phase!="end" else g.PAPER,"body",p)
	g.btn("Zurück",40,480,334,75,close_menu,"ghost",23,p,"cancel")
	g.btn("Neu starten   ›",393,480,584,75,begin_market.bind(selected),"gold",24,p,"confirm")

func pick(i):
	selected=i
	select_view()

func close_menu():
	selected=-1
	display()

func begin_market(index):
	g.shop_new(index)
	open()

func handle(code):
	if code==KEY_ESCAPE:
		if selected>=0:close_menu()
		else:g.go(g.mode_origin)
		return true
	if selected>=0:return false
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		if a.phase=="open":sell()
		elif a.phase=="receipt":next_day()
		else:return false
	elif a.phase!="open":return false
	elif code in g.PICK:set_price(g.PICK.find(code))
	elif code in [KEY_LEFT,KEY_A,KEY_MINUS,KEY_KP_SUBTRACT]:adjust(-1)
	elif code in [KEY_RIGHT,KEY_D,KEY_PLUS,KEY_KP_ADD]:adjust(1)
	elif code==KEY_B:match_stock()
	elif code==KEY_S:toggle_sign()
	elif code==KEY_P:forecast()
	else:return false
	return true

func tick(_dt):
	pass
