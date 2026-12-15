extends SceneTree
## All Latvian edits, writing topics and decision cases. Test once per UI
## language with --testlauf [--english]. No HTTP or player state.
class Game:
	extends "res://main.gd"
	func _ready():
		boot()
		dir=ProjectSettings.globalize_path("res://../../work/")+"probe-lab-layout-"
		prep_plan()
		load_sprint()
		setup_games()
		go("home")
		set_process(false)
	func save_game():
		wait_save=false

var g
var test
var inspected=0

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args() or "--weiter" in OS.get_cmdline_user_args() or OS.has_feature("template"):
		quit(1)
		return
	call_deferred("run_all")

func inspect(name):
	var count=test.fail
	test.check_layout()
	if test.fail>count:print(">>> ",name)
	inspected+=1

func run_all():
	g=Game.new()
	root.add_child(g)
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"check-"+str(g.english)+".txt",FileAccess.WRITE)
	await process_frame
	g.go("latvian")
	var lv=g.latvian
	for i in lv.bank.size():
		lv.profile.pending={}
		lv.explain(i)
		inspect("Rule "+str(i))
		var seen=[]
		for j in 4:
			lv.start([i])
			var n=int(lv.profile.pending.queue[0].variant)
			test.verify(n not in seen,"repeated pool before all variants")
			seen.append(n)
			var id=lv.skill.id+"-"+str(n)
			lv.hint()
			inspect(id+" hint")
			lv.editor.text=lv.question.task if lv.skill.edit else "Nepareizi"
			lv.check()
			inspect(id+" feedback")
			lv.advance()
			test.verify(lv.view=="repair","missing repair "+id)
			if lv.view=="repair":
				lv.editor.text="Nepareizi"
				lv.fix()
				inspect(id+" second attempt")
				lv.editor.text=lv.question.answer
				lv.fix()
				inspect(id+" result")
			test.verify(lv.profile.pending.is_empty(),"set finished")
		await process_frame
	var w=lv.writer
	for i in lv.texts.size():
		w.menu()
		w.pick(i)
		inspect("Draft "+str(i))
		w.editor.text="Vārds ".repeat(238)
		w.editor.text_changed.emit()
		inspect("Writing "+str(i))
		w.example()
		inspect("Model "+str(i))
		w.write()
		w.review()
		inspect("Revision "+str(i))
		w.write()
		w.editor.text+="Jauna atziņa."
		w.editor.text_changed.emit()
		w.review()
		w.row.note="Pievienoju piemēru."
		w.record()
		inspect("Revision result "+str(i))
		await process_frame
	g.go("decisions")
	var d=g.decisions
	for i in d.bank.size():
		var seen=[]
		for n in 2:
			d.start(i)
			var id=d.topic.id+str(d.case_index)
			test.verify(d.case_index not in seen,"Repeat "+id)
			seen.append(d.case_index)
			inspect("Decision "+id)
			d.field.text="12345678901234"
			d.commit()
			inspect("Choose "+id)
			d.decide(d.order.find(2))
			inspect("Wrong feedback "+id)
			d.new_plan(i)
			inspect("Field "+id)
		await process_frame
	print("LANG ",g.english," SCREENS ",inspected," FOCUS ",test.nav_count," ISSUES ",test.fail)
	var failure=test.fail
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(1 if failure else 0)
