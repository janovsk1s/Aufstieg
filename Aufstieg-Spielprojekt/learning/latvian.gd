extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Native-language editing and writing are independent of the four BRP
## subjects. Only tightly scoped replacements/punctuation are auto-checked.
const Practice=preload("res://learning/recall_set.gd")
const Writer=preload("res://learning/latvian_desk.gd")
const TINT=Color("ff98ae")
const FLAG=Color("a42341")
const LETTERS="āčēģīķļņšūž"
const BASE="ACEGIKLNSUZ"
const ROUND=6
const SETS=["Pieturzīmes","Locījumi un saskaņojums","Vārddarināšana un rakstība"]
var g
var profile={}
var bank=[]
var texts=[]
var origin="home"
var view=""
var group=0
var editor
var question={}
var skill={}
var task_status
var writer=Writer.new()

func t(de,en):
	return en if g.english else de

func open(game):
	g=game
	if bank.is_empty():
		bank=JSON.parse_string(FileAccess.get_file_as_string("res://learning/latvian.json"))
		texts=JSON.parse_string(FileAccess.get_file_as_string("res://learning/latvian_writing.json"))
	profile=Practice.init(g.s.get("lv",{}))
	g.s.lv=profile
	if not profile.get("writing") is Dictionary:profile.writing={}
	writer.setup(self)
	menu()

func heading(name,desc,back,compact=false):
	g.page("flat")
	g.btn(g.loc("‹   Zurück"),54,41,180,59,back,"ghost",21,null,"back")
	for band in 3:
		g.box(260,51+[0,15,23][band],70,[15,8,15][band],Color.WHITE if band==1 else FLAG,g.CLEAR,0)
	g.tag("LV    /    "+desc,361,55,1049,null,TINT)
	g.glyph("logo",1463,30,77,77,g.SUN)
	if not compact:g.txt(name,50,109,1498,112,81,g.PAPER,"race")

func menu():
	view="menu"
	heading("LATVIEŠU VALODA",t("C1 als Lernziel","C1 writing target"),g.go.bind(origin))
	var summary=Practice.summary(profile,g.stamp)
	var p=g.box(54,245,737,490,Color("222935"),g.CLEAR,0)
	g.box(0,0,737,6,TINT,g.CLEAR,0,p)
	g.tag(t("01    /    Redaktion","01    /    Editing"),32,27,638,p,TINT)
	g.txt("Izlabo teikumu",29,74,670,85,56,g.PAPER,"title",p)
	g.txt(t("Sechs Sätze mit wechselnden Regeln. Tippe die richtige Form oder setze die Kommas. Beim nächsten Test ändern sich die Sätze.","Six sentences with different rules. Supply a form or edit the commas. Next time you’ll apply the rule to a different sentence."),33,174,670,124,25,g.PAPER,"body",p)
	g.txt(t("%d von 20 Regeln geübt   ·   %d fällig","%d of 20 rules tried   ·   %d due")%[summary.seen,summary.due],33,299,663,53,24,g.MUTED,"strong",p)
	var label=t("Fortsetzen","Continue") if profile.pending else t("Sechs Sätze","Six sentences")
	g.btn(label+"    /    Enter    ›",30,373,403,84,start,"gold",24,p,"lv_start")
	g.btn(t("Regeln","Rules")+"    /    R",448,373,261,84,library,"ghost",23,p,"lv_rules")
	var q=g.box(809,245,736,490,Color("1a212d"),g.CLEAR,0)
	g.box(0,0,736,6,g.GREEN,g.CLEAR,0,q)
	g.tag(t("02    /    Schreibwerkstatt","02    /    Writing desk"),32,27,665,q,g.GREEN)
	g.txt("Uzraksti un pārstrādā",29,74,671,85,56,g.PAPER,"title",q)
	g.txt(t("Verfasse eine Stellungnahme oder antworte im Forum. Vergleiche deinen Entwurf mit einem Beispiel, überarbeite ihn und begründe eine Änderung.","Evaluate a proposal or reply to a forum post. Compare your draft with an example, revise it and explain one change."),31,171,677,122,25,g.PAPER,"body",q)
	g.txt(t("10 Themen    ·    150 oder 200 Wörter und mehr","10 topics    ·    At least 150 or 200 words"),32,300,669,53,24,g.MUTED,"strong",q)
	g.btn(t("Schreiben","Write")+"    /    W    ›",31,373,672,84,writer.menu,"teal",24,q,"lv_write")
	var stats=t("Später ohne Hilfe    %d/%d      ·      Nach mindestens 7 Tagen    %d/%d","Unaided on later checks    %d/%d      ·      After at least 7 days    %d/%d")%[summary.hit,summary.late,summary.week_hit,summary.week]
	g.txt(stats,55,754,1493,52,24,g.PAPER,"strong")
	g.txt(t("C1 ist dein Ziel. Freie Texte brauchen eine Rückmeldung von außen. Dieses Training vergibt kein Sprachniveau.","C1 is your goal. Get an independent reader to review your writing. These drills cannot certify a language level."),56,814,1484,45,21,g.MUTED,"body")
	if g.keys.keyboard:g.keys.select(g.hooks.lv_start)

