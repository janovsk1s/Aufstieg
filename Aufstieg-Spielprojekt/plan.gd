extends "res://post.gd"

const DEFAULTS={"M":"2027-05-10","D":"2027-05-05","DM":"2027-06-10","E":"2027-06-19","B":"2027-05-03","BP":"2027-06-10","BM":"2027-06-10"}
const LABELS={"M":"10.05.  ·  veröffentlicht","D":"05.05.  ·  veröffentlicht","DM":"10.–30.06.  ·  Zeitraum","E":"19.06.  ·  vorläufig","B":"03.05.  ·  Abgabe","BP":"unbekannt","BM":"unbekannt"}
const KEYS={"ma":["M"],"de":["D","DM"],"en":["E"],"bw":["B","BP","BM"]}
const DAYS=["Mo","Di","Mi","Do","Fr","Sa","So"]
const LINKS=[
["VBS  ·  Termine, Anmeldung & Fachinfos","https://externisten.vbs.ac.at/richtung/berufsreifepruefung/berufsreifepruefungtermine/"],
["VBS  ·  Zulassung & Zeugnis","https://externisten.vbs.ac.at/richtung/berufsreifepruefung/berufsreifepruefunginfo/"],
["BMB  ·  Formate, Kompetenzkataloge, Beurteilung","https://www.matura.gv.at/weitere-pruefungsformate/zweiter-bildungsweg"],
["Mathematik  ·  Technologie bei der VBS","https://externisten.vbs.ac.at/richtung/berufsreifepruefung/berufsreifepruefungtermine/technologieeinsatz-mathematik/"],
["Deutsch  ·  Mündliche Prüfung","https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2022/06/tipps-fuer-d-mndl-brp.pdf"],
["Englisch  ·  B2 und Prüfungsgespräch","https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2026/02/brp-enws-externisten-info-ab-6-2019.pdf"],
["BWRW  ·  Projekt, Präsentation & Fachgespräch","https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2024/10/brp-projektarbeit-bwrw-ab2024.pdf"],
["BWRW  ·  Abgabe-Checkliste","https://externisten.vbs.ac.at/wp-content/uploads/sites/16/2024/10/externisten-checklist-abgabe-fachbereich-bwrw-projektarbeit.pdf"],
["Rechtsgrundlage  ·  BRP-Curricula","https://www.ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&Gesetzesnummer=20006670"],
["Mathematik   ·   Notenschlüssel","https://www.matura.gv.at/index.php?eID=dumpFile&f=6813&t=f&token=2fc28e918f2e194f210716fbccbe8845c74dda9d"]]
var praxis=preload("res://praxis.gd").new()
var syllabus=[]
var pf="ma"
var course_scroll=0
var week_offset=0
var plan_filter=false
var focus_ids=[]

func festival():
	if lanterns()==4 and not s.get("fest",false):
		s["fest"]=true
		sparkle=1.65
		save_game()
		play("gate")
	page("fest" if s.get("fest",false) else "map",0.0 if s.get("fest",false) else .26)
	top(loc("Wien    /    Lichterfest"))
	if s.get("fest",false):
		var h=panel(191,699,1218,158)
		txt(loc("Wien feiert dein Zwischenziel."),30,16,834,65,41,GOLD,"title",h)
		txt(loc("%d von %d Siegeln. Prüfe deinen Stand mit einer vollständigen Probe.")%[count_mark("seal"),cards.size()],31,84,790,52,21,PAPER,"strong",h)
		btn(loc("Weiter   ›"),877,47,300,65,go.bind("map"),"gold",23,h)
		return
	var p=panel(306,130,988,666)
	tag(loc("Zwischenziel   /   ")+str(lanterns())+loc(" von 4 Laternen"),43,29,885,p)
	txt(loc("Bring Wien zum Leuchten"),41,68,894,73,43,PAPER,"title",p)
	txt(loc("Eine Laterne pro Viertel. Verdiene drei Siegel und löse mindestens einen neuen Abruf an einem späteren Tag. Sind alle vier Laternen an, beginnt das Lichterfest."),43,152,899,121,24,MUTED,"body",p)
	for i in 4:
		var f=CODES[i]
		var n=count_mark("seal",f)
		var m=count_mark("held",f)
		var b=btn("",40,292+i*84,906,72,open_district.bind(f),"teal" if n>=3 and m>0 else "ghost",22,p)
		txt(subject_name(f),24,3,308,65,23,ACC[f],"strong",b)
		txt(str(min(3,n))+loc(" / 3  Siegel       ")+str(min(1,m))+loc(" / 1  Abruf      ›"),372,3,480,65,21,PAPER,"strong",b,2)

