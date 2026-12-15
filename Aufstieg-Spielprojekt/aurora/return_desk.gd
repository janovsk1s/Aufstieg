extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Optional post-flight chapter. The player can resume a new campaign
## while a previous one still has calls open. A call has at most two parts.
const Book=preload("res://aurora/returns.gd")
const Stars=preload("res://aurora/constellation.gd")
const LV=preload("res://learning/latvian.gd")
const BG=Color("081429ed")
const TEAL=Color("83fdea")
const GOLD=Color("ffe497")
const PALE=Color("c4d7ef")
const HOT=Color("ff977c")
var ref
var a:
	get:return ref.get_ref()
var g
var from_page=""
var chart={}
var page_num=0
var index=-1
var part=0
var questions=[]
var editor
var message
var draft=""
var previous=""
var result=""
var back_to=""
var pending=0
var unlock=false
var next_safe=0

func t(de,en):
	return en if g.english else de

func setup(control):
	ref=weakref(control)
	g=control.g
	clear()

func clear():
	editor=null
	message=null
	index=-1
	pending=0
	draft=""
	previous=""
	chart={}
	questions=[]
	result=""
	next_safe=0
	unlock=false

func stars(data,x,y,w,h,active=-1,flash=-1,small=false,parent=null):
	var map=Stars.new()
	g.place(map,x,y,w,h,parent)
	map.setup(data,g.face.strong,g.moving,active,flash,small)
	return map

func link(x,y,width,large=false):
	var info=a.game.info
	if not Book.available(info):return
	var latest=info.charts[0]
	var n=Book.total(latest)
	var title=t("Rückrufe","Return calls")
	var b=g.btn("",x,y,width,270 if large else 68,open,"dark",22,null,"post")
	g.box(0,0,6,b.size.y,GOLD if n==5 else TEAL,g.CLEAR,0,b)
	g.txt("R    /    "+title,25,1,width-204,65,24,g.PAPER,"strong",b)
	g.txt("%d / 5"%n,width-165,0,92,66,23,g.SUN,"strong",b,2)
	g.glyph("arrow",width-55,18,29,33,TEAL,b)
	if large:
		stars(latest,20,61,width-40,126,Book.next(latest),-1,true,b)
		var desc=t("Neue Lage, neue Antwort. Schalte mit fünf Sternen die Lackierung Komet frei.","Plans changed. Answer all five stations to unlock the Comet livery.")
		if Book.has_comet(info):desc=t("Neue Aufgaben aus dieser Route. Die Punkte des Flugs bleiben erhalten.","New challenges from this flight. Your original score stays put.")
		g.txt(desc,25,191,width-52,68,21,PALE,"body",b)

func open(which=0,from_today=false):
	if a.view not in ["menu","log","win"] or not Book.available(a.game.info):return
	from_page="today" if from_today else a.view
	page_num=clampi(which,0,a.game.info.charts.size()-1)
	board()

func close():
	clear()
	if from_page=="today":
		g.go("today")
	elif from_page=="win":
		a.world.set_level(4,a.game.last.seed,a.game.last.choice==1)
		a.page("win","win")
		a.ui.win()
	elif from_page=="log":
		a.world.set_level(0,0,false)
		a.logbook()
	else:a.menu()

func turn(direction):
	if a.view!="post_map":return
	page_num=wrapi(page_num+direction,0,a.game.info.charts.size())
	board()