func library():
	view="library"
	heading("VALODAS DARBNĪCA",t("Regeln mit Beispielen","Rules with examples"),menu)
	for i in 3:
		g.btn(SETS[i],54+500*i,247,487,68,section.bind(i),"teal" if i==group else "ghost",24,null,"set"+str(i))
	var limits=[0,6,12,bank.size()]
	for i in range(limits[group],limits[group+1]):
		var j=i-limits[group]
		var row=profile.items.get(bank[i].id,{})
		var b=g.btn("",55+749*(j%2),339+121*int(j/2),733,106,explain.bind(i),"ghost",22,null,"rule"+str(i))
		g.txt("%02d"%(i+1),22,14,76,76,39,TINT,"race",b,1)
		g.txt(bank[i].name,130,9,518,49,29,g.PAPER,"strong",b)
		var status=t("Beispiel ansehen","See example")
		if row:status=t("Nächster Test    ","Next check    ")+g.nice(g.dt(row.due))
		g.txt(status,131,56,522,38,19,g.MUTED,"body",b)
		g.glyph("arrow",660,37,32,32,g.GREEN,b)

func section(i):
	group=i
	library()

func explain(i):
	view="explain"
	var row=bank[i]
	heading(row.name.to_upper(),t("Regel %02d","Rule %02d")%(i+1),library)
	# Reading this answer before a drill makes it a coached attempt today.
	note_help(row.id)
	var p=g.box(54,241,1490,412,Color("202733"),g.CLEAR,0)
	g.tag("Likums",32,30,1225,p,TINT)
	g.txt(row.rule,30,70,1420,138,33,g.PAPER,"strong",p)
	g.line(33,221,1418,p)
	g.tag("Piemērs",31,244,953,p,g.GREEN)
	g.txt(row.example,31,286,1415,94,29,g.PAPER,"body",p)
	g.txt(t("Nach dem Lesen zählt diese Regel heute als Übung mit Hilfe.","Reading this rule makes today’s attempt guided practice."),55,698,765,99,23,g.MUTED,"body")
	if profile.pending:
		g.btn(t("Laufende Übung","Resume active exercise")+"    ›",870,699,669,95,start,"gold",25,null,"practice_rule")
	else:g.btn(t("Jetzt anwenden","Apply this rule")+"    ›",870,699,669,95,start.bind([i]),"gold",25,null,"practice_rule")

func note_help(id):
	if not profile.has("help"):profile.help={}
	profile.help[id]=g.stamp
	g.save_game()

