extends RefCounted

## AURORA interface, in 1600 × 900 logical coordinates. Text uses native
## canvas scaling at the selected display resolution. The lake remains 3D.
const Search=preload("res://aurora/search.gd")
const Scope=preload("res://aurora/scope.gd")
const Game=preload("res://aurora/expedition.gd")
const Flight=preload("res://aurora/flight.gd")
const LV=preload("res://learning/latvian.gd")
const Trails=preload("res://aurora/trails.gd")
const DARK=Color("08111ff5")
const BLUE=Color("1b3853eb")
const PALER=Color("c4d4e4")
const ORANGE=Color("ff906a")
const PAPER=Color("f9fcff")
const GREEN=Color("78ffe2")
var ref
var a:
	get:return ref.get_ref()
var game
var g
var gradients={}

func setup(control):
	ref=weakref(control)
	game=control.game
	g=control.g

func t(de,en):
	return en if g.english else de

func focus(key):
	if g.keys.keyboard and key in g.hooks:g.keys.select(g.hooks[key])

func shade(wide=false):
	if not gradients.has(wide):
		var texture=GradientTexture2D.new()
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0.,.39 if not wide else .55,.58 if not wide else .75,1.])
		ramp.colors=PackedColorArray([Color("040b19ff"),Color("08142af5"),Color("16294446"),Color("121b3500")])
		texture.gradient=ramp
		texture.width=512
		texture.height=1
		gradients[wide]=texture
	var image=TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.texture=gradients[wide]
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.place(image,0,0,1600,900)
	if not g.saved_ok:g.txt(t("Lokales Speichern fehlgeschlagen","Local save failed"),435,1,730,34,19,g.RED,"strong",null,1)

func top(caption,back,wide=false):
	shade(wide)
	var b=g.btn("",55,43,65,58,back,"dark",22,null,"aur_back")
	g.glyph("back",15,12,34,34,g.SUN,b,3.)
	g.tag(caption,143,58,805,null,GREEN)
	var badge=g.box(1427,41,111,63,DARK,g.CLEAR,1)
	g.glyph("logo",28,7,55,49,g.SUN,badge)
	if game.run and not a.view.begins_with("post_"):
		var list=g.box(987,41,423,63,DARK,g.CLEAR,0)
		g.txt("%05d"%int(game.run.score),16,1,105,58,31,PAPER,"race",list,1)
		for j in 5:
			var done=j<game.run.results.size()
			var color=GREEN if done else (g.SUN if j==game.run.leg else Color("69788d"))
			g.box(139+j*53,28,44,7,color,g.CLEAR,0,list)

func toggle(x,y,w):
	var name=t("Flughilfe","Guidance")+"   /   "+(t("An","On") if a.guide else t("Aus","Off"))
	var b=g.btn("F    "+name,x,y,w,61,a.toggle_guide,"teal" if a.guide else "dark",20,null,"aur_guide")
	b.tooltip_text=t("Ohne Lenkeingabe geht es zum nächsten Licht. Eigener Rekord.","Steer automatically when you release the keys. Separate record.")

func star_count():
	return t("1 Stern","1 star") if game.info.stars==1 else t("%d Sterne","%d stars")%game.info.stars

