extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Remember a handover, incorporate an amendment, then reconstruct it
## without answer options. The surprise check reuses the first handover
## after two intervening jobs. It is not a long-term retention measure.
const ROUNDS=3
const FACTS=["Treffpunkt","Uhrzeit","Pakete","Schließfach","Code"]
const ROUTES=["Passhöhe","Nordufer","Basislager","Seilbahn","Osttor","Südkamm","Talstation","Observatorium"]
const NAMES=["ÜBERGABE","WINTERPOST","BLÜTENPOST","SOMMERPOST","HERBSTPOST"]
const TINT=[Color("64efe0"),Color("82ebff"),Color("ffa7cb"),Color("ffe480"),Color("ff993a")]
var g
var rng=RandomNumberGenerator.new()
var view="menu"
var job={}
var batch=[]
var row={}
var stage=0
var timed=false
var seconds=0.
var interrupted=false
var fields=[]
var bar
var timer
var start_ms=0
var paused=""
var held_draft=[]
var held_field=0
var held_caret=0
var elapsed_before_pause=0
var tick_color
var benchmark=""
var attempts=[]
var check_result={}

func start_check(step):
	benchmark=step
	stage=1
	timed=true
	attempts=[]
	check_result={}
	start()

func open(game):
	g=game
	benchmark=""
	rng.randomize()
	timed=g.s.get("dispatch",{}).get("timed",false)
	menu()

func mode_key():
	return "sprint" if timed else "study"

func stats():
	return g.s.get("dispatch",{}).get(mode_key(),{})

func heading(caption):
	g.page("flat")
	tick_color=TINT[g.season_index()]
	g.btn(g.loc("‹   Zurück"),54,41,194,61,leave,"ghost",21,null,"back")
	g.tag(g.loc("Gedächtnis")+"    /    "+g.loc(NAMES[g.season_index()]),289,56,781,null,tick_color)
	g.glyph("logo",1460,30,77,77,g.SUN)
	g.txt(caption,49,116,1320,114,86,g.PAPER,"race")

func menu():
	view="menu"
	stage=clampi(int(stats().get("stage",0)),0,3)
	heading(g.loc(NAMES[g.season_index()]))
	var card=g.box(54,256,806,570,Color("202733"),g.CLEAR,0)
	var sky=g.image_at("home",0,0,806,230,card)
	sky.texture=preload("res://art/horizon/winter.png") if g.season_index()==1 else g.art.home
	sky.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	g.box(0,0,806,230,Color("0a122d69"),g.CLEAR,0,card)
	g.box(0,226,806,5,tick_color,g.CLEAR,0,card)
	g.txt(g.loc("Drei Aufträge mit kurzfristigen Änderungen. Merke dir die Angaben, lies die Änderung und tippe den neuen Stand aus dem Kopf."),34,251,739,112,26,g.PAPER,"strong",card)
	g.txt(g.loc("Am Ende brauchst du den ersten Auftrag noch einmal. Prüfe danach, welche Zahl du verwechselt hast."),35,365,731,79,22,g.MUTED,"body",card)
	g.btn(g.loc("Starten    /    Enter    ›"),34,462,734,78,start,"gold",25,card,"dispatch_start")
	var p=g.box(882,256,663,570,Color("171e2b"),g.CLEAR,0)
	g.tag(g.loc("Dein Modus"),37,29,572,p,tick_color)
	g.btn(g.loc("Auf Zeit") if timed else g.loc("Ohne Uhr"),36,77,584,68,toggle,"teal",24,p,"pace")
	g.txt(g.loc("Je %d Sekunden für den Auftrag. Beim Abruf zählt die Genauigkeit.")%read_limit() if timed else g.loc("Lies in deinem Tempo. Sobald du die Änderung öffnest, verschwindet der Auftrag."),36,167,587,91,22,g.PAPER,"body",p)
	g.line(37,275,587,p)
	g.tag(g.loc("Stufe %02d")%(stage+1)+"    /    "+g.loc("%d Angaben")%count(stage),37,302,593,p,g.SUN)
	var past=stats().get("history",[])
	var message=g.loc("Der erste Durchgang setzt deinen Vergleichswert.")
	if past:
		var last=past.back()
		message=g.loc("Zuletzt    %d/%d direkt    ·    %d/%d später")%[last.hit,last.n,last.late,last.late_n]
	g.txt(message,36,339,590,77,26,g.PAPER,"strong",p)
	g.txt(g.loc("Die Stufe steigt bei mindestens 85 % und fehlerfreiem spätem Abruf. Bei weniger als 60 % fällt sie. Das ist kein allgemeiner Gedächtnistest."),37,422,578,125,20,g.MUTED,"body",p)
	if g.keys.keyboard:g.keys.select(g.hooks.dispatch_start)

