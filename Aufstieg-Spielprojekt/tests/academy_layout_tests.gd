extends "res://tests/checks_layout_tests.gd"

## Visit every question, both explanations, all variants and the dependency
## links. The base Game ignores disk writes and only uses an isolated profile.
const Book = preload("res://academy/book.gd")
var b
var smallest = 100
var lowest = ""
var prompts = 0

func page_check(tag):
	inspect(tag)
	for pair in g.ui_boxes:
		var label = pair[0]
		if not is_instance_valid(label) or not label.is_visible_in_tree(): continue
		var px = label.get_theme_font_size("font_size")
		if px < smallest:
			smallest = px
			lowest = tag+"  "+label.text.left(65)
	for node in g.keys.controls():
		if g.keys.parent_scroll(node): continue
		test.verify(Rect2(-2,-2,1604,904).encloses(node.get_global_rect()),"outside page "+tag+" "+str(g.hooks.find_key(node)))

func run_all():
	g = Game.new()
	root.add_child(g)
	test = preload("res://probe.gd").new()
	root.add_child(test)
	test.game = g
	test.testfile = FileAccess.open(g.dir+"academy-layout.txt",FileAccess.WRITE)
	await process_frame
	g.go("academy")
	a = g.academy
	b = a.book
	var day = g.stamp
	var learned = []
	var frames = 0
	var seen = {}
	for scope in ["all","pins","due"]+Book.SUBJECTS:
		a.filter = scope
		a.index()
		page_check(scope)
		for j in range(1,ceili(float(a.match_ids.size())/6)):
			a.page(1)
			page_check(scope+str(j))
		await process_frame
	for i in b.order.size():
		var id = b.order[i]
		var r = b.data[id]
		g.stamp = day
		for p in r.prev:
			test.verify(p in learned,"dependency "+id+" → "+p)
		learned.append(id)
		if id.is_valid_int(): test.verify(g.syllabus[int(id)].f==r.area,"subject "+id)
		test.verify(id in b.search(b.title(id),"all"),"search "+id)
		a.pick(id)
		page_check(id+" lesson")
		a.toggle_alt()
		page_check(id+" alternative")
		a.show_map()
		page_check(id+" map")
		for _p in range(5,b.edges[id].size(),5):
			a.turn_map(1)
			page_check(id+" more")
		a.unmap()
		a.show_stage("lab")
		if r.area=="ma":
			var spec = b.lab(id)
			for k in spec.states.size():
				a.pages.handle.value = k
				test.verify(a.position==k and a.pages.graph.index==k,"position "+id+" "+str(k))
				page_check(id+" slider "+str(k))
				frames += 1
				if "--all-graphs" in OS.get_cmdline_user_args(): await process_frame
		else:
			for m in 3:
				a.choose(m)
				page_check(id+" contrast "+str(m))
		a.show_stage("example")
		for step in 3:
			a.see_step(1)
			page_check(id+" worked "+str(step))
		for q in 5:
			if q < 2: a.show_stage("guided" if q==0 else "solo")
			else:
				g.stamp = day+Book.OFFSETS[q-2]
				a.pick(id)
			var task = b.quiz(id,q)
			test.verify(not seen.has(task[0]),"duplicate "+id+" "+task[0])
			seen[task[0]] = true
			prompts += 1
			test.verify(a.slot==q and (q<2 or a.review),"slot "+id+" "+str(q))
			page_check(id+" q"+str(q))
			for target in task[1].split("~"):
				test.verify(Book.matches(id,task[1],target),"answer alias "+id+" "+target)
			test.verify(not Book.matches(id,task[1],"::") and not Book.matches(id,task[1],""),"no empty guesses "+id)
			a.field.text = task[1].get_slice("~",0)
			a.submit()
			test.verify(a.result.hit and (q<2 or a.result.counted),"hit "+id+" "+str(q))
			page_check(id+" answer"+str(q))
		g.stamp=day+90
		a.show_stage("apply")
		test.verify(b.get_item(id).checks.size()==3,"all checks "+id)
		page_check(id+" transfer")
		await process_frame
	for area in g.CODES:
		g.open_course(area)
		page_check("plan "+area)
		await process_frame
	test.verify(learned.size()==147 and prompts==735 and frames==541,"complete banks")
	print("ACADEMY ",learned.size()," lessons / ",prompts," prompts / ",frames," frames / ",test.nav_views," layouts / ",test.nav_count," controls / ",test.fail," failures. Min size ",smallest,"  ",lowest)
	quit(1 if test.fail else 0)
