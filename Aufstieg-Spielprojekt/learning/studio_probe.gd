extends Node

var t
var g
var hub

func press(key,ctrl=false):
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=key
		event.physical_keycode=key
		event.pressed=down
		event.ctrl_pressed=ctrl
		get_viewport().push_input(event,true)

func begin(test,resume):
	t=test
	g=t.game
	g.set_process(false)
	press(KEY_T)
	t.ck("drills")
	hub=g.studio
	if resume:
		t.verify(g.s.studio.items.size()>=94,"saved exercise data")
		press(KEY_W)
		t.ck("packet3")
		t.ck("writing_saved")
		var w=hub.writing
		t.verify(w.texts[0].begins_with("Eins noch") and w.count_words(w.texts[0])==600 and w.count_words(w.texts[1])==300 and w.all_marked() and w.partner,"saved pair and judgments")
		t.verify(w.elapsed==18010,"clock from saved pair")
		t.verify(g.s.essays.size()==1,"only the opted in draft")
		g.go("today")
		g.today.mixed()
		t.ck("mixed_start")
		t.verify(hub.check.current.pos==1 and hub.check.entry.text=="-3" and hub.check.profile.history.size()==2,"resume mixed assessment and draft")
		t.ck("mixed_pause")
		t.ck("mixed_later")
		t.ck("mixrun1")
		t.ck("mixed_row0")
		t.check_layout()
		t.finish_test()
		return
	g.keys.refresh()
	await t.shot("start")
	await math()
	await speaking()
	await business()
	await writing()
	await everyday()
	await metrics()
	await partial()
	press(KEY_V)
	t.verify(g.screen=="progress","long practice report")
	g.keys.refresh()
	await t.shot("progress-brp")
	t.ck("pr_de")
	t.verify(g.studio.active==g.studio.writing,"open a longer writing task")
	t.verify(g.s.proof.is_empty() and g.s.marks.is_empty() and g.s.coverage.is_empty(),"no readiness or seals")
	t.finish_test()

func math():
	press(KEY_Q)
	var desk=hub.math
	t.verify(hub.active==desk and desk.stage=="select","math via keyboard")
	await t.shot("formats")
	var counts={}
	for row in hub.math_items:
		var kind=row.kind
		var n=counts.get(kind,0)
		counts[kind]=n+1
		if n==0:t.ck("format_"+kind)
		t.ck("problem"+str(n))
		t.verify(desk.row.id==row.id and desk.stage=="answer",row.id)
		desk.finish(false)
		t.verify(desk.stage=="answer" and not desk.error.text.is_empty(),"blank rejected "+row.id)
		if g.english:
			press(KEY_F7)
			t.verify(desk.german and desk.text_of(row)[1]==row.de[1],"BRP wording")
			t.check_layout()
			press(KEY_F7)
		match kind:
			"open","short":
				t.put(g.edits.size()-1,str(row.key).replace(".",","))
				if kind=="open":
					desk.finish(false)
					t.verify(desk.stage=="answer","require method")
					t.put(0,"An equation or device input goes here." if g.english else "Hier ist der Rechenweg.")
			"plot":
				var x=int(row.key[0])-5
				var y=int(row.key[1])-5
				for i in absi(x):press(KEY_LEFT if x<0 else KEY_RIGHT)
				for i in absi(y):press(KEY_DOWN if y<0 else KEY_UP)
				press(KEY_SPACE)
				t.verify(desk.marked,"space places point")
			"pick","two":
				for i in row.key.size():
					var idx=desk.orders[0].find(int(row.key[i]))
					press(desk.HOTKEYS[idx])
					if i==0 and kind=="two":
						desk.finish(false)
						t.verify(desk.stage=="answer","both required")
			"gaps","pair":
				for i in 2:
					var idx=desk.orders[i].find(int(row.key[i]))
					press((desk.HOTKEYS if i==0 else desk.SECOND_KEYS)[idx])
		g.keys.refresh()
		if n==0:await t.shot(kind)
		else:t.check_layout()
		press(KEY_ENTER,true)
		t.verify(desk.stage=="solution" and desk.result=="hit","correct input "+row.id)
		if n==1:await t.shot(kind+"-solution")
		else:t.check_layout()
		t.ck("formats")
		await get_tree().process_frame
	for kind in desk.KINDS:t.verify(counts[kind]==5,"five tasks "+kind)
	t.verify(g.s.studio.history.size()==35,"first submission only")
	t.ck("mixed_math")
	t.ck("show_math")
	t.verify(g.s.studio.history.back().result=="shown","no score for model")
	t.ck("formats")
	t.ck("format_pick")
	t.ck("problem0")
	var wrong=desk.orders[0].find((int(desk.row.key[0])+1)%5)
	press(desk.HOTKEYS[wrong])
	t.ck("submit_math")
	t.verify(desk.result=="miss","distractor rejected")
	t.ck("formats")
	t.ck("back")
	t.verify(hub.active==null,"return to studio")

