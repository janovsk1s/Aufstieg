extends SceneTree

const Game=preload("res://aurora/expedition.gd")
const Flight=preload("res://aurora/flight.gd")
const Trails=preload("res://aurora/trails.gd")
var checks=0
var failed=0
var idle_wins=0
var records=0
var manual_ok=0
var hard_idle=0

func check(ok,label):
	checks+=1
	if not ok:
		if failed<30:printerr("FAIL  ",label)
		failed+=1

func _init():
	call_deferred("run_all")

func workshop():
	var state={"aurora":{"wake":"de","stars":11},"studio":{"history":[]},"lv":{"items":{}},"grammar":{"items":{}}}
	var bank={"a":{"kind":"open"},"b":{"chart":"x"},"c":{"chapter":0},"d":{"tasks":[]}}
	var items=state.studio.history
	items.append({"id":"b","result":"talk","talk_s":89})
	items.append({"id":"c","result":"talk","prep_s":181})
	items.append({"id":"a","result":"miss","work":true})
	items.append({"id":"a","result":"hit","work":false})
	items.append({"id":"d","result":"written","words":[280,0]})
	check(Trails.populate(state,bank)==[] and state.aurora.wake=="","no selection without awards")
	for i in 4:
		state.lv.items[str(i)]={"n":1}
		state.grammar.items[str(i)]={"n":1,"attempted":i<3}
	check(Trails.populate(state,bank)==["lv"],"four attempts, skips never count")
	state.grammar.items["3"].attempted=true
	items.append({"id":"b","result":"talk","talk_s":90})
	items.append({"id":"c","result":"talk","talk_s":121})
	items.append({"id":"a","result":"hit","work":true})
	check(Trails.populate(state,bank)==["en","bw","ma","de"],"four further trails")
	check(Trails.qualifies({"id":"d","result":"written","words":[271,600]},bank)=="de","writing also recognised")
	state.aurora.wake="de"
	items.clear()
	check(Trails.populate(state,bank)==[] and state.aurora.wake=="de" and state.aurora.trails.size()==5,"permanent and idempotent")
	check(state.aurora.stars==11,"no impact on flight records")

func run_all():
	workshop()
	for i in 50:
		for level in 5:
			for risk in 2:
				var seed_number=5661+7391*i+138*level+risk*149
				var f=Flight.new()
				var idle=Flight.new()
				var pilot=Flight.new()
				f.create(seed_number,level,risk,false,true)
				idle.create(seed_number,level,risk,true,false)
				pilot.create(seed_number,level,risk,false,false)
				check(f.orbs==idle.orbs and f.gusts==idle.gusts,"reproducible route")
				check(f.goal==Flight.quota(level,risk),"goal")
				for j in f.orbs.size():
					var orb=f.orbs[j]
					check(absf(orb.x)<=12.41 and (not j or absf(orb.x-f.orbs[j-1].x)<9.),"reachable "+str(level))
					for gust in f.gusts:
						if absf(orb.at-gust.at)<5:check(absf(orb.x-gust.x)>4.4,"no forced hit")
				f.stopped=true
				f.update(.1,1.,true)
				check(f.distance==0,"pause")
				f.stopped=false
				while not f.done:
					f.update(.042,0.,i%2==0)
				check(f.success() and f.hits==0,"guide survives, including with boost")
				check(f.result().stars==1,"guidance, repaired, station point only")
				while not idle.done:idle.update(.08,0.,false)
				idle_wins+=int(idle.success())
				hard_idle+=int(idle.success() and risk and level>1)
				while not pilot.done:
					var direction=0.
					if pilot.next<pilot.orbs.size():
						var d=pilot.orbs[pilot.next].x-pilot.x-.05*pilot.velocity
						if absf(d)>.66:direction=signf(d)
					pilot.update(1./30.,direction,false)
				manual_ok+=int(pilot.success())
				records+=1
				check(pilot.success(),"digital controls can clear route")
	check(hard_idle<10,"hard flights need steering")
	print("FLIGHT  ",records," routes    manual ",manual_ok,"    idle ",idle_wins,"    idle late storms ",hard_idle)
	for f in 7:
		var s={}
		var g=Game.new()
		g.setup(s,bool(f%2),124854+f)
		g.info.focus=f%6
		for i in 3:
			check(g.start(),"new campaign")
			check(not g.start(),"no free draws")
			if g.info.focus==0:
				for topic in Game.SUBJECTS:check(g.run.subjects.count(topic)==1,"one of each subject")
			else:check(g.run.subjects.count(Game.SUBJECTS[int(g.info.focus)-1])==5,"subject lock")
			var seen=[]
			for j in 5:
				check(g.run.offers[0].id!=g.run.offers[1].id,"two offers")
				check(g.choose((i+j)%2),"route")
				check(not g.choose((i+j)%2),"route locked")
				var m=g.card()
				check(m.id not in seen,"different families within run")
				seen.append(m.id)
				var first_id=m.id
				check(not g.submit(""),"no blanks")
				if j==0:
					if m.kind=="tiles":
						for part in [3,0,1,2]:g.add_tile(m.order.find(part))
					check(not g.submit("?") and g.run.status=="repair","repair")
					g.fix()
				elif j==1:g.hint()
				if m.kind=="tiles":
					check(g.add_tile(0) and not g.add_tile(0),"no double tile")
					g.backspace()
					for part in 4:check(g.add_tile(m.order.find(part)),"assemble")
				check(g.submit(m.answers[0]),"key")
				check(g.run.clean==(j>=2),"first try only")
				check(not g.submit(m.answers[0]),"no double credit")
				var flight=g.launch()
				var stored=JSON.parse_string(JSON.stringify(s))
				g.setup(stored,not g.en,11473+j)
				s=stored
				check(g.run.status=="ready" and g.card().id==first_id,"restore locked form")
				var re=g.launch(j==2)
				check(re.orbs==flight.orbs and re.gusts==flight.gusts,"no re-rolling on save")
				re.done=true
				check(not g.land(re,"2026-12-13") and g.run.status=="failed","flight failure")
				var retry=g.launch(j==2)
				check(retry.orbs==flight.orbs and not g.land(retry,"2026-12-13"),"no premature scoring")
				retry.done=true
				retry.count=retry.orbs.size()
				check(g.land(retry,"2026-12-13"),"complete")
				var stars=g.info.stars
				check(not g.land(retry,"2026-12-13") and stars==g.info.stars,"one reward")
				check(g.advance()==(j==4),"advance one stage")
			check(g.last.results.size()==5 and g.last.assist and g.info.wins==i+1,"won series")
			check(g.info.best.size()==1 and g.category(g.last).begins_with("guide-"),"separate ranks")
			check(g.info.history.size()==i+1 and g.info.history.back().first==3,"accurate first attempts")
		check(s.keys()==["aurora"],"earned no unrelated credit")
	print("AURORA    ",checks," assertions    ",failed," failed")
	quit(1 if failed>0 else 0)
