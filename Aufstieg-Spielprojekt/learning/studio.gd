extends RefCounted

## Longer production exercises. None of these tasks contributes a mock exam
## score. Partial credit and free responses require a real reviewer.
const Review=preload("res://learning/review.gd")
const MathDesk=preload("res://learning/math_desk.gd")
var g
var origin="today"
var by_id={}
var math=MathDesk.new()
var work_pages=preload("res://learning/work_pages.gd").new()
var paper=preload("res://learning/paper_cases.gd").new()
var gates=preload("res://learning/gate_practice.gd").new()
var check=preload("res://learning/mixed.gd").new()
var packages=[]
var writing=preload("res://learning/writing.gd").new()
var oral=preload("res://learning/oral.gd").new()
var speeches=[]
var cases=[]
var active
var math_items=[]

func setup(game):
	g=game
	if math_items.is_empty():
		math_items=read_bank("math")
		paper.setup(self,read_bank("paper_cases"))
		speeches=read_bank("speaking")
		cases=read_bank("cases")
		packages=read_bank("writing")
		var practice=read_bank("gate_practice")
		gates.setup(practice)
		for item in math_items+cases+speeches+packages+practice:by_id[item.id]=item

func open(game):
	setup(game)
	menu()

func title(id):
	if not by_id.has(id):return id
	var r=by_id[id]
	if r.has("kind") or r.has("gates"):return (r.en if g.english else r.de)[0]
	return r.title

func retry(id):
	if not by_id.has(id):return
	var r=by_id[id]
	g.go("drills")
	if r.has("kind") or r.has("gates"):
		choose("ma")
		if r.get("paper",false):math.start(paper.draw(self,id))
		else:math.start(gates.generate(r,item_state(id),g.memory.library) if r.has("gates") else r)
	elif r.has("tasks"):
		choose("de")
		writing.choose(r)
	else:
		choose("bw" if r.has("chapter") else "en")
		oral.start(r)

func pending():
	var pending_ids=[]
	var status=g.s.get("studio",{}).get("items",{})
	for id in status:
		if by_id.has(id) and status[id].due<=g.stamp:pending_ids.append(id)
	pending_ids.sort_custom(func(a,b):return status[a].due<status[b].due)
	return pending_ids

func read_bank(name):
	var raw=FileAccess.get_file_as_string("res://learning/"+name+".json")
	return JSON.parse_string(raw)

func menu():
	if "answer_log" in g:g.answer_log.clear()
	active=null
	g.layout_header(g.loc("PRÜFUNGSTRAINING"),g.loc("Trainiere längere Aufgaben. In den Prüfsaal gehören vollständige Proben mit externem Material."),origin)
	g.btn("N    /    "+("Grammar" if g.english else "Grammatik")+"   C1–C2",1000,39,397,64,g.go.bind("grammar"),"ghost",21,null,"grammar")
	var names=[g.loc("Mathematik"),"Deutsch","English","BWRW"]
	var labels=[("7 formats   /   Paired cases" if g.english else "7 Formate   /   Fallpaare"),g.loc("Zwei Texte   /   900 Wörter"),g.loc("10 Themen   /   4 Minuten"),g.loc("9 Kapitel   /   45 Fälle")]
	var goals=[g.loc("Dokumentiere deinen Ansatz, ergänze Graphen und wähle aus fünf Aussagen."),g.loc("Lies die Quellen, schreibe und prüfe beide Texte getrennt."),g.loc("Stelle eine Grafik vor und antworte spontan auf Nachfragen."),g.loc("Erkläre eine Entscheidung. Dann ändert sich eine Annahme.")]
	for i in 4:
		var f=g.CODES[i]
		var b=g.btn("",52+i*379,210,364,489,choose.bind(f),"ghost",23,null,"studio_"+f)
		b.clip_contents=true
		var photo=g.image_at(f,0,0,364,202,b)
		photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		g.box(0,198,364,6,g.ACC[f],g.CLEAR,0,b)
		var badge=g.box(18,18,53,50,g.INK,g.CLEAR,2,b)
		g.txt(g.LETTERS[i] if i<3 else "R",0,0,53,50,27,g.ACC[f],"strong",badge,1)
		g.tag(labels[i],22,226,319,b,g.ACC[f])
		g.txt(names[i],20,263,326,68,39,g.PAPER,"title",b)
		g.txt(goals[i],23,333,315,108,22,g.MUTED,"body",b)
		g.glyph("arrow",304,444,28,28,g.PAPER,b)
	g.txt(g.loc("Eigene Übungsfälle mit erfundenen Daten. Vergleiche offene Antworten und Rechenwege mit einer zweiten Person."),54,730,536,124,20,g.PAPER,"body")
	g.btn(g.loc("Alltagscheck   /   7 Aufgaben"),619,754,405,75,choose.bind("mix"),"teal",22,null,"mixed")
	g.btn(g.loc("Zum Prüfsaal   ›"),1043,754,496,75,g.go.bind("exam"),"gold",24,null,"exam")
	if g.keys.keyboard:g.keys.select(g.hooks.studio_ma)

