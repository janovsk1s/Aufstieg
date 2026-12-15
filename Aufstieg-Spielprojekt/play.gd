extends "res://blitz.gd"

var demand=80
var purchase=80
var lab:Control
var labtext=[]
var labn=12
var query_value=0.0
const PHASES={"intro":0,"lesson":1,"guide":2,"hint":2,"solved":2,"transfer":3,"follow":3,"judge":3,"end":4,"review":4,"reveal":4,"rationale":4,"reflection":4,"own":4}

func mission_evidence():
	var part=run.phase
	if part=="hint":part="guide"
	if part=="review" and int(run.get("version",0))%2==1 and mid in alt:part="alt"
	if part=="follow":part+="%d"%int(run.follow)
	return "mission/"+mid+"/"+part

func play_view():
	if run.phase in ["intro","guide","hint","review","transfer","follow","rationale","own"]:Journal.begin(self,mission_evidence())
	var here=run.phase
	var duel=here in ["review","reveal","rationale","reflection","own"]
	page("fox" if duel else active,.0)
	btn(loc("‹   Stadtplan"),35,28,186,55,go.bind("map"),"dark",21,null,"back")
	if duel:
		var b=panel(31,678,494,164)
		tag(loc("Fuchs    /    Rückkehr"),26,20,450,b,RED)
		txt(loc("„Heute zählt, ob du mir das Warum erklären kannst.“") if active!="en" else "“Can you walk me through your reasoning?”",26,56,442,88,26,PAPER,"title",b)
	elif not (here=="lesson" and mid in ["ma0","bw0"]):
		var band=panel(27,692,500,164)
		tag(PEOPLE[active]+"    /    "+loc(SPOTS[active]),25,17,456,band,ACC[active])
		txt(task.skill,25,53,451,88,24,PAPER,"strong",band)
	if here=="lesson" and mid in ["ma0","bw0"]:lab_view()
	var p=panel(566,26,1000,848)
	var step=PHASES[here]
	var phase_title=[loc("Entscheiden"),loc("Entdecken"),loc("Anwenden"),"Transfer",loc("Rückblick")][step]
	var cap=phase_title+"    /    "+subject_name(active)
	if here=="review":cap=loc("Wiedersehen   /   ")+subject_name(active)
	tag(cap+(loc("    ·    Kurzrunde") if run.short else ""),44,25,657,p,ACC[active])
	for i in 5:box(708+i*49,35,41,7,ACC[active] if step>=i else Color("476366"),CLEAR,3,p)
	txt((loc("Dein Praxisfall") if here=="own" else loc("Ein neuer Fall")) if duel else task.title,42,60,916,65,41,PAPER,"title",p)
	line(41,137,916,p)
	if sound and active in ["de","en"] and here in ["intro","guide","hint","transfer","review","follow"] and DisplayServer.get_name()!="headless":
		var voices=DisplayServer.tts_get_voices_for_language(active)
		if voices.size()>0:
			var spoken={"intro":task.intro,"guide":task.guide,"hint":task.guide,"transfer":task.transfer,"review":recall_item().review,"follow":task.follow[int(run.follow)]}
			btn("Listen   /   Stop" if active=="en" else loc("Vorlesen   /   Stopp"),30,612,248,53,read_aloud.bind(spoken[here],voices[0]),"dark",20)
	match here:
		"intro","guide","hint","review":choice_view(p)
		"lesson":explain_view(p)
		"solved":result_view(p)
		"transfer":transfer_view(p)
		"follow":follow_view(p)
		"judge":judge_view(p)
		"end","reveal":ending(p)
		"own","rationale","reflection":reasoning(p)
	timing.campaign()

func read_aloud(v,id):
	if DisplayServer.tts_is_speaking():
		DisplayServer.tts_stop()
		tts_id=""
	else:
		tts_id=id
		DisplayServer.tts_speak(v,id,95,1.0,.95)
