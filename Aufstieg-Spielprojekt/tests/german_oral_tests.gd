extends "res://tests/checks_layout_tests.gd"

const Briefs=preload("res://learning/german_oral.gd")
const Mock=preload("res://learning/mock_evidence.gd")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"oral.txt",FileAccess.WRITE)
	g.s.proof=[]
	g.s.exam={"draft":{"DM":{"title":"External packet"}}}
	for en in [false,true]:
		g.lang.select(g,en)
		test.verify(g.english==en,"actual interface language")
		for i in 4:
			g.go("drills")
			g.studio.choose("de")
			inspect("writing packages")
			test.ck("oral_sources")
			inspect("choose source")
			test.verify(g.edits.size()==0 and g.hall_running()=="","no preview or active timer")
			test.ck("oral_packet"+str(i))
			var rec=g.s.exam.DM
			var row=Briefs.items()[i]
			test.verify(rec.stimulus==row.id and rec.index==0 and g.edits.size()==1,"topic selected")
			test.verify(rec.chunks.size()==5 and rec.limit>rec.started and rec.limit-rec.started==1200,"time limits")
			test.verify(g.edits[0].text==row.body and not g.edits[0].editable,"fresh article in preparation")
			test.verify(g.s.exam.draft.DM.title=="External packet","external draft preserved")
			inspect("prepare "+row.id)
			g.s.exam.DM=JSON.parse_string(JSON.stringify(rec))
			g.hall_resume()
			rec=g.s.exam.DM
			test.verify(g.edits[0].text==row.body and rec.stimulus==row.id,"same source after resume")
			for phase in 5:
				if phase>0:test.verify(g.edits.is_empty(),"no source or script on presentation")
				if phase>=2:test.verify(rec.chunks[phase][2]==row.questions[phase-2],"defend own work")
				rec.limit-=([800,258,74,63,69][phase])
				inspect("live "+str(phase))
				g.hall_advance(false)
			test.verify(Mock.timed(rec),"simulated timings")
			inspect("oral review")
			rec.flags=[true,true,true]
			rec.grade=1
			rec.fair=true
			rec.weak="Textbezug"
			rec.action="Einen Beleg suchen"
			rec.evidence="Feedback"
			g.hall_commit(false)
			test.verify(not rec.valid and g.hall_results("DM").is_empty(),"internal always separate")
			test.verify(Briefs.uses(g,row.id)==1+int(en),"seen counter on repeat")
			await process_frame
	g.hall_prepare()
	test.ck("oral_sources")
	test.ck("external_dm")
	g.hall_begin(g.s.exam.draft.DM)
	var real=g.s.exam.DM
	test.verify(not real.has("stimulus") and g.edits.is_empty(),"external route")
	Briefs.choose(g)
	test.verify(g.s.exam.DM.title=="External packet" and not "oral_packet0" in g.hooks,"never replace a running mock")
	g.exam_id="DM"
	g.hall_resume()
	for phase in 5:
		real.limit-=[800,259,76,45,65][phase]
		g.hall_advance(false)
	real.flags=[true,true,true]
	real.grade=0
	real.fair=true
	real.weak="Wortwahl"
	real.action="Begriff erläutern"
	real.evidence="Kommentar"
	g.hall_commit(false)
	test.verify(g.hall_results("DM").size()==1,"external negative oral counts")
	print("German oral, ",test.nav_views," screens, problems ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)