func menu():
	var has=not game.run.is_empty()
	top(t("FLUX    /    Rettungsflug","FLUX    /    Rescue flight"),g.go.bind(a.origin))
	var title=g.txt("AURORA",47,105,800,195,160,PAPER,"race")
	title.autowrap_mode=TextServer.AUTOWRAP_OFF
	g.glyph("rush",591,170,86,74,g.SUN,null,4.)
	var subtitle=t("Fünf Orte im Dunkeln. Bring das Licht zurück.","Five stations in the dark. Bring back the light.")
	g.txt(subtitle,59,304,688,66,29,g.SUN,"strong")
	var brief=t("Löse Funksprüche, sammle Licht über dem See und weiche dem Sturm aus. Jeder Ort leuchtet auf, wenn du ankommst.","Solve radio calls, collect light over the lake and dodge the storm. Watch each station light up when you arrive.")
	if game.info.focus==Search.CHANNEL:
		brief=t("Finde die richtige Person und den Messwert auf dem Radar. Melde dich auf Deutsch, Englisch oder Lettisch. Dann fliegst du die Lieferung.","Locate each contact and reading on the radar. Reply in German, English or Latvian, then deliver the cargo.")
	if has:
		brief=t("Dein nächstes Ziel ist %s. Dein Auftrag und alle bisherigen Punkte sind gespeichert.","Next stop, %s. Your mission and score are saved.")%a.name_of(game.run.leg)
	g.txt(brief,60,378,647,112,24,PALER,"body")
	if not has:
		g.tag(t("Dein Funkkanal    /    1 bis 7","Radio channel    /    1 to 7"),59,516,670,null,GREEN)
		for i in 6:
			var f="" if i==0 else Game.SUBJECTS[i-1]
			var label=str(i+1)+"    "+a.subject(f)
			g.btn(label,57+220*(i%3),561+65*int(i/3),209,55,a.focus.bind(i),"teal" if i==game.info.focus else "ghost",21,null,"aur_focus"+str(i))
		var hunt="7    /    "+t("Suchflug    ·    Zwei Hinweise","Beacon hunt    ·    Two clues")
		g.btn(hunt,1035,674,505,70,a.focus.bind(Search.CHANNEL),"teal" if game.info.focus==Search.CHANNEL else "dark",23,null,"aur_focus6")
	else:
		var p=g.box(57,514,649,166,BLUE,g.CLEAR,0)
		g.tag(t("Aktueller Flug","Current flight")+"    /    %02d   –   05"%(game.run.leg+1),23,18,603,p,GREEN)
		g.txt(a.name_of(game.run.leg),22,55,385,75,38,PAPER,"title",p)
		g.btn(t("Aufgeben   /   X","Abandon   /   X"),420,60,205,64,a.abandon,"dark",20,p,"aur_reset")
	var label=t("Weiterfliegen","Continue") if has else t("Ersten Ort anfliegen","Start the rescue")
	if not has and game.info.focus==Search.CHANNEL:label=t("Suchflug starten","Start the hunt")
	g.btn(label+"    /    Enter    ›",56,704,650,80,a.start,"gold",26,null,"aur_start")
	toggle(56,799,243)
	g.btn("L    /    Hangar",310,799,170,61,a.logbook,"dark",21,null,"aur_log")
	trail_link(490,799,216)
	var info=g.btn("",1035,758,505,99,a.logbook,"dark",22,null,"aur_hangar")
	g.box(0,0,5,99,a.color(),g.CLEAR,0,info)
	g.tag("SK–07    /    "+a.paint_name(game.info.paint),24,10,445,info,a.color())
	var flights=t("1 Ort versorgt","1 station powered") if game.info.flights==1 else t("%d Orte versorgt","%d stations powered")%game.info.flights
	g.txt(star_count()+"    ·    "+flights,24,41,392,46,22,PAPER,"strong",info)
	g.glyph("arrow",444,34,34,33,a.color(),info)
	a.post.link(1035,130,505)
	focus("aur_start")

