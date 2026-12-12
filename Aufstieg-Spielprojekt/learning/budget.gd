extends RefCounted

## Estimates, never evidence of readiness. Count actual available half-hour
## slots once per period. Allocate each job only once, before its deadline.
const DEFAULT={"project":60,"math":3,"german":3,"oral":15,"review":20,"registered":"","admitted":false,"handbook":false}
const FIELDS=["project","math","german","oral","review"]
const STEP=[5,1,1,1,5]
const MAX_VAL=[300,6,6,150,80]
var g
var draft={}
var date_edit
var alert
var origin="today"

static func config(game):
	return DEFAULT.merged(game.s.get("study_budget",{}),true)

static func hand_in(game,cfg):
	return game.dnum(cfg.registered)+21 if game.valid_date(cfg.registered) else -1

static func jobs(game,cfg):
	var list=[]
	for subject in game.CODES:
		var minutes=game.topics(subject,true).size()*45
		if minutes>0:list.append({"kind":"intro","end":game.finish_by(subject)+1,"minutes":minutes})
	var oral_end=mini(game.pdeadline("E"),mini(game.pdeadline("DM"),mini(game.pdeadline("BP"),game.pdeadline("BM"))))
	list.append({"kind":"project","end":game.pdeadline("B"),"minutes":int(cfg.project)*60})
	# A 90-minute correction slot per paper is a planning choice.
	list.append({"kind":"german","end":game.pdeadline("D"),"minutes":maxi(0,int(cfg.german)-game.hall_results("D").size())*390})
	list.append({"kind":"math","end":game.pdeadline("M"),"minutes":maxi(0,int(cfg.math)-game.hall_results("M").size())*360})
	list.append({"kind":"oral","end":oral_end,"minutes":int(cfg.oral)*60})
	list.sort_custom(func(a,b):return a.end<b.end)
	return list

static func estimate(game,cfg):
	var data=jobs(game,cfg)
	var milestones=[]
	var total=0
	var earliest_shortfall=0
	var gap=0
	var target=0.
	for job in data:
		total+=int(job.minutes)
		var slots=game.time_slots(game.stamp,job.end-1)
		var available=floori(slots*30*(1.-cfg.review*.01))
		var diff=available-total
		if diff<0 and earliest_shortfall==0:earliest_shortfall=job.end
		gap=mini(gap,diff)
		if job.kind=="intro":target+=job.minutes
		if job.kind=="intro" and not milestones.is_empty() and milestones.back().end==job.end and milestones.back().kind=="intro":
			milestones.back().minutes+=int(job.minutes)
			milestones.back().balance=diff
		else:
			milestones.append({"kind":job.kind,"minutes":int(job.minutes),"balance":diff,"end":job.end,"available":available})
	return {"rows":milestones,"minutes":total,"intro":target,"gap":gap,"first_gap":earliest_shortfall}

static func weekly_reserve(game,start,end):
	var cfg=config(game)
	var this_week=maxi(start,game.stamp)
	var reserve=game.time_slots(this_week,end)*30*float(cfg.review)*.01
	for job in jobs(game,cfg):
		if job.kind=="intro" or job.end<=this_week:continue
		var share=game.time_slots(this_week,mini(end,job.end-1))/float(maxi(1,game.time_slots(game.stamp,job.end-1)))
		reserve+=job.minutes*share
	return ceili(reserve)

func open(game):
	g=game
	draft=config(g)
	display()

