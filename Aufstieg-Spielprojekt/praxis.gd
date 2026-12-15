extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Each catalogue row opens a sprint prompt without options and a different,
## unscored follow-up. Neither revealing a model nor typing a number can
## earn a seal, change sprint scores or certify exam readiness.
const Evidence=preload("res://learning/practice_log.gd")
const Learn=preload("res://sprint/gedaechtnis.gd")
var pairs={}
var g
var row={}
var pair={}
var first=[]
var return_key=""
var second=false
var revealed=false
var drafts={}
var attempt={}
var review=false
var returning=false
var german_prompt=false
var bridged=false
var clean_start=false
var note=""
var expected=null
var field
var working
var alert
var stopwatch
var ticking=false
var elapsed=0.
var previous_second=-1
var timer_text
var auto_number=true
var pending=preload("res://tippen.gd").new()
var mode_btn
var mode_tip
var transcript=false
var transcript_seen=false
var instant_used=false
var question_label

func setup(owner):
	g=owner
	drafts=g.s.get("practice_notes",{}).duplicate()
	pairs=JSON.parse_string(FileAccess.get_file_as_string("res://praxis.json"))

func start(topic,key,sc):
	if sc!=null:g.course_scroll=sc.scroll_vertical
	returning=sc==null
	return_key=key
	row=topic
	pair=pairs[topic.id]
	first=g.memory.display_item({"id":pair.id,"variant":pair.variant,"edition":2})
	begin(false)

func open_from_today(topic,delayed=false):
	g.plan_filter=false
	g.focus_ids=[]
	g.pf=topic.f
	g.course_scroll=0
	return_key=""
	returning=true
	row=topic
	pair=pairs[topic.id]
	first=g.memory.display_item({"id":pair.id,"variant":pair.variant,"edition":2})
	begin(delayed,delayed)

func begin(changed,delayed=false):
	pending.cancel()
	second=changed
	review=delayed
	german_prompt=false
	bridged=false
	attempt={}
	if review:
		drafts.erase(draft_key())
		drafts.erase(draft_key()+"-work")
	transcript=false
	transcript_seen=false
	instant_used=false
	revealed=false
	ticking=false
	elapsed=0.
	previous_second=-1
	expected=pair.get("number") if second else (first[5] if first.size()==6 else null)
	note=drafts.get(draft_key(),"")
	clean_start=note.is_empty() and drafts.get(draft_key()+"-work","").is_empty()
	g.go("praxis")

func draft_key():
	return row.id+("-check" if review else "-b" if second else "-a")

func back():
	pending.cancel()
	ticking=false
	if returning:
		g.go("academy" if return_key=="academy" else "today")
		return
	g.go("course")
	if g.keys.keyboard and g.hooks.has(return_key):g.keys.select(g.hooks[return_key])