func logbook():
	top(t("AURORA    /    Lackierungen","AURORA    /    Liveries"),a.menu)
	g.txt(t("HANGAR","HANGAR"),50,130,710,108,90,PAPER,"race")
	var valleys=t("1 Tal versorgt","1 valley restored") if game.info.wins==1 else t("%d Täler versorgt","%d valleys restored")%game.info.wins
	g.txt(star_count()+"    /    "+valleys,57,260,689,63,29,g.SUN,"strong")
	for i in 5:
		var available=i<=a.unlocked() if i<4 else a.Returns.has_comet(game.info)
		var b=g.btn("",56,333+77*i,661,68,a.paint.bind(i),"teal" if game.info.paint==i else ("ghost" if available else "off"),23,null,"paint"+str(i))
		g.box(20,16,40,36,a.COLORS[i],g.CLEAR,0,b)
		g.txt("%d     "%(i+1)+a.paint_name(i),79,1,312,65,26,PAPER,"strong",b)
		var status=t("Ausgewählt","Selected") if game.info.paint==i else t("Verfügbar","Available")
		if not available:status=t("1 Sternbild","1 constellation") if i==4 else t("Ab %d Sternen","At %d stars")%a.REQUIRED[i]
		g.txt(status,398,1,236,65,21,a.COLORS[i] if available else PALER,"strong",b,2)
	var desc=t("Ein Stern pro Ort. Ein weiterer für den ersten Versuch ohne Hilfe. Für den dritten brauchst du mindestens 85 % der Lichter ohne Treffer und ohne Flughilfe.","One star per station, one for an unaided first answer, one for 85% of lights with no storm hits or guidance.")
	g.txt(desc,57,721,682,139,23,PALER,"body")
	var key=("guide-" if a.guide else "pilot-")+str(int(game.info.focus))
	var rec=game.info.best.get(key,0)
	var label=a.channel()
	var badge=g.box(997,723,544,134,DARK,g.CLEAR,0)
	g.tag(t("Rekord","Record")+"   /   "+label+"   /   "+(t("Hilfe","Guided") if a.guide else t("Selbst","Manual")),24,15,501,badge,GREEN)
	g.txt("%05d"%rec,21,43,440,79,56,g.SUN,"race",badge)
	trail_link(997,641,544)
	a.post.link(997,130,544)
	focus("paint"+str(int(game.info.paint)))

func trail_link(x,y,width):
	var label="B    /    "+t("Spuren","Trails")+"    "+str(game.info.trails.size())+"/5"
	g.btn(label,x,y,width,61,a.trails,"teal" if a.new_trails else "dark",20,null,"aur_trails")

func trails():
	top(t("AURORA    /    Werkstatt","AURORA    /    Workshop"),a.menu)
	g.txt(t("LICHTSPUREN","LIGHT TRAILS"),52,108,802,112,83,PAPER,"race")
	g.txt(t("Übe ein Fach, um seine Farbe freizuschalten. Jede Spur ist rein optisch.","Practise a subject to unlock its colour. Trails are purely cosmetic."),58,224,818,77,23,PALER,"body")
	var selected=game.info.wake
	for i in Trails.IDS.size():
		var id=Trails.IDS[i]
		var unlocked=id in game.info.trails
		var active=selected==id
		var target=t("Anlegen","Equip") if unlocked else t("Zur Übung","Practise")
		if id in a.new_trails:target=t("Neu","New")+"    ›"
		if active:target=t("Aktiv","Active")
		var col=Trails.COLORS[i]
		var b=g.btn("",55,315+94*i,809,84,a.equip.bind(id),"teal" if active else "ghost",21,null,"wake"+str(i))
		g.box(0,0,6,84,col,g.CLEAR,0,b)
		var key=g.box(22,18,48,48,col,g.CLEAR,1,b)
		g.txt(str(i+1),0,-1,48,48,23,g.INK,"strong",key,1)
		var line=a.subject(id)+"    /    "+Trails.NAMES[i][int(g.english)]
		if not unlocked and id in ["de","lv"]:line+="    "+str(Trails.count(g.s,id))+"/4"
		g.txt(line,89,6,539,36,23,PAPER,"strong",b)
		g.txt(Trails.RULES[i][int(g.english)],89,37,560,39,19,PALER,"body",b)
		g.txt(target,654,3,133,78,20,col,"strong",b,2)
	var hint=t("Die Farbe zeigt, dass du geübt hast. Für Englisch und BWRW zählt die gespeicherte Vortragszeit.","The colour rewards practice. English and BWRW use the speaking time you log.")
	var notes=g.box(932,701,606,155,DARK,g.CLEAR,0)
	g.tag(t("Deine Sammlung","Your collection")+"    /    "+str(game.info.trails.size())+"    –    05",21,13,558,notes,GREEN)
	g.txt(hint,22,47,561,95,21,PALER,"body",notes)
	g.btn("0    /    "+t("Standard","Default"),55,797,363,61,a.equip.bind(""),"teal" if selected=="" else "dark",21,null,"wake_default")
	g.btn("Esc    /    Hangar",430,797,434,61,a.menu,"dark",21,null,"aur_hangar")
	focus("wake_default" if selected=="" else "wake"+str(Trails.IDS.find(selected)))

