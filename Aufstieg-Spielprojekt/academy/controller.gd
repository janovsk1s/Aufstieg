extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

const Book = preload("res://academy/book.gd")
const Latvian = preload("res://learning/latvian.gd")
const STAGES = ["learn","lab","example","guided","solo","apply"]
const CAPTIONS = [
	["Verstehen","Learn"], ["Entdecken","Explore"], ["Beispiel","Example"],
	["Mit Hilfe","Guided"], ["Allein","Solo"], ["Anwenden","Apply"]]
const PAGE = 6
var g
var book = Book.new()
var exchange = preload("res://academy/exchange.gd").new()
var teacher = preload("res://academy/teacher.gd").new()
var pages = preload("res://academy/pages.gd").new()
var id = ""
var view = "index"
var origin = "home"
var filter = "all"
var search = ""
var offset = 0
var match_ids = []
var prior = []
var path_page = 0
var from_path = ""
var ready = ""
var pending_id = ""
var alternate = false
var reveal = 0
var position = -1
var show_effect = false
var highlighted = ""
var field
var assisted = false
var review = false
var slot = 0
var result = {}
var correction = false
var try_text = ""
var timer = 0
var hint = false
var comparison_visible = false
var elapsed = 0
var saved_flight = {}

func t(de,en):
	return en if g.english else de

func clock():
	if not g.auto:
		g.day = Time.get_date_string_from_system()
		g.stamp = g.dnum(g.day)
	return g.stamp

func setup(game):
	g = game
	book.setup(g)
	pages.setup(self)
	exchange.setup(self)

func open(game, source):
	setup(game)
	if ready == "direct":
		ready = ""
		id = ""
		pick(pending_id)
	elif source == "academy" or (source in ["grammar","latvian","praxis","drills"] and id in book.data and view != "index"):
		draw()
	else:
		origin = "home"
		filter = "all"
		offset = 0
		search = ""
		index()

func direct(game, topic, back):
	origin = back
	prior.clear()
	pending_id = topic
	ready = "direct"
	game.go("academy")

func leave():
	exchange.close()
	teacher.clear()
	if is_instance_valid(field) and field is LineEdit: field.clear()
	field = null

func draw():
	if view not in ["guided","solo","review"] and "answer_log" in g:g.answer_log.clear()
	field = null
	g.no_anim = true
	match view:
		"index":
			match_ids = book.search(search, filter)
			offset = clampi(offset,0,maxi(0,((match_ids.size()-1)/PAGE)*PAGE))
			pages.library()
		"transfer": exchange.draw()
		"path": pages.road()
		"learn": pages.read()
		"lab": pages.discover()
		"example": pages.worked()
		"guided","solo","review": pages.exercise()
		"apply": pages.transfer()
	g.keys.refresh()

func index():
	prior.clear()
	review = false
	result = {}
	alternate = false
	view = "index"
	draw()

func use_scope(area):
	filter = area if filter != area else "all"
	offset = 0
	search = ""
	draw()

func set_query(value):
	if view != "index": return
	search = value
	offset = 0
	match_ids = book.search(search,filter)
	pages.refresh_list()

func open_search():
	if view != "index":
		origin = "home"
		filter = "all"
		offset = 0
		search = ""
		index()
	field.grab_focus()
	field.select_all()

func page(delta):
	offset = clampi(offset+delta*PAGE,0,maxi(0,((match_ids.size()-1)/PAGE)*PAGE))
	pages.refresh_list()

func pick(key, linked=false, resume=true):
	if not key in book.data: return
	clock()
	if linked and id and id != key:
		prior.append([id,from_path if view == "path" else view])
		if prior.size() > 40: prior.pop_front()
	elif not linked: prior.clear()
	id = key
	var item = book.get_item(id)
	alternate = false
	reveal = int(item.get("worked",0))
	position = -1
	show_effect = false
	from_path = ""
	if book.task(id):
		start_review()
		return
	var stage = item.get("step","learn") if resume else "learn"
	show_stage(stage if stage in STAGES else "learn")

func start_review():
	var job = book.begin_check(id)
	if not job: return
	book.progress.last = id
	view = "review"
	review = true
	reset_question(int(job.slot))
	draw()

func reset_question(n):
	slot = n
	result = {}
	correction = false
	try_text = ""
	hint = slot == 0
	assisted = hint
	timer = Time.get_ticks_msec()
	elapsed = 0
	if review:
		var job = book.get_item(id).get("open",{})
		try_text = job.get("draft","")
		hint = job.get("help",false)
		assisted = hint or int(job.get("shown",-1)) != g.stamp or job.get("lang","") != book.language(id)
	else:
		var saved = book.get_item(id).get("answer"+str(slot),{})
		if saved.get("day",-1) == g.stamp:
			assisted = hint or saved.get("help",false)
			hint = hint or saved.get("hint",false)
			try_text = saved.get("draft","")