func choose(subject):
	if subject=="ma":
		active=math
		math.open(self)
	elif subject=="mix":
		active=check
		check.open(self)
	elif subject in ["en","bw"]:
		active=oral
		oral.open(self,subject)
	else:
		active=writing
		writing.open(self)

func header(title,tag,back):
	g.page("flat")
	g.btn(g.loc("‹   Zurück"),47,35,206,64,back,"ghost",22,null,"back")
	g.txt(title,280,18,826,94,58,g.PAPER,"race")
	g.tag(tag,1106,51,435,null,g.GREEN)
	g.box(49,120,1502,2,g.BORDER,g.CLEAR,0)

func input(e):
	if active!=null and active.has_method("input") and active.input(e):return true
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	var owner=g.keys.owner()
	if owner is TextEdit or owner is LineEdit:return false
	if e.keycode==KEY_ESCAPE:
		if active!=null:active.back()
		else:g.go(origin)
		return true
	if active==null and e.keycode in g.GAME_KEYS:
		choose(g.CODES[g.GAME_KEYS.find(e.keycode)])
		return true
	return false

func tick(delta):
	if active!=null and active.has_method("tick"):active.tick(delta)

func pause():
	if active!=null and active.has_method("pause"):active.pause()

func record(id,outcome,language,duration,extra={}):
	if not g.s.has("studio"):g.s.studio={"items":{},"history":[]}
	var profile=g.s.studio
	var item=profile.items.get(id,{"attempts":0})
	var graded=outcome in ["hit","miss","shown"]
	var later=false
	if graded:later=Review.record(item,g.stamp,outcome=="hit" and not extra.get("bridge",false))
	else:item.due=g.stamp+(14 if outcome=="written" else 3)
	if extra.get("follow",false):
		item.through=int(g.memory.profile.total)
		item.answers=item.get("answers",[])
		item.answers.append(extra.expected)
		while item.answers.size()>3:item.answers.pop_front()
	item.attempts=int(item.attempts)+1
	item.last=g.stamp
	item.result=outcome
	profile.items[id]=item
	var entry={"id":id,"date":g.stamp,"seconds":roundi(duration),"result":outcome,"language":language,"later":later}
	entry.merge(extra)
	profile.history.append(entry)
	while profile.history.size()>500:profile.history.pop_front()
	g.save_game()
	return entry

func item_state(id):
	return g.s.get("studio",{}).get("items",{}).get(id,{})

func label(id):
	var r=item_state(id)
	if not r:return g.loc("Neu")
	if r.due<=g.stamp:return g.loc("Wieder fällig")
	if r.result=="hit":return g.loc("Richtig")
	if r.result in ["miss","shown"]:return g.loc("Noch üben")
	return g.loc("Verglichen")

func suggest(items):
	var best=0
	var priority=-INF
	for i in items.size():
		var state=item_state(items[i].id)
		var score=5. if not state else (-float(state.last) if state.due>g.stamp else 10.+g.stamp-state.due)
		if score>priority:
			best=i
			priority=score
	return best