func recall_item():
	if int(run.get("version",0))%2==1 and mid in alt:return alt[mid]
	return task

func choice_view(p):
	var intro=run.phase=="intro"
	var review=run.phase=="review"
	var help=run.phase=="hint"
	var m=recall_item() if review else task
	var query=m.intro if intro else (m.review if review else task.guide)
	var choices=m.choices if intro else (m.answers if review else task.opts)
	var qy=159
	if review:
		if task.rival in s.rivals and s.rivals[task.rival].n>=2 and not s.rivals[task.rival].win:
			tag(loc("Rivale    /    ")+loc(task.rival),43,153,891,p,RED)
		else:tag(loc("Ohne Hilfe    /    Was ist geblieben?"),43,153,865,p,GREEN)
		qy=189
	txt(query,44,qy,901,167 if review else 200,27,PAPER,"body",p)
	if help:
		var hint=box(40,358,912,109,Color("303548"),BORDER,12,p)
		txt(task.hints[int(run.last_wrong)],19,6,875,96,23,GOLD,"strong",hint)
	else:
		txt("What would you say?" if active=="en" else (loc("Welchen Weg wählst du?") if intro else loc("Entscheide dich.")),45,375,902,58,22,MUTED,"strong",p)
	var order=choice_order()
	for row in 3:
		var i=order[row]
		var bad=help and i==int(run.last_wrong)
		var b=btn("",42,477+109*row,913,95,choose.bind(i),"off" if bad else "ghost",21,p,"a"+str(i))
		var e=box(17,21,54,54,INK,GOLD if not bad else MUTED,27,b)
		txt(LETTERS[row],0,0,54,53,24,GOLD if not bad else MUTED,"title",e,1)
		txt(choices[i],96,7,787,80,23,PAPER if not bad else MUTED,"strong",b)
	if help:btn(loc("Zur Auflösung"),664,798,284,35,reveal_guide,"ghost",17,p,"show")
	if review and int(run.get("asked",-1))<0:
		run["asked"]=stamp
		save_game()

func choose(i):
	if run.phase=="intro":
		Journal.mark(self,mission_evidence(),i==task.right,null,false,{"choice":i})
		timing.finish("hit" if i==task.right else "miss")
		run["guess"]=i
		if i!=task.right:fault()
		log_event("Vermutung","getroffen" if i==task.right else "abweichend",false,lang.original_cards.get(mid,task).choices[i],task.rival if i!=task.right else "")
		var m=mark(mid)
		m["seen"]=true
		s.marks[mid]=m
		progress_step("lesson")
	elif run.phase=="review":
		Journal.mark(self,mission_evidence(),i==recall_item().key,null,false,{"choice":i,"review":true})
		timing.finish("hit" if i==recall_item().key else "miss")
		run.reply=i
		progress_step("rationale")
	elif run.phase in ["guide","hint"]:
		Journal.mark(self,mission_evidence(),i==task.correct,null,run.assist,{"choice":i})
		if i==task.correct:
			timing.finish("hit" if not run.assist else "miss")
			run["guided"]=true
			if not run.assist:mark(mid)["applied"]=true
			play("good")
			log_event("Übung","richtig",run.assist,lang.original_cards.get(mid,task).opts[i])
			progress_step("solved")
		else:
			fault()
			run.errors+=1
			run.last_wrong=i
			log_event("Übung","noch offen",run.assist,lang.original_cards.get(mid,task).opts[i],task.rival)
			run.assist=true
			play("think")
			if run.errors>=2:timing.finish("miss")
			progress_step("hint" if run.errors<2 else "solved")

func reveal_guide():
	Journal.mark(self,mission_evidence(),false,null,true,{"kind":"reveal"})
	timing.finish("miss")
	run.assist=true
	progress_step("solved")