func routes():
	var run=game.run
	top("AURORA    /    "+t("Flug","Leg")+"    %02d   –   05"%(run.leg+1),a.menu)
	g.txt(a.name_of(run.leg).to_upper(),51,121,904,102,72,PAPER,"race")
	var title=t("Funkkanal","Channel")+"    /    "+a.subject(game.route())
	g.txt(title,57,239,715,51,26,GREEN,"strong")
	g.txt(t("Welchen Auftrag übernimmst du?","Which call will you take?"),58,297,764,73,30,PAPER,"strong")
	for i in 2:
		var msg=run.offers[i]
		var col=ORANGE if i else GREEN
		var b=g.btn("",55,392+181*i,761,166,a.choose.bind(i),"ghost",22,null,"route"+str(i))
		g.box(0,0,6,166,col,g.CLEAR,0,b)
		var key=g.box(21,27,64,64,col,g.CLEAR,2,b)
		g.txt(g.bindings.pick(2 if i else 0),0,-2,64,65,32,g.INK,"strong",key,1)
		g.tag(t("Sturmroute    /    +120 Punkte","Storm route    /    +120 points") if i else t("Geschützte Route","Sheltered route"),107,13,596,b,col)
		g.txt(msg.title,106,43,612,66,32,PAPER,"title",b)
		var method={"number":t("Berechnen","Calculate"),"text":t("Ergänzen","Fill in"),"tiles":t("Zusammensetzen","Rebuild")}[msg.kind]
		if msg.has("scan"):method="Radar    /    "+a.subject(msg.domain)
		var needed=Flight.quota(run.leg,i)
		g.txt(method+"    ·    "+t("%d von %d Lichtern nötig","Need %d of %d lights")%[needed,14+2*run.leg],107,107,586,46,22,PALER,"body",b)
		g.glyph("chev",710,66,25,30,col,b)
	g.txt(t("Beim ersten Mal richtig? Du startest mit einem Licht und voller Energie.","Right on your first try? Start with one light and a full boost tank."),57,759,758,98,22,PALER,"body")
	focus("route0")

func caption():
	return "AURORA    /    "+a.name_of(game.run.leg)+"    /    "+a.subject(game.route())

