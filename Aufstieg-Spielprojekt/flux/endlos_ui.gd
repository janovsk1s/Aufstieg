extends RefCounted

const L=preload("res://flux/strecken.gd")

static func show(m):
	match m.menu:
		"infinite":start_view(m)
		"distance":ranking(m)
		"survived":end_view(m)

static func toggle(m):
	m.records.choose(not m.records.turbo)
	m.records.save()
	m.g.play("full" if m.records.turbo else "hoover",-3.,1.16)
	m.display()
	if m.g.keys.keyboard and m.menu=="infinite":m.g.keys.select(m.g.hooks.flux_start)

static func start_view(m):
	var g=m.g
	var fast=m.records.turbo
	m.logo()
	m.hangar_button(true)
	m.League.launch(m,1152,592,388)
	g.language_button(512,37,217,58)
	m.little("N    /    "+m.runner_name(m.records.user),740,260,m.panel.bind("name"),"flux_name")
	m.little(g.loc("T    /    Bestweiten"),1012,243,m.panel.bind("distance"),"flux_times")
	m.little(g.loc("Esc    /    Levelwahl"),1267,280,m.panel.bind("levels"),"flux_back")
	g.tag(g.loc("FLUX Run    /    Reaktionstraining"),63,151,603,null,m.BLUE)
	g.txt(g.loc("ENDLOS"),48,170,865,181,150,g.PAPER,"race")
	g.glyph("rush",661 if g.english else 591,212,111,93,g.SUN,null,4.)
	g.txt(g.loc("Jeder Start hat eine neue Folge. Zwölf Hindernisse pro Welle, wechselnder Takt. Wann die Krone angreift, bleibt offen."),65,367,720,99,26,g.PAPER,"strong")
	var panel=g.box(62,481,719,172,m.DARK,g.CLEAR,0)
	g.box(0,0,7,172,m.BLUE,g.CLEAR,0,panel)
	g.tag(g.loc("Erst die Richtung, dann das Tempo"),26,15,671,panel,m.BLUE)
	g.txt(g.loc("Reagiere auf das Signal. Nur eine passende erste Taste und ein gelungenes Ausweichen liefern eine Zeit. Konter zählen für die Strecke."),27,53,653,105,22,g.PAPER,"body",panel)
	var best=m.records.best_distance()
	var note=g.loc("Deine erste Strecke wartet.") if best.is_empty() else g.loc("Dein Rekord     %d m     /     Welle %02d")%[best.metres,best.wave]
	g.txt(note,64,664,764,66,27,g.SUN,"strong")
	g.btn(g.loc("Starten    /    Enter    ›"),62,750,404,84,m.start_infinite,"gold",26,null,"flux_start")
	g.btn("V    /    "+(g.loc("Vollgas    ·    1 Leben") if fast else g.loc("Normal    ·    3 Leben")),480,750,373,84,toggle.bind(m),"teal" if fast else "dark",23,null,"flux_turbo")
	g.txt(g.bindings.directions(g.english).replace("Boost","Counter" if g.english else "Konter").replace("boost","counter"),64,839,878,48,20,g.MUTED,"strong")