func explain_view(p):
	var good=int(run.guess)==task.right
	tag(loc("Deine Wahl   ·   ")+task.choices[int(run.guess)],45,158,902,p,ACC[active])
	txt(task.feedback[int(run.guess)],45,202,903,137,27,GREEN if good else GOLD,"strong",p)
	var b=box(41,364,915,243,PAPER,GOLD,11,p)
	txt(loc("Warum das funktioniert"),22,13,869,47,27,INK,"title",b)
	txt(task.lesson,22,66,865,163,23,INK,"body",b)
	if mid in ["ma0","bw0"]:
		txt(loc("Probiere links zwei andere Mengen aus. Was verändert sich zuerst?"),45,624,898,67,22,MUTED,"body",p)
	else:
		txt(loc("Denk an ein Beispiel aus deinem Alltag. Wo würde diese Erklärung an ihre Grenze stoßen?"),45,624,884,83,21,MUTED,"body",p)
	btn(loc("Zur Anwendung   ›"),482,736,469,69,progress_step.bind("guide"),"gold",24,p,"next")

func lab_view():
	lab=panel(23,399,518,460)
	labtext.clear()
	if mid=="ma0":
		labn=int(run.get("quantity",12))
		tag(loc("Preisvergleich    /   in Euro"),25,14,461,lab)
		var chart=Control.new()
		chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(chart,37,77,440,184,lab)
		chart.draw.connect(draw_chart.bind(chart))
		for j in 3:labtext.append(txt("",24,274+j*36,470,34,21,[GOLD,GREEN,PAPER][j],"strong",lab))
		slider(35,392,444,1,24,labn,func(v):
			labn=int(v)
			run.quantity=labn
			chart.queue_redraw()
			price_labels()
			delay_save(),lab)
		price_labels()
	else:
		purchase=int(run.get("buy",[60,80,120][int(run.guess)]))
		demand=int(run.get("demand",80))
		tag(loc("Kasse & Bestand"),27,20,454,lab)
		for j in 5:labtext.append(txt("",28,[63,159,257,314,366][j],466,56,22,[PAPER,PAPER,GOLD,GREEN,PAPER][j],"strong",lab))
		slider(35,117,444,10,150,purchase,func(v):
			purchase=int(v)
			run.buy=purchase
			trade_labels()
			delay_save(),lab)
		slider(35,218,444,10,150,demand,func(v):
			demand=int(v)
			run.demand=demand
			trade_labels()
			delay_save(),lab)
		trade_labels()

func draw_chart(c):
	for i in 4:
		c.draw_line(Vector2(0,181-i*58),Vector2(440,181-i*58),Color("537171"),1,true)
		c.draw_string(face.body,Vector2(1,176-i*58),str(i*10),HORIZONTAL_ALIGNMENT_LEFT,35,14,MUTED)
	var x=labn*17.6
	c.draw_line(Vector2(x,0),Vector2(x,181),PAPER,1.3,true)
	for j in 2:
		var b=[1,5][j]
		var slope=[1.2,.7][j]
		var color=[GOLD,GREEN][j]
		c.draw_line(Vector2(0,181-b*5.8),Vector2(24*17.6,181-(b+slope*24)*5.8),color,4,true)
		c.draw_circle(Vector2(x,181-(b+slope*labn)*5.8),7,color)
func price_labels():
	labtext[0].text=loc("CopyFix     1,00 €  +  %d × 1,20 €   =   ")%labn+display_euro(1+labn*1.2)
	labtext[1].text=loc("PrintPlus   5,00 €  +  %d × 0,70 €   =   ")%labn+display_euro(5+labn*.7)
	labtext[2].text=str(labn)+(" booklet   ·   " if english and labn==1 else loc(" Hefte   ·   "))+(loc("Gleich teuer") if labn==8 else (loc("CopyFix günstiger") if labn<8 else loc("PrintPlus günstiger")))