func display():
	g.page("map",.72)
	g.btn("‹   "+g.nav_title(origin),47,33,213,60,g.go.bind(origin),"dark",22,null,"back")
	g.txt(g.loc("ZEITBUDGET"),285,16,671,91,60,g.PAPER,"race")
	g.tag(g.loc("Eigene Schätzung   /   ")+g.hfmt(g.hours())+g.loc(" pro Woche"),985,48,561,null,g.SUN)
	var p=g.box(47,126,663,731,Color("1e232e"),g.CLEAR,3)
	g.tag(g.loc("Dein Aufwand   /   anpassen"),32,21,601,p,g.GREEN)
	var names=[g.loc("Projekt noch offen   /   h"),g.loc("Mathe · Ziel ganze Proben"),g.loc("Deutsch · Ziel ganze Proben"),g.loc("Mündlich noch offen   /   h"),g.loc("Anteil für Wiederholen   /   %")]
	for i in FIELDS.size():
		var y=70+i*59
		var field=FIELDS[i]
		g.txt(names[i],32,y,369,46,21,g.PAPER,"strong",p)
		g.btn("−",405,y,48,47,adjust.bind(i,-1),"ghost",27,p,"less"+str(i))
		g.txt(str(int(draft[field])),454,y,122,46,24,g.SUN,"strong",p,1)
		g.btn("+",578,y,48,47,adjust.bind(i,1),"ghost",27,p,"more"+str(i))
	g.line(31,383,594,p)
	g.tag(g.loc("VBS    /    Anmeldung 15.02.–05.03.2027"),32,399,597,p,g.SUN)
	g.btn(("✓   " if draft.admitted else "○   ")+g.loc("Bescheid erhalten"),32,446,284,54,toggle.bind("admitted"),"teal" if draft.admitted else "ghost",19,p,"admitted")
	g.btn(("✓   " if draft.handbook else "○   ")+g.loc("Handbuch abgegeben"),327,446,302,54,toggle.bind("handbook"),"teal" if draft.handbook else "ghost",19,p,"handbook")
	g.txt(g.loc("BWRW angemeldet am"),33,519,290,51,21,g.PAPER,"strong",p)
	date_edit=g.field(327,515,301,59,g.loc("JJJJ-MM-TT"),draft.registered,p)
	date_edit.max_length=10
	date_edit.text_changed.connect(update_deadline)
	date_edit.text_submitted.connect(func(_value):save())
	alert=g.txt("",33,583,593,52,19,g.GREEN,"strong",p)
	update_deadline(draft.registered)
	g.btn(g.loc("Plan speichern   ›"),32,645,596,61,save,"gold",23,p,"save_budget")
	var r=g.box(728,126,829,731,Color("14171df8"),g.CLEAR,3)
	var report=estimate(g,draft)
	var fits=report.gap>=0
	g.tag(g.loc("Bis zum Termin   /   kumuliert"),31,22,765,r,g.GREEN)
	var headline=g.loc("Im Zeitrahmen") if fits else g.hfmt(-report.gap/60.)+g.loc(" fehlen")
	g.txt(headline,30,58,774,81,48,g.GREEN if fits else g.RED,"title",r)
	var brief=g.loc("Das ist eine grobe Rechnung. Prüfe deinen Stand mit unbekannten Aufgaben.") if fits else g.loc("Erster Engpass bis %s. Prüfe deine Lernzeit, Termine und Fächer.")%g.nice(g.dt(report.first_gap-1))
	g.txt(brief,32,144,758,61,20,g.PAPER,"body",r)
	g.tag(g.loc("Block   /   bis"),32,223,297,r,g.MUTED)
	g.tag(g.loc("Bedarf"),360,223,120,r,g.MUTED)
	g.tag(g.loc("Verfügbar"),508,223,155,r,g.MUTED)
	g.tag(g.loc("Rest"),694,223,100,r,g.MUTED)
	var rows=g.scrollarea(27,267,788,268,maxi(268,report.rows.size()*53),r)
	var titles={"intro":g.loc("Einstiege"),"project":g.loc("Projekt"),"math":g.loc("Mathe"),"german":g.loc("Deutsch"),"oral":g.loc("Mündlich")}
	for i in report.rows.size():
		var row=report.rows[i]
		var y=53*i
		g.txt(titles[row.kind]+"    "+g.nice(g.dt(row.end-1)),4,y,319,45,20,g.PAPER,"strong",rows)
		g.txt(g.hfmt(row.minutes/60.),333,y,138,45,20,g.PAPER,"body",rows)
		g.txt(g.hfmt(row.available/60.),481,y,142,45,20,g.MUTED,"body",rows)
		g.txt(g.hfmt(row.balance/60.),653,y,111,45,20,g.RED if row.balance<0 else g.GREEN,"strong",rows)
		g.line(4,y+50,744,rows)
	g.txt(g.loc("Bedarf je Block. Verfügbar und Rest ab heute nach Abzug der Wiederholungszeit. Pro offenem Lernziel 45 Min. Einstieg und pro ganzer Klausur 90 Min. Korrektur. Gültige Proben zählen zum Ziel."),32,550,758,142,21,g.MUTED,"body",r)

func redraw(key):
	g.no_anim=true
	display()
	if g.keys.keyboard:g.keys.select(g.hooks[key])

func adjust(i,dir):
	var field=FIELDS[i]
	draft[field]=clampi(int(draft[field])+STEP[i]*dir,0,MAX_VAL[i])
	redraw(("more" if dir>0 else "less")+str(i))

func toggle(key):
	draft[key]=not draft[key]
	redraw(key)

func update_deadline(text):
	draft.registered=text.strip_edges()
	var when=hand_in(g,draft)
	alert.add_theme_color_override("font_color",g.GREEN if when>=0 or draft.registered.is_empty() else g.RED)
	if when>=0:alert.text=g.loc("Handbuch spätestens am ")+g.nice(g.dt(when))
	elif draft.registered.is_empty():alert.text=g.loc("Erstes Handbuch innerhalb von drei Wochen.")
	else:alert.text=g.loc("Bitte ein gültiges Datum als JJJJ-MM-TT eingeben.")

func save():
	update_deadline(date_edit.text)
	if draft.registered!="" and hand_in(g,draft)<0:return
	g.s.study_budget=draft.duplicate()
	g.save_game()
	g.go(origin)
