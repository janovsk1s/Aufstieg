extends SceneTree

const Rule=preload("res://learning/mock_evidence.gd")
const TODAY="2026-12-14"
var n=0
var failures=0

func check(result,message):
	n+=1
	if not result:
		print("FAIL ",message)
		failures+=1

func valid(key):
	return {"key":key,"done":true,"title":"2026-05","valid":true,"day":"2026-11-02",
		"fair":true,"time_ok":true,"grade":1,"passed":true,"score":"20,0",
		"flags":[true,true,true],"durations":Rule.LIMITS[key].duplicate(),"rubric":[[1,2,1,1],[2,2,1,1]]}

func _initialize():
	for key in Rule.LIMITS:
		var r=valid(key)
		if key=="B":
			check(not Rule.eligible(r,TODAY),"unreviewed legacy project stays in practice")
			r.merge({"weak":"Quelle","action":"Seite prüfen","evidence":"Fundort","reader_checked":true,
				"project_review":[[2,1],[9,1],[17,1]]})
		var loaded=JSON.parse_string(JSON.stringify(r))
		check(Rule.eligible(loaded,TODAY),key+" round trip")
		for flag in ["valid","fair","time_ok","done"]:
			r[flag]=false
			check(not Rule.eligible(r,TODAY),"missing "+flag)
			r[flag]=true
		for i in r.durations.size():
			var backup=r.durations[i]
			for v in [Rule.MINIMUM[key][i]-1,backup+1,null,0.5]:
				r.durations[i]=v
				check(not Rule.eligible(r,TODAY),"invalid duration")
			r.durations[i]=backup
		r.passed=false
		check(not Rule.eligible(r,TODAY),"conflicting result")
	for v in ["","20e0","-0","21.4","42.5","200","1.05","1,5,0","20.50x","42..0","NaN"]:
		check(Rule.score(v)==-1.,"bad points "+v)
	for i in 85:
		var r=valid("M")
		r.score=str(.5*i).replace(".",",")
		r.passed=i>=40
		check(Rule.eligible(r,TODAY),"half-mark "+r.score)
	for t in ["2023-05","2024-04","2024-13","2026-12","rubbish"]:
		var r=valid("M")
		r.title=t
		check(not Rule.eligible(r,TODAY),"incompatible "+t)
	var d=valid("D")
	d.rubric[0][3]=0
	check(not Rule.eligible(d,TODAY),"compensation needs confirmation")
	d.compensation=true
	check(Rule.eligible(d,TODAY),"valid compensation")
	d.rubric[1][0]=0
	check(not Rule.eligible(d,TODAY),"content is separate")
	d.passed=false
	d.grade=0
	check(Rule.eligible(d,TODAY),"preserve negative results")
	print("Exam evidence ",n," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