func toggle():
	timed=not timed
	menu()

static func count(level):
	return mini(5,3+level)

func read_limit():
	return [13,15,17,12][stage]

static func clock(minutes):
	return "%02d:%02d"%[int(minutes/60),int(minutes)%60]

static func valid(raw,answer,i):
	var text=str(raw).strip_edges()
	if i==1:
		if text.length()==4 and ":" in text:text="0"+text
		if text.length()==3 and text.is_valid_int():text="0"+text
		return text==answer or text==answer.replace(":","")
	return text==answer

func generate(level,place,change):
	var time=rng.randi_range(84,224)*5
	var old=[str(rng.randi_range(11,69)),clock(time),str(rng.randi_range(4,23)),str(rng.randi_range(115,985)),str(rng.randi_range(1000,9999))]
	var fresh=old.duplicate()
	var updates=[]
	var changes=[change]
	if level==3:changes.append((change+rng.randi_range(1,4))%5)
	for id in changes:
		var motion=5*rng.randi_range(2,7)
		match id:
			0:
				fresh[0]=str(int(old[0])+rng.randi_range(1,6))
				updates.append(["Treffpunkt","Neuer Treffpunkt    %s",fresh[0]])
			1:
				fresh[1]=clock(time+motion)
				updates.append(["Uhrzeit","Abfahrt    %s Minuten später",str(motion)])
			2:
				var extra=rng.randi_range(2,7)
				fresh[2]=str(int(old[2])+extra)
				updates.append(["Pakete","%s zusätzliche Pakete",str(extra)])
			3:
				fresh[3]=str(int(old[3])-rng.randi_range(1,13))
				updates.append(["Schließfach","Neues Schließfach    %s",fresh[3]])
			4:
				fresh[4]=str(int(old[4])-rng.randi_range(1,9)) if int(old[4])>=1010 else str(int(old[4])+13)
				updates.append(["Code","Neuer Code    %s",fresh[4]])
	return {"original":old.slice(0,count(level)),"values":fresh.slice(0,count(level)),"updates":updates,"place":place,"changed":changes}

func start():
	batch=[]
	var available=ROUTES.duplicate()
	var indices=range(count(stage))
	for i in ROUNDS:
		var place=available.pop_at(rng.randi_range(0,available.size()-1))
		var change=indices.pop_at(rng.randi_range(0,indices.size()-1))
		# Keep the kind and order of updates fixed across personal checks.
		# The places, times and other details stay unpredictable.
		if benchmark:change=[2,1,3][i]
		batch.append(generate(stage,place,change))
	row={"n":0,"hit":0,"late":0,"late_n":0,"stage":stage,"day":g.day,"seconds":0.,"round":0}
	interrupted=false
	held_draft.clear()
	read()