func prep_plan():
	praxis.setup(self)
	if not s.has("coverage"):s["coverage"]={}
	syllabus=JSON.parse_string(FileAccess.get_file_as_string("res://stoff.json"))
	for i in syllabus.size():syllabus[i]["id"]=syllabus[i].f+"-"+str(i)
	lang.setup(self,s.get("language","de")=="en" or (auto and "--english" in OS.get_cmdline_user_args()))

func pdeadline(k):
	return dnum(s.deadlines.get(k,DEFAULTS[k]))
func finish_by(f):
	var n=dnum(s.goal)
	for k in KEYS[f]:n=min(n,pdeadline(k)-21)
	return n
func topics(f,only_open=false):
	return syllabus.filter(func(a):return a.f==f and (not only_open or not s.coverage.has(a.id)))
func linked(a):
	for n in a.cases:
		if mark(a.f+str(int(n))).get("seen",false):return true
	return false
func hours():
	var c=0.0
	for k in s.week:c+=k*.5
	return c
func hfmt(v):
	return decimal("%.1f h"%v)
func plan_nav():
	if screen!="course":focus_ids=[]
	page("map",.57)
	top(loc("Lernplan   /   2027"))
	var links=[[loc("Woche"),"plan"],[loc("Stoff"),"course"],[loc("Schichten"),"shifts"],[loc("Termine"),"dates"],[loc("Quellen"),"sources"]]
	for i in links.size():
		var pair=links[i]
		btn(pair[0],686+176*i,31,164,57,go.bind(pair[1]),"gold" if screen==pair[1] else "dark",20,null,pair[1])
	return panel(44,110,1512,754)

func time_slots(first,until):
	var length=maxi(0,until-first+1)
	var result=int(length/7)*int(hours()*2)
	for j in (length%7):result+=int(s.week[(first+j+3)%7])
	return result

func weekly_slice(f,start,end,todo):
	var cutoff=finish_by(f)
	if todo.size()==0:return []
	if cutoff<stamp:
		if pdeadline(KEYS[f][0])<stamp:return []
		return todo.slice(0,mini(3,todo.size()))
	var total_slots=time_slots(stamp,cutoff)
	if total_slots==0:return todo.slice(0,1)
	var elapsed=time_slots(stamp,mini(cutoff,start-1))
	var upto=time_slots(stamp,mini(cutoff,end))
	var n=todo.size()
	var skip=mini(n,int(floor(elapsed*n/float(total_slots))))
	var target=mini(n,int(floor(upto*n/float(total_slots))))
	if f=="ma":
		if elapsed>0:skip=maxi(1,skip)
		if upto>0:target=maxi(1,target)
	if end>=cutoff:target=n
	return todo.slice(skip,target)

const WeekFocus=preload("res://learning/week_focus.gd")