func trade_labels():
	var sold=min(demand,purchase)
	labtext[0].text=loc("Einkauf    ")+str(purchase)+loc(" Stück   ·   ")+str(purchase*4)+" €"
	labtext[1].text=loc("Nachfrage    ")+str(demand)+loc(" Stück")
	labtext[2].text=loc("Rohertrag    ")+str(sold*3)+loc(" €    ·    42,9 % Marge")
	labtext[3].text=loc("Kasse am Abend    ")+str(600-purchase*4+sold*7)+" €"
	labtext[4].text=loc("Rest    %d Hefte   ·   %d € gebunden")%[purchase-sold,4*(purchase-sold)]

func result_view(p):
	var success=run.get("guided",false)
	tag(("Correct" if english else "Treffer") if success else loc("Vergleiche den Rechen- oder Denkweg"),42,167,902,p,GREEN if success else GOLD)
	txt(task.opts[task.correct],44,214,900,111,29,PAPER,"strong",p)
	var b=box(41,355,911,226,PAPER,GOLD,13,p)
	txt(task.solution,29,18,852,187,25,INK,"body",b)
	txt(loc("Dein Kurzziel ist erreicht. Den neuen Fall kannst du für die nächste Runde aufheben.") if run.short else loc("Jetzt ändert sich die Situation. Wähle den Lösungsweg selbst und begründe deine Entscheidung."),43,604,892,94,23,MUTED,"body",p)
	if run.short:btn(loc("Hier pausieren"),44,736,389,69,short_break,"ghost",22,p,"pause")
	btn(loc("Neuer Fall   ›"),477,736,470,69,progress_step.bind("transfer"),"gold",24,p,"next")

func short_break():
	run.phase="transfer"
	var m=mark(mid)
	m.assist=run.assist
	s.marks[mid]=m
	log_event("Kurzrunde","Transfer noch offen",run.assist)
	home_hint=loc("Kurzziel erreicht. Beim Wiedereinstieg wartet der neue Fall.")
	save_game()
	go("map")

func transfer_view(p):
	txt(task.transfer,43,152,910,211,26,PAPER,"body",p)
	var ismath=active=="ma"
	if ismath:
		var f=field(42,381,344,59,loc("Ergebnis"),run.num,p)
		f.text_changed.connect(func(v):run.num=v;delay_save())
		txt(task.unit,409,376,189,63,22,GOLD,"strong",p)
		tag(loc("Dein Denkweg"),44,451,875,p)
	else:
		txt("Speak first, then write down your reply or key points." if active=="en" else loc("Antwort in eigenen Worten. Halte bei mündlichen Aufgaben Stichworte fest."),43,352,893,71,21,GOLD,"strong",p)
	var a=field(43,485 if ismath else 430,906,191 if ismath else 246,"Your reply …" if active=="en" else loc("Deine Antwort …"),run.answer,p,true)
	var count=txt("",46,681,875,44,19,MUTED,"strong",p)
	a.text_changed.connect(func():
		run.answer=a.text
		count.text=str(words(a.text))+(" words" if active=="en" else loc(" Wörter"))
		delay_save())
	count.text=str(words(run.answer))+(" words" if active=="en" else loc(" Wörter"))
	msg=txt(loc(run.get("alert","")),42,731,512,88,19,RED,"strong",p)
	btn("Submit   ›" if active=="en" else loc("Abgeben   ›"),577,742,373,63,submit_transfer,"gold",23,p,"submit")

func words(a):
	return a.replace("\n"," ").replace("\t"," ").split(" ",false).size()