func read():
	view="read"
	job=batch[row.round]
	seconds=read_limit()
	heading(g.loc(job.place).to_upper())
	g.tag(g.loc("Auftrag %d von 3    /    Einprägen")%(row.round+1),58,246,1058,null,g.SUN)
	var size=job.values.size()
	var width=1480./size
	for i in size:
		var p=g.box(57+i*width,321,width-13,254,Color("202937"),g.CLEAR,0)
		g.box(0,0,width-13,6,tick_color,g.CLEAR,0,p)
		g.tag(g.loc(FACTS[i]),22,31,width-57,p,g.MUTED)
		g.txt(job.original[i],7,67,width-26,147,81,g.PAPER,"race",p,1)
	timer=g.txt("",1254,224,270,64,35,g.PAPER,"strong",null,2)
	bar=g.box(57,598,1467,9,tick_color,g.CLEAR,1)
	bar.visible=timed
	g.txt(g.loc("Bilde eine kurze Geschichte aus Ort, Zeit und Anzahl. Lies die Änderung erst, wenn du bereit bist."),57,673,730,138,25,g.MUTED,"body")
	g.btn(g.loc("Änderung lesen    /    Enter    ›"),861,690,665,91,amend,"gold",26,null,"amend")
	refresh()

func amend():
	if view!="read":return
	view="change"
	heading(g.loc("ÄNDERUNG"))
	g.tag(g.loc(job.place),60,247,790,null,tick_color)
	for i in job.updates.size():
		var edit=job.updates[i]
		var p=g.box(57,312+i*136,1467,126,Color("243041"),g.CLEAR,0)
		g.txt(g.loc(edit[1])%edit[2],43,9,1362,107,48,g.PAPER,"title",p)
	g.txt(g.loc("Alles andere bleibt gleich. Rechne die Änderung ein, bevor du die Angaben übergibst."),57,653,746,135,25,g.MUTED,"body")
	g.btn(g.loc("Aus dem Kopf    /    Enter    ›"),862,684,662,91,recall,"gold",25,null,"recall")

func recall():
	view="recall"
	var late=row.round==ROUNDS
	if late:job=batch.front()
	heading(g.loc(job.place).to_upper())
	g.tag(g.loc("Zurück zum ersten Auftrag   /   Letzter Stand") if late else g.loc("Auftrag %d von 3    /    Letzter Stand")%(row.round+1),57,243,1203,null,tick_color)
	var size=job.values.size()
	fields=[]
	var width=1480./size
	for i in size:
		var p=g.box(57+i*width,320,width-13,222,Color("1e2735"),g.CLEAR,0)
		g.tag(g.loc(FACTS[i]),23,27,width-58,p,g.MUTED)
		var editor=g.field(22,86,width-57,88,"HH:MM" if i==1 else "…","",p)
		editor.max_length=6
		editor.add_theme_font_size_override("font_size",37)
		editor.alignment=HORIZONTAL_ALIGNMENT_CENTER
		editor.text_submitted.connect(advance.bind(i))
		fields.append(editor)
	g.txt(g.loc("Gib die Uhrzeit als 09:15 oder 0915 ein. Enter springt weiter. Leere Felder zählen als ausgelassen."),59,634,732,142,24,g.MUTED,"body")
	g.btn(g.loc("Übergeben    ›"),869,673,652,86,submit,"gold",26,null,"dispatch_submit")
	start_ms=Time.get_ticks_msec()
	fields[0].grab_focus()

func advance(_value,i):
	if view!="recall":return
	if i<fields.size()-1:fields[i+1].grab_focus()
	else:submit()