func radar():
	var c=game.card().scan
	var run=game.run
	var retry=run.status=="scan_retry"
	top(caption(),a.menu,true)
	var title=t("FUNKORTUNG","BEACON HUNT") if not retry else t("SIGNAL PRÜFEN","CHECK THE SIGNAL")
	g.txt(title,52,109,739,107,73,ORANGE if retry else PAPER,"race")
	var call=t("Kontakt    /    Spalte","Contact    /    Column")
	var measure=t("Messwert    /    Zeile","Reading    /    Row")
	for i in 2:
		var y=235+224*i
		var text=c.task if i==0 else c.reading
		var tone=GREEN if not i else g.SUN
		var tag=call if i==0 else measure
		if retry:
			var match_col=int(run.pin)%3==int(c.col)
			var match_row=int(int(run.pin)/3)==int(c.row)
			tone=GREEN if (match_col if i==0 else match_row) else ORANGE
			text=c.col_why if i==0 else c.row_why
			tag+="    ·    "+(c.cols[int(c.col)] if i==0 else c.rows[int(c.row)])
		var card=g.box(56,y,735,207,DARK,g.CLEAR,0)
		g.box(0,0,5,207,tone,g.CLEAR,0,card)
		g.tag(tag,25,14,685,card,tone)
		g.txt(text,25,46,687,148,24,PAPER,"body",card)
	var panel=g.box(831,142,710,712,Color("071526f5"),Color("416076"),1)
	g.box(0,0,710,5,GREEN,g.CLEAR,0,panel)
	var dial=Scope.new()
	g.place(dial,8,7,694,604,panel)
	var keys=[]
	for i in 9:
		var at=Scope.location(i)-Scope.HOT*.5
		var control=g.btn("",8+at.x,7+at.y,Scope.HOT.x,Scope.HOT.y,a.pin.bind(i),"blank",20,panel,"pin"+str(i))
		control.disabled=retry
		control.mouse_default_cursor_shape=Control.CURSOR_ARROW if retry else Control.CURSOR_POINTING_HAND
		keys.append(control)
	dial.setup(g.face.strong,c,keys,g.moving,int(run.pin) if retry else -1)
	g.line(28,597,652,panel)
	if retry:
		g.txt(Search.location(c),22,606,663,79,31,GREEN,"strong",panel,1)
		g.txt(t("Das Raster wechselt. Finde dieselbe Person und denselben Wert noch einmal.","The grid will change. Find the same contact and value again."),56,674,743,82,22,PALER,"body")
		g.btn(t("Erneut orten","Locate again")+"    /    Enter    ›",55,775,736,80,a.retry_pin,"gold",24,null,"relock")
		focus("relock")
	else:
		g.txt(t("Pfeile    /    Kontakt und Messwert anpeilen","Arrows    /    Line up the contact and the reading"),22,606,667,43,22,PAPER,"strong",panel,1)
		g.txt(t("Enter    /    Ziel bestätigen","Enter    /    Lock on"),22,647,667,41,23,g.SUN,"strong",panel,1)
		if run.scan_help:
			g.txt(c.col_hint+"\n"+c.row_hint,57,683,728,164,22,PALER,"body")
		else:
			var why=t("Ein Versuch ohne Hilfe bringt den Startbonus.","A first try without help earns the launch bonus.")
			if run.scan_misses:why=t("Die erste Ortung zählt für den Bonus.","Only the first attempt counts for the bonus.")
			g.txt(why,58,689,731,66,21,PALER,"body")
			g.btn(t("Hinweise   /   F1","Hints   /   F1"),55,775,401,77,a.reveal,"dark",22,null,"scan_tip")
		g.keys.select(keys[4])