func plan_view():
	var p=plan_nav()
	var today_index=(stamp+3)%7
	var start=stamp-today_index+week_offset*7
	var end=start+6
	var total=hours()
	txt(loc("Wochenziel"),36,19,423,65,40,PAPER,"title",p)
	btn("‹",458,27,64,53,step_week.bind(-1),"off" if week_offset<=0 else "ghost",26,p)
	txt(nice(dt(start))+" – "+nice(dt(end)),535,25,340,55,22,GOLD,"strong",p,1)
	btn("›",894,27,64,53,step_week.bind(1),"ghost" if week_offset<52 else "off",26,p)
	txt(loc("Stoffziel   ")+nice(s.goal)+"   ·   "+hfmt(total),984,23,486,57,22,GREEN,"strong",p,2)
	for i in 7:
		var b=box(37+i*206,100,196,63,TEAL if stamp==start+i else Color("153941"),CLEAR,10,p)
		txt(loc(DAYS[i])+" "+str(int(dt(start+i).right(2)))+"   "+(hfmt(s.week[i]*.5) if s.week[i] else ("Rest" if english else "Pause")),3,5,190,52,21,PAPER,"strong",b,1)
	var load_mins=0
	for i in 4:
		var f=CODES[i]
		var all=topics(f)
		var todo=topics(f,true)
		var n=todo.size()
		var jobs=weekly_slice(f,start,end,todo)
		var quota=jobs.size()
		var prompt=jobs[0].topic if quota else loc("Wissen ohne Hilfe anwenden")
		var minleft=10000
		var slot=""
		for a in KEYS[f]:
			var l=pdeadline(a)-max(stamp,start)
			if l<minleft and l>=0:
				minleft=l
				slot=a
		if minleft<=21:
			prompt=loc("Prüfungsmodus · ")+loc(H_NAME[slot])+"   /   "+reserve_label(slot)
			if f=="bw" and pdeadline("BM")==pdeadline("BP") and slot=="BP":
				prompt=loc("Präsentation · ")+reserve_label("BP")+loc("   /   Gespräch · ")+reserve_label("BM")
		elif start>finish_by(f):
			prompt=loc("Nachholen und simulieren   ·   ")+str(n)+loc(" Felder offen") if n else loc("Prüfungstechnik und Proben")
			quota=jobs.size()
		if quota==0 and start<=finish_by(f) and n>0:prompt=loc("Wiederholen und im Alltag anwenden")
		load_mins+=quota*45
		var b=btn("",35,183+i*100,1439,90,open_week.bind(f,jobs),"ghost",20,p,"area"+f)
		txt(subject_name(f),20,5,239,48,25,ACC[f],"strong",b)
		gauge(22,62,203,1.0-float(n)/all.size(),ACC[f],b)
		txt(loc("%d / %d selbst geprüft")%[all.size()-n,all.size()],261,6,260,42,21,PAPER,"strong",b)
		txt(loc("bis ")+nice(dt(finish_by(f))),261,46,242,33,18,MUTED,"body",b)
		txt(prompt,535,4,834,43,22,PAPER,"strong",b)
		txt((loc("Ziel   ")+str(quota)+(" topic  ·  " if english and quota==1 else loc(" Themenfelder  ·  ")) if n else "")+str(count_mark("held",f))+loc(" spätere Abrufe bestätigt      ›"),536,44,856,35,18,MUTED,"body",b)
	var mins=total*60
	if not week_offset:
		for i in today_index:mins-=s.week[i]*30
	var reserve=preload("res://learning/budget.gd").weekly_reserve(self,start,end)
	var note=loc("Diese Woche sind rund %d Min. für Wiederholung, Projekt, mündliche Vorbereitung und Proben eingeplant. Die Einstiege brauchen etwa %d Min.")%[reserve,load_mins]
	if load_mins+reserve>mins:
		note=loc("Mit deiner Aufteilung fehlen diese Woche etwa %d Min. Prüfe Zeitbudget und Schichten.")%[load_mins+reserve-mins]
	if total<.5:note=loc("Trage zuerst Lernzeiten unter Schichten ein.")
	txt(note,39,592,540,120,21,RED if load_mins+reserve>mins else MUTED,"body",p)
	btn("Weekly focus" if english else "Wochenfokus",603,618,248,69,WeekFocus.show.bind(self),"teal",22,p,"weekly_focus")
	btn(loc("Zeitbudget"),869,618,269,69,go.bind("budget"),"teal",22,p,"budget")
	btn(loc("Zum Prüfsaal   ›"),1150,618,315,69,go.bind("exam"),"gold",22,p,"exam")

