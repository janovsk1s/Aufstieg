extends RefCounted

## Career and mission selection. Everything here belongs to the flight
## campaign. Arcade rewards and practice cannot edit any assessment.
const Search=preload("res://aurora/search.gd")
const Numbers=preload("res://aurora/numbers.gd")
const Comms=preload("res://aurora/comms.gd")
const Check=preload("res://learning/retention.gd")
const Flight=preload("res://aurora/flight.gd")
const Returns=preload("res://aurora/returns.gd")
const SUBJECTS=["ma","de","en","bw","lv"]
const NAMES=[["Hafen","Harbour"],["Seilbahn","Cable car"],["Talstation der Klinik","Clinic station"],["Berghütte","Mountain lodge"],["Sternwarte","Observatory"]]
const LENGTH=5
const MAX_HISTORY=24
var rng=RandomNumberGenerator.new()
var calls=[]
var info={}
var run={}
var last={}
var en=false

func setup(profile,english,seed_value=0):
	if not profile.has("aurora"):profile.aurora={}
	info=profile.aurora
	if not info.get("history") is Array:info.history=[]
	if not info.get("recent") is Array:info.recent=[]
	for k in ["active","best","skills","stations"]:
		if not info.get(k) is Dictionary:info[k]={}
	for k in ["focus","flights","wins","stars","series","guided","paint"]:
		if not info.has(k):info[k]=false if k=="guided" else 0
	if not seed_value:rng.randomize()
	else:rng.seed=seed_value
	if calls.is_empty():calls=Comms.all()
	run=info.active
	en=english
	if run:
		for k in ["leg","focus","score","stars","seed","retries","choice"]:run[k]=int(run[k])
		for item in run.offers:
			item.order=item.order.map(func(n):return int(n))
		if run.status=="air":run.status="ready"

func route():
	return "" if not run else run.subjects[run.leg]

func card():
	return run.offers[run.choice] if run and run.choice>=0 else {}

func start():
	if run:return false
	var focus=clampi(int(info.focus),0,Search.CHANNEL)
	var queue=Check.shuffled(SUBJECTS,rng)
	if focus==Search.CHANNEL:queue.fill(Search.NAME)
	elif focus>0:queue.fill(SUBJECTS[focus-1])
	elif info.get("first","")==queue.front():queue.push_back(queue.pop_front())
	if focus!=Search.CHANNEL:info.first=queue.front()
	var seed_number=rng.randi_range(1,2000000000)
	if seed_number==int(info.get("previous_seed",0)):seed_number+=1
	info.previous_seed=seed_number
	run={"leg":0,"seed":seed_number,"focus":focus,"en":en,"subjects":queue,"results":[],
		"stars":0,"score":0,"retries":0,"choice":-1,"used":[],"assist":false}
	info.active=run
	offer()
	return true

func offer():
	run.status="route"
	run.offers=[]
	run.choice=-1
	run.clean=false
	run.tried=false
	run.help=false
	run.tiles=[]
	run.repairs=0
	run.scan_help=false
	run.scan_misses=0
	run.pin=-1
	for risk in 2:
		var message=deal(route(),risk)
		message.order=[]
		if message.kind=="tiles":
			message.order=Check.shuffled([0,1,2,3],rng)
			if message.order==[0,1,2,3]:message.order.push_back(message.order.pop_front())
		run.offers.append(message)

func deal(subject,risk):
	if subject==Search.NAME:return Search.make(run.leg,risk,run.en,rng,info.recent)
	var ranking=[]
	var level=mini(2,int(run.leg/2))
	var forbidden=run.offers.map(func(o):return o.id)
	var catalogue=[]
	if subject in ["ma","bw"]:
		for family in Numbers.count(subject):
			var item=Numbers.make(subject,family,run.leg,run.en,rng)
			item.level=int(family/4)
			catalogue.append(item)
	else:
		catalogue=calls.filter(func(m):return m.domain==subject)
	for msg in catalogue:
		if msg.id in forbidden:continue
		var reward=rng.randf()*3.
		# Prefer a variety of recently missed skills. Never replace a
		# pending assignment or replay a completed mission for more points.
		var old=info.skills.get(msg.id,{})
		if msg.id in run.used:reward-=70.
		if msg.id in info.recent:reward-=13.
		if old.get("review",false):reward+=2.6
		if old.is_empty():reward+=.48
		var target=level
		if risk and run.leg in [1,3]:target+=1
		reward-=absf(float(msg.level)-target)*4.3
		if not forbidden.is_empty() and run.offers[0].kind==msg.kind and msg.kind!="number":reward-=2.2
		ranking.append({"pick":msg,"weight":reward})
	ranking.sort_custom(func(a,b):return a.weight>b.weight)
	return ranking.front().pick.duplicate(true)