func problem():
	var m=game.card()
	var tiles=m.kind=="tiles"
	top(caption(),a.menu,true)
	g.txt(m.title.to_upper(),52,115,1024,99,63,PAPER,"race")
	g.txt(m.prompt,56,223,942,148,26,PAPER,"body")
	g.txt(m.ask,57,377,932,89,25,GREEN,"strong")
	if tiles:
		var response=game.assembled()
		var strip=g.box(55,478,940,93,BLUE,g.CLEAR,1)
		g.txt(response if response else t("Wähle die Satzteile in der richtigen Reihenfolge.","Pick the fragments in order."),20,1,901,90,25,g.SUN if response else PALER,"strong",strip)
		var next_slot=-1
		for i in 4:
			var which=int(m.order[i])
			var used=game.run.tiles.any(func(n):return int(n)==which)
			if not used and next_slot<0:next_slot=i
			var b=g.btn("",55+476*(i%2),588+86*int(i/2),464,73,a.tile.bind(i),"off" if used else "ghost",22,null,"part"+str(i))
			g.txt(OS.get_keycode_string(g.GAME_KEYS[i]),10,0,45,73,22,PALER if used else g.SUN,"strong",b,1)
			g.txt(m.parts[which],65,0,391,73,23,Color("798798") if used else PAPER,"strong",b)
		g.btn(t("Zurück    /    Rücktaste","Undo    /    Backspace"),55,783,420,65,a.undo,"dark" if game.run.tiles else "off",20,null,"aur_undo")
		if next_slot>=0:focus("part"+str(next_slot))
	else:
		a.editor=g.field(55,507,654,89,t("Zahl","Number") if m.kind=="number" else t("Deine Antwort","Your answer"),a.draft)
		a.editor.max_length=32
		a.editor.caret_column=a.draft.length()
		a.editor.add_theme_font_size_override("font_size",32)
		a.editor.text_changed.connect(a.changed)
		a.editor.text_submitted.connect(a.submit)
		g.btn("Enter    ›",724,507,264,89,a.submit,"gold",25,null,"aur_submit")
		var note=t("Richtige Zahlen starten sofort die Übergabe.","Correct numbers go straight to dispatch.") if m.kind=="number" else t("Schreibweise und Satzzeichen beachten.","Check spelling and punctuation.")
		a.tip=g.txt(note,56,608,930,65,21,PALER,"body")
		if m.kind=="text" and game.route() in ["de","lv"]:
			var accents=LV.LETTERS if game.route()=="lv" else "äöüß"
			for i in accents.length():
				g.btn(accents[i],55+i*72,686,61,55,a.type_symbol.bind(i),"ghost",23,null,"special"+str(i))
		a.editor.grab_focus()
	if game.run.help:
		var p=g.box(1035,545,505,304,DARK,g.CLEAR,0)
		g.box(0,0,505,6,ORANGE,g.CLEAR,0,p)
		g.tag(t("Funkhilfe","Radio hint"),24,20,459,p,ORANGE)
		g.txt(m.hint,24,63,451,149,22,PAPER,"strong",p)
		g.txt(t("Der Bonus für den ersten Versuch entfällt.","First-try bonus is off for this call."),24,216,455,71,20,PALER,"body",p)
	else:
		g.btn(t("Hinweis   /   F1","Hint   /   F1"),535 if tiles else 55,783,459 if tiles else 420,65,a.reveal,"dark",21,null,"aur_hint")
	if m.has("scan"):
		var p=g.box(1035,150,505,126,DARK,g.CLEAR,0)
		g.tag(t("Signal gefunden","Signal locked"),23,17,460,p,GREEN)
		g.txt(Search.location(m.scan),22,49,463,61,28,PAPER,"strong",p)
		if not game.run.help:
			var proof=g.box(1035,486,505,367,DARK,g.CLEAR,0)
			g.tag(t("So passt es zusammen","How the clues fit"),23,18,460,proof,GREEN)
			g.txt(m.scan.col_why,24,51,463,143,21,PAPER,"body",proof)
			g.line(23,202,458,proof)
			g.txt(m.scan.row_why,24,213,463,141,21,PAPER,"body",proof)

func answer():
	var m=game.card()
	return g.decimal(str(m.answers[0])) if m.kind=="number" else str(m.answers[0])

func repair():
	top(caption(),a.menu,true)
	g.txt(t("FUNK PRÜFEN","CHECK THE CALL"),51,118,994,112,78,ORANGE,"race")
	g.txt(game.card().prompt,58,250,933,146,24,PALER,"body")
	g.tag(t("So passt es","A matching answer"),56,418,932,null,GREEN)
	g.txt(answer(),54,454,943,104,34,PAPER,"strong")
	g.line(57,568,936)
	g.txt(game.card().why,57,585,945,141,24,PAPER,"body")
	g.btn(t("Noch einmal lösen","Try it from memory")+"    /    Enter    ›",55,771,711,81,a.redo,"gold",24,null,"aur_fix")
	focus("aur_fix")

