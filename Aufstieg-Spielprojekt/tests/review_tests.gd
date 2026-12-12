extends SceneTree

const Flight=preload("res://arcade/rechnen.gd")
const Review=preload("res://learning/review.gd")
var s={}
var day="2026-12-12"
var stamp=20800
var issues=0
var checks=0

func save_game():pass

func check(ok,note):
	checks+=1
	if ok:return
	if issues<10:print("FEHLER ",note)
	issues+=1

func _initialize():
	for track in range(1,8):
		for level in 3:
			for variant in 2:
				for seed_value in 12:
					exercise(track,level,variant,seed_value)
	schedule()
	print("REVIEW ",checks," checks, ",issues," failures")
	quit(int(issues>0))

func exercise(track,level,variant,seed_value):
	s={}
	var e=Flight.new()
	e.setup(self)
	e.rng.seed=1234+seed_value
	var cfg=e.profile.config
	cfg.level=level
	cfg.track=0 if seed_value%2==0 else track
	e.start()
	e.race.q=e.make_problem(track,level,variant)
	var form=e.race.q.form
	respond(e,false)
	var q=e.race.q
	check(q.type==track and q.numbers[3]==variant and q.form!=form,"warm-up subtype")
	check(e.profile.skills.is_empty(),"warm-up separate")
	e.discard()
	cfg.track=0
	e.start(true,seed_value%2==0)
	e.start_clock()
	e.race.q=e.make_problem(track,level,variant)
	form=e.race.q.form
	respond(e,false)
	check(e.race.q.type!=track,"first spacer")
	respond(e,true)
	check(e.race.q.type!=track,"second spacer")
	# Simulate a disk round trip while the retry is pending.
	s=JSON.parse_string(JSON.stringify(s))
	e.setup(self)
	e.rng.seed=17+seed_value
	respond(e,true)
	q=e.race.q
	check(int(q.type)==track and q.numbers[3]==variant and q.form!=form,"fresh retry "+form)
	var family=e.profile.skills[Flight.skill_key(track,level)]
	if Flight.method_id(track,level,0)!=Flight.method_id(track,level,1):
		e.mark({"type":track,"variant":1-variant,"ok":true,"timeout":false,"limit":0.,"form":"other","seconds":1.})
		check(family.trouble,"sibling cannot clear a miss")
	e.discard()
	e.profile.config.track=track
	e.start(true)
	e.start_clock()
	check(e.race.q.numbers[3]==variant and e.race.q.form!=form,"unresolved across sessions")
	respond(e,true)
	check(not family.trouble and int(family.due)==stamp+1,"next day after correction")
	respond(e,true)
	check(int(family.due)==stamp+1,"same day no extension")

func respond(engine,ok):
	engine.race.draft=str(int(engine.race.q.value)+int(not ok))
	check(engine.check(),"submit")
	engine.advance()

func schedule():
	var record={}
	for n in 5:check(not Review.record(record,stamp,true),"independent first day")
	check(record.due==stamp+1 and record.step==0,"tomorrow")
	record=JSON.parse_string(JSON.stringify(record))
	check(Review.record(record,stamp+1,true) and record.due==stamp+4,"later recall")
	check(not Review.record(record,stamp+1,true) and record.due==stamp+4,"no second extension")
	check(not Review.record(record,stamp+2,true) and record.due==stamp+4,"no early extension")
	check(Review.record(record,stamp+4,true) and record.due==stamp+11,"next gap")
	check(not Review.record(record,stamp+5,false) and record.due==stamp+6,"help resets")
	check(not Review.record(record,stamp+6,true) and record.due==stamp+7,"first independent recovery")
	check(Review.record(record,stamp+7,true) and record.due==stamp+10,"recovery sticks")
	for i in 12:
		var due=record.due
		check(Review.record(record,due,true) and record.due-due<=30,"bounded interval")
	var legacy={"chain":8,"level":2,"due":stamp+9}
	Review.record(legacy,stamp,true)
	check(legacy.level==2 and legacy.chain==8 and legacy.due==stamp+1,"preserve practice difficulty")
