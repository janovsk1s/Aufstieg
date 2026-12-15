extends SceneTree

const Pace=preload("res://arcade/pace.gd")
const Flight=preload("res://arcade/rechnen.gd")
const Relay=preload("res://arcade/relay.gd")
var s={}
var day="2026-12-13"
var stamp=20800
var checks=0
var issues=0

func save_game():pass
func delay_save():pass

func check(ok,note):
	checks+=1
	if not ok:
		if issues<15:print("FEHLER   ",note)
		issues+=1

func _initialize():
	policy()
	for mode in [1,Flight.RUSH]:
		endless(mode)
		fixed(mode)
	legacy()
	relay()
	print("PACE   ",checks," checks, ",issues," failures")
	quit(int(issues>0))

func policy():
	check(Pace.ready([.75,.75,.75,.75,.75,.75,.75,.75,.75,.75]),"inclusive median threshold")
	check(not Pace.ready([.3,.3,.3,.3,.7,.9,.9,.9,.9,.9]),"even median is the mean of the middle two")
	check(Pace.ready([.2,-1.,.2,.2,.2,.7,.8,.8,.8,.8]),"median excludes incorrect times")
	check(not Pace.ready([.1,.1,.1,.1,.1,.1,-1.,.1,.1,.1]),"last four must be clean")
	check(not Pace.ready([.1,-1.,.1,-1.,.1,.1,.1,.1,.1,.1]),"8/10 cannot raise pressure")
	var profile={}
	for i in 50:
		Pace.record(profile,"times",true,.1,3.,false,false)
		Pace.record(profile,"times",true,0.,3.,false,true)
	check(profile.is_empty(),"repairs and zero-time samples can't raise pressure")
	for i in 80:
		Pace.record(profile,"times",true,1.,2.,false,true)
		check(Pace.level(profile,"times")==mini(int((i+1)/10),Pace.HARDEST),"one change per fresh block")
	check(Pace.level(profile,"division")==0,"multiplication doesn't speed up division")
	Pace.record(profile,"division",false,.2,2.,false,true)
	check(Pace.level(profile,"times")==-1 and Pace.level(profile,"division")==-1,"a mixed next question gets relief")
	Pace.record(profile,"times",false,2.,2.,true,true)
	check(Pace.level(profile,"times")==-3,"timeout buys two more steps")
	for i in 30:Pace.record(profile,"times",false,.2,2.,false,true)
	check(Pace.level(profile,"times")==Pace.EASIEST and profile.ops.times.trials.size()==10,"bounded relief and evidence")
	var slow={}
	for i in 30:Pace.record(slow,"plus",true,3.8,4.,false,true)
	check(Pace.level(slow,"plus")==0,"slow accuracy needs breathing room")

func flight(mode):
	s={}
	var game=Flight.new()
	game.setup(self)
	game.rng.seed=4017
	var c=game.profile.config
	c.track=3 # both variants use a single percentage operation at this level
	c.warm=false
	Flight.set_mode(c,mode)
	return game

func respond(game,correct=true,timeout=false):
	var r=game.race
	r.age=r.limit if timeout else .4*r.limit
	r.draft=str(int(r.q.value)+int(not correct))
	check(game.check(timeout),"flight submission")
	game.advance()