func start(indices=[]):
	if profile.pending.is_empty():
		if indices.is_empty():indices=Practice.order(bank,profile,g.stamp).slice(0,ROUND)
		var ids=[]
		for i in indices:
			var row=profile.items.get(bank[i].id,{})
			ids.append({"id":i,"variant":Practice.variant(row,bank[i].cases.size())})
		profile.pending={"queue":ids,"turn":0,"results":[],"raw":"","edited":false,"hint":false,"checked":false,"fixed":false}
		g.save_game()
	present()

func present():
	var data=profile.pending
	var pair=data.queue[int(data.turn)]
	skill=bank[int(pair.id)]
	question=skill.cases[int(pair.variant)]
	if data.checked:
		feedback()
		return
	view="edit"
	Trace.begin(g,"edit/%s/%d"%[skill.id,int(pair.variant)])
	heading(t("REDAKTION","EDITING"),t("Satz %02d / %02d","Sentence %02d / %02d")%[int(data.turn)+1,data.queue.size()],menu,true)
	var progress_width=1484./data.queue.size()
	for i in data.queue.size():
		var ink=TINT if i==int(data.turn) else (g.SUN if i<data.turn else g.BORDER)
		g.box(55+i*progress_width,131,progress_width-7,6,ink,g.CLEAR,0)
	g.txt(skill.action,55,162,1478,69,32,g.PAPER,"strong")
	var p=g.box(54,251,1490,145,Color("213042"),g.CLEAR,0)
	g.box(0,0,7,145,TINT,g.CLEAR,0,p)
	g.txt(question.task,32,10,1427,122,39,g.PAPER,"title",p)
	editor=g.field(55,424,1484,76,t("Nur die Ersetzung","Replacement only"),data.raw if data.edited else (question.task if skill.edit else ""))
	editor.keep_editing_on_text_submit=true
	editor.max_length=140
	editor.add_theme_font_size_override("font_size",26)
	editor.text_changed.connect(func(value):
		data.raw=value
		data.edited=true
		g.delay_save())
	editor.text_submitted.connect(func(_value):check())
	glyphs(55,516,58)
	g.txt(t("Alt + Grundbuchstabe    ·    Shift für Großbuchstaben","Alt + base letter    ·    Shift for capitals"),753,515,781,51,21,g.MUTED,"body")
	task_status=g.txt(skill.rule if data.hint else t("F1 zeigt die Regel und markiert diesen Versuch als Übung mit Hilfe.","F1 shows the rule and marks this attempt as guided practice."),56,593,1479,114,25,TINT if data.hint else g.MUTED,"body")
	g.btn(t("Regel","Rule")+"    /    F1",55,740,427,88,hint,"ghost",24,null,"lv_hint")
	g.btn(t("Prüfen","Check")+"    /    Enter    ›",890,740,649,88,check,"gold",25,null,"lv_check")
	editor.grab_focus()
	editor.caret_column=editor.text.length()

func hint():
	if view!="edit":return
	profile.pending.hint=true
	note_help(skill.id)
	task_status.text=skill.rule
	task_status.add_theme_color_override("font_color",TINT)
	editor.grab_focus()

# Accented letters from a German keyboard. Handle decomposed forms from
# other IMEs explicitly rather than ignoring diacritics in the answer key.
static func normalize(value):
	var text=str(value).strip_edges().replace(" "," ").replace("\t"," ")
	while "  " in text:text=text.replace("  "," ")
	for i in BASE.length():
		var base=BASE[i]
		var mark=char(772 if base in "AEIU" else (780 if base in "CSZ" else 807))
		for pair in [[base,LETTERS[i].to_upper()],[base.to_lower(),LETTERS[i]]]:
			text=text.replace(pair[0]+mark,pair[1])
			if mark==char(807):text=text.replace(pair[0]+char(806),pair[1])
	return text

static func matches(value,problem):
	var target=normalize(value)
	if target==normalize(problem.answer):return true
	for accepted in problem.get("also",[]):
		if target==normalize(accepted):return true
	return false