func submit_transfer():
	if words(run.answer)<3:
		setmsg("Write at least three words." if active=="en" else loc("Halte deine Begründung in eigenen Worten fest."))
		return
	if active=="ma":
		var raw=run.num.strip_edges().replace(",",".").replace("−","-")
		if not raw.is_valid_float() or not is_finite(raw.to_float()):
			setmsg(loc("Trag eine Zahl ohne Einheit ein."))
			return
		var distance=absf(raw.to_float()-task.value)
		var ok=distance<=task.eps
		Journal.mark(self,mission_evidence(),ok,null,run.trial>0 or run.get("assist",false),{"work":true,"first":run.trial==0})
		run["math_ok"]=ok
		if not ok:
			fault()
			log_event("Transfer","Zahl falsch",run.trial>0,raw+"  "+run.answer,task.rival)
			run.trial+=1
			if run.trial==1:
				run.alert="Überprüfe die gesuchte Größe und Einheit. Prüfe deinen Wert am ursprünglichen Fall."
				if distance<=.011:
					run.alert="Fast richtig. Rechne mit den genauen Werten und runde erst am Ende, wenn es der Auftrag verlangt."
				save_game()
				setmsg(loc(run.alert))
				play("think")
				return
		timing.finish("hit" if ok and int(run.trial)==0 else "miss")
		progress_step("judge")
	else:
		Journal.mark(self,mission_evidence(),null,null,run.assist,{"kind":"open"})
		timing.finish("text")
		progress_step("follow")

func follow_view(p):
	var en=active=="en"
	tag("One more thing …" if en else loc("Spontane Rückfrage   ·   mündlich"),44,164,791,p)
	txt(task.follow[int(run.follow)],43,242,896,144,31,PAPER,"title",p)
	txt("Speak first. Jot down your main point before the timer stops." if en else loc("Antworte zuerst frei und halte dann deinen Kerngedanken fest. Plane auch Zeit für die Notiz ein."),44,419,899,91,22,MUTED,"body",p)
	var a=field(43,536,905,164,"Your point …" if en else loc("Dein Kerngedanke …"),run.extra,p,true)
	a.text_changed.connect(func():run.extra=a.text;delay_save())
	msg=txt("",43,721,421,88,20,RED,"strong",p)
	btn("Check your answer   ›" if en else loc("Vergleichen   ›"),478,742,470,62,submit_follow,"gold",23,p,"submit")
func submit_follow():
	if words(run.extra)<2:
		setmsg("Add your key point." if active=="en" else loc("Ein paar Stichworte fehlen noch."))
	else:
		Journal.mark(self,mission_evidence(),null,null,null,{"kind":"open"})
		timing.finish("text")
		progress_step("judge")

func judge_view(p):
	var own=panel(27,178,500,492)
	tag(loc("Deine Antwort"),22,18,451,own,ACC[active])
	var words_used=("\n\n".join([run.num,run.answer,run.extra])).strip_edges()
	var readback=field(21,66,457,280,"",words_used,own,true)
	readback.editable=false
	var cue=preload("res://learning/open_guides.gd").get_note("mission/"+mid+"/follow"+str(int(run.get("follow",0))))
	if cue.is_empty():cue=loc("Welcher Schritt fehlt? Zeige für jeden Haken die passende Stelle in deiner Antwort.")
	txt(cue,24,355,451,126,21,PAPER,"strong",own)
	tag(loc("Muster   /   Vergleiche deinen Weg"),42,151,686,p)
	btn(loc("Vergrößern"),735,147,218,42,read_own,"ghost",19,p,"mine")
	var b=box(40,208,915,221,PAPER,GOLD,12,p)
	txt(task.model,19,12,875,195,22,INK,"body",b)
	for i in 3:
		var yes=run.flags[i]
		var v=btn("",43,448+79*i,907,69,toggle_flag.bind(i),"teal" if yes else "ghost",21,p,"check"+str(i))
		txt("✓" if yes else "○",13,6,55,56,28,GREEN if yes else GOLD,"strong",v,1)
		txt(task.checks[i],78,4,811,61,21,PAPER,"strong",v)
	var caption=loc("Hake an, was du selbst geleistet hast.")
	if active=="ma":caption=(loc("Zahl korrekt. ") if run.math_ok else loc("Zahl abweichend. "))+loc("Prüfe deine Begründung.")
	else:caption=loc("Du bewertest Inhalt und Sprache selbst. Kein automatisches Sprachurteil.")
	txt(caption,44,709,479,100,20,MUTED,"body",p)
	btn(loc("Auswerten   ›"),553,737,395,68,finish,"gold",23,p,"finish")