func choose(index):
	if not run or run.status!="route" or index not in [0,1]:return false
	run.choice=index
	run.status="scan" if card().has("scan") else "problem"
	run.subjects[run.leg]=card().domain
	run.used.append(card().id)
	info.recent.append(card().id)
	while info.recent.size()>6:info.recent.pop_front()
	return true

func hint():
	if run.status=="scan":run.scan_help=true
	if run.status!="problem":return
	run.help=true

func locate(index):
	if not run or run.status!="scan" or index<0 or index>=9:return false
	run.pin=index
	if index==Search.key(card().scan):
		run.status="problem"
		return true
	run.scan_misses=int(run.scan_misses)+1
	run.status="scan_retry"
	return false

func relocate():
	if not run or run.status!="scan_retry":return
	Search.move_contact(card().scan,rng)
	run.status="scan"
	run.scan_help=false
	run.pin=-1

func from_scan():
	return run.get("scan_help",false) or int(run.get("scan_misses",0))>0

func assembled():
	var terms=[]
	for idx in run.tiles:terms.append(card().parts[int(idx)])
	return " ".join(terms)

func add_tile(index):
	if not run or run.status!="problem" or card().kind!="tiles" or index<0 or index>=4:return false
	var part=int(card().order[index])
	if run.tiles.any(func(n):return int(n)==part):return false
	run.tiles.append(part)
	return true

func backspace():
	if run.status=="problem" and run.tiles:run.tiles.pop_back()

func matches(value):
	var m=card()
	return Check.correct(value,{"kind":"text" if m.kind=="tiles" else m.kind,"answers":m.answers})

func submit(value):
	if not run or run.status!="problem":return false
	var m=card()
	if m.kind=="tiles":
		if run.tiles.size()!=4:return false
		value=assembled()
	if value.strip_edges().is_empty():return false
	var good=matches(value)
	if not run.tried:
		run.clean=good and not run.help and not from_scan()
		var state=info.skills.get(m.id,{"n":0,"first":0})
		state.n=int(state.n)+1
		state.first=int(state.first)+int(run.clean)
		state.review=not run.clean
		info.skills[m.id]=state
		run.tried=true
	if good:run.status="ready"
	else:
		run.repairs=int(run.repairs)+1
		run.status="repair"
	return good

func fix():
	if run.status!="repair":return
	run.status="problem"
	run.tiles=[]
	run.help=true

func launch(guide=false):
	if not run or run.status not in ["ready","failed"]:return null
	run.status="air"
	run.assist=run.assist or guide
	var model=Flight.new()
	model.create(run.seed+run.leg*9707+run.choice*113,run.leg,run.choice,run.clean,guide)
	return model

func land(model,day):
	if not run or run.status!="air" or not model.done:return false
	if not model.success():
		run.status="failed"
		run.retries+=1
		return false
	var r=model.result()
	r.domain=route()
	r.title=card().title
	r.radio=Returns.record(card())
	r.district=run.leg
	r.repaired=run.repairs>0
	r.help=run.help or run.get("scan_help",false)
	if card().has("scan"):
		r.station=Search.location(card().scan)
		r.misses=int(run.scan_misses)
	run.score+=int(r.score)
	run.stars+=int(r.stars)
	run.results.append(r)
	run.status="lit"
	var key=str(run.leg)
	info.stations[key]=maxi(int(r.stars),int(info.stations.get(key,0)))
	info.flights=int(info.flights)+1
	info.stars=int(info.stars)+int(r.stars)
	if run.leg==LENGTH-1:
		info.wins=int(info.wins)+1
		var record_key=category(run)
		var prev=int(info.best.get(record_key,0))
		run.record=run.score>prev
		run.day=day
		Returns.archive(info,run)
		info.best[record_key]=maxi(run.score,prev)
		info.history.append({"score":run.score,"stars":run.stars,"day":day,"category":record_key,
			"first":run.results.filter(func(v):return v.first).size(),"guided":run.assist})
		while info.history.size()>MAX_HISTORY:info.history.pop_front()
	return true

func category(data):
	return ("guide-" if data.assist else "pilot-")+str(int(data.focus))

func advance():
	if not run or run.status!="lit":return false
	if run.leg==LENGTH-1:
		last=run.duplicate(true)
		info.active={}
		run={}
		return true
	run.leg+=1
	offer()
	return false

func reset():
	info.active={}
	run={}