func everyday():
	t.ck("mixed")
	var check=hub.check
	await t.shot("mixed")
	var prior=[]
	for n in 2:
		t.ck("mixed_start")
		t.verify(check.form==n and check.current.pos==0 and check.stage=="answer","alternating forms")
		for i in 7:
			var r=check.current.rows[i]
			for q in prior:t.verify(r.skill!=q.skill or r.key!=q.key,"fresh numbers")
			if i==0:
				t.put(0,"1,")
				press(KEY_ENTER)
				t.verify(check.current.pos==0,"reject partial number")
				press(KEY_ESCAPE)
				var before=check.current.elapsed
				hub.tick(600.)
				t.verify(check.stage=="paused" and check.current.elapsed==before,"no paused time")
				t.ck("mixed_resume")
			if i==1 and n==0:await t.shot("everyday")
			else:t.check_layout()
			hub.tick(6.+float(i))
			if i==3:t.ck("mixed_skip")
			else:
				t.put(0,str(int(r.key)+int(i==4)))
				hub.tick(2.)
				t.verify(check.current.pos==i,"no early submission")
				press(KEY_ENTER)
		var data=check.profile.history.back()
		t.verify(data.hits==5 and is_equal_approx(data.median,10.) and check.stage=="results","only correct first answers count for median")
		prior=data.rows
		if n==0:await t.shot("mix-answers")
		for i in 7:
			t.ck("mixed_row"+str(i))
			if prior[i].skill==7 and n==1:await t.shot("mix-sign")
			else:t.check_layout()
			t.ck("mixed_results")
		t.ck("back")
	await t.shot("mix-history")
	t.ck("back")

func partial():
	g.go("drills")
	t.ck("mixed")
	t.ck("mixed_start")
	t.ck("mixed_skip")
	t.put(0,"-3")
	press(KEY_ESCAPE)
	t.ck("mixed_later")
	t.ck("back")
	t.ck("back")
	t.verify(g.screen=="today" and not g.s.mixed.current.is_empty(),"return to Today")
	await get_tree().process_frame

func metrics():
	t.ck("back")
	t.verify(g.screen=="today" and hub.pending().is_empty(),"none due immediately")
	t.ck("evidence")
	t.ck("metric1")
	await t.shot("log")
	t.ck("history0")
	t.verify(g.screen=="drills" and hub.writing.stage=="choose","saved pair link")
	t.ck("back")
	t.ck("back")
	t.ck("back")
	g.stamp+=1
	g.go("today")
	t.verify(hub.pending().size()==35,"math due tomorrow")
	t.ck("today0")
	t.verify(g.screen=="drills" and hub.active==hub.math and hub.math.stage=="answer","launch direct review")
	var first=hub.math.row.id
	hub.record(first,"hit","de",61.,{"work":true,"bridge":true})
	t.verify(not g.s.studio.history.back().later,"bridge does not count as a delayed second independent success")
	g.stamp-=1