func check():
	if view!="edit":return
	var data=profile.pending
	if editor.text.strip_edges()=="":
		task_status.text=t("Schreib zuerst deinen Versuch in das Feld.","Enter your answer first.")
		editor.grab_focus()
		return
	data.checked=true
	data.raw=editor.text
	var guided=data.hint or int(profile.get("help",{}).get(skill.id,-1))==g.stamp
	var correct=matches(data.raw,question)
	var which=int(data.queue[int(data.turn)].variant)
	var report=Practice.record(profile,skill.id,which,g.stamp,correct and not guided)
	Trace.mark(g,"edit/%s/%d"%[skill.id,which],correct,null,guided,{"language":"lv"})
	report.correct=correct
	report.guided=guided
	data.results.append(report)
	data.fixed=correct
	g.save_game()
	feedback()
func feedback():
	view="feedback"
	var data=profile.pending
	var report=data.results.back()
	var title=t("Stimmt","Correct") if report.correct else t("Vergleiche die Formen","Compare the forms")
	if report.guided:title+=t("    ·    Mit Hilfe","    ·    With help")
	heading("",title,menu,true)
	g.txt(skill.name,55,121,1478,82,56,g.PAPER,"title")
	var p=g.box(54,225,1490,198,Color("202733"),g.CLEAR,0)
	g.tag(t("Deine Eingabe","Your entry"),27,11,458,p,g.GREEN if report.correct else g.RED)
	g.txt(data.raw,26,46,1427,48,25,g.PAPER,"body",p)
	g.tag(t("Zielform","Target"),27,104,469,p,g.GREEN)
	var answer=question.answer
	if not skill.edit:
		var left=question.task.find("[")
		var right=question.task.find("]")
		answer=question.task.left(left)+question.answer+question.task.substr(right+1)
	g.txt(answer,26,136,1427,54,30,g.GREEN,"strong",p)
	g.txt(question.why,55,438,1480,100,29,g.PAPER,"strong")
	g.txt(skill.rule,56,546,1479,106,23,g.MUTED,"body")
	var due=t("Erneut ab ","Due from ")+g.nice(g.dt(report.due))
	if not report.first:due=t("Wiederholung heute    ·    ","Same-day practice    ·    ")+due
	g.tag(due,56,674,1418,null,TINT)
	var label=t("Weiter","Next") if data.fixed else t("Selbst korrigieren","Correct it yourself")
	g.btn(label+"    /    Enter    ›",783,732,757,97,advance,"gold",25,null,"lv_next")
	if not data.fixed:g.btn(t("Korrektur überspringen","Skip correction"),55,731,552,96,advance.bind(true),"ghost",23,null,"lv_skip")

func repair():
	view="repair"
	Trace.begin(g,trace_id())
	var data=profile.pending
	heading(t("NOCH EINMAL","TRY AGAIN"),skill.name,menu)
	g.txt(question.task,55,244,1482,130,38,g.PAPER,"title")
	editor=g.field(55,414,1484,76,"",data.raw)
	editor.keep_editing_on_text_submit=true
	editor.max_length=140
	editor.add_theme_font_size_override("font_size",26)
	editor.text_submitted.connect(func(_value):fix())
	glyphs(55,506,58)
	g.txt(t("Diese Korrektur ändert den ersten Versuch nicht.","The first attempt stays on record."),752,504,790,56,22,g.MUTED,"body")
	task_status=g.txt(skill.action,56,587,1471,95,25,g.PAPER,"body")
	g.btn(t("Lösung ansehen","Show answer"),55,725,475,88,feedback,"ghost",24,null,"see_key")
	g.btn(t("Prüfen","Check")+"    /    Enter    ›",884,725,658,88,fix,"gold",25,null,"repair")
	editor.grab_focus()
	editor.caret_column=editor.text.length()
	if not skill.edit:editor.select_all()

func trace_id():
	var data=profile.pending
	return "edit/%s/%d"%[skill.id,int(data.queue[int(data.turn)].variant)]