static func end_view(m):
	var g=m.g
	var r=g.runner
	var d=r.reaction
	m.logo()
	m.little(g.loc("T    /    Bestweiten"),1012,243,m.panel.bind("distance"),"flux_times")
	m.little(g.loc("Esc    /    Endlos"),1267,280,m.panel.bind("infinite"),"flux_back")
	g.tag((g.loc("Vollgas") if r.turbo else g.loc("Endlos"))+g.loc("    /    Welle %02d    /    ")%r.wave+L.clock(r.result_ms,g.english),63,133,729,null,m.BLUE)
	g.txt("%d M"%r.total_metres(),53,163,855,139,112,g.PAPER,"race")
	var status=g.loc("Neuer Streckenrekord") if m.result.record else (g.loc("Lauf gewertet") if r.completed>0 else g.loc("Noch kein Hindernis"))
	if not r.banked:status+="     /     "+m.last_attacker(r).capitalize()+g.loc(" hat dich erwischt")
	g.txt(status,64,307,839,65,28,g.SUN,"strong")
	var panel=g.box(63,398,774,256,m.DARK,g.CLEAR,0)
	for i in 3:
		var x=22+245*i
		g.tag([g.loc("Reaktion"),g.loc("Erste Wahl"),g.loc("Beste Serie")][i],x,19,220,panel,g.MUTED)
		g.txt([d.time_label(),d.rate(),str(d.best)][i],x-1,45,230,71,51,m.BLUE if i==0 else g.PAPER,"race",panel)
	g.line(23,125,722,panel)
	g.txt(g.loc("%d von %d direkt richtig     /     %d zu früh     /     %d ohne Wertung")%[d.correct,d.trials,d.early,d.excluded],24,132,728,54,22,g.PAPER,"strong",panel)
	g.txt(g.loc("Median der letzten 101 Treffer. Pausen und Konter bleiben außen vor."),24,180,725,60,19,g.MUTED,"body",panel)
	if m.world.fleet.attempts:
		var pairs=g.box(972,761,572,67,m.DARK,g.CLEAR,0)
		g.txt(m.double_result(),11,0,550,67,22,m.BLUE,"strong",pairs,1)
	var tip=m.last_advice(r) if not r.banked else g.loc("Der nächste Lauf hat neue Gegnerfolgen.")
	g.txt(tip,64,665,749,75,23,g.PAPER,"strong")
	g.btn(g.loc("Nochmal    /    Enter    ›"),62,757,401,80,m.start_infinite,"gold",26,null,"flux_next")
	g.btn(g.loc("Endlos    /    Esc"),478,757,359,80,m.panel.bind("infinite"),"dark",22,null,"flux_again")

static func ranking(m):
	var g=m.g
	var p=g.panel(163,63,1274,774)
	g.tag(g.loc("Endlos   /   ")+(g.loc("Vollgas") if m.records.turbo else "Normal")+g.loc("    /    Dieser PC"),39,28,742,p,g.SUN)
	g.txt(g.loc("BESTWEITEN"),35,64,723,107,81,g.PAPER,"race",p)
	g.btn(g.loc("V   /   Modus"),747,60,205,69,toggle.bind(m),"ghost",22,p,"flux_turbo")
	g.btn(g.loc("Esc   /   Zurück"),969,60,262,69,m.panel.bind("infinite"),"gold",23,p,"flux_back")
	var board=m.records.survival[int(m.records.turbo)]
	var slots=[11,96,335,515,682,836,1010,1180]
	for i in 7:g.tag([g.loc("Rang"),"Name",g.loc("Strecke"),g.loc("Welle"),g.loc("Erste Wahl"),"Median",g.loc("Punkte")][i],39+slots[i],190,slots[i+1]-slots[i],p,g.MUTED)
	if board.is_empty():
		g.txt(g.loc("Schaffe ein Hindernis und beende den Lauf, um hier zu stehen."),42,295,1191,117,30,g.PAPER,"strong",p,1)
	else:
		var list=g.scrollarea(38,232,1204,434,maxi(423,board.size()*70),p)
		for index in board.size():
			var r=board[index]
			var row=g.box(0,70*index,1178,65,g.TEAL if r.name==m.records.user else Color("232936"),g.CLEAR,0,list)
			var values=["%02d"%(index+1),m.runner_name(r.name),"%d m"%r.metres,"%02d"%r.wave,"%d %%"%roundi(r.correct*100./r.trials) if r.trials>0 else "–","%d ms"%r.median if r.median else "–",str(r.score)]
			for j in 7:g.txt(values[j],slots[j],1,slots[j+1]-slots[j]-6,62,25,g.SUN if j==2 else g.PAPER,"strong",row)
	g.txt(g.loc("Pro Name zählt die weiteste Strecke. Bei Gleichstand entscheiden zuerst die Trefferquote und dann die Punkte."),41,684,1195,64,20,g.MUTED,"body",p)