func read_own():
	page(active,.6)
	var b=panel(225,82,1150,734)
	tag(loc("Deine Antwort"),39,25,1004,b)
	var a=field(40,80,1069,512,"",run.num+"\n"+run.answer+"\n\n"+run.extra,b,true)
	a.editable=false
	btn(loc("‹   Selbstkontrolle"),39,625,399,66,go.bind("play"),"gold",22,b)
func toggle_flag(i):
	run.flags[i]=not run.flags[i]
	no_anim=true
	progress_step("judge")

func finish():
	var m=mark(mid)
	var pass_now=not run.flags.has(false) and run.get("math_ok",true) and int(run.trial)==0
	var first=not m.get("attempted",false)
	var newseal=pass_now and first and not m.get("seal",false)
	m["attempted"]=true
	m["assist"]=run.assist or int(run.trial)>0
	m["seal"]=m.get("seal",false) or newseal
	m["due"]=stamp+1
	m["last"]=stamp
	s.marks[mid]=m
	run["first_seal"]=newseal
	run["passed"]=pass_now
	if not pass_now and run.trial==0:fault()
	var rival=task.rival if not pass_now else ""
	var outcome="Transfer selbst bestätigt" if newseal else ("mit bekannter Aufgabe" if pass_now else "weiter üben")
	log_event("Transfer",outcome,run.trial>0,run.num+" "+run.answer+"\n"+run.extra+"\nSelbstkontrolle   "+str(run.flags.count(true))+"/3",rival)
	play("gate" if newseal else "good")
	if newseal:sparkle=1.65
	run.phase="end"
	complete()

func check_recall(i,verified=true):
	var r=recall_item()
	var success=i==r.key and verified
	var m=mark(mid)
	var fresh=int(m.get("last",stamp))<stamp and int(run.version)<2 and int(run.get("asked",-1))==stamp
	m["recalls"]=int(run.version)+1
	run["review_ok"]=success
	run["known"]=not fresh
	run["reply"]=i
	run["won"]=""
	if success and fresh:
		m["held"]=true
		m["seal"]=true
		m["assist"]=false
		m["interval"]=min(30,int(m.get("interval",1))*3)
		m["due"]=stamp+int(m.interval)
		if task.rival in s.rivals:
			var rv=s.rivals[task.rival]
			if rv.n>=2 and not rv.win and int(rv.last)<stamp and r.rival==task.rival:
				rv.win=true
				run.won=task.rival
		play("gate")
		sparkle=1.65
	elif success:
		m["due"]=stamp+14
		play("good")
	else:
		m["held"]=false
		m["due"]=stamp+1
		m["interval"]=1
		if not success:
			fault()
			play("think")
	m["last"]=stamp
	s.marks[mid]=m
	var original=lang.original_reviews.get(mid,r) if int(run.version)%2==1 else lang.original_cards.get(mid,r)
	log_event("Abruf","richtig mit Selbstauskunft" if success else "weiter üben",false,original.review+"\n"+original.answers[i]+"\n"+run.answer,"" if success else task.rival)
	run.phase="reveal"
	complete()

func complete():
	s.recent=active
	s.sessions.erase(mid)
	s.last=""
	rec=""
	save_game()
	go("play")

