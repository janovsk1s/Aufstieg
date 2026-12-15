extends RefCounted
## One clock per prompt, owned by its saved draft. Screen changes, feedback,
## a game restart and the wall clock can never create extra thinking time.
## The exam's absolute deadline and Ringflug's hard limits stay independent.
const MAX_ROWS=600
const KINDS={"sprint":"Sprint","training":"Dauerlauf","play":"Stadtfälle","press":"Druckschluss","radio":"Funkverkehr","market":"Markt","blitz":"Blitzrunde","post":"Stadtpost"}
const MODES=["Ohne Ziel","Standard","Kurz"]
const LABELS={"hit":"Direkt richtig","miss":"Fehler","help":"Mit Hilfe","skip":"Ausgelassen","guess":"Geraten","text":"Eigene Antwort","trade":"Gehandelt"}
const PHASE={"intro":"Einstieg","guide":"Anwendung","transfer":"Neuer Fall","follow":"Rückfrage","review":"Wiedersehen","rationale":"Begründung","own":"Eigener Fall"}
var g
var profile={}
var item={}
var paused=false
var modal
var old_focus
var actions=[]
var focus_index=0
var caption
var bar
var gauge_width=0.
var last_second=-1
var since_save=0.
var board
var was_talking=false
var pending=preload("res://tippen.gd").new()
var number_field:LineEdit
var submit_number:Callable

func setup(game):
	g=game
	if not g.s.has("pacing"):g.s.pacing={"mode":1,"seq":0,"rows":[],"saved":[]}
	profile=g.s.pacing
	profile.mode=clampi(int(profile.mode),0,2)
	board=preload("res://zeitmenue.gd").new()

static func clock(seconds):
	var n=maxi(0,floori(seconds+.00001))
	return "%d:%02d"%[int(n/60),n%60]

static func objective(row):
	return row.grade not in ["text","trade"]

static func on_time(row):
	return row.goal>0 and int(row.extended)==0 and row.seconds<=row.goal+.00001

static func split(row):
	if row.is_empty():return ""
	var text=clock(row.seconds)
	if row.goal>0:text+=" / "+clock(row.goal)
	if row.goal>0 and not on_time(row):text+="  +"
	return text

func summary(draft):
	var finished=[]
	var elapsed=0.
	var hits=0
	var quick=0
	var scored=0
	var timed=0
	for r in draft.get("clocks",{}).values():
		elapsed+=r.seconds
		if not r.has("grade"):continue
		finished.append(r)
		if objective(r):
			scored+=1
			if r.grade=="hit":hits+=1
			if r.goal>0:
				timed+=1
				if r.grade=="hit" and on_time(r):quick+=1
	var parts=[clock(elapsed)+g.loc(" aktiv")]
	if scored:parts.append(g.loc("%d/%d direkt richtig")%[hits,scored])
	if timed:parts.append(g.loc("%d im Ziel")%quick)
	return "    ·    ".join(parts) if finished.size()>0 else ""

# Resolve titles from stable case IDs even for tasks parked in another language.
func display_title(row):
	if row.kind in ["sprint","training","play"] and row.get("id","") in g.cards:
		var title=g.cards[row.id].title
		if row.kind=="play":title+="   /   "+g.loc(row.title.get_slice("   /   ",1))
		return title
	return g.loc(row.title)

func campaign():
	var key=g.run.phase
	if key=="hint":key="guide"
	var f=g.active
	if key in PHASE:
		var times={"intro":45,"guide":60,"review":60,"rationale":100,"own":300,"transfer":{"ma":150,"bw":210,"de":300,"en":150}[f],"follow":60}
		if f=="ma" and key in ["intro","guide","review"]:times[key]-=10
		mount(g.run,key,f,times[key],Rect2(240,28,287,55),g.lang.original_cards.get(g.mid,g.task).title+"   /   "+PHASE[key],g.mid)
	elif key in ["lesson","solved","judge","end","reveal","reflection"]:
		var text=summary(g.run)
		if text!="":
			var panel=g.box(30,101,496,60,g.DARK,g.CLEAR,1)
			g.txt(text,12,3,471,53,21,g.PAPER,"strong",panel,1)

