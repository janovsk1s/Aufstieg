extends "res://tests/checks_layout_tests.gd"

const Baseline=preload("res://learning/baseline.gd")
const Mock=preload("res://learning/mock_evidence.gd")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"baseline.txt",FileAccess.WRITE)
	g.answer_log.setup(g.dir+"baseline-")
	g.day="2026-12-15"
	var catalog=Baseline.catalog()
	test.verify(catalog.size()==55,"seven guidance documents and both papers and keys for eight terms")
	var files=0
	for key in catalog:
		var item=catalog[key]
		test.verify(item.sha.length()==64 and item.url.begins_with("https://"),"source "+key)
		if Baseline.available(key):
			test.verify(FileAccess.get_sha256(Baseline.local_path(key))==item.sha,"local hash "+key)
			files+=1
	for en in [false,true]:
		g.lang.select(g,en)
		g.s.proof=[]
		g.s.exam={}
		g.go("exam")
		g.hall_select("M")
		test.ck("baseline")
		inspect("baseline")
		test.verify(Baseline.first_term(g,"M")=="2025-05","reserve paper")
		for c in Baseline.ORDER:
			test.ck("slot"+c)
			inspect("slot "+c)
			if c in ["M","D"]:
				for i in 8:
					test.ck("next_book")
					inspect("paper "+c+" "+str(i))
					test.verify(not g.hooks.has("answer_A") and not g.hooks.has("answer_D"),"no answer preview")
			if c=="B":
				test.verify(not g.hooks.has("slot_prepare"),"preflight only")
				test.ck("review_project")
				inspect("project")
				test.ck("project_back")
			await process_frame
		test.verify(not g.s.proof and not g.s.exam,"looking has no cost")
		test.ck("slotM")
		test.ck("slot_prepare")
		test.verify(g.s.exam.draft.M.title=="2025-05","prefilled")
		g.s.exam.draft.M.title="2024-09"
		Baseline.prepare(g,"M","2025-05")
		test.verify(g.s.exam.draft.M.title=="2024-09","protect drafts")
		test.ck("begin")
		test.verify(not g.hooks.has("answer_A"),"no answer during mock")
		g.hall_commit(true)
		test.verify(Baseline.used(g,"M","2024-09"),"aborted counts as seen")
		for c in Baseline.ORDER:
			g.hall_select(c)
			g.hall_prepare()
			var title="2025-05" if c in ["M","D"] else "fresh "+c
			g.hall_begin({"title":title})
			var r=g.s.exam[c]
			test.verify(r.chunks.size()==Mock.LIMITS[c].size(),"phases "+c)
			for i in r.chunks.size():
				test.verify(r.chunks[i][1]==Mock.LIMITS[c][i],"timer "+c)
				r.limit=Time.get_unix_time_from_system()
				g.hall_advance(true)
				if not r.done:test.verify(absf(r.limit-Time.get_unix_time_from_system()-Mock.LIMITS[c][i+1])<2,"one deadline boundary")
			test.verify(r.durations==Mock.LIMITS[c] and r.done,"full "+c)
			if c in ["M","D"]:
				test.verify(g.hooks.has("answer_"+("A" if c=="M" else "D")),"access after timer")
				if c=="D":r.rubric=[[1,1,1,1],[1,1,1,1]]
				else:r.score="20"
			r.weak="trial"
			r.evidence="paper"
			r.action="test"
			r.flags=[true,true,true]
			r.grade=1
			r.fair=c not in ["E","BM","B","BP"]
			g.hall_commit(false)
			test.verify(g.hall_results(c).size()==int(r.fair),"missing partner or project excluded "+c)
			await process_frame
		test.verify(Baseline.first_term(g,"M")=="2025-09","advance to next unseen book")
		test.ck("baseline")
		inspect("progress")
	print("Baseline in both locales, ",files," local files, ",test.nav_views," layouts, problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