func show_stage(stage):
	clock()
	if stage in STAGES and book.get_item(id).has("open"):
		# A learner may always leave to read. Record an opened check with help,
		# so leaving cannot turn a revealed answer into unaided credit.
		var left = book.record(id,slot,false,true,true,seconds())
		if left: log_response(left,"reveal")
	view = stage
	review = false
	result = {}
	correction = false
	hint = false
	if stage in ["guided","solo"]: reset_question(0 if stage == "guided" else 1)
	if stage=="apply":
		comparison_visible = false
		Trace.begin(g,"apply/"+id)
	book.visit(id,stage)
	draw()

func next():
	match view:
		"index":
			if highlighted: pick(highlighted)
		"learn": show_stage("lab")
		"lab":
			if book.data[id].has("lab") and not show_effect: choose(0)
			else: show_stage("example")
		"example":
			if reveal < 3: see_step(1)
			else: show_stage("guided")
		"guided","solo","review":
			if result.is_empty(): submit()
			elif not result.hit: retry()
			elif view == "review":
				var queue = book.due()
				if queue: pick(queue[0])
				else: back()
			else: show_stage("solo" if view == "guided" else "apply")
		"apply":
			if is_instance_valid(field) and not field.text.strip_edges().is_empty():
				Trace.mark(g,"apply/"+id,null,null,hint,{"kind":"open","language":book.language(id)})
			var to = suggestion()
			if to: pick(to,true,false)
			else: index()
		"path": unmap()

func suggestion():
	var choices = book.edges[id]
	for candidate in choices:
		if book.data[candidate].area == book.data[id].area and not book.get_item(candidate).has("solo"): return candidate
	var i = book.order.find(id)
	for n in range(i+1,book.order.size()):
		var key = book.order[n]
		if book.data[key].area == book.data[id].area and not book.get_item(key).has("solo"): return key
	return choices[0] if not choices.is_empty() else ""

func see_step(delta):
	reveal = clampi(reveal+delta,0,3)
	book.active(id).worked = reveal
	g.delay_save()
	draw()

func choose(n):
	position = n
	show_effect = true
	draw()

func move_cursor(delta):
	if view != "lab": return
	if book.data[id].has("lab"):
		choose(posmod(maxi(0,position)+delta,3))
	else: pages.handle.value += delta

func toggle_alt():
	alternate = not alternate
	draw()

func pin():
	book.set_pin(id)
	draw()

func show_map():
	from_path = view
	if from_path not in STAGES: return
	path_page = 0
	view = "path"
	draw()

func unmap():
	view = from_path
	draw()

func turn_map(delta):
	path_page = maxi(0, path_page+delta)
	draw()

func flight_lesson(game, topic):
	var flight = game.activities.flight
	saved_flight = {"menu":flight.menu, "series":flight.reviewing_series, "page":flight.stats_page, "origin":game.mode_origin}
	direct(game,topic,"flight")

func return_origin():
	if origin != "flight" or not saved_flight:
		g.go(origin)
		return
	var flight = g.activities.flight
	g.go("flight")
	g.mode_origin = saved_flight.origin
	flight.menu = saved_flight.menu
	flight.reviewing_series = saved_flight.series
	flight.stats_page = saved_flight.page
	if flight.menu == "play": g.update_music(true)
	flight.show_way()
	saved_flight = {}

func back():
	if view == "transfer":
		exchange.back()
		return
	if teacher.mode:
		teacher.close()
		return
	if view == "path":
		unmap()
	elif view == "index":
		if search or filter != "all":
			search = ""
			filter = "all"
			offset = 0
			index()
		else: return_origin()
	elif prior:
		var old = prior.pop_back()
		id = old[0]
		reveal = int(book.get_item(id).get("worked",0))
		position = -1
		show_effect = false
		alternate = false
		if book.task(id): start_review()
		else: show_stage(old[1] if old[1] in STAGES else "learn")
	elif origin != "home": return_origin()
	else: index()

func ask():
	if view not in ["learn","lab","example","apply"]: return
	teacher.open(self)

func seconds():
	return maxi(0,int(round((Time.get_ticks_msec()-timer)/1000.)))

func preserve():
	var item = book.active(id)
	var save = {"draft":try_text, "day":g.stamp, "help":assisted, "hint":hint}
	if review:
		if item.has("open"):
			item.open.help = assisted
			item.open.draft = try_text
	elif not correction:
		item["answer"+str(slot)] = save
	g.delay_save()

func typed(s):
	if not result.is_empty(): return
	try_text = s
	preserve()

func give_hint():
	if not result.is_empty(): return
	assisted = true
	hint = true
	preserve()
	draw()

func item_id():
	return "ac/%s/%d"%[id,slot]

func log_response(entry,kind):
	var item = book.get_item(id)
	var info = {"kind":kind,"slot":slot,"language":book.language(id),"review":review,"correction":correction,
		"resumed":entry.get("resumed",false),"offset":entry.get("offset",0)}
	if item.has("solo"):info.lag_days=g.stamp-int(item.solo)
	Trace.mark(g,item_id(),entry.hit,null,entry.help,info)