func submit():
	if view!="recall":return
	# All fields are committed together. Writing the first journal entry
	# must never add storage latency to the remaining responses.
	var duration=(Time.get_ticks_msec()-start_ms)*.001
	row.seconds+=duration
	var inputs=fields.map(func(f):return f.text.strip_edges())
	var late=row.round==ROUNDS
	var hits=0
	for i in fields.size():
		var hit=valid(inputs[i],job.values[i],i)
		hits+=int(hit)
		var id=Trace.instance_id("dispatch/"+str(i),[job.original,job.updates,job.place])
		Trace.mark(g,id,hit,duration,false,{"interrupted":interrupted,"review":late,"part":i})
	if benchmark:attempts.append(inputs)
	elif hits==inputs.size():g.play("frost" if late and g.season_index()==1 else "good",-3.)
	if late:
		row.late=hits
		row.late_n=fields.size()
		finish()
	else:
		row.n+=fields.size()
		row.hit+=hits
	if benchmark:
		# Withhold all correct details until the fourth reconstruction.
		row.round+=1
		if row.round<ROUNDS:read()
		elif row.round==ROUNDS:recall()
		else:check_feedback()
		return
	view="feedback"
	heading(g.loc("ÜBERGABE    %d / %d")%[hits,inputs.size()])
	g.tag(g.loc(job.place),56,239,1008,null,tick_color)
	for i in inputs.size():
		var hit=valid(inputs[i],job.values[i],i)
		var col=g.GREEN if hit else g.RED
		var p=g.box(56,289+74*i,1466,68,Color("202734"),g.CLEAR,0)
		g.txt(g.loc(FACTS[i]),24,0,250,66,23,g.PAPER,"strong",p)
		var edit=job.changed.find(i)
		var note=g.loc("Unverändert") if edit<0 else job.original[i]+"    /    "+g.loc(job.updates[edit][1])%job.updates[edit][2]
		g.txt(note,293,0,541,66,21,g.MUTED,"body",p)
		g.txt(("OK   " if hit else ("Check   " if g.english else "Prüfen   "))+(inputs[i] if inputs[i] else "–"),875,0,287,66,24,col,"strong",p)
		g.txt("→    "+job.values[i],1177,0,241,66,30,g.PAPER,"title",p,2)
	g.btn(g.loc("Weiter    /    Enter    ›"),861,714,662,87,proceed,"gold",25,null,"dispatch_next")

func proceed():
	if view!="feedback":return
	row.round+=1
	if row.round<ROUNDS:read()
	elif row.round==ROUNDS:recall()
	else:score()

static func adjust(r):
	if r.hit*100>=85*r.n and r.late==r.late_n:return mini(3,r.stage+1)
	if r.hit*100<60*r.n:return maxi(0,r.stage-1)
	return r.stage

func finish():
	if interrupted:return
	if benchmark:
		check_result=g.checks.record_check("memory",benchmark,row)
		return
	if not g.s.has("dispatch"):g.s.dispatch={}
	var data=g.s.dispatch
	data.timed=timed
	var info=stats()
	info.stage=adjust(row)
	if not info.has("history"):info.history=[]
	info.history.append(row.duplicate(true))
	while info.history.size()>80:info.history.pop_front()
	data[mode_key()]=info
	g.save_game()

func check_feedback():
	view="check_feedback"
	var en=g.english
	heading(("MEMORY" if en else "GEDÄCHTNIS")+"    /    %d + %d"%[row.hit,row.late])
	g.tag("Your entry   →   Correct detail" if en else "Deine Eingabe   →   Richtige Angabe",56,227,1440,null,tick_color)
	for i in 4:g.tag(g.loc(FACTS[i]),348+299*i,287,282,null,g.MUTED)
	for k in 4:
		var j=batch[k%3]
		var line=g.box(56,335+80*k,1482,70,Color("202733"),g.CLEAR,1)
		var title=g.loc(j.place) if k<3 else ("First job again" if en else "Erster Auftrag erneut")
		g.txt(title,19,0,254,69,22,g.PAPER,"strong",line)
		for i in 4:
			var own=attempts[k][i]
			var ok=valid(own,j.values[i],i)
			g.txt("OK   "+j.values[i] if ok else (own if own else "–")+"  →  "+j.values[i],292+299*i,0,286,69,24,g.GREEN if ok else g.RED,"strong",line)
	var note="OK means correct. Arrows show the correction. The last row repeats the first job." if en else "OK heißt richtig. Pfeile zeigen die Korrektur. Die letzte Zeile zeigt den zweiten Abruf des ersten Auftrags."
	if interrupted:note=g.loc("Pause    /    Diese Runde wurde nicht gewertet.")
	g.txt(note,56,673,1480,67,23,g.MUTED,"body")
	g.btn(("My checks" if en else "Meine Checks")+"    /    Enter    ›",861,758,676,81,leave,"gold",24,null,"memory_result")
	if g.keys.keyboard:g.keys.select(g.hooks.memory_result)