func mount(draft,key,f,base,rect,title,id=""):
	var kind=g.screen if g.screen!="shop" else "market"
	if kind=="sprint" and g.runner and g.runner.continuous:kind="training"
	if not draft.has("clocks"):draft.clocks={}
	if not draft.clocks.has(key):
		var goal=0 if profile.mode==0 else (roundi(base*.75) if profile.mode==2 else int(base))
		profile.seq=int(profile.seq)+1
		draft.clocks[key]={"seq":profile.seq,"seconds":0.,"goal":goal,"extended":0,"limit":goal,"waiting":false,"kind":kind,"subject":f,"title":title,"id":id}
	var row=draft.clocks[key]
	if row.has("grade"):return
	# A view rebuild (e.g. correcting a word or revealing the gates) reuses the same row.
	item=row
	remove_saved(row.seq)
	var b=g.btn("",rect.position.x,rect.position.y,rect.size.x,rect.size.y,pause,"dark",21,null,"pace")
	b.tooltip_text=g.loc("Aktive Zeit  /  Zielzeit     ·     F8 für Pause oder Aufgabenwechsel")
	var height=rect.size.y
	g.glyph("time",14,(height-27)*.5,26,26,g.SUN,b)
	g.glyph("pause",rect.size.x-38,(height-24)*.5,23,23,g.PAPER,b)
	caption=g.txt("",43,-2,rect.size.x-84,height,28,g.PAPER,"title",b,1)
	gauge_width=rect.size.x-4.
	bar=g.box(2,height-5,gauge_width,4,g.SUN,g.CLEAR,0,b)
	bar.visible=row.goal>0
	last_second=-1
	refresh()
	if item.waiting:pause()

func refresh():
	var limit=float(item.limit)
	var left=limit-item.seconds
	var width=limit if item.extended==0 else extension()
	if limit>0.:bar.size.x=gauge_width*clampf(left/width,0.,1.)
	var second=floori(item.seconds+.00001)
	if last_second==second:return
	last_second=second
	var c=g.PAPER
	var label=clock(item.seconds)
	if item.goal>0:
		label+="  /  "+clock(item.goal)
		if int(item.extended)>0:label=clock(item.seconds)+"    +"+clock(ceili(maxf(0.,left)))
		if left<=width*.2 or int(item.extended)>0:c=g.RED
		bar.add_theme_stylebox_override("panel",g.style(g.RED if c==g.RED else g.SUN,g.CLEAR,0))
	caption.text=label
	caption.add_theme_color_override("font_color",c)

func watch_number(field:LineEdit,correct:bool,submit:Callable):
	if item.is_empty() or paused or not correct:
		clear_number()
		return
	pending.arm(field.text,true,item.seconds)
	number_field=field
	submit_number=submit

func clear_number():
	pending.cancel()
	number_field=null
	submit_number=Callable()

func current_number():
	return is_instance_valid(number_field) and number_field.is_visible_in_tree() and pending.matches(number_field.text)

func tick(dt):
	if item.is_empty() or paused:return
	if pending.at>=0.:
		if not current_number() or not submit_number.is_valid():clear_number()
		elif pending.ready(number_field.text,dt,item.goal>0 and item.seconds+dt+.00001>=item.limit):
			var send=submit_number
			item.seconds=pending.at
			clear_number()
			send.call()
			return
	item.seconds+=maxf(0.,dt)
	if item.goal>0 and item.seconds+.00001>=item.limit:
		item.seconds=float(item.limit)
		item.waiting=true
		refresh()
		g.play("think",-5.)
		pause()
		return
	refresh()
	since_save+=dt
	if since_save>=8.:
		since_save=0.
		g.delay_save()

func detach():
	clear_number()
	if paused:close_pause(false)
	item={}
	caption=null
	bar=null
	old_focus=null

