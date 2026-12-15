extends SceneTree

## Exercise every authored prompt, reason and explanation, including German
## grammar and the text editor. No user save, HTTP requests or timed input.
const R=preload("res://learning/retention.gd")
const Grammar=preload("res://learning/grammar_practice.gd")
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-checks-layout-"+str(OS.get_process_id())+"-"
		prep_plan()
		load_sprint()
		setup_games()
		today.setup(self)
		go("home")
		set_process(false)
	func save_game():
		wait_save=false

var g
var test
var c
var a

func _initialize():
	var args=OS.get_cmdline_user_args()
	if not "--testlauf" in args or "--weiter" in args or OS.has_feature("template"):
		quit(1)
		return
	run_all.call_deferred()

func inspect(label):
	var old=test.fail
	test.check_layout()
	if old!=test.fail:print(">>> ",label)

func run_all():
	g=Game.new()
	root.add_child(g)
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"check.txt",FileAccess.WRITE)
	await process_frame
	g.go("checks")
	c=g.checks
	g.s.checks={}
	for skill in c.lookup(g.english).all:
		c.domain=skill.domain
		for task in skill.variants:
			var slot={"id":task.id,"skill":skill.id,"order":[0,1,2]}
			var run={"started":g.stamp,"phase":"base","en":g.english,"deck":[slot],"rows":[],"locked":{},"split":false}
			g.s.checks[c.domain]={"sessions":[],"pending":run}
			c.present()
			inspect(task.id+" prompt")
			c.editor.text="Unpassende Eingabe mit Wörtern"
			c.commit(false)
			inspect(task.id+" options")
			c.choose(1)
			c.inspect(0)
			inspect(task.id+" feedback")
		await process_frame
	g.s.erase("checks")
	g.go("grammar")
	a=g.grammar
	for skill in a.bank:
		a.focus_skill(skill.id)
		inspect(skill.id+" rule")
		for i in skill.cases.size():
			var tag=skill.id+" "+str(i)
			var card={"id":skill.id,"which":i,"offset":0 if i<4 else Grammar.DAYS[i-4]}
			a.profile.pending={"queue":[card],"i":0,"results":[],"hint":false,"checked":false}
			a.present()
			inspect(tag+" task")
			if i<4:
				a.hint()
				inspect(tag+" hint")
				a.compose()
			a.editor.text="Beispiel mit völlig anderer Formulierung und besonders langer Abweichung."
			a.submit(false)
			inspect(tag+" feedback")
			a.compose(true)
			a.editor.text="Ein Beispiel mit Änderung"
			a.submit(false)
			inspect(tag+" repair")
			a.editor.text=skill.cases[i].answers[0]
			a.submit(false)
			test.verify(a.profile.pending.results[0].fixed,"target rewrite "+tag)
			a.advance()
			inspect(tag+" summary")
		await process_frame
	var w=a.writer
	for i in w.topics.size():
		var key=w.topics[i].id
		w.menu()
		w.pick(i)
		inspect(key+" brief")
		w.editor.text="Viele Wörter. ".repeat(120)
		w.editor.text_changed.emit()
		w.proceed()
		inspect(key+" change")
		w.write()
		inspect(key+" revision")
		w.editor.text+="Geänderte Information."
		w.editor.text_changed.emit()
		w.proceed()
		inspect(key+" compare")
		w.editor.text="Beispiel"
		w.reflect()
		await process_frame
	test.verify(a.profile.writing.is_empty(),"session only by default")
	a.history()
	inspect("history all")
	print("CHECK LAYOUTS  ",test.nav_views," screens, ",test.nav_count," controls, failures ",test.fail)
	quit(1 if test.fail else 0)