func submit(show=false):
	if not result.is_empty() or view not in ["guided","solo","review"]: return
	if is_instance_valid(field): try_text = field.text
	if try_text.strip_edges().is_empty() and not show:
		pages.warning.text = t("Gib zuerst eine Antwort ein.","Enter an answer first.")
		if is_instance_valid(field): field.grab_focus()
		return
	clock()
	var right = not show and Book.matches(id, book.quiz(id,slot)[1], try_text)
	if correction:
		result = {"hit":right,"help":true,"counted":false}
	else:
		result = book.record(id,slot,right,assisted or show,review,seconds())
		var item = book.active(id)
		item["answer"+str(slot)] = {"day":g.stamp,"draft":"","help":true}
		g.save_game()
	if result:log_response(result,"correction" if correction else ("reveal" if show else "answer"))
	g.play("good" if right else "think")
	draw()

func retry():
	correction = true
	result = {}
	assisted = true
	hint = false
	try_text = ""
	draw()

func toggle_comparison():
	if view!="apply": return
	comparison_visible = not comparison_visible
	hint = true
	draw()
	if g.keys.keyboard and g.hooks.has("compare_own"):
		g.keys.select(g.hooks.compare_own)

func transfer_note():
	var text = field.text
	if text.length() > 12000:
		text = text.left(12000)
		field.text = text
	book.active(id).notes = text
	g.delay_save()

func application():
	var area = book.data[id].area
	if id.is_valid_int():
		g.praxis.start(g.syllabus[int(id)],"academy",null)
	elif area == "gr":
		g.go("grammar")
		g.grammar.start(book.german[int(id.substr(1))].id)
	elif area == "lv":
		g.go("latvian")
		if id.begins_with("l"): g.latvian.start([int(id.substr(1))])
	else:
		g.go("drills")
		g.studio.choose(area)

func long_task():
	var area = book.data[id].area
	if area in ["lv","gr"]:
		g.go("latvian" if area == "lv" else "grammar")
		if area == "lv": g.latvian.writer.menu()
		else: g.grammar.writer.menu()
	else:
		g.go("drills")
		g.studio.choose(area)

func insert(text,upper=false):
	if not is_instance_valid(field) or not field.editable: return
	field.grab_focus()
	field.insert_text_at_caret(text.to_upper() if upper or Input.is_key_pressed(KEY_SHIFT) else text)

func input(e):
	if e is InputEventMouseButton and e.pressed and view == "index" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		page(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return true
	if not e is InputEventKey or not e.pressed: return false
	var k = e.keycode
	if k == KEY_ESCAPE:
		if not e.echo: back()
		return true
	if teacher.mode or view == "transfer": return false
	if view == "index" and k == KEY_F6:
		if not e.echo: exchange.show_menu()
		return true
	if k == KEY_F and e.ctrl_pressed:
		if not e.echo: open_search()
		return true
	if k == KEY_F6 and view=="apply":
		if not e.echo: toggle_comparison()
		return true
	var focus = g.keys.owner()
	var edit = focus is TextEdit or focus is LineEdit
	if k in [KEY_PAGEUP,KEY_PAGEDOWN] and view in ["path","index"]:
		if view == "index": page(1 if k == KEY_PAGEDOWN else -1)
		elif k == KEY_PAGEUP and path_page > 0: turn_map(-1)
		elif k == KEY_PAGEDOWN and (path_page+1)*5 < book.edges[id].size(): turn_map(1)
		return true
	if view in ["guided","solo","review"] and result.is_empty():
		if k in [KEY_F1,KEY_F3]:
			if not e.echo:
				if k == KEY_F1: give_hint()
				else: submit(true)
			return true
	if edit:
		if focus == field and e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed and k >= KEY_A and k <= KEY_Z:
			var i = Latvian.BASE.find(char(k))
			if i >= 0:
				insert(Latvian.LETTERS[i], e.shift_pressed)
				return true
		if view == "index" and k == KEY_DOWN and "lesson0" in g.hooks:
			g.keys.select(g.hooks.lesson0)
			return true
		return false
	if k == KEY_SLASH and view == "index":
		open_search()
		return true
	if view == "lab":
		if k in g.PICK and book.data[id].has("lab"):
			if not e.echo: choose(g.PICK.find(k))
			return true
		if k in [KEY_LEFT,KEY_RIGHT] and (focus == null or focus is HSlider):
			move_cursor(1 if k == KEY_RIGHT else -1)
			return true
	if view == "example" and k in [KEY_LEFT,KEY_RIGHT] and focus == null:
		see_step(1 if k == KEY_RIGHT else -1)
		return true
	if e.echo: return false
	if k in [KEY_ENTER,KEY_KP_ENTER] and (focus == null or focus is Slider):
		next()
		return true
	if k == KEY_F4 and g.hooks.has("tutor"):
		ask()
		return true
	if view in STAGES and not e.ctrl_pressed and not e.alt_pressed:
		if k >= KEY_1 and k <= KEY_6:
			show_stage(STAGES[k-KEY_1])
			return true
		if k == KEY_M:
			show_map()
			return true
	return false