func speaking():
	press(KEY_E)
	var oral=hub.oral
	t.verify(hub.active==oral and oral.english and oral.bank.size()==10,"10 English briefs")
	await t.shot("topics")
	t.ck("draw_topics")
	t.verify(oral.drawn.size()==2 and oral.drawn[0].id!=oral.drawn[1].id,"two distinct topics")
	await t.shot("draw")
	t.ck("draw0")
	hub.tick(1751)
	press(KEY_P)
	hub.tick(99)
	t.verify(oral.paused and oral.phase_time==1751,"P freezes preparation")
	press(KEY_ESCAPE)
	t.verify(not oral.paused and oral.clock.text=="0:49","resume preparation")
	hub.pause()
	t.ck("oral_leave")
	t.verify(oral.stage=="select","leave on blur")
	for i in 10:
		t.ck("topic"+str(i))
		var r=oral.row
		t.verify(r==hub.speeches[i] and r.article.split(" ").size()>=100 and r.values.size()==3 and r.questions.size()==3,r.id)
		t.verify(oral.clock.text=="30:00","preparation clock")
		hub.tick(357.)
		t.ck("oral_next")
		hub.tick(237.)
		t.verify(oral.clock.text=="0:03" and oral.stage=="speak","english clock")
		if i==0:await t.shot("english")
		else:t.check_layout()
		t.ck("oral_next")
		for n in 3:
			t.verify(oral.stage=="discuss" and oral.follow==n,"English round")
			hub.tick(22.)
			if n==0 and i==7:await t.shot("followup")
			else:t.check_layout()
			t.ck("oral_next")
		t.verify(oral.stage=="review" and g.hooks.oral_save.disabled,"choose a practice goal")
		t.ck("oral_partner")
		t.ck("oral_focus2")
		if i==0:
			await t.shot("oral-review")
			for target in [180,120]:
				t.ck("oral_repeat")
				t.verify(oral.limit()==target and oral.stage=="speak" and oral.total==0,"fluency repeat")
				hub.tick(target+1)
				t.verify(oral.clock.text=="+0:01","no forced cutoff")
				for k in 4:t.ck("oral_next")
				t.ck("oral_focus2")
		t.ck("oral_save")
		var last=g.s.studio.history.back()
		t.verify(last.id==r.id and last.focus==2 and last.partner and last.talk_s==(121 if i==0 else 237) and not last.later,"log reflection only")
		await get_tree().process_frame
	t.ck("back")

func business():
	press(KEY_R)
	var oral=hub.oral
	t.verify(hub.active==oral and not oral.english and oral.bank.size()==45,"45 cases")
	await t.shot("chapters")
	for n in 9:
		t.ck("chapter"+str(n))
		for i in 5:
			t.ck("case"+str(i))
			t.verify(int(oral.row.chapter)==n and oral.stage=="prepare","correct chapter")
			t.ck("oral_next")
			t.verify(oral.clock.text=="2:00","business clock")
			hub.tick(104.)
			if i==0 and n==3:await t.shot("business")
			else:t.check_layout()
			t.ck("oral_next")
			t.verify(oral.stage=="discuss" and oral.questions==[oral.row.change],"case changes after talk")
			if i==3 and n==2:await t.shot("business-change")
			else:t.check_layout()
			hub.tick(32.)
			t.ck("oral_next")
			t.verify(oral.stage=="review" and g.hooks.oral_save.disabled,"business review")
			if oral.row.has("link"):t.verify(g.hooks.has("case_source") and oral.row.link.begins_with("https://"),"primary reference")
			if i==1 and n==4:await t.shot("business-review")
			else:t.check_layout()
			t.ck("oral_focus0")
			t.ck("oral_save")
			var last=g.s.studio.history.back()
			t.verify(last.id==hub.cases[n*5+i].id and not last.partner and last.talk_s==104 and last.result=="talk" and not last.later,"case record")
			await get_tree().process_frame
	t.ck("mix_cases")
	t.verify(oral.stage=="prepare","case mix")
	t.ck("back")
	t.ck("oral_leave")
	t.ck("back")
	t.verify(hub.active==null and g.s.studio.items.size()==90,"all math and oral tasks")

