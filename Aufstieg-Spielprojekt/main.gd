extends "res://spielhalle.gd"

var focus_pending=false
var today=preload("res://learning/today.gd").new()
var budget=preload("res://learning/budget.gd").new()
var evidence=preload("res://learning/evidence_view.gd").new()
var signals=preload("res://learning/signal_view.gd").new()

func _ready():
	boot()
	prep_plan()
	load_sprint()
	setup_games()
	today.setup(self)
	get_tree().auto_accept_quit=false
	go("home")
	if auto:
		var tester=preload("res://probe.gd").new()
		add_child(tester)
		tester.begin(self)

func change_language():
	if not hooks.has("language"):return
	lang.select(self,not english)
	if is_instance_valid(city):city.refresh_signs()
	# Recreate transient update messages in the new language on the next check.
	updater.notice=""
	updater.phase="idle"
	updater.latest={}
	s["language"]="en" if english else "de"
	save_game()
	no_anim=true
	match screen:
		"flux":flux.display()
		"flight":activities.flight.display()
		_:go(screen)

func go(target):
	if screen=="updates" and target!="updates" and updater.busy:updater.cancel()
	if wait_save:save_game()
	if not auto:
		day=Time.get_date_string_from_system()
		stamp=dnum(day)
	if target=="today" and screen in ["home","study"]:today.origin=screen
	if target=="budget":budget.origin=screen if screen in ["today","plan"] else "today"
	games_transition(target)
	flux.progress=0
	if screen in ["flux","chase"] and target!="flux":flux.leave()
	if target=="flux":
		flux.enter(self)
		return
	if target=="history" and screen not in ["answer","history","science"]:
		history_origin=screen if screen in ["training","training_result","evidence"] else "study"
	if target=="options" and screen not in ["options","display","updates"]:home_return=screen
	if target=="guide" and screen!="guide":launch_page=screen if screen in ["home","setup"] else "home"
	if target in ["sprint","long_run"]:
		start_sprint(target=="long_run")
		return
	if is_instance_valid(city):
		city.visible=false
		city.cam.environment=null
	if screen=="sprint":update_music(false)
	screen=target
	match screen:
		"home":home_view()
		"games":games_view()
		"flight","press","radio","market":open_activity()
		"setup":setup_view()
		"training":Practice.display(self)
		"close_training":Practice.confirm(self)
		"training_result":Practice.summary_view(self)
		"reset_run":reset_view()
		"guide":guide_view()
		"study":study_view()
		"today":today.display()
		"evidence":evidence.open(self)
		"signals":signals.open(self)
		"budget":budget.open(self)
		"drills":studio.open(self)
		"timing":timing.board.open(self,timing)
		"later":timing.board.show_saved(self,timing)
		"science":science_view()
		"history":history_view()
		"results":result_screen()
		"map":map_view()
		"district":district_view()
		"play":play_view()
		"book":book_view()
		"feedback":reflection_view()
		"plan":plan_view()
		"course":course_view()
		"praxis":praxis.show_page()
		"dates":dates_view()
		"shifts":shifts_view()
		"sources":sources_view()
		"blitz":blitz_view()
		"shop":shop_view()
		"post":post_view()
		"festival":festival()
		"exam":exam_view()
		"options":options_view()
		"display":display_options.display()
		"updates":updater.open()
	if not saved_ok:txt(loc("Achtung! Speichern fehlgeschlagen."),526,0,500,40,20,RED,"strong",null,1)

func _process(delta):
	if screen=="updates":updater.tick()
	if screen=="signals" and not focus_pending:signals.tick()
	if screen=="drills" and not focus_pending:studio.tick(delta)
	if screen=="praxis" and not focus_pending:praxis.tick(delta)
	if is_instance_valid(keys.overlay):keys.refresh()
	if focus_pending or timing.paused:return
	timing.tick(delta)
	if not timing.paused:super(delta)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		stop_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not auto and not stopping:
		if focus_pending or timing.paused:return
		# Node.propagate_notification locks the child list. Freeze immediately,
		# then build the pause screen once that traversal has returned.
		focus_pending=true
		pause_after_blur.call_deferred()

func pause_after_blur():
	focus_pending=false
	if stopping or not is_inside_tree() or timing.paused:return
	if screen in ["sprint","chase"]:pause_sprint()
	elif screen=="flight":activities.flight.action("pause")
	elif screen=="praxis":praxis.pause()
	elif screen=="signals":signals.pause()
	elif screen=="drills":studio.pause()
	elif not timing.item.is_empty():timing.pause()
	if wait_save:save_game()

func _input(e):
	if focus_pending:
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
		cycle_window()
		if screen=="options":go("options")
		get_viewport().set_input_as_handled()
		return
	keys.remember(e)
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F2 and hooks.has("language") and not timing.paused:
		get_viewport().set_input_as_handled()
		change_language()
		return
	if screen=="drills" and studio.input(e):
		get_viewport().set_input_as_handled()
		return
	if screen=="signals" and signals.input(e):
		get_viewport().set_input_as_handled()
		return
	if timing.input(e):
		get_viewport().set_input_as_handled()
		return
	if timing.paused:return
	if screen=="home" and e is InputEventKey and e.pressed and not e.echo and flux.secret(e):
		go("flux")
		get_viewport().set_input_as_handled()
		return
	if screen in ["flux","chase"] and flux.key(e):
		get_viewport().set_input_as_handled()
		return
	if screen=="training" and e is InputEventKey and e.pressed and not e.echo and Practice.key(self,e.keycode):
		get_viewport().set_input_as_handled()
		return
	if screen=="praxis" and praxis.key(e):
		get_viewport().set_input_as_handled()
		return
	if keys.input(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and (keys.owner() is LineEdit or keys.owner() is TextEdit):
		if screen!="sprint" or e.keycode not in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_SPACE]:return
	if games_input(e):
		get_viewport().set_input_as_handled()
		return
	if screen in ["sprint","chase"]:
		if sprint_input(e):get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey and e.pressed and not e.echo):return
	var handled=true
	if e.keycode==KEY_ESCAPE:
		match screen:
			"home":go("options")
			"today":go(today.origin)
			"budget":go(budget.origin)
			"drills","signals","evidence":go("today")
			"options":go(home_return)
			"display","updates":go("options")
			"map","study","results","setup","games","training":go("home")
			"training_result","close_training":go("training")
			"blitz","post","shop","science":go(play_origin)
			"exam":
				if hooks.has("return_grade"):hall_grade()
				else:go(hub_origin)
			"book","plan","course","dates","shifts","sources":go(hub_origin)
			"guide":go(launch_page)
			"answer":go(review_return)
			"history":go(history_origin)
			"timing":go("study")
			"later":go("timing")
			"reset_run":go("setup")
			_:go("map")
	elif screen=="home":handled=home_key(e.keycode)
	elif screen=="post":handled=post_shortcut(e.keycode)
	elif screen=="shop" and e.keycode in PICK and hooks.has("shop_price0"):shop_price(PICK.find(e.keycode))
	elif screen=="play" and run.get("phase","") in ["intro","guide","review","hint"] and e.keycode in PICK:
		var k="a"+str(choice_order()[PICK.find(e.keycode)])
		if k in hooks and not hooks[k].disabled:hooks[k].pressed.emit()
	elif screen in ["setup","results"] and e.keycode in [KEY_ENTER,KEY_KP_ENTER] and not is_instance_valid(get_viewport().gui_get_focus_owner()):
		if hooks.has("sprint"):hooks.sprint.pressed.emit()
	else:handled=false
	if handled:get_viewport().set_input_as_handled()