func step_week(i):
	week_offset+=i
	go("plan")
func open_week(f,jobs):
	focus_ids=[]
	for job in jobs:focus_ids.append(job.id)
	plan_filter=false
	pf=f
	course_scroll=0
	go("course")
func open_course(f):
	focus_ids=[]
	pf=f
	course_scroll=0
	go("course")
func course_view():
	var p=plan_nav()
	for i in 4:
		var f=CODES[i]
		btn(["Q","W","E","R"][i]+"    "+subject_name(f),34+i*254,27,239,57,open_course.bind(f),"teal" if f==pf else "ghost",21,p,"course"+f)
	btn(loc("Alle zeigen") if not focus_ids.is_empty() or plan_filter else loc("Nur offene"),1060,27,184,57,toggle_filter,"ghost",19,p,"filter")
	btn(loc("Fachquelle  ↗"),1261,27,209,57,link_to.bind(topics(pf)[0].source),"ghost",19,p)
	var brief=loc("Deine Wochenziele. ") if not focus_ids.is_empty() else loc("Themen nach offiziellen Vorgaben. ")
	txt(brief+loc("Die Praxisprobe übt einen Teil. Der Stadtfall zeigt Grundlagen. Bestätige erst nach einer eigenen, geprüften Aufgabe zum ganzen Lernziel."),36,97,1178,66,20,MUTED,"body",p)
	var directory=course_dir(pf)
	if DirAccess.dir_exists_absolute(directory):btn(loc("Kursordner  ↗"),1261,103,209,50,open_local.bind(directory),"dark",18,p,"local")
	var rows=topics(pf,plan_filter)
	if not focus_ids.is_empty():rows=rows.filter(func(q):return focus_ids.has(q.id))
	var q=scrollarea(34,182,1441,533,max(140,rows.size()*135),p)
	for i in rows.size():
		var row=rows[i]
		var b=box(2,i*135,1402,124,Color("173c42"),CLEAR,11,q)
		var done=row.id in s.coverage
		txt(row.topic,16,7,645,45,22,ACC[pf],"strong",b)
		txt(row.gap,16,51,645,65,20,PAPER,"body",b)
		btn("Academy   ›",672,28,143,64,open_lesson.bind(row.id,q.get_parent()),"ghost",19,b,"lesson"+str(i))
		var quick="praxis"+str(i)
		var summary=s.get("practice_review",{}).get("items",{}).get(row.id,{})
		var state_line=""
		if not summary.is_empty():
			if summary.due<=stamp:state_line=loc("Wieder fällig")
			elif summary.passed>0:state_line=loc("Später richtig")
			elif summary.outcome=="miss":state_line=loc("Noch üben")
			else:state_line=loc("Verglichen")
		if row.id+"-a" in s.get("practice_notes",{}) or row.id+"-b" in s.get("practice_notes",{}):state_line=loc("Entwurf")
		btn(loc("Praxisprobe   ›"),828,14 if state_line else 28,173,52 if state_line else 64,praxis.start.bind(row,quick,q.get_parent()),"teal",20,b,quick)
		if state_line:txt(state_line,815,67,199,39,17,GOLD,"body",b,1)
		var id=pf+str(int(row.cases[0])) if not row.cases.is_empty() else ""
		if id!="":
			var ready=open_case(id)
			btn(loc("Stadtfall   ›") if ready else loc("Zum Viertel"),1016,14,174,50,from_course.bind(id),"dark",18,b)
			txt(loc("angespielt") if linked(row) else (loc("Grundlage") if ready else loc("Fall gesperrt")),1016,67,174,39,17,MUTED,"body",b,1)
		btn(loc("✓  Selbst geprüft") if done else loc("Selbst geprüft?"),1205,27,180,65,check_own.bind(row.id,q.get_parent()),"teal" if done else "ghost",19,b,"deep"+str(i))
	if rows.is_empty():txt(loc("Alle Felder markiert. Plane jetzt einen selbstständigen Abruf ein."),42,34,1324,88,23,GREEN,"strong",q)
	q.get_parent().set_deferred("scroll_vertical",course_scroll)