func writing():
	press(KEY_W)
	var w=hub.writing
	t.verify(hub.active==w and hub.packages.size()==4,"four original packages")
	t.verify(w.count_words("   Überzüge   mit   E-Mail\n3,  ...  2026!")==5,"German words and punctuation")
	t.verify(w.groups([[0,4,4,4],[4,4,4,4]])==[false,true,2],"weak content kept separate")
	t.verify(w.groups([[1,1,1,1],[1,1,0,1]])==[true,true,1],"language compensation is manual")
	t.verify(w.groups([[1,1,0,4],[1,1,0,1]])==[true,true,0],"both language marks weak")
	await t.shot("writing")
	t.ck("packet0")
	t.ck("writing_private")
	t.put(1,"Nur eine Probe.")
	t.ck("writing_pause")
	t.ck("writing_keep")
	t.ck("writing_leave")
	t.ck("packet0")
	t.ck("writing_remove")
	t.ck("writing_cancel")
	t.ck("writing_remove")
	t.ck("writing_delete")
	t.verify(g.s.essays.is_empty(),"confirmed removal")
	var genres=[]
	for n in 4:
		var tasks=hub.packages[n].tasks
		t.ck("packet"+str(n))
		if n==0:await t.shot("save-choice")
		t.ck("writing_private")
		t.verify(w.stage=="write" and w.index==0 and not w.storing and w.clock.text.begins_with("300:00"),"private draft")
		hub.tick(518)
		t.ck("writing_check")
		t.verify(w.stage=="write","no blank pair")
		for i in 2:
			var item=tasks[i]
			if item.genre not in genres:genres.append(item.genre)
			t.verify(w.index==i and w.source.text.contains(item.instructions) and not w.source.editable,"brief and editor")
			t.check_layout()
			press(KEY_F6)
			t.verify(w.source_open and w.source.text.contains(item.body),"F6 source")
			var short_text="Eins noch.\n\nIn der Kurzgeschichte fällt auf, wie oft die Figuren auf eine Antwort warten. Die Uhr, die seit Jahren stillsteht, liegt am Ende auf dem leeren Stuhl."
			if n==3 and i==0:
				t.put(1,short_text)
				await t.shot("read-write")
			var answer=(short_text+"\n\n"+"Beispiel ".repeat(int(item.words)-w.count_words(short_text))).strip_edges()
			t.put(1,answer)
			t.verify(w.count_words(w.texts[i])==int(item.words),"full assigned length")
			if i==0:
				press(KEY_F4)
				t.verify(not w.source_open and w.texts[0]==answer,"F4 retains text")
		press(KEY_F4)
		t.verify(w.index==0 and w.draft.text==w.texts[0] and w.counter.text.contains("900"),"pair count")
		t.verify(g.s.essays.is_empty(),"no automatic draft")
		if n==3:
			press(KEY_S,true)
			t.verify(w.storing and g.s.essays.size()==1,"Ctrl+S opts in")
		hub.pause()
		hub.tick(220.)
		t.verify(w.paused and w.elapsed==518,"pause authoring")
		t.ck("writing_resume")
		hub.tick(17492.)
		t.verify(w.clock.text.begins_with("+0:10"),"allows revision past target")
		t.ck("writing_check")
		for i in 2:
			t.verify(w.stage=="review" and w.index==i,"review text separately")
			for j in 4:t.ck("rate%d_%d"%[j,(2+i+j)%5])
			t.check_layout()
			if i==0:t.ck("finish_pair")
		t.ck("writing_partner")
		if n==0:
			t.ck("writing_ai")
			t.verify(g.screen=="feedback" and g.mentor.lang=="de" and g.mentor.draft==w.texts[w.index],"only selected German text")
			t.ck("back")
			t.verify(g.screen=="drills" and w.stage=="review","return to German rubric")
			t.ck("edit_pair")
			t.put(1,"Neue Version")
			t.verify(not w.all_marked() and w.scores[0][0]==2 and not w.partner,"revised text requires fresh review")
			t.ck("writing_check")
			for i in 4:t.ck("rate%d_2"%i)
			t.ck("writing_partner")
			await t.shot("pair-review")
		t.verify(w.all_marked(),"complete rubric")
		t.ck("finish_pair")
		var last=g.s.studio.history.back()
		t.verify(last.id==hub.packages[n].id and last.partner and last.result=="written" and not JSON.stringify(last).contains("Beispiel"),"writing meta only")
		await get_tree().process_frame
	t.verify(genres.size()==7,"all genres")
	t.ck("back")
