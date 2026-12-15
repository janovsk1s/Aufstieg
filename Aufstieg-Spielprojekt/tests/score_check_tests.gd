extends "res://tests/checks_layout_tests.gd"
const Cal=preload("res://learning/score_check.gd")
const Mock=preload("res://learning/mock_evidence.gd")

func fixture(k):
	var r={"key":k,"day":"2026-10-12","title":"2026-05","valid":true,"passed":true,"grade":1,"flags":[true,true,true],"durations":Mock.LIMITS[k].duplicate(),"done":true,"fair":true,"time_ok":true,"action":"write","weak":"unsure","evidence":"PRIVATE","recorded":"2026-10-12","reserve":g.H_RULE[k],"chunks":[],"safe":true,"result":"mit Reserve"}
	for index in r.durations.size():r.chunks.append(["test",r.durations[index],"sample"])
	if k=="M":
		r.score="42"
		r.math_marks=[]
		for group in Cal.Sheet.protocol(r.title):r.math_marks.append("1".repeat(group.split(" ").size()))
		r.result="42 / 42"
	if k=="D":r.rubric=[[2,2,2,2],[3,3,3,3]]
	if k=="B":
		r.project_review=[[3,1],[5,1],[17,1]]
		r.reader_checked=true
	return r

func rate(k,mismatch):
	if k=="M":
		test.put(0,"23,5" if mismatch else "24")
		test.put(1,"18")
	else:
		for i in 4:
			test.ck("compare%d_%d"%[i,0 if i==3 and mismatch else 1])
	test.ck("independent")
	test.ck("commit_compare")

func run_all():
	g=Game.new()
	root.add_child(g)
	await process_frame
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"calibration.txt",FileAccess.WRITE)
	g.day="2026-12-14"
	g.s.exam={}
	g.go("exam")
	for en in [false,true]:
		g.lang.select(g,en)
		for k in g.H_NAME:
			var r=fixture(k)
			var original=r.duplicate(true)
			g.s.proof=[r]
			g.hall_select(k)
			test.verify(g.counted_mock(r) and g.reserve_label(k).to_lower().begins_with("unvalid"),"no agreement assumed")
			inspect(k+" before")
			test.ck("compare")
			inspect(k+" empty")
			test.ck("commit_compare")
			test.verify(not r.has("score_checks"),"no empty evidence")
			test.ck("cancel_compare")
			test.verify(r==original,"unchanged after cancel")
			test.ck("compare")
			rate(k,true)
			test.verify(Cal.status([r],g.day)=="disagree","independent disagreement")
			inspect(k+" mismatch")
			g.hall_detail(r)
			inspect(k+" archive")
			test.ck("archive_compare")
			rate(k,false)
			test.verify(Cal.status([r],g.day)=="agree","independent second review")
			test.verify(r.score_checks.size()==2 and not r.score_checks[0].agree,"preserve conflict history")
			var copy=JSON.parse_string(JSON.stringify(r))
			test.verify(Cal.status([copy],g.day)=="agree" and Mock.eligible(copy,g.day),"roundtrip "+k)
			test.verify(Cal.status([copy,fixture(k)],g.day)=="missing","cannot skip first")
			copy.score_checks[1].agree=false
			test.verify(Cal.status([copy],g.day)=="invalid","reject edited agreement")
			copy.score_checks=r.score_checks.duplicate(true)
			copy.score_checks[1].independent=false
			test.verify(Cal.status([copy],g.day)=="disagree","self cannot overturn")
			copy.score_checks[1].day="2027-01-03"
			test.verify(Cal.status([copy],g.day)=="invalid","future comparison")
			var cleaned=r.duplicate(true)
			cleaned.erase("score_checks")
			test.verify(cleaned==original,"no changes to original marks")
			if k in g.H_ASK:
				g.s.exam[k]=fixture(k)
				g.s.exam[k].chunks[2 if k!="BP" else 1][2]=g.H_ASK[k][0][0]
				g.hall_grade()
				test.ck("oral_points")
				inspect("marking cues "+k)
				test.ck("close_points")
				g.s.exam.erase(k)
			await process_frame
	verify_scores()
	print("Hand checks, both languages, all seven components, failures ",test.fail)
	var status=int(test.fail>0)
	test.testfile.close()
	g.queue_free()
	test.queue_free()
	await process_frame
	quit(status)

func verify_scores():
	var ref={"v":1,"values":[24,18],"independent":true}
	var r=fixture("M")
	for invalid in [[25,17],[24.1,17.9],[23,19],[true,18],[0,-1],[0.25,4],["10",2],[NAN,0]]:
		ref.values=invalid
		test.verify(Cal.compare(r,ref).is_empty(),"invalid points")
	r.score="41"
	r.math_marks[0]="01111"
	ref.values=[24,17]
	test.verify(not Cal.compare(r,ref).agree,"same total but different parts")
	for date in ["2026-00-22","2026-12-xy","202612-012","2026-13-01","2026-12-32"]:
		test.verify(not Cal.valid_day({"day":"2025-01-01"},{"day":date},"2027-01-01"),"malformed date")
	for example in [
		[[[3,3,3,3],[3,3,3,3]],false,true],
		[[[1,1,1,1],[1,1,1,1]],false,true],
		[[[0,3,3,3],[4,4,4,4]],false,false],
		[[[4,4,4,4],[1,0,3,3]],false,false],
		[[[3,3,0,2],[4,4,3,0]],true,false],
		[[[3,3,0,2],[4,4,3,3]],false,false],
		[[[3,3,0,2],[4,4,3,3]],true,true],
		[[[0,0,0,0],[0,0,0,0]],false,false]]:
		var rec={"grade":1,"key":"D","rubric":example[0],"compensation":example[1]}
		test.verify(Cal.German.consistent(rec)==example[2] and (0 not in Cal.criteria(rec))==example[2],"German rule replay")
	var ext={"v":1,"independent":true,"values":[9,10,9,10],"decision":true}
	test.verify(Cal.compare(fixture("E"),ext).is_empty(),"outside scale")
	var grade_cutoffs=[0,19.5,20,24.5,25,30.5,31,36.5,37,42]
	for i in 10:test.verify(Cal.maths_grade(grade_cutoffs[i])==5-i/2,"threshold")
	var scheme=JSON.parse_string(FileAccess.get_file_as_string("res://tests/calibration_vectors.json"))
	for v in scheme:
		var result=Cal.Sheet.inspect(v.term,v.marks)
		test.verify(result.has("points") and result.points==v.points and result.a==v.a and result.p==v.p and Cal.maths_grade(result.points)==v.grade,v.term+" "+v.scenario)