func key(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	if e.keycode==KEY_ESCAPE:
		back()
		return true
	if e.keycode==KEY_F7 and g.hooks.has("bridge"):
		toggle_prompt()
		return true
	if e.keycode==KEY_F7 and g.hooks.has("speak"):
		g.hooks.speak.pressed.emit()
		return true
	if e.keycode==KEY_F6 and g.hooks.has("transcript"):
		toggle_transcript()
		return true
	if e.keycode==KEY_F6 and not review and not revealed and expected!=null:
		switch_mode()
		return true
	if e.keycode==KEY_F8 and not revealed:
		toggle_watch()
		return true
	if e.keycode in [KEY_ENTER,KEY_KP_ENTER] and not revealed and (e.ctrl_pressed or (expected!=null and field.has_focus())):
		compare()
		return true
	return false

func time_label():
	return "%d:%02d"%[int(elapsed)/60,int(elapsed)%60]

func tick(delta):
	if pending.at>=0. and pending.ready(field.text,delta):
		elapsed=pending.at
		reveal("auto")
		return
	if not ticking:return
	elapsed+=delta
	if int(elapsed)!=previous_second:
		previous_second=int(elapsed)
		timer_text.text=time_label()

func pause():
	pending.cancel()
	if ticking:toggle_watch()

func toggle_watch():
	ticking=not ticking
	stopwatch.text="F8    Pause" if ticking else (g.loc("F8    Weiter") if elapsed>0 else g.loc("F8    Stoppuhr"))

func prompt():
	if german_prompt:
		return g.lang.original_pairs[row.id].change if second else g.memory.library[pair.id][int(pair.variant)][0]
	return pair.change if second else first[0]

func toggle_prompt():
	german_prompt=not german_prompt
	bridged=true
	g.no_anim=true
	g.go("praxis")
	if not revealed:field.grab_focus()

# Saving text is an explicit choice for each exercise. Other attempts only
# leave metadata. Review mode always starts blank, even with a saved draft.
func save_draft():
	if not g.s.has("practice_notes"):g.s["practice_notes"]={}
	var id=draft_key()
	if id in g.s.practice_notes:
		g.s.practice_notes.erase(id)
		g.s.practice_notes.erase(id+"-work")
	else:
		g.s.practice_notes[id]=note
		g.s.practice_notes[id+"-work"]=drafts.get(id+"-work","")
	g.save_game()
	g.no_anim=true
	g.go("praxis")

func draft_saved():
	return draft_key() in g.s.get("practice_notes",{})

func trace_id():
	return "practice/"+row.id+("/1" if second else "/0")

func activity(outcome):
	var lang="en" if (g.english and row.f=="ma" and not german_prompt) or row.f=="en" else "de"
	var work=not str(drafts.get(draft_key()+"-work","")).strip_edges().is_empty()
	var ok=null if expected==null else outcome in ["number","auto"]
	var retry=not attempt.is_empty()
	var kind="reveal" if outcome=="shown" else ("open" if ok==null else ("correction" if retry else "answer"))
	Trace.mark(g,trace_id(),ok,null,retry or bridged or not clean_start or outcome=="shown" or transcript_seen,
		{"kind":kind,"review":review,"automatic":outcome=="auto","instant_mode":instant_used or (expected!=null and not review and auto_number),"work":work,"bridge":bridged,"language":lang})
	if retry:return
	attempt=Evidence.record(g,row.id,second,outcome,lang,review and clean_start and not bridged and not transcript_seen,elapsed,work)
	g.save_game()

func listening_text():
	return prompt().get_slice("„",1).get_slice("“",0)

func listening_task():
	if transcript:return prompt()
	if second:return "Hör die Durchsage mit F7 an. Gib sie als kurze Sprachnachricht weiter und stelle eine offene Frage. Was steht fest, was ist noch unklar?"
	return "Hör die Durchsage mit F7 an. Mit welcher Rückfrage prüfst du, ob der Termin sicher ist?"

func toggle_transcript():
	transcript=not transcript
	transcript_seen=transcript_seen or transcript
	question_label.text=listening_task()
	g.hooks.transcript.text=g.loc("F6    Text ausblenden") if transcript else g.loc("F6    Text zeigen")
	field.grab_focus()

func show_page():
	var f=row.f
	g.page(f,.08)
	g.btn(g.loc("‹   Heute") if returning else g.loc("‹   Stoffliste"),32,30,213,55,back,"dark",22,null,"back")
	if not revealed:
		watch_view()
	if g.sound and f in ["en","de"] and DisplayServer.get_name()!="headless":
		var voices=DisplayServer.tts_get_voices_for_language(f)
		if voices.size()>0:
			var listening=row.id=="de-51"
			var spoken=listening_text() if listening else prompt()
			g.btn("F7   Listen / Stop" if f=="en" else g.loc("F7   Hören / Stopp"),32,107,213,54,g.read_aloud.bind(spoken,voices[0]),"dark",20,null,"speak")
			if listening and not revealed:
				g.btn(g.loc("F6    Text ausblenden") if transcript else g.loc("F6    Text zeigen"),263,107,260,54,toggle_transcript,"dark",20,null,"transcript")
	if f=="ma" and g.english:
		g.btn("F7    English" if german_prompt else "F7    Deutsch",32,107,213,54,toggle_prompt,"dark",20,null,"bridge")
	if not review:
		var save=g.btn(g.loc("Entwurf entfernen") if draft_saved() else g.loc("Entwurf speichern"),32,182,239,53,save_draft,"teal" if draft_saved() else "dark",19,null,"save_practice")
		save.tooltip_text=g.loc("Auf diesem PC unverschlüsselt speichern. Keine vertraulichen Angaben eingeben.")
	else:
		var why=g.panel(32,196,490,138)
		g.tag(g.loc("Späterer Abruf"),22,14,447,why)
		g.txt(g.loc("Erster Versuch auf leerem Blatt. Die Zahl zählt erst mit Enter. Freie Antworten prüfst du selbst."),22,48,446,79,20,g.PAPER,"body",why)
	var side=g.panel(31,568 if second else 636,493,297 if second else 229)
	g.tag(g.loc("Ausgangslage") if second else g.loc("Selbst anwenden"),23,17,448,side,g.ACC[f])
	g.txt((g.memory.library[pair.id][int(pair.variant)][0] if second else g.lang.original_rows[int(row.id.get_slice("-",1))].gap) if german_prompt else (first[0] if second else row.gap),23,57,446,215 if second else 151,23,g.PAPER,"strong",side)
	var p=g.panel(553,27,1015,843)
	g.tag(g.loc("Praxisprobe   /   ")+g.subject_name(f)+"    ·    "+(g.loc("2   Veränderter Fall") if second else g.loc("1   Ohne Auswahl")),40,23,769,p,g.ACC[f])
	for i in 2:g.box(810+83*i,36,73,7,g.ACC[f] if i==0 or second else g.BORDER,g.CLEAR,2,p)
	g.txt(g.lang.original_rows[int(row.id.get_slice("-",1))].topic if german_prompt else row.topic,38,64,934,73,37,g.PAPER,"title",p)
	g.line(40,147,932,p)
	if row.id=="de-51" and not g.hooks.has("transcript") and not revealed:transcript_seen=true
	var question=listening_task() if g.hooks.has("transcript") else prompt()
	question_label=g.txt(question,41,167,932,173 if not revealed else 152,29 if not revealed else 25,g.PAPER,"strong",p)
	if revealed:show_solution(p)
	else:show_task(p)

func watch_view():
	var b=g.btn("",263,30,260,55,toggle_watch,"dark",20,null,"watch")
	g.glyph("time",12,13,28,28,g.GOLD,b)
	timer_text=g.txt(time_label(),51,4,70,47,21,g.PAPER,"strong",b)
	stopwatch=g.txt(g.loc("F8    Weiter") if elapsed>0 else g.loc("F8    Stoppuhr"),121,4,132,47,18,g.MUTED,"strong",b,1)

func switch_mode():
	pending.cancel()
	auto_number=not auto_number
	refresh_mode()
	field.grab_focus()
	field.caret_column=field.text.length()

func refresh_mode():
	var en=g.english or row.f=="en"
	mode_btn.text="F6    "+(("Auto" if en else "Automatisch") if auto_number else ("Enter only" if en else "Nur Enter"))
	mode_tip.text=("Auto-check practice. Press F6 before typing for a measured attempt." if en else "Automatik zum Üben. Für die Messung vor dem Tippen F6 drücken.") if auto_number else ("Press Enter when your answer is complete." if en else "Bestätige deine Eingabe mit Enter.")
	if not auto_number and instant_used:mode_tip.text="Auto-check was active. This attempt stays practice." if en else "Automatik war aktiv. Dieser Versuch bleibt eine Übung."
	mode_btn.tooltip_text="Switch between automatic and manual submission" if en else "Zwischen automatischer Abgabe und Enter wechseln"

func show_task(p):
	var numerical=expected!=null
	Trace.begin(g,trace_id())
	var en=g.english or row.f=="en"
	var caption=("Result   /   Number only" if en else "Ergebnis   /   Zahl ohne Einheit") if numerical else ("Your answer   /   Notes or sentences" if en else "Deine Antwort   /   Text oder Stichwörter")
	g.tag(caption,42,363,894,p)
	if numerical:
		if not review:mode_btn=g.btn("",263,107,260,54,switch_mode,"dark",20,null,"submit_mode")
		field=g.field(42,415,320,72,"Enter a number" if en else "Zahl eingeben",note,p)
		var unit=Learn.unit_of(first[1]) if not second else ""
		if not unit.is_empty():g.txt(unit,383,415,153,72,29,g.GOLD,"strong",p)
		mode_tip=g.txt("",501,412,470,72,21,g.MUTED,"body",p)
		if review:mode_tip.text=g.loc("Mit Enter vollständig abgeben.")
		else:refresh_mode()
		working=g.field(42,515,927,99,"Explain your reasoning in English before entering the number." if row.f=="en" else g.loc("Platz für deinen Rechenweg, bevor du die Zahl eingibst"),drafts.get(draft_key()+"-work",""),p,true)
		working.text_changed.connect(save_work)
		if attempt.is_empty():Trace.confidence(g,trace_id(),32,393,490,65,null,field)
		field.text_changed.connect(edit_number)
	else:
		field=g.field(42,408,929,204,"Speak or write first …" if row.f=="en" or g.english else g.loc("Antworte zuerst selbst …"),note,p,true)
		field.text_changed.connect(edit_text)
	alert=g.txt("",43,626,922,67,20,g.MUTED,"strong",p)
	if numerical:
		alert.text=input_tip()
		g.btn("Show solution" if en else "Lösung zeigen",41,729,329,67,reveal,"ghost",22,p,"show")
	else:
		word_count()
		g.btn("Show example" if en else "Muster ansehen",41,729,329,67,reveal,"ghost",22,p,"show")
	g.btn(("Check    /    Enter" if en else "Zahl prüfen    /    Enter") if numerical else ("Compare    /    Ctrl + Enter" if en else "Vergleichen    /    Strg + Enter"),389,729,581,67,compare,"gold",23,p,"compare")
	if g.keys.keyboard:g.keys.select(field)
	else:field.grab_focus()

func remember():
	note=field.text
	drafts[draft_key()]=note
	if draft_saved():
		g.s.practice_notes[draft_key()]=note
		g.delay_save()

func save_work():
	drafts[draft_key()+"-work"]=working.text
	if draft_saved():
		g.s.practice_notes[draft_key()+"-work"]=working.text
		g.delay_save()

func input_tip():
	return "Press Enter to check your answer or reveal the solution below." if row.f=="en" or g.english else "Enter prüft deinen Versuch. Du kannst die Lösung auch direkt ansehen."

func edit_number(value):
	if revealed or g.screen!="praxis":return
	remember()
	alert.text=input_tip()
	alert.add_theme_color_override("font_color",g.MUTED)
	if not review and auto_number and not value.strip_edges().is_empty():instant_used=true
	pending.arm(value,not review and auto_number and Learn.matches_number(value,expected),elapsed,pending.PRACTICE)

func edit_text():
	remember()
	word_count()

func word_count():
	alert.text=("%d words   ·   Your notes stay here until you close the game." if row.f=="en" or g.english else "%d Wörter   ·   Deine Notizen bleiben bis zum Schließen des Spiels hier.")%g.words(note)
	if draft_saved():alert.text=("%d words   ·   Draft saved locally." if row.f=="en" or g.english else "%d Wörter   ·   Entwurf lokal gespeichert.")%g.words(note)
	alert.add_theme_color_override("font_color",g.MUTED)

func compare():
	if revealed:return
	remember()
	if expected==null and not note.strip_edges().is_empty():
		reveal("written")
		return
	if expected!=null and Learn.matches_number(note,expected):
		reveal("number")
		return
	alert.add_theme_color_override("font_color",g.RED)
	if expected==null:
		alert.text="Type a few words or open the example after speaking." if row.f=="en" or g.english else "Schreib zuerst ein paar Stichwörter oder öffne das Muster für den mündlichen Vergleich."
	elif Learn.numeric(note)==null:
		alert.text="Enter the number only. You can use a comma or a decimal point." if row.f=="en" or g.english else "Gib nur die Zahl ein. Komma oder Punkt ist möglich."
	else:
		activity("miss")
		Trace.begin(g,trace_id())
		var msg=""
		if not second:
			msg=g.memory.diagnosis({"id":pair.id,"variant":int(pair.variant),"typed":true,"answer":note},true)
		alert.text=msg if msg!="" else ("Check the sign, unit and calculation, then try again or show the solution." if row.f=="en" or g.english else "Prüfe Rechenweg, Vorzeichen und Einheit. Du kannst es erneut versuchen oder die Lösung ansehen.")

func reveal(outcome="shown"):
	if revealed or g.screen!="praxis":return
	remember()
	if pending.matches(note):elapsed=pending.at
	activity(outcome)
	if outcome=="shown":
		attempt.opened=true
		g.save_game()
	pending.cancel()
	revealed=true
	ticking=false
	g.go("praxis")

func revisit():
	revealed=false
	g.go("praxis")
	if expected!=null:field.select_all()

func bookmark_key():
	return pair.id+"."+str(int(pair.variant))

func mark_question():
	g.memory.toggle_bookmark(pair.id,int(pair.variant))
	g.save_game()
	g.no_anim=true
	g.go("praxis")
	if g.keys.keyboard:g.keys.select(g.hooks.bookmark)

func show_solution(p):
	var numeric=expected!=null
	var entered=not note.strip_edges().is_empty()
	var correct=numeric and entered and Learn.matches_number(note,expected)
	var en=g.english or row.f=="en"
	var caption="Example for self-check" if en else "Beispiel zur Selbstkontrolle"
	if numeric:
		if en:caption="Correct number" if correct else ("Different number" if entered else "Solution")
		else:caption="Zahl stimmt" if correct else ("Andere Zahl" if entered else g.loc("Lösung"))
	if elapsed>0:caption+="    /    "+time_label()
	g.tag(caption,41,326,901,p,g.RED if numeric and entered and not correct else g.GREEN)
	var answer=g.box(40,373,933,201,g.PAPER,g.GOLD,7,p)
	var explanation=pair.reason if second else first[1]+"\n"+first[4]
	g.txt(explanation,20,10,894,179,24,g.INK,"strong",answer)
	var own=g.loc("Deine Zahl    ")+note.left(38) if numeric and entered else "Prüfe die Begründung und die Einheit selbst."
	if en:own="Your number    "+note.left(38) if numeric and entered else "Check your reasoning and unit."
	if not numeric:own="Compare your reasoning with the example. Your English is not graded." if row.f=="en" else g.loc("Vergleiche deine Begründung mit dem Beispiel. Die App bewertet keine Sprache.")
	var response=drafts.get(draft_key()+"-work","") if numeric else note
	if not response.strip_edges().is_empty():
		var own_caption=own+("    /    Your reasoning" if en else "    /    Dein Rechenweg") if numeric else ("Your answer    /    compare it yourself" if en else "Deine Antwort    /    selbst vergleichen")
		g.txt(own_caption,42,579,926,40,18,g.MUTED,"strong",p)
		var readback=g.field(42,621,929,85,"",response,p,true)
		readback.editable=false
	else:
		g.txt(own,42,588,927,57,22,g.PAPER,"strong",p)
		var status=g.loc("Begründe deinen Weg selbst. Diese Probe vergibt kein Siegel.") if numeric and entered else g.loc("Diese Probe verändert deinen Lernstand nicht.")
		g.txt("Explain your answer aloud. This practice has no score." if en else status,43,645,923,48,20,g.MUTED,"body",p)
	g.btn(g.loc("Bearbeiten"),41,731,160,67,revisit,"ghost",20,p,"edit")
	var marked=bookmark_key() in g.memory.profile.bookmarks
	var flag=g.btn(g.loc("✓  Im Dauerlauf") if marked else g.loc("Für Dauerlauf merken"),215,731,259,67,mark_question,"teal" if marked else "ghost",20,p,"bookmark")
	flag.tooltip_text=g.loc("Vormerkung entfernen") if marked else g.loc("Erste Frage beim nächsten passenden Dauerlauf wiederholen")
	if second:
		g.btn(g.loc("Erster Fall"),488,731,182,67,begin.bind(false),"ghost",20,p,"again")
		g.btn(g.loc("Zurück zu Heute   ›") if returning else g.loc("Zur Stoffliste   ›"),684,731,287,67,back,"gold",22,p,"next")
	else:
		g.btn(g.loc("Was ändert sich?    ›"),488,731,483,67,begin.bind(true),"gold",23,p,"next")
	if g.keys.keyboard:g.keys.select(g.hooks.next)