func ready():
	top(caption(),a.menu)
	var good=game.run.clean
	g.txt(t("FREIGABE","CLEARED"),50,130,778,112,88,g.SUN,"race")
	g.tag(t("Erster Versuch    /    +1 Licht","First try    /    +1 light") if good else t("Auftrag gelöst","Call resolved"),58,263,726,null,GREEN)
	g.txt(game.card().payoff,57,297,711,105,29,PAPER,"strong")
	g.txt(game.card().why,58,405,704,158,22,PALER,"body")
	var box=g.box(56,591,727,135,BLUE,g.CLEAR,0)
	g.txt(g.bindings.directions(g.english,true),22,10,682,54,23,GREEN,"strong",box)
	var goal=Flight.quota(game.run.leg,game.run.choice)
	g.txt(t("Sammle %d Lichter. Kreuze kosten Licht. Schub zieht Lichter an und schützt vor dem Sturm.","Collect %d lights. Crosses cost one. Boost attracts lights and blocks storms.")%goal,22,61,682,65,21,PAPER,"body",box)
	g.btn(t("Abheben","Take off")+"    /    Enter   ›",55,770,728,83,a.launch,"gold",25,null,"aur_launch")
	toggle(1162,792,380)
	focus("aur_launch")

func arrival(success):
	var r=game.run
	var level=r.leg
	var p=g.box(884,86,657,724,DARK,g.CLEAR,0)
	g.box(0,0,657,7,g.SUN if success else ORANGE,g.CLEAR,0,p)
	g.tag("AURORA    /    "+a.name_of(level),31,33,581,p,GREEN)
	g.txt((t("LICHT AN","LIGHTS ON") if success else t("ZU WENIG LICHT","LOW POWER")),28,76,595,99,66,PAPER,"race",p)
	if success:
		var result=r.results.back()
		for i in 3:
			var col=g.SUN if result.stars>i else Color("4a586d")
			var medal=g.box(33+i*80,193,68,64,col,g.CLEAR,0,p)
			g.glyph("bolt",16,11,36,41,g.INK,medal)
		g.txt("+%d"%result.score,294,171,320,99,58,g.SUN,"race",p,2)
		g.txt(t("%d / %d gesammelt    ·    %d Sturmtreffer","%d / %d collected    ·    %d storm hits")%[result.picked,result.n,result.hits],34,284,591,64,23,PAPER,"strong",p)
		var message=t("Der Ort hat wieder Strom. Dein erster Versuch und deine Fluglinie zählen getrennt.","The lights are back. Your first answer and your flight each count separately.")
		if result.stars>=3:message=t("Drei Sterne. Ohne Funkhilfe gelöst, kein Sturmtreffer und mindestens 85 % der Lichter gesammelt.","Three stars. No hint, no storm hit and at least 85% of lights collected.")
		elif not result.first:message=t("Die Lieferung ist da. Beim nächsten ersten Treffer startest du mit einem zusätzlichen Licht.","Delivery complete. Next time a correct first answer gives you an extra light.")
		if result.has("station"):message=t("Geliefert an   ","Delivered to   ")+result.station
		g.txt(message,34,358,588,117,23,PALER,"body",p)
		var line=t("Nächstes Ziel    /    ","Next stop    /    ")+a.name_of(mini(level+1,4)) if level<4 else t("Alle fünf Orte versorgt","Five stations restored")
		if a.last_unlock>0:line=t("Neue Lackierung    /    ","New livery    /    ")+a.paint_name(a.last_unlock)
		g.txt(line,33,495,588,69,25,GREEN,"strong",p)
		var label=t("Zum nächsten Ort","Next station") if level<4 else t("Ergebnis","Results")
		g.btn(label+"    /    Enter    ›",31,606,595,83,a.advance,"gold",24,p,"aur_next")
		focus("aur_next")
	else:
		var m=a.plane
		g.txt(t("%d von %d Lichtern","%d of %d lights")%[m.energy(),m.goal],32,190,595,76,40,ORANGE,"title",p)
		g.txt(t("Dein Funkspruch bleibt gelöst. Halte die Schubtaste kurz vor einem Kreuz, um den Schild zu aktivieren. Wenn du nicht lenkst, kann dir die Flughilfe helfen.","Your radio call stays solved. Hold boost just before a cross to activate your shield. Guidance can steer when you release the keys."),33,292,586,175,24,PAPER,"body",p)
		g.btn(t("F   /   Flughilfe","F   /   Guidance")+"    "+(t("An","On") if a.guide else t("Aus","Off")),31,496,595,76,a.toggle_guide,"teal" if a.guide else "ghost",23,p,"aur_guide")
		g.btn(t("Erneut abheben","Retry flight")+"    /    Enter   ›",31,605,595,83,a.launch,"gold",24,p,"aur_retry")
		focus("aur_retry")
	g.btn(t("Esc    /    Hangar","Esc    /    Hangar"),53,45,264,64,a.menu,"dark",21,null,"aur_back")