func finish(grade):
	if item.is_empty():return {}
	var row=item
	if grade in ["hit","help","miss"] and current_number():row.seconds=pending.at
	row.grade=grade
	row.day=Time.get_date_string_from_system() if not g.auto else g.day
	row.seconds=snappedf(row.seconds,.001)
	row.waiting=false
	profile.rows.append(row.duplicate(true))
	while profile.rows.size()>MAX_ROWS:profile.rows.pop_front()
	remove_saved(row.seq)
	detach()
	return row

func guessed(entry):
	if not entry.has("pace"):return
	entry.pace.grade="guess"
	for r in profile.rows:
		if int(r.seq)==int(entry.pace.seq):
			r.grade="guess"
			break

func remove_saved(seq):
	for j in range(profile.saved.size()-1,-1,-1):
		if int(profile.saved[j].seq)==int(seq):profile.saved.remove_at(j)

func save_for_later():
	remove_saved(item.seq)
	profile.saved.push_front(item.duplicate(true))
	g.save_game()

func open_saved(slot):
	match slot.kind:
		"training":g.go("long_run")
		"play":g.enter(slot.id)
		"press","radio":
			g.activities[slot.kind].profile.index=int(slot.id)
			g.go(slot.kind)
		"post":
			g.s.post.lang=slot.subject
			g.s.post.slot[slot.subject]=int(slot.id)
			g.go("post")
		_:g.go(slot.kind)

func valid_saved(slot):
	var draft={}
	match slot.kind:
		"play":draft=g.s.sessions.get(slot.id,{})
		"press":draft=g.activities.press.profile.issues.get(str(slot.id),{})
		"radio":draft=g.activities.radio.profile.calls.get(str(slot.id),{})
		"market":draft=g.s.get("shop",{})
		"post":draft=g.s.post.drafts.get(slot.subject+str(slot.id),{})
		"blitz":draft=g.s.get("blitz",{}).get("round",{}).get("q",{})
		"sprint":draft=g.memory.profile.current.get("question",{})
		"training":draft=g.memory.profile.practice.get("question",{})
	for row in draft.get("clocks",{}).values():
		if int(row.seq)==int(slot.seq) and not row.has("grade"):return true
	return false

func prune():
	for i in range(profile.saved.size()-1,-1,-1):
		if not valid_saved(profile.saved[i]):profile.saved.remove_at(i)

func extension():
	return maxi(10,ceili(float(item.goal)/2.))

func input(e):
	if item.is_empty():return false
	if not (e is InputEventKey):return false
	if not e.pressed or e.echo:return paused
	if not paused:
		if e.keycode!=KEY_F8:return false
		pause()
		return true
	match e.keycode:
		KEY_ESCAPE,KEY_F8:resume()
		KEY_TAB,KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN:
			var back=e.keycode in [KEY_LEFT,KEY_UP] or (e.keycode==KEY_TAB and e.shift_pressed)
			if focus_index==-1 and back:focus_index=0
			focus_index=posmod(focus_index+(-1 if back else 1),actions.size())
			actions[focus_index].grab_focus()
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			if focus_index>=0:actions[focus_index].pressed.emit()
	return true