func score():
	view="result"
	heading(g.loc("SCHICHTENDE"))
	var cells=[[g.loc("Direkt"),"%d / %d"%[row.hit,row.n]],[g.loc("Erster Auftrag später"),"%d / %d"%[row.late,row.late_n]],[g.loc("Eingabezeit"),g.decimal("%.1f s"%row.seconds)]]
	for i in 3:
		var p=g.box(55+i*498,263,481,174,Color("1a2331"),g.CLEAR,0)
		g.tag(cells[i][0],26,25,425,p,g.MUTED)
		g.txt(cells[i][1],22,67,422,88,60,g.SUN if i==1 else g.PAPER,"race",p)
	g.txt(g.loc("Pause    /    Diese Runde wurde nicht gewertet.") if interrupted else g.loc("Nächste Stufe    %02d")%(adjust(row)+1),56,475,1350,69,34,tick_color,"title")
	g.txt(g.loc("Beim nächsten Termin Ort, Zeit und Auftrag aus dem Kopf aufschreiben. Dann mit der Nachricht vergleichen. Die vierte Abfrage hier prüft nur ein paar Minuten."),55,552,1260,108,26,g.PAPER,"body")
	g.btn(g.loc("Zurück"),56,742,382,76,menu,"ghost",24,null,"back_dispatch")
	g.btn(g.loc("Noch einmal    /    R"),891,742,639,76,retry,"gold",25,null,"dispatch_retry")

func retry():
	stage=clampi(int(stats().get("stage",stage)),0,3)
	start()

func leave():
	if benchmark:
		benchmark=""
		g.checks.return_metric("memory",check_result)
		return
	if view=="menu":g.go("home")
	else:menu()

func pause():
	if view not in ["read","change","recall"]:return
	interrupted=true
	paused=view
	if view=="recall":
		held_draft=fields.map(func(field):return field.text)
		held_field=maxi(0,fields.find(g.keys.owner()))
		held_caret=fields[held_field].caret_column
		elapsed_before_pause=maxi(0,Time.get_ticks_msec()-start_ms)
	view="pause"
	heading(g.loc("PAUSE"))
	g.txt(g.loc("Du kannst weiter üben. Diese Runde geht nicht in deinen Vergleich ein."),59,290,1221,132,27,g.PAPER,"body")
	g.btn(g.loc("Weiter    /    Enter    ›"),61,544,633,85,resume,"gold",25,null,"dispatch_resume")

func resume():
	if view!="pause":return
	if paused=="recall":
		recall()
		for i in mini(fields.size(),held_draft.size()):
			fields[i].text=held_draft[i]
			fields[i].caret_column=fields[i].text.length()
		var field=fields[mini(held_field,fields.size()-1)]
		field.grab_focus()
		field.caret_column=clampi(held_caret,0,field.text.length())
		held_draft.clear()
		start_ms-=elapsed_before_pause
	elif paused=="change":
		view="read"
		amend()
	else:
		var left=seconds
		read()
		seconds=left
		refresh()

func refresh():
	if timed:
		timer.text="%.0f s"%ceilf(seconds)
		bar.size.x=1467.*seconds/read_limit()

func tick(dt):
	if view!="read" or not timed:return
	seconds=maxf(0.,seconds-dt)
	refresh()
	if seconds<=0.:amend()

func input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	if e.keycode==KEY_ESCAPE:
		if view in ["read","change","recall"]:pause()
		elif view=="pause":resume()
		else:leave()
		return true
	if g.keys.owner():return false
	if view=="result" and e.keycode==KEY_R:
		retry()
		return true
	if e.keycode not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:return false
	match view:
		"menu":start()
		"read":amend()
		"change":recall()
		"pause":resume()
		"feedback":proceed()
		"result":menu()
		"check_feedback":leave()
		_:return false
	return true