func board(flash=-1):
	clear()
	var list=a.game.info.charts
	chart=list[page_num]
	var n=Book.total(chart)
	var chosen=Book.next(chart)
	a.world.set_level(4,int(chart.seed),false)
	a.page("post_map","chart")
	a.ui.top(t("AURORA    /    Sternwarte","AURORA    /    Observatory")+"    ·    "+str(chart.day),close)
	g.txt(t("RÜCKRUFE","RETURN CALLS"),50,107,793,114,83,g.PAPER,"race")
	var intro=t("Der Plan hat sich geändert. Antworte allen fünf Stationen, um die Lackierung Komet freizuschalten.","The plan has changed. Answer all five stations to unlock the Comet livery.")
	if Book.has_comet(a.game.info):
		intro=t("Neue Fälle aus deinem Flug. An jeder Station findest du auch den ursprünglichen Lösungsweg.","New cases from your flight. Each station also keeps the original worked solution.")
	g.txt(intro,58,224,727,86,24,PALE,"body")
	var map=stars(chart,800,106,729,380,chosen,flash)
	map.enable_selection(select)
	var selected=""
	for i in 5:
		var job=chart.stations[i]
		var done=Book.lit(job)
		var active=i==chosen
		var b=g.btn("",56,331+i*77,726,66,select.bind(i),"teal" if active else "ghost",21,null,"post"+str(i))
		var ink=GOLD if done else (g.SUN if active else TEAL)
		g.txt("0"+str(i+1),14,1,65,63,29,ink,"race",b,1)
		g.txt(a.name_of(i),87,1,270,63,23,g.PAPER,"strong",b)
		var domain=a.subject(job.source.domain)
		if int(job.parts)==2:domain="Σ  +  "+domain
		g.txt(domain,351,1,168,63,20,PALE,"body",b)
		var text=t("Offen","Open")
		if int(job.done)>0:text=t("Teil zwei","Part two")
		if not job.first and not job.done:text=t("Vertiefen","Revisit")
		if int(job.get("retry",-1))==int(job.done):text=t("Weiterüben","Retry")
		if done:text=t("Ohne Hilfe","Unaided") if Book.direct(job) else t("Nachgeholt","Repaired")
		g.txt(text,526,1,171,63,20,ink,"strong",b,2)
		b.focus_entered.connect(map.select.bind(i))
		b.mouse_entered.connect(map.select.bind(i))
		if active:selected="post"+str(i)
	var status=g.box(945,702,595,149,BG,g.CLEAR,1)
	g.box(0,0,4,149,TEAL if n<5 else GOLD,g.CLEAR,0,status)
	g.tag(t("Sternbild","Constellation")+"    /    "+str(n)+"  –  05",23,14,546,status,GOLD)
	if n<5:
		var hint=t("1 bis 5 wählen einen Ort. F1 zeigt den alten Funkspruch und zählt als Hilfe.","Press 1–5 for a station. F1 shows the previous call and counts as help.")
		g.txt(hint,24,49,544,85,22,g.PAPER,"strong",status)
	else:
		g.btn(t("Komet im Hangar ansehen","View Comet in the hangar")+"    /    C",22,59,552,72,equip,"gold",21,status,"post_equip")
		selected="post_equip"
	if list.size()>1:
		g.btn(t("Q   /   Älter","Q   /   Older"),56,740,198,62,turn.bind(1),"dark",20,null,"older")
		g.txt(t("Flug","Flight")+"   %02d   ·   %d / %d"%[int(chart.trip),page_num+1,list.size()],258,740,316,62,22,g.PAPER,"strong",null,1)
		g.btn(t("Neuer   /   E","Newer   /   E"),582,740,200,62,turn.bind(-1),"dark",20,null,"newer")
		g.txt(t("Die letzten drei Flüge bleiben im Funkbuch.","The radio log keeps the last three flights."),59,811,711,53,20,PALE,"body")
	else:
		var line=t("Auch nach einer Korrektur kannst du den Stern holen.","You can still light a star after a correction.")
		if n==5:
			var clean=chart.stations.filter(func(s):return Book.direct(s)).size()
			line=t("%d von 5 ohne Hilfe. Wähle eine Station, um die Lösung noch einmal zu lesen.","%d of 5 unaided. Select any station to revisit the solution.")%clean
		g.txt(line,58,747,726,76,23,PALE,"body")
	a.ui.focus(selected)

func equip():
	if not Book.has_comet(a.game.info):return
	clear()
	a.world.set_level(0,0,false)
	a.paint(4)

func select(i):
	if a.view!="post_map" or i<0 or i>=5:return
	index=i
	var job=chart.stations[i]
	questions=Book.deck(chart,i)
	part=int(job.done)
	draft=""
	previous=""
	result=""
	unlock=false
	if questions.size()!=int(job.parts):
		# A missing or retired exercise must never award anything.
		original(true)
		return
	if Book.lit(job):
		part=0
		result="review"
		feedback()
	else:compose()

func title():
	return "AURORA    /    "+a.name_of(index)+"    /    "+t("Rückruf","Return call")+("    %d – 02"%(part+1) if questions.size()>1 else "")

