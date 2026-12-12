extends RefCounted
## Compact local activity report. Only verifiable first answers contribute
## to accuracy. The market and free writing are shown as time only.
var kind=""
var subject=""
var offset=0

func open(g,pace):
	pace.prune()
	kind="sprint" if pace.profile.rows.is_empty() else pace.profile.rows.back().kind
	subject=""
	offset=0
	display(g,pace)

func show_saved(g,pace):
	pace.prune()
	g.layout_header(g.loc("FÜR SPÄTER"),g.loc("Wähle einen Entwurf. Die aktive Zeit läuft ab der letzten Stelle weiter."),"timing")
	g.btn(g.loc("Zum Startmenü"),1110,39,305,65,g.go.bind("home"),"ghost",23,null,"home")
	var all=pace.profile.saved
	if all.is_empty():
		g.txt(g.loc("Hier findest du Aufgaben, die du über die Uhr für später speicherst."),60,298,1480,100,33,g.PAPER,"strong",null,1)
		g.btn(g.loc("Zum Stadtplan   ›"),612,464,376,73,g.go.bind("map"),"gold",23,null,"map")
		return
	var inner=g.scrollarea(53,200,1498,665,all.size()*108)
	for j in all.size():
		var v=all[j]
		var b=g.btn("",2,107*j,1459,94,pace.open_saved.bind(v),"ghost",22,inner,"resume"+str(j))
		g.txt(g.loc(pace.KINDS[v.kind])+"    /    "+g.subject_name(v.subject),21,5,937,32,19,g.ACC[v.subject],"strong",b)
		g.txt(pace.display_title(v),20,37,966,49,26,g.PAPER,"strong",b)
		var time=pace.split(v)
		g.txt(time,1025,4,270,82,36,g.RED if v.waiting else g.SUN,"title",b,2)
		g.glyph("arrow",1373,26,38,38,g.SUN,b)
		g.box(0,0,6,94,g.ACC[v.subject],g.CLEAR,0,b)

func mode(g,pace,n):
	pace.profile.mode=n
	g.save_game()
	display(g,pace)

func select(g,pace,key,f="",page=0):
	kind=key
	subject=f
	offset=page
	display(g,pace)

func flight(g):
	g.go("flight")
	if not g.activities.flight.logic.profile.history.is_empty():g.activities.flight.action("history")

func stats(pace,rows):
	var n=0
	var hits=0
	var goal=0
	var timely=0
	var time=0.
	var seconds=[]
	for v in rows:
		time+=v.seconds
		if not pace.objective(v):continue
		n+=1
		if v.grade=="hit":
			hits+=1
			seconds.append(v.seconds)
		if v.goal>0:
			goal+=1
			if v.grade=="hit" and pace.on_time(v):timely+=1
	seconds.sort()
	var median=-1.
	if hits>0:median=.5*(seconds[int((hits-1)/2)]+seconds[int(hits/2)])
	return {"n":n,"hits":hits,"goal":goal,"timely":timely,"median":median,"seconds":time}