func open_lesson(id,sc):
	course_scroll=sc.scroll_vertical
	academy.direct(self,id.get_slice("-",1),"course")

func from_course(k):
	if open_case(k):enter(k)
	else:open_district(cards[k].f)
func course_dir(f):
	return OS.get_environment("USERPROFILE").path_join("iCloudDrive/Documents/BRP").path_join(NAMES[f])
func open_local(d):
	if not auto and DirAccess.dir_exists_absolute(d):OS.shell_open(d)
func toggle_filter():
	plan_filter=not plan_filter and focus_ids.is_empty()
	open_course(pf)
func check_own(id,sc):
	course_scroll=sc.scroll_vertical
	if id in s.coverage:s.coverage.erase(id)
	else:s.coverage[id]=day
	save_game()
	no_anim=true
	go("course")

func shifts_view():
	var p=plan_nav()
	txt(loc("Dein Wochenrhythmus"),40,19,1283,65,40,PAPER,"title",p)
	txt(loc("Wähle die verfügbare Lernzeit pro Tag. Ausgangspunkt ist dein alter Wochenplan mit langen Blöcken am Dienstag und Freitag. Ändere ihn, sobald sich deine Schicht ändert."),43,101,1404,82,23,MUTED,"body",p)
	var sum=txt(loc("Gesamt   ")+hfmt(hours()),996,211,421,67,30,GOLD,"title",p)
	for i in 7:
		var y=200+68*i
		txt([loc("Montag"),loc("Dienstag"),loc("Mittwoch"),loc("Donnerstag"),loc("Freitag"),loc("Samstag"),loc("Sonntag")][i],44,y,182,54,22,PAPER,"strong",p)
		var v=txt(hfmt(s.week[i]*.5),801,y,143,54,22,ACC.ma,"strong",p)
		slider(242,y+11,510,0,16,s.week[i],adjust_hours.bind(i,v,sum),p)
	txt(loc("Ziel für die erste Vertiefung"),993,316,436,51,22,PAPER,"strong",p)
	var end=field(997,381,420,58,loc("JJJJ-MM-TT"),s.goal,p)
	msg=txt("",990,463,462,94,20,RED,"strong",p)
	btn(loc("Übernehmen"),996,595,433,61,change_goal.bind(end),"gold",22,p,"apply")
func adjust_hours(v,i,l,total):
	s.week[i]=int(v)
	l.text=hfmt(v*.5)
	total.text=loc("Gesamt   ")+hfmt(hours())
	delay_save()
func valid_date(d):
	if d.length()!=10 or d[4]!="-" or d[7]!="-" or not d.replace("-","").is_valid_int():return false
	if int(d.left(4))<2020 or int(d.left(4))>2100 or int(d.substr(5,2)) not in range(1,13) or int(d.right(2)) not in range(1,32):return false
	var y=int(d.left(4))
	var lim=[31,29 if (y%4==0 and y%100!=0) or y%400==0 else 28,31,30,31,30,31,31,30,31,30,31]
	return int(d.right(2))<=lim[int(d.substr(5,2))-1]
func change_goal(v):
	if not valid_date(v.text):setmsg(loc("Bitte ein gültiges Datum als JJJJ-MM-TT eingeben."))
	else:
		s.goal=v.text
		save_game()
		go("plan")