func panel(m,flash=-1):
	var p=g.box(1065,129,473,480,BG,g.CLEAR,0)
	var job=chart.stations[index]
	g.box(0,0,473,5,GOLD if Book.lit(job) else TEAL,g.CLEAR,0,p)
	g.tag(t("Sternbild","Constellation")+"    /    %d – 05"%Book.total(chart),25,20,419,p,GOLD)
	stars(chart,16,71,440,226,index,flash,true,p)
	g.line(25,312,423,p)
	g.tag(t("Hinflug","Outbound")+"    /    "+a.subject(job.source.domain),25,335,419,p,TEAL)
	g.txt(job.source.title,25,374,418,80,24,g.PAPER,"strong",p)
	if m.kind=="number" and questions.size()>1 and a.view=="post_task":
		var next=g.box(1065,620,473,118,BG,g.CLEAR,0)
		g.txt(t("Berechne den neuen Wert. Danach antwortest du auf den Funkspruch.","Get the new reading, then reply to the caller."),22,10,428,98,22,g.PAPER,"strong",next)

func accents():
	if questions[part].kind=="number":return ""
	var code=chart.stations[index].source.domain
	return LV.LETTERS if code=="lv" else ("äöüß" if code=="de" else "")

func insert(i,upper=false):
	if a.view!="post_task" or not is_instance_valid(editor):return
	var letters=accents()
	if i<0 or i>=letters.length():return
	var ch=letters[i]
	if upper or Input.is_key_pressed(KEY_SHIFT):ch="ẞ" if ch=="ß" else ch.to_upper()
	editor.grab_focus()
	editor.insert_text_at_caret(ch)

func return_id():
	var m=questions[part]
	var old=chart.stations[index].source
	if old.kind=="number":return Trace.instance_id("generator/return_numbers/"+old.id,m.prompt)
	if m.kind=="number":return Trace.instance_id("generator/beacon_return/"+str(int(old.signal.family)),m.prompt)
	if old.has("signal"):return "return_hunt/"+old.id
	return ("return_german/" if old.domain=="de" else "return_radio/")+old.id

func compose():
	Trace.begin(g,return_id())
	a.page("post_task","chart")
	a.ui.top(title(),board,true)
	var m=questions[part]
	var job=chart.stations[index]
	var number=m.kind=="number"
	g.txt(m.title.to_upper(),53,117,987,93,52,g.PAPER,"race")
	g.txt(m.prompt,57,223,942,156,25,g.PAPER,"body")
	g.txt(m.ask,57,380,943,95,24,TEAL,"strong")
	editor=g.field(55,495,944,114,t("Nur die Zahl …","Number only …") if number else t("Deine Antwort …","Your reply …"),draft,null,true)
	editor.add_theme_font_size_override("font_size",25)
	editor.set_caret_column(draft.length())
	editor.text_changed.connect(changed)
	editor.grab_focus()
	var letters=accents()
	for i in letters.length():
		g.btn(letters[i],55+i*72,627,61,55,insert.bind(i),"ghost",23,null,"post_letter"+str(i))
	var text=t("Die erste passende Zahl wird sofort übernommen.","Matching numbers are accepted automatically.") if number else t("Achte auf Schreibweise und Satzzeichen.","Check spelling and punctuation.")
	if int(job.get("retry",-1))==part:text=t("Versuche es noch einmal aus dem Kopf.","Try again from memory.")
	elif job.help:text=t("Du übst mit Hilfe. Das Licht kannst du weiterhin holen.","You used help. The star is still within reach.")
	message=g.txt(text,58,692,952,65,21,PALE,"body")
	g.btn(t("Hinflug   /   F1","Earlier call   /   F1"),55,783,264,71,original,"dark",21,null,"post_help")
	g.btn(t("Auflösen   /   F3","Show answer   /   F3"),330,783,293,71,submit.bind(true),"ghost",21,null,"post_skip")
	g.btn(t("Antworten","Send reply")+"    /    Enter    ›",635,783,364,71,submit,"gold",22,null,"post_send")
	panel(m)
	changed()

func changed():
	if a.view!="post_task" or not is_instance_valid(editor):return
	draft=editor.text
	var m=questions[part]
	# Immediate visual response. Commit after a brief gap, so that typing
	# 25 or 2,5 quickly cannot accidentally submit the prefix 2.
	if m.kind=="number" and Book.matches(draft,m):
		message.text=t("Signal stimmt","Signal matched")
		message.add_theme_color_override("font_color",TEAL)
		pending=Time.get_ticks_msec()+130
	else:
		pending=0
		if message.has_meta("prompt"):
			message.text=message.get_meta("prompt")
			message.add_theme_color_override("font_color",PALE)
		else:message.set_meta("prompt",message.text)