func win():
	var result=game.last
	top(t("Aurora    /    Alle Orte versorgt","Aurora    /    The valley is lit"),a.menu)
	g.txt(t("TAL ERHELLT","VALLEY LIT"),48,125,863,123,91,g.SUN,"race")
	g.txt(t("%05d Punkte    /    %d von 15 Sternen","%05d points    /    %d of 15 stars")%[result.score,result.stars],59,257,774,63,29,PAPER,"strong")
	for i in result.results.size():
		var item=result.results[i]
		var line=g.box(57,345+i*64,755,57,BLUE,g.CLEAR,1)
		g.txt(a.name_of(i),16,0,285,56,22,PAPER,"strong",line)
		g.txt(a.subject(item.domain),305,0,153,56,21,GREEN,"strong",line)
		g.txt(t("Direkt","First try") if item.first else t("Geübt","Practised"),479,0,140,56,19,PALER,"body",line)
		g.txt("%d / 3"%item.stars,636,0,92,56,23,g.SUN,"strong",line,2)
	var stat=t("Mit Flughilfe","Guided") if result.assist else t("Selbst gelenkt","Manual")
	if result.record:stat+="    /    "+t("Persönlicher Rekord","Personal best")
	g.txt(stat,58,673,762,65,24,g.GREEN,"strong")
	g.btn(t("Hangar","Hangar"),56,765,268,82,a.logbook,"ghost",24,null,"aur_log")
	g.btn(t("Neue Route","New route")+"   /   Enter   ›",341,765,471,82,a.restart,"gold",24,null,"aur_again")
	a.post.link(966,132,573,true)
	focus("aur_again")

func pause_panel():
	g.box(0,0,1600,900,Color("07102097"),g.CLEAR,0)
	var panel=g.box(340,222,920,450,DARK,g.CLEAR,1)
	g.tag(caption(),37,35,800,panel,GREEN)
	g.txt(t("PAUSE","PAUSED"),33,77,826,107,81,PAPER,"race",panel)
	g.txt(t("Zurück im Hangar bleibt dein Auftrag gelöst. Du fliegst die Etappe dann von vorn.","Returning to the hangar keeps the call solved. You will fly this leg from the start."),37,189,822,100,24,PALER,"body",panel)
	g.btn(t("Zum Hangar","Hangar"),36,321,312,80,a.menu,"ghost",22,panel,"aur_dock")
	g.btn(t("Weiter","Resume")+"    /    Enter    ›",365,321,515,80,a.resume,"gold",23,panel,"aur_resume")
	focus("aur_resume")

func confirm():
	top("AURORA",a.menu)
	g.txt(t("FLUG AUFGEBEN?","END THIS RUN?"),53,236,814,115,75,ORANGE,"race")
	g.txt(t("Die aktuelle Route und ihre Punkte verfallen. Verdiente Sterne, Lackierungen und bisherige Rekorde bleiben erhalten.","The current route and its score will be lost. Stars, liveries and earlier records stay with you."),56,384,688,157,25,PAPER,"body")
	g.btn(t("Aufgeben","Abandon"),55,659,320,85,a.reset,"bad",24,null,"aur_abandon")
	g.btn(t("Behalten","Keep run"),393,659,365,85,a.menu,"gold",24,null,"aur_keep")
	focus("aur_keep")