func pause():
	if paused or item.is_empty():return
	if "answer_log" in g:g.answer_log.hold()
	paused=true
	old_focus=g.get_viewport().gui_get_focus_owner()
	if is_instance_valid(old_focus):old_focus.release_focus()
	g.stage.hide()
	if g.screen=="sprint":
		g.sprint_music.stream_paused=true
		g.wind.stream_paused=true
	was_talking=g.tts_id!="" and DisplayServer.tts_is_speaking()
	if was_talking:DisplayServer.tts_pause()
	modal=g.box(0,0,1600,900,Color("080b11ed"),g.CLEAR,0,g)
	modal.mouse_filter=Control.MOUSE_FILTER_STOP
	var p=g.panel(321,144,958,612,modal)
	var accent=g.RED if item.waiting else g.SUN
	g.glyph("time",42,39,49,49,accent,p)
	g.tag(g.subject_name(item.subject)+"     /     "+g.loc(KINDS[item.kind]),113,45,767,p,accent)
	g.txt(g.loc("ZIELZEIT ERREICHT") if item.waiting else g.loc("PAUSE"),39,100,877,102,75,g.PAPER,"race",p)
	g.txt(display_title(item),44,205,863,68,28,g.PAPER,"strong",p)
	var info=clock(item.seconds)+g.loc(" aktiv")
	if item.goal>0:info+=g.loc("      /      Ziel  ")+clock(item.goal)
	if item.waiting:info+=g.loc("      ·      Du kannst dir mehr Zeit nehmen.")
	else:info+=g.loc("      ·      Die Uhr steht.")
	g.txt(info,44,277,874,60,24,accent,"strong",p)
	g.line(44,352,870,p)
	var desc=g.loc("Wechseln speichert den Entwurf und öffnet eine andere Aufgabe. „Für später“ bringt dich zu deinen Entwürfen.")
	var alt=g.loc("Merken & wechseln")
	match item.kind:
		"sprint","training":
			alt=g.loc("Tor auslassen")
			desc=g.loc("Auslassen zeigt dir die Lösung und zählt als offenes Tor. „Für später“ speichert deine Eingabe und hält den Lauf an.")
		"blitz":
			alt=g.loc("Lösung zeigen")
			desc=g.loc("Mit der Lösung siehst du den Rechenweg. Die Aufgabe bleibt zum Üben vorgemerkt. „Für später“ sichert deine Eingabe.")
		"market":
			alt=""
			desc=g.loc("Alle Einstellungen für heute bleiben erhalten. Erst wenn du den Verkauf startest, wird die Kasse abgerechnet.")
	g.txt(desc,44,366,866,100,23,g.MUTED,"body",p)
	actions=[]
	var label="+ "+clock(extension())+g.loc(" weiter") if item.waiting else g.loc("Weiter   /   F8")
	actions.append(g.btn(label,42,492,282 if alt!="" else 425,77,resume,"gold",24,p,"pace_resume"))
	if alt!="":actions.append(g.btn(alt,341,492,303,77,switch_task,"ghost",22,p,"pace_switch"))
	actions.append(g.btn(g.loc("Für später"),660 if alt!="" else 484,492,253 if alt!="" else 429,77,park,"ghost",23,p,"pace_save"))
	# A last-moment Return must never silently grant overtime.
	focus_index=-1
	g.save_game()

func close_pause(restore):
	if "answer_log" in g:g.answer_log.resume()
	paused=false
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
	modal=null
	actions=[]
	g.stage.show()
	if g.screen=="sprint":
		g.sprint_music.stream_paused=false
		g.wind.stream_paused=false
	if was_talking:
		if restore:DisplayServer.tts_resume()
		else:DisplayServer.tts_stop()
	was_talking=false
	if restore and is_instance_valid(old_focus) and old_focus.is_visible_in_tree():old_focus.grab_focus()
	old_focus=null

func resume():
	if not paused:return
	if item.waiting:
		item.extended=int(item.extended)+1
		item.limit=int(item.limit)+extension()
		item.waiting=false
		last_second=-1
		refresh()
	close_pause(true)
	g.save_game()

func park():
	if not paused:return
	save_for_later()
	close_pause(false)
	g.go("later")

func switch_task():
	if not paused:return
	var kind=item.kind
	if kind not in ["sprint","training","blitz"]:save_for_later()
	close_pause(false)
	match kind:
		"play":
			var next=g.candidates(g.active)
			next.erase(g.mid)
			for k in next:
				if not g.s.sessions.has(k) and not g.mark(k).get("seal",false):
					g.enter(k)
					return
			for k in next:
				if not g.s.sessions.has(k):
					g.enter(k)
					return
			g.go("later")
		"press":g.activities.press.advance()
		"radio":g.activities.radio.next_call()
		"post":g.post_pick_case((int(g.s.post.slot[g.s.post.lang])+1)%3)
		"blitz":
			var q=g.s.blitz.round.q
			q.shown=true
			q.help=true
			g.blitz_mark()
		"sprint","training":g.runner.commit_answer(-2)