func tick():
	if pending and Time.get_ticks_msec()>=pending:
		pending=0
		if a.view=="post_task" and Book.matches(draft,questions[part]):submit()

func submit(skip=false):
	if a.view!="post_task":return
	var auto_number=pending>0
	pending=0
	var value=editor.text.strip_edges()
	if not value and not skip:
		message.text=t("Schreib zuerst deine Antwort. F3 zeigt die Lösung.","Write your answer first. F3 reveals the solution.")
		message.add_theme_color_override("font_color",HOT)
		editor.grab_focus()
		return
	var before=Book.has_comet(a.game.info)
	var job=chart.stations[index]
	var first=int(job.get("retry",-1))!=part
	result=Book.answer(a.game.info,chart,index,part,value,skip)
	if not result:return
	Trace.mark(g,return_id(),result!="repair",null,job.help or not first or skip,
		{"first":first,"kind":"reveal" if skip else "answer","automatic":auto_number,"instant_mode":questions[part].kind=="number"})
	unlock=result=="complete" and not before
	g.save_game()
	previous="" if skip else value
	draft=""
	g.play({"repair":"think","signal":"cell","star":"full","complete":"frost"}[result],-4.)
	next_safe=Time.get_ticks_msec()+260 if not g.auto else 0
	feedback()

func formatted(m,value):
	return g.decimal(str(value)) if m.kind=="number" else str(value)

func feedback():
	a.page("post_result","chart")
	a.ui.top(title(),board,true)
	var m=questions[part]
	var fail=result=="repair"
	var review=result=="review"
	var after=result=="signal" or (review and part+1<questions.size())
	var good=t("STERN AN","STAR LIT")
	if result=="signal":good=t("SIGNAL STIMMT","SIGNAL MATCHED")
	if result=="complete":good=t("STERNBILD VOLLSTÄNDIG","CONSTELLATION COMPLETE")
	if review:good=t("FUNKBUCH","RADIO LOG")
	if fail:good=t("NOCH EIN VERSUCH","ONE MORE TRY")
	g.txt(good,53,131,985,88,60,HOT if fail else g.SUN,"race")
	g.txt(m.prompt,57,223,942,144,23,g.PAPER,"body")
	g.txt(m.ask,57,368,942,74,21,PALE,"body")
	g.tag(t("Eine passende Antwort","A matching reply"),57,460,935,null,TEAL)
	g.txt(formatted(m,m.answers[0]),56,496,939,103,27,g.PAPER,"strong")
	g.line(57,606,937)
	g.txt(m.why,57,616,945,142,23,g.PAPER,"body")
	panel(m,index if result in ["star","complete"] else -1)
	if fail and previous!="":
		var p=g.box(1065,619,473,150,BG,g.CLEAR,0)
		g.tag(t("Deine Eingabe","Your entry"),19,11,432,p,HOT)
		var short=previous.replace("\n"," ").left(96)+("…" if previous.length()>96 else "")
		g.txt(short,19,45,433,98,19,g.PAPER,"body",p)
	if result=="complete":
		g.btn(("C    /    "+t("Komet freigeschaltet","Comet unlocked")) if unlock else ("C    /    "+t("Komet ansehen","View Comet")),1065,782,473,74,equip,"teal",22,null,"post_equip")
	var action=t("Neuer Rückruf","Next call")
	if fail:action=t("Aus dem Kopf","Try from memory")
	elif after:action=t("Funkspruch","Radio reply")
	elif review or result=="complete":action=t("Sternbild","Constellation")
	g.btn(t("Hinflug   /   F1","Earlier call   /   F1"),55,783,264,71,original,"dark",21,null,"post_help")
	g.btn(t("Übersicht","Overview"),330,783,212,71,board,"ghost",21,null,"post_list")
	g.btn(action+"    /    Enter    ›",553,783,444,71,proceed,"gold",22,null,"post_next")
	a.ui.focus("post_next")

func proceed():
	if a.view!="post_result":return
	next_safe=0
	previous=""
	if result=="repair":
		compose()
	elif result=="signal":
		part+=1
		compose()
	elif result=="star":
		var pick=Book.next(chart,index)
		if pick<0:board(index)
		else:
			index=pick
			part=int(chart.stations[pick].done)
			questions=Book.deck(chart,pick)
			if not questions:board()
			else:compose()
	elif result=="review" and part+1<questions.size():
		part+=1
		feedback()
	else:board(index if result=="complete" else -1)