func fix():
	if view!="repair":return
	var right=matches(editor.text,question)
	Trace.mark(g,trace_id(),right,null,true,{"kind":"correction","language":"lv"})
	Trace.begin(g,trace_id())
	if not right:
		task_status.text=question.why
		task_status.add_theme_color_override("font_color",TINT)
		editor.grab_focus()
		return
	profile.pending.fixed=true
	advance()

func advance(skip=false):
	if view not in ["feedback","repair"]:return
	var data=profile.pending
	if not data.fixed and not skip:
		repair()
		return
	if int(data.turn)+1>=data.queue.size():
		var count=data.queue.size()
		var right=0
		var helped=0
		for row in data.results:
			if row.guided:helped+=1
			elif row.correct:right+=1
		profile.pending={}
		g.save_game()
		view="summary"
		heading(t("OHNE HILFE   %d / %d","UNAIDED   %d / %d")%[right,count],t("Satzrunde","Editing set"),menu)
		var total=Practice.summary(profile,g.stamp)
		g.txt(t("%d mit Hilfe geübt. Eine Korrektur zählt als Übung. An einem späteren Tag folgt ein anderer Satz zur selben Regel.","%d guided attempts. A correction is practice. On a later day you’ll get a different sentence for the same rule.")%helped,56,244,1341,122,29,g.PAPER,"strong")
		var entries=[[t("Regeln geübt","Rules tried"),"%d / 20"%total.seen],[t("Später richtig","Later correct"),"%d / %d"%[total.hit,total.late]],[t("Mindestens 7 Tage Pause","After at least 7 days"),"%d / %d"%[total.week_hit,total.week]]]
		for i in 3:
			var p=g.box(54+502*i,409,483,182,Color("202733"),g.CLEAR,0)
			g.tag(entries[i][0],28,23,425,p,TINT)
			g.txt(entries[i][1],28,64,424,89,60,g.PAPER,"race",p)
		g.btn(t("Eigener Text","Write a text")+"    /    W",55,715,650,94,writer.menu,"teal",24,null,"to_write")
		g.btn(t("Nächste Runde","Next set")+"    /    Enter    ›",850,715,688,94,start,"gold",25,null,"lv_again")
		return
	data.turn+=1
	data.edited=false
	data.raw=""
	data.hint=false
	data.checked=false
	data.fixed=false
	g.save_game()
	present()

func glyphs(x,y,w):
	for i in LETTERS.length():
		g.btn(LETTERS[i],x+i*(w+4),y,w,53,insert.bind(i),"ghost",26,null,"lv_glyph"+str(i))

func insert(i,capital=false):
	if not is_instance_valid(editor) or not editor.is_visible_in_tree() or not editor.editable:return
	var value=LETTERS[i]
	if capital or Input.is_key_pressed(KEY_SHIFT):value=value.to_upper()
	editor.grab_focus()
	editor.insert_text_at_caret(value)

func input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	var focused=g.keys.owner()
	if (focused is LineEdit or focused is TextEdit) and e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed:
		var code=e.keycode
		if code>=KEY_A and code<=KEY_Z:
			var letter=BASE.find(char(code))
			if letter>=0:
				editor=focused
				insert(letter,e.shift_pressed)
				return true
	if view=="writing":return writer.input(e)
	if e.keycode==KEY_ESCAPE:
		match view:
			"menu":g.go(origin)
			"explain":library()
			"repair":feedback()
			_:menu()
		return true
	if e.keycode==KEY_F1 and view=="edit":
		hint()
		return true
	if view in ["menu","summary"] and e.keycode==KEY_W:
		writer.menu()
		return true
	if view=="menu" and e.keycode==KEY_R:
		library()
		return true
	if not focused and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		match view:
			"menu","summary":start()
			"edit":check()
			"feedback":advance()
			"repair":fix()
			_:return false
		return true
	return false
