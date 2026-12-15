extends "res://tests/checks_layout_tests.gd"

const Work=preload("res://learning/work_pages.gd")

func press(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	return g.studio.input(event)

func snapshot(n,stage):
	await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	if n==29 or n==75:
		var marked=0
		for y in range(430,703):
			for x in range(240,577,3):
				var color=image.get_pixel(x,y)
				if color.g>0.72 and color.b>0.43 and color.r<0.6:marked+=1
		test.verify((marked>150)==(stage=="mark" or n==75),"hatching actually visible")
	var file=ProjectSettings.globalize_path("res://../../work/desk-%d-%s.png"%[n,stage])
	test.verify(image.save_png(file)==OK,"capture "+file)

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"work-pages.txt",FileAccess.WRITE)
	g.go("drills")
	var hub=g.studio
	hub.choose("ma")
	test.verify(press(KEY_F3),"entry")
	var desk=hub.work_pages
	test.verify(desk==hub.active and desk.list.size()==134 and desk.list[0]==6,"all exercises, statistics first")
	test.verify(press(KEY_PAGEDOWN) and desk.offset==7 and press(KEY_PAGEUP) and desk.offset==0,"keyboard pages")
	test.verify(Work.parse_values("−1,2; 2.5",2)==[-1.2,2.5],"two decimals")
	for s in ["1.", "1;","1e5","bad","2,,3","NaN","-"]:
		test.verify(Work.parse_values(s,1).is_empty(),"malformed number")
	for r in desk.groups[29]:
		test.verify(Work.Diagram.region_ids(r.view,false).is_empty(),"answer not shown")
		var masks=Work.Diagram.region_ids(r.view,true)
		test.verify(masks.size()==3 and int(r.view.reveal[0]) in masks,"integer shaded regions")
	var captures="--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if captures:await snapshot(0,"list")
	desk.start(desk.pick(6))
	desk.finish(false)
	test.verify(desk.stage=="task","no empty submission")
	test.verify(press(KEY_F6) and desk.on_paper,"paper confirmation")
	desk.text="9999"
	desk.finish(false)
	test.verify(desk.result=="miss","miss")
	var old=desk.row.id
	desk.repeat()
	test.verify(desk.row.id!=old,"draw changes")
	desk.finish(true)
	test.verify(desk.result=="show","reveal")
	desk.advance()
	test.verify(int(desk.row.exercise)!=6,"next")
	desk.back()
	test.verify(press(KEY_F3) and desk.mode=="open","format filter")
	test.verify(press(KEY_F3) and desk.mode=="","clear filter")
	var total=0
	for en in [false,true]:
		g.lang.select(g,en)
		desk.filter()
		for i in range(0,desk.list.size(),desk.SIZE):
			desk.page(i)
			inspect("index "+str(i))
		for n in desk.groups:
			for row in desk.groups[n]:
				var save_pic=captures and not en and int(row.draw)==0 and n in [3,6,8,20,28,29,30,37,49,66,75,84,95,116,133]
				if captures and not save_pic:continue
				desk.start(row)
				if save_pic:await snapshot(n,"task")
				inspect("paper "+row.id)
				if row.en.size()>5:
					for j in row.key.size():
						var keys=desk.SECOND if j==1 and row.kind!="two" else desk.PICKS
						test.verify(press(keys[int(row.key[j])]),"keyboard "+row.id)
				else:
					desk.notes="Private calculation"
					if row.key!=null:
						var answers=[]
						for value in row.key:answers.append(str(value).replace(".",","))
						desk.text="; ".join(answers)
				desk.finish(false)
				test.verify(desk.stage=="mark" and desk.result==("compare" if row.key==null else "hit"),"key "+row.id)
				test.verify("Private calculation" not in str(g.s.studio.history.back()),"no raw answer")
				if save_pic:await snapshot(n,"mark")
				inspect("mark "+row.id)
				total+=1
				await process_frame
		if captures:break
	if not captures:
		test.verify(total==1072,"two languages")
		desk.start(desk.pick(12))
		test.verify(press(KEY_F7) and desk.bridge and desk.german,"language switch")
		desk.finish(true)
		desk.back()
		desk.back()
		test.verify(hub.active==hub.math,"back to desk")
	print("Paper pages ",total," layout screens ",test.nav_views," failures ",test.fail)
	quit(1 if test.fail else 0)