func endless(mode):
	var game=flight(mode)
	game.start(false,true)
	game.start_clock()
	var r=game.race
	var base=r.limit
	for i in 9:
		respond(game)
		check(r.step==0 and r.limit==base,"no acceleration on a short streak")
	r.age=.6
	r.draft=str(r.q.value)
	var before=game.before_hit()
	game.check(false,false,true)
	game.advance(true)
	check(r.series.n==10 and r.step==1 and r.limit<base,"first eligible promotion on the next ring")
	game.extend_entry(before,.03)
	check(r.series.n==9 and r.step==0 and r.pace.overall.trials.size()==9,"prefix rollback also reverses promotion")
	respond(game)
	check(r.step==1 and r.series.n==10,"corrected burst counted exactly once")
	respond(game,false)
	check(r.step==0 and r.limit==base and not r.first,"immediate relief after a miss")
	respond(game)
	check(r.series.first_n==11 and r.series.first_correct==10,"corrected ring excluded from first-try count")
	respond(game,false,true)
	check(r.step==-2 and r.limit>base,"extra relief after timeout")
	var saved=r.limit
	s=JSON.parse_string(JSON.stringify(s))
	game.setup(self)
	check(game.race.limit==saved and not game.race.first,"saved current clock and retry")
	respond(game)
	check(game.close_series() and game.profile.last_series.first_n==12,"series keeps independent attempts")
	game.start()
	check(game.race.limit==saved,"mode-specific pace carries to the next flight")
	game.discard()
	game.profile.config.level=1
	game.start()
	check(game.race.step==0,"difficulty isolates evidence")
	game.discard()
	game.profile.config.level=0
	Flight.set_mode(game.profile.config,1 if mode==Flight.RUSH else Flight.RUSH)
	game.start()
	check(game.race.step==0,"Race and Rush isolate evidence")

func fixed(mode):
	var game=flight(mode)
	var c=game.profile.config
	var adaptive=Flight.record_key(c)
	c.adaptive=false
	game.start()
	game.start_clock()
	var base=game.race.limit
	for i in 10:
		check(game.race.limit==base,"fixed challenge doesn't adapt")
		respond(game,i!=5)
	check(game.profile.pace.is_empty() and not game.profile.best.has(adaptive),"fixed attempts stay separate")
	check(game.practice(),"optional error practice")
	respond(game)
	check(game.profile.pace.is_empty(),"untimed corrections cannot raise the clock")
	c.adaptive=true
	c.warm=true
	Flight.set_mode(c,1)
	game.start()
	for i in 2:respond(game)
	check(game.race.phase=="count" and game.race.pace.is_empty(),"warm-ups cannot raise pressure")

func legacy():
	var game=flight(1)
	game.start()
	game.start_clock()
	var r=game.race
	for key in ["adaptive","pace","step","first"]:r.erase(key)
	game.profile.config.erase("adaptive")
	game.profile.erase("pace")
	r.limit=5.8
	r.draft="-"
	s=JSON.parse_string(JSON.stringify(s))
	game.setup(self)
	check(game.race.draft=="-" and game.race.limit==5.8,"legacy in-flight question preserved")
	for i in 10:respond(game)
	check(game.profile.last.correct==10 and game.profile.config.adaptive,"finish a pre-update flight and enable auto for new ones")

func type_answer(engine):
	engine.tick(.6)
	for ch in str(int(engine.run.q.value)):engine.type_key(ch)

func relay():
	var game=Relay.new()
	var data={}
	game.setup(data)
	game.rng.seed=281
	game.start(1)
	var base=game.capacity()
	for i in 9:
		type_answer(game)
		check(game.capacity()==base and game.refill_step()==0,"stage changes cannot shorten an unproven clock")
	type_answer(game)
	check(game.capacity()<base and game.refill_step()==0,"sustained chain earns a smaller reserve, operation still protected")
	game.type_key("5")
	check(game.run.hits==9 and game.capacity()==base and game.run.first_n==9,"relay prefix rollback")
	game.type_key("⌫")
	check(game.run.hits==10 and game.capacity()<base,"backspace accepts correct value immediately")
	game.tick(game.run.time+.1)
	check(game.capacity()>base,"timeout immediately eases reserve")
	data=JSON.parse_string(JSON.stringify(data))
	game.setup(data)
	game.continue_after_miss()
	check(game.run.retry and game.run.time==game.capacity(),"retry gets the full, saved reserve")
	type_answer(game)
	game.finish()
	var last=game.profile.last
	check(last.first_n==11 and last.first_correct==10 and last.attempts==12,"replacement link isn't independent")
	game.profile.adaptive=false
	check(game.best(1).is_empty(),"separate fixed leaderboard")
	game.start(1)
	for i in 20:
		type_answer(game)
		check(game.capacity()==base and game.refill_step()==0,"relay fixed timing")
	game.finish()
	game.profile.adaptive=true
	game.start(1)
	check(game.capacity()>base,"fixed challenge left learning reserve intact")
	game.finish()