func ending(p):
	var review=run.phase=="reveal"
	var great=run.get("review_ok",false) if review else run.get("first_seal",false)
	var cap=loc("Stadtsiegel verdient!") if great else loc("Ein Fall zum Wiedersehen")
	if review:cap=loc("Abruf selbst bestätigt") if great else loc("Das üben wir noch einmal.")
	if run.get("won","")!="":cap=loc("Rivale besiegt!")
	if run.get("known",false):cap=loc("Unterbrochener Abruf · nur Übung")
	txt(cap,40,155,890,84,38,GREEN if great else GOLD,"title",p)
	if great:
		var seal=box(774,176,145,145,BLUE,GOLD,73,p,9,4)
		seal.pivot_offset=Vector2(72,72)
		box(8,8,129,129,CLEAR,PAPER,65,seal,0,2)
		txt("✓",12,5,121,84,62,GOLD,"title",seal,1)
		txt(loc("ABRUF") if review else loc("SIEGEL"),12,86,121,30,17,PAPER,"strong",seal,1)
		seal.rotation=-.18
		if moving and not auto:
			seal.modulate.a=.2
			seal.scale=Vector2.ONE*1.85
			var drift=seal.create_tween().set_parallel(true)
			drift.tween_property(seal,"scale",Vector2.ONE,.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			drift.tween_property(seal,"modulate:a",1.0,.22)
	var m=mark(mid)
	var summary=""
	if review:
		var r=recall_item()
		summary=r.answers[r.key]+"\n"+r.why
		if run.won!="":summary+=loc("\nBesiegt   ·   ")+loc(run.won)
	else:
		summary=loc("Selbst bestätigt   %d / 3     ·     ")%run.flags.count(true)+(loc("Übung mit Hilfe") if run.assist else loc("Übung ohne Hilfe"))
		if active=="ma":summary+=loc("\nZahl ")+(loc("richtig") if run.math_ok else loc("noch unsicher"))
		summary+="\n"+(loc("Ein neuer Weg öffnet sich im Viertel.") if great and count_mark("seal",active)+3<=bank[active].size() else (loc("Wende dein Wissen später in einem anderen Fall an.") if great else loc("Beim nächsten neuen Abruf kannst du dir das Siegel noch verdienen.")))
	txt(summary,45,245,705 if great else 897,181,24,PAPER,"body",p)
	var w=box(41,439,911,136,Color("282f40"),BORDER,12,p)
	txt(loc("Wiedersehen   ·   ")+nice(dt(m.due)),17,5,857,48,25,GOLD,"strong",w)
	var why=loc("Eine frische Frage zeigt, ob du das Prinzip selbst abrufen kannst.")
	if int(m.get("recalls",0))>=2:why=loc("Beide Abrufe sind bekannt. Suche für den nächsten Versuch einen neuen, externen Praxisfall.")
	elif task.rival in s.rivals and s.rivals[task.rival].n>=2 and not s.rivals[task.rival].win:why=loc("Aktiver Rivale  ·  ")+loc(task.rival)+loc("  –  Schlage ihn an einem anderen Tag im neuen Fall.")
	txt(why,17,51,873,78,20,MUTED,"body",w)
	var next=candidates()[0]
	txt(loc("Als Nächstes     /     ")+subject_name(cards[next].f)+"   ·   "+cards[next].title,44,602,910,52,24,GREEN,"strong",p)
	txt(reason(next),44,653,898,57,20,MUTED,"body",p)
	if not review and not s.get("reflected",false):
		btn(loc("Zur Stadt"),43,735,193,69,go.bind("map"),"ghost",21,p,"end")
		btn("Feedback",249,735,155,69,go.bind("feedback"),"teal",20,p,"feedback")
	else:btn(loc("Zur Stadt"),43,735,349,69,go.bind("map"),"ghost",23,p,"end")
	btn(loc("Weiter zum nächsten Fall   ›"),418,735,533,69,enter.bind(next),"gold",22,p,"next")

func reasoning(p):
	var r=recall_item()
	var own=run.phase=="own"
	var check=run.phase=="reflection"
	var en=active=="en"
	if own:
		txt(task.skill,40,164,894,72,26,GOLD,"strong",p)
		txt("Bring a new situation from work or your course. Record the question, your independent answer and the reason it works. Check it with a partner or solution key." if en else loc("Wähle zu dieser Fähigkeit eine neue Aufgabe aus deinem Kurs oder Alltag. Notiere Frage, eigene Lösung und Begründung. Prüfe danach mit Gegenüber oder Lösungsschlüssel. Keine reservierten Prüfungssätze verwenden."),41,244,901,152,23,PAPER,"body",p)
	elif check:
		tag(loc("Selbstkontrolle   /   Die Auswahl stimmt"),43,157,908,p,GREEN)
		txt(r.why,42,210,897,146,26,PAPER,"strong",p)
		txt(loc("Dein Denkweg"),42,363,857,44,21,GOLD,"strong",p)
	else:
		txt(r.review,43,157,896,144,24,PAPER,"body",p)
		txt(r.answers[int(run.reply)],43,306,899,88,23,GOLD,"strong",p)
	var line_edit=field(42,413,911,205,"Explain your decision in your own words." if en else loc("Begründe deine Entscheidung in eigenen Worten."),run.answer,p,true)
	line_edit.editable=not check
	if not check:line_edit.text_changed.connect(func():run.answer=line_edit.text;delay_save())
	msg=txt("",41,639,903,64,20,RED,"strong",p)
	if own:
		btn(loc("Noch unsicher"),42,735,316,68,extra_case.bind(false),"ghost",22,p,"unsure")
		btn(loc("Selbst geprüft und ohne Hilfe gelöst"),377,735,572,68,extra_case.bind(true),"gold",22,p,"confirm")
	elif check:
		txt(loc("Hast du das Prinzip selbst und ohne Hilfe erklärt?"),41,633,888,75,22,MUTED,"strong",p)
		btn(loc("Noch nicht"),42,736,367,67,check_recall.bind(int(run.reply),false),"ghost",21,p,"unsure")
		btn(loc("Ja, selbst erklärt"),427,736,525,67,check_recall.bind(int(run.reply),true),"gold",22,p,"confirm")
	else:
		btn("Compare   ›" if en else loc("Vergleichen    ›"),498,732,451,72,check_reason,"gold",22,p,"submit")

func check_reason():
	if words(run.answer)<3:
		setmsg("Explain your reason first." if active=="en" else loc("Begründe deine Wahl, bevor du vergleichst."))
		return
	Journal.mark(self,mission_evidence(),null,null,null,{"kind":"open"})
	timing.finish("text")
	if int(run.reply)==recall_item().key:progress_step("reflection")
	else:check_recall(int(run.reply),false)

func extra_case(ok):
	if ok and words(run.answer)<8:
		setmsg(loc("Notiere zuerst den Fall, deine Lösung und den Grund."))
		return
	var m=mark(mid)
	var original=true
	var answer=run.answer.strip_edges().to_lower()
	for record in s.log:
		if record.antwort.strip_edges().to_lower()==answer:original=false
	if ok and not original:
		setmsg(loc("Dieses Beispiel ist schon bekannt. Verwende einen neuen Fall."))
		return
	Journal.mark(self,mission_evidence(),null,null,null,{"kind":"open" if ok else "skip"})
	if ok:
		m.seal=true
		m.held=true
		if task.rival in s.rivals:
			var rv=s.rivals[task.rival]
			if rv.n>=2 and int(rv.last)<stamp:rv.win=true
		sparkle=1.65
		play("gate")
	m.last=stamp
	m.due=stamp+(14 if ok else 1)
	s.marks[mid]=m
	timing.finish("text")
	log_event("Externer Praxisfall","Selbst geprüft" if ok else "Offen",false,run.answer)
	s.sessions.erase(mid)
	s.last=""
	rec=""
	home_hint=(loc("Praxisfall selbst bestätigt. ") if ok else loc("Praxisfall offen. "))+loc("Nächster Abruf am ")+nice(dt(m.due))
	save_game()
	go("map")