func display(g,pace):
	var p=pace.profile
	g.no_anim=true
	g.layout_header(g.loc("TEMPO & TREFFER"),g.loc("F8 oder Klick auf die Uhr pausiert. Das Zeitprofil gilt ab der nächsten neuen Aufgabe. Ringflug und Prüfsaal haben eigene Regeln."),"study")
	g.btn(g.loc("Für später    ·    ")+str(p.saved.size()),1093,39,320,64,g.go.bind("later"),"teal" if p.saved.size() else "ghost",23,null,"parked")
	var a=g.box(53,193,1493,98,g.DARK,g.CLEAR,0)
	g.txt(g.loc("Zielzeiten"),22,5,236,83,34,g.PAPER,"title",a)
	for i in 3:
		g.btn(g.loc(pace.MODES[i]),208+i*182,17,171,63,mode.bind(g,pace,i),"gold" if i==int(p.mode) else "ghost",22,a,"timing"+str(i))
	var tips=[g.loc("Du siehst die aktive Zeit. Keine automatische Pause."),g.loc("Die Uhr stoppt am Ziel. Dann entscheidest du, wie es weitergeht."),g.loc("Etwa 25 % kürzer für Aufgaben, die du schon gut kannst.")]
	g.txt(tips[int(p.mode)],791,6,670,84,22,g.MUTED,"body",a)
	var left=g.box(53,312,301,539,g.DARK,g.CLEAR,0)
	var j=0
	for k in pace.KINDS:
		var b=g.btn(g.loc(pace.KINDS[k]),17,12+j*56,268,50,select.bind(g,pace,k),"teal" if k==kind else "ghost",22,left,"times_"+k)
		if k==kind:g.box(0,0,5,50,g.SUN,g.CLEAR,0,b)
		j+=1
	g.btn(g.loc("Ringflug    ›"),17,462,268,57,flight.bind(g),"gold",22,left,"timed_flight")
	var rows=[]
	for i in range(p.rows.size()-1,-1,-1):
		var row=p.rows[i]
		if row.kind==kind and (subject=="" or row.subject==subject):rows.append(row)
	var title=g.loc(pace.KINDS[kind])+"    /    "+str(rows.size())+(" steps" if g.english else " Schritte")
	g.tag(title,384,315,562,null,g.SUN)
	if kind in ["sprint","training","play","blitz","post"]:
		var filters=["","ma","de","en","bw"] if kind in ["sprint","training","play"] else (["","ma","bw"] if kind=="blitz" else ["","de","en"])
		var n=0
		for f in filters:
			g.btn(f.to_upper() if f!="" else g.loc("Alle"),1545-(filters.size()-n)*86,306,78,46,select.bind(g,pace,kind,f),"gold" if f==subject else "ghost",19,null,"subject_"+f)
			n+=1
	var board=g.box(382,372,1164,119,Color("202733"),g.CLEAR,0)
	var z=stats(pace,rows)
	var values=[[g.loc("Direkt richtig"),"%d / %d"%[z.hits,z.n] if z.n else "–"],[g.loc("Richtig im Ziel"),"%d / %d"%[z.timely,z.goal] if z.goal else "–"],[g.loc("Median richtig"),g.decimal("%.1f s"%z.median) if z.hits else "–"],[g.loc("Aktive Zeit"),pace.clock(z.seconds)]]
	if kind=="market":
		var within=rows.filter(func(r):return pace.on_time(r)).size()
		var timed=rows.filter(func(r):return r.goal>0).size()
		values=[[g.loc("Tage"),str(rows.size())],[g.loc("Im Ziel"),"%d / %d"%[within,timed] if timed else "–"],[g.loc("Ø pro Tag"),pace.clock(z.seconds/rows.size()) if rows.size() else "–"],values[3]]
	for i in 4:
		if i>0:g.box(i*291,19,2,81,g.BORDER,g.CLEAR,0,board)
		g.txt(values[i][0],23+291*i,7,251,36,21,g.MUTED,"strong",board)
		g.txt(values[i][1],21+291*i,39,255,69,47,g.SUN if i==1 else g.PAPER,"race",board)
	var desc=g.loc("Nur ohne Hilfe im ersten Versuch. Die Zielquote umfasst Aufgaben mit Uhr. Freie Texte zählen nur zur Zeit.")
	if kind=="market":desc=g.loc("Es gibt mehrere gute Strategien. Vergleiche Kasse und Stückzahl auf dem Markt.")
	if kind=="press":desc=g.loc("Direkt richtig heißt hier alle drei Fehler ohne Fehlalarm, Fehlversuch oder Tipp korrigiert.")
	g.txt(desc,385,491,1156,65,21,g.MUTED,"body")
	if rows.is_empty():
		g.txt(g.loc("Noch keine abgeschlossene Aufgabe."),387,603,1151,78,31,g.PAPER,"strong",null,1)
		var dest="map" if kind=="play" else ("setup" if kind=="sprint" else kind)
		g.btn(g.loc("Zum Spiel   ›"),768,705,393,67,g.go.bind(dest),"gold",23,null,"start_timed")
		return
	for i in mini(4,rows.size()-offset):
		var v=rows[offset+i]
		var b=g.box(382,561+i*59,1164,53,g.DARK,g.CLEAR,0)
		g.box(0,0,5,53,g.ACC[v.subject],g.CLEAR,0,b)
		g.txt(g.nice(v.day).left(5),19,0,84,52,19,g.MUTED,"strong",b)
		g.txt(pace.display_title(v),101,0,558,52,21,g.PAPER,"strong",b)
		var color=g.MUTED if not pace.objective(v) else (g.GREEN if v.grade=="hit" else g.RED)
		g.txt(g.loc(pace.LABELS[v.grade]),667,0,243,52,20,color,"strong",b)
		g.txt(pace.split(v),908,0,235,52,25,g.RED if v.goal>0 and not pace.on_time(v) else g.PAPER,"title",b,2)
	g.txt(g.loc("Aktiv  /  Ziel     ·     + mit Nachzeit     ·     Verlauf der letzten 600 Schritte"),384,802,745,50,19,g.MUTED,"body")
	g.btn("‹",1241,802,77,50,select.bind(g,pace,kind,subject,offset-4),"off" if offset==0 else "ghost",29,null,"newer")
	g.txt("%d / %d"%[int(offset/4)+1,ceili(rows.size()/4.)],1321,800,138,52,22,g.PAPER,"strong",null,1)
	g.btn("›",1465,802,77,50,select.bind(g,pace,kind,subject,offset+4),"off" if offset+4>=rows.size() else "ghost",29,null,"older")