func dates_view():
	var p=plan_nav()
	tag(loc("Sommer 2027   /   VBS Hamerlingplatz"),38,22,651,p)
	txt(loc("Anmeldung 15.02.–05.03.2027. Vor der ersten Anmeldung muss der Zulassungsbescheid zugestellt sein. Plane ab Zahlungseingang ca. vier Wochen ein."),38,54,1412,58,21,PAPER,"strong",p)
	txt(loc("BWRW-Handbuch binnen drei Wochen nach Anmeldung. Mathe-Kompensationsprüfung bei Bedarf am 1. oder 2. Juni."),38,114,1410,43,20,GOLD,"strong",p)
	var inputs={}
	for i in H_NAME.size():
		var k=H_NAME.keys()[i]
		var y=171+i*57
		txt(loc(H_NAME[k]),41,y,360,52,21,PAPER,"strong",p)
		txt(loc(LABELS[k]),409,y,312,51,19,GOLD,"strong",p)
		inputs[k]=field(743,y,279,49,loc("JJJJ-MM-TT"),s.deadlines.get(k,""),p)
		txt((loc("Bestätigt") if k in s.deadlines else loc("Szenario"))+"   ·   "+reserve_label(k),1052,y,413,51,19,GREEN if k in s.deadlines else MUTED,"strong",p)
	var maxday=0
	for key in DEFAULTS:maxday=max(maxday,pdeadline(key))
	txt(loc("Nur bestätigte Termine eintragen. Leer gilt das Szenario. Präsentation und Fachgespräch sind mit 10. Juni nur angenommen."),42,575,1030,55,19,MUTED,"body",p)
	txt(loc("Letzter Plantermin ")+nice(dt(maxday))+loc(". Zeugnis mit vier Wochen Puffer am ")+nice(dt(maxday+28))+loc(". Wunschziel 31.05.2027."),42,632,1030,54,20,RED if maxday+28>dnum("2027-05-31") else GREEN,"strong",p)
	msg=txt("",41,691,1060,42,19,GOLD,"strong",p)
	btn(loc("Termine speichern"),1112,611,349,69,apply_dates.bind(inputs),"gold",20,p,"apply")
func apply_dates(inputs):
	var fresh={}
	for k in inputs:
		var val=inputs[k].text.strip_edges()
		if val=="":continue
		if not valid_date(val):
			setmsg(loc(H_NAME[k])+loc("   ·   Ungültiges Datum. Beispiel 2027-05-10"))
			return
		fresh[k]=val
	s.deadlines=fresh
	save_game()
	go("dates")
	setmsg(loc("Persönliche Termine aktualisiert."))

func sources_view():
	var p=plan_nav()
	txt(loc("Quellen & Spielregeln"),37,17,1368,64,39,PAPER,"title",p)
	txt(loc("Alle Spielfälle sind eigenes Trainingsmaterial. Stand 12.12.2026. Nur beim Anklicken öffnet sich die jeweilige externe Seite."),40,89,1405,57,21,MUTED,"body",p)
	for i in LINKS.size():
		btn(loc(LINKS[i][0])+"   ↗",38+(i%2)*725,161+int(i/2)*85,697,70,link_to.bind(LINKS[i][1]),"ghost",20,p)
	txt(loc("FLUX   /   Originalmusik und Spielregeln für diese Ausgabe. Illustrationen mit OpenAI ImageGen. Spielstand lokal und unverschlüsselt. Originale bleiben für deine Proben reserviert."),39,588,970,114,20,MUTED,"body",p)
	btn(loc("Lizenzen   /   Engine, Schrift & Texturen"),1018,608,415,67,license_view,"ghost",20,p)
func license_view():
	page("map",.65)
	var p=panel(75,45,1450,806)
	txt("Godot Engine 4.5.1  ·  Barlow  ·  Poly Haven",38,20,1158,66,34,GOLD,"title",p)
	var n=field(40,109,1370,575,"",FileAccess.get_file_as_string("res://Lizenzen.txt")+"\n\nBarlow\n"+FileAccess.get_file_as_string("res://art/fonts/barlow-OFL.txt")+"\n\nBarlow Condensed\n"+FileAccess.get_file_as_string("res://art/fonts/barlowcondensed-OFL.txt"),p,true)
	n.editable=false
	btn(loc("‹   Zurück"),40,706,282,66,go.bind("sources"),"gold",21,p)
	btn("Godot  ↗",1090,706,318,66,link_to.bind("https://godotengine.org/license/"),"ghost",21,p)
func link_to(url):
	if not auto and url.begins_with("https://"):OS.shell_open(url)