func original(retired=false):
	if a.view not in ["post_task","post_result"] and not retired:return
	back_to="post_map" if retired else a.view
	pending=0
	var job=chart.stations[index]
	var src=job.source
	if not Book.lit(job) and not job.help:
		job.help=true
		g.save_game()
	a.page("post_source","chart")
	a.ui.top(t("Hinflug","Original flight")+"    /    "+a.name_of(index),restore,true)
	var p=g.box(55,132,733 if src.has("signal") else 982,618,BG,g.CLEAR,0)
	var w=p.size.x-56
	g.tag(t("Funkspruch","Radio call")+"    /    "+a.subject(src.domain),26,18,w,p,TEAL)
	g.txt(src.title,25,57,w,68,31,g.PAPER,"strong",p)
	g.txt(src.prompt,26,135,w,147,22,g.PAPER,"body",p)
	g.txt(src.ask,26,291,w,81,21,PALE,"body",p)
	g.line(26,385,w,p)
	g.txt(formatted(src,src.answer),26,395,w,86,25,GOLD,"strong",p)
	g.txt(src.why,26,483,w,122,21,g.PAPER,"body",p)
	if src.has("signal"):
		var s=src.signal
		var b=g.box(806,132,733,618,BG,g.CLEAR,0)
		g.tag(t("Radar    /    Ziel","Radar    /    Target"),26,18,677,b,TEAL)
		g.txt(s.location,24,57,685,67,30,GOLD,"strong",b)
		g.txt(s.task,26,135,675,136,22,g.PAPER,"body",b)
		g.txt(s.col_why,26,273,675,92,21,TEAL,"strong",b)
		g.line(26,377,678,b)
		g.txt(s.reading,26,387,675,120,21,g.PAPER,"body",b)
		g.txt(s.row_why,26,511,675,92,21,TEAL,"strong",b)
	else:stars(chart,1065,166,470,286,index,-1,true)
	var note=t("Dein Hinflug bleibt unverändert.","Your original flight stays unchanged.")
	if not Book.lit(job):note=t("Mit Hilfe. Du kannst den Stern weiterhin holen.","With help. The star is still within reach.")
	g.txt(note,56,783,850,73,23,PALE,"body")
	g.btn(t("Zurück","Back")+"    /    Enter    ›",1000,783,539,73,restore,"gold",23,null,"post_back")
	a.ui.focus("post_back")

func restore():
	if a.view!="post_source":return
	if back_to=="post_task":compose()
	elif back_to=="post_result":feedback()
	else:board()

func input(e):
	var k=e.keycode
	var enter=k in [KEY_ENTER,KEY_KP_ENTER]
	var editing=a.view=="post_task" and g.keys.owner()==editor
	if e.echo:return not editing or enter or k in [KEY_F1,KEY_F3,KEY_ESCAPE]
	if k==KEY_ESCAPE:
		if a.view=="post_map":close()
		elif a.view=="post_source":restore()
		else:board()
		return true
	if a.view=="post_map":
		if k>=KEY_1 and k<=KEY_5:select(k-KEY_1)
		elif k in [KEY_Q,KEY_E] and a.game.info.charts.size()>1:turn(1 if k==KEY_Q else -1)
		elif k==KEY_C and g.hooks.has("post_equip"):equip()
		elif enter and not g.keys.owner():
			var best=Book.next(chart)
			if best>=0:select(best)
			else:equip()
		else:return false
		return true
	if a.view=="post_source":
		if k==KEY_F1 or (enter and not g.keys.owner()):restore()
		else:return false
		return true
	if k==KEY_F1:
		original()
		return true
	if a.view=="post_task":
		if k==KEY_F3:
			submit(true)
			return true
		if not editing:return false
		if enter:
			submit()
			return true
		if e.alt_pressed and not e.ctrl_pressed and k>=KEY_A and k<=KEY_Z and accents()!="":
			var which=(LV.BASE if accents()==LV.LETTERS else "AOUS").find(char(k))
			if which>=0:
				insert(which,e.shift_pressed)
				return true
		return false
	if k==KEY_C and g.hooks.has("post_equip"):
		equip()
		return true
	if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and Time.get_ticks_msec()<next_safe:return true
	if enter and not g.keys.owner():
		proceed()
		return true
	return false
