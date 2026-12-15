extends SceneTree
const Signals=preload("res://learning/signals.gd")
var model=Signals.new()
var now=1000000
var count=0
var errors=0

class LateFrameView:
	extends "res://learning/signal_view.gd"
	var pauses=0
	func intermission():pauses+=1

func stalled_view():
	var view=LateFrameView.new()
	view.g={"screen":"signals","focus_pending":false}
	view.task.start(0,8)
	view.task.state="presenting"
	view.task.since=Time.get_ticks_usec()-Signals.STALL_US-1
	view.presented(view.task.ticket)
	view.tick()
	return view

func expect(ok,note):
	count+=1
	if ok:return
	if errors<10:print("FEHLER ",note)
	errors+=1

func jump(us):
	while us>0:
		var step=mini(us,10000)
		now+=step
		model.advance(now)
		us-=step

func type(key,down=true,echo=false):
	model.input(key,down,echo,now)

func cue():
	model.advance(now)
	expect(model.state=="waiting","armed")
	jump(model.deck[model.index].delay*1000)
	expect(model.state=="presenting","waiting for drawn frame")
	model.presented(model.ticket,now+2000)
	now+=2000
	expect(model.state=="live","visible")

func _initialize():
	for seed_value in range(1,151):
		model.start(now,seed_value)
		for k in 2:
			var block=model.deck.slice(8+k*24,32+k*24)
			for key in 4:
				for delay in Signals.DELAYS:expect(block.count({"key":key,"delay":delay})==1,"balanced")
	model.start(now,8)
	type(2)
	jump(2300000)
	expect(model.state=="release","preheld")
	type(2,false)
	model.advance(now)
	type(2,true,true)
	expect(model.state=="waiting","no key echo")
	jump(240000)
	model.pause()
	expect(model.interrupted==1 and model.rows.is_empty(),"pause in foreperiod")
	model.ready(now)
	model.advance(now)
	jump(model.deck[0].delay*1000)
	var ticket=model.ticket
	model.pause()
	model.presented(ticket,now+1000)
	expect(model.state=="paused","obsolete drawn frame ignored")
	model.ready(now)
	cue()
	now+=200000
	model.advance(now)
	expect(model.state=="paused" and model.rows.is_empty(),"stall excluded")
	model.ready(now)
	for i in 56:
		if model.state=="break":model.ready(now)
		var key=model.deck[i].key
		if i==8:
			model.advance(now)
			jump(270000)
			type(key)
			expect(model.last.outcome=="early","pre-cue")
		else:
			cue()
			match i:
				9:
					jump(99999)
					type(key)
					expect(model.last.outcome=="fast","100 ms heuristic")
				10:
					jump(100000)
					type((key+1)%4)
					type(key)
					type((key+1)%4,false)
					expect(model.last.outcome=="wrong","first press only")
				11:
					jump(Signals.LIMIT_US)
					type(key)
					expect(model.last.outcome=="omitted","deadline inclusive")
				12:
					jump(100000)
					type(key)
					expect(model.last.outcome=="hit","valid lower boundary")
				_:
					jump(250000+i*1000)
					type(key)
					expect(model.last.outcome=="hit","hit")
		type(key,false)
		expect(model.state=="feedback" and model.rows.size()==maxi(0,i-7),"measured only")
		jump(420000)
		if i in [7,31]:expect(model.state=="break","block completed")
	var r=model.summary()
	expect(model.state=="done" and r.n==48 and r.hit==44 and r.invalid==3,"fixed window")
	expect(r.early==1 and r.fast==1 and r.wrong==1 and r.omitted==1,"disjoint outcomes")
	expect(r.ms==283.5 and r.q1==272.5 and r.q3==294.5,"quartiles")
	var round_trip=JSON.parse_string(JSON.stringify(r))
	expect(round_trip.ms==r.ms and round_trip.n==48,"persistence")
	model.rows.clear()
	r=model.summary()
	expect(r.ms==-1 and r.q1==-1 and r.q3==-1,"no correct responses")
	var stalled=stalled_view()
	var exited=stalled_view()
	exited.g.screen="home"
	var resumed=stalled_view()
	resumed.task.ready(Time.get_ticks_usec())
	resumed.task.pause()
	verify_pause.call_deferred(stalled,exited,resumed)

func verify_pause(stalled,exited,resumed):
	expect(stalled.task.state=="paused" and stalled.pauses==1,"render callback replaces a stalled cue")
	expect(stalled.task.interrupted==1 and stalled.task.rows.is_empty(),"stalled frame carries no score")
	expect(exited.pauses==0 and resumed.pauses==0,"stale UI callback after leaving or resuming")
	print("SIGNALS ",count," checks, ",errors," issues")
	quit(int(errors>0))
