extends RefCounted

## Each puzzle has exactly one fastest feasible order before the bulletin
## and another afterwards. Times are symmetric in both directions. Each
## delivery is immediate and there is no return leg.
const EDGES=["SQ","SW","SE","QW","QE","WE"]
const ROUTES=["QWE","QEW","WQE","WEQ","EQW","EWQ"]
const KEYS="QWE"
const THEMES=["Tagesroute","Winterroute","Blütenroute","Sonnenroute","Laubroute"]
const STATIONS=[
	["Nordtor","Quartier","Park"],
	["Skihütte","Wintermarkt","Eisbahn"],
	["Garten","Blumenmarkt","Orangerie"],
	["Seeufer","Freiluftkino","Zeltplatz"],
	["Obstgarten","Erntemarkt","Mühle"]]
const EVENTS=["Baustelle","Schneefall","Hochwasser","Straßenfest","Herbststurm"]
static func edge(a,b):
	var i=EDGES.find(a+b)
	return i if i>=0 else EDGES.find(b+a)

static func cost(board,i,updated):
	return int(board.roads[i])+(int(board.extra) if updated and i==int(board.block) else 0)

static func evaluate(board,code,updated):
	if code not in ROUTES:return {}
	var times=[]
	var spare=[]
	var legs=[]
	var total=0
	var last="S"
	for stop in code:
		var step=cost(board,edge(last,stop),updated)
		total+=step
		times.append(total)
		spare.append(int(board.close[KEYS.find(stop)])-total)
		legs.append(step)
		last=stop
	return {"code":code,"time":total,"times":times,"spare":spare,"legs":legs,"ok":spare.min()>=0}

static func best(board,updated):
	var winner={}
	var tied=false
	var solutions=0
	for code in ROUTES:
		var plan=evaluate(board,code,updated)
		if not plan.ok:continue
		solutions+=1
		if winner.is_empty() or plan.time<winner.time:
			winner=plan
			tied=false
		elif plan.time==winner.time:tied=true
	if tied or not winner:return {}
	winner["solutions"]=solutions
	return winner

static func puzzle(number):
	var rng=RandomNumberGenerator.new()
	rng.seed=number
	for attempt in 96:
		var roads=[]
		for j in 6:roads.append(rng.randi_range(4,14))
		var close=[]
		var limits=[rng.randi_range(10,18),rng.randi_range(16,26),rng.randi_range(23,36)]
		while limits:close.append(limits.pop_at(rng.randi_range(0,limits.size()-1)))
		var board={"roads":roads,"close":close,"extra":rng.randi_range(5,12),"block":-1}
		var first=best(board,false)
		if first.is_empty() or first.solutions<2:continue
		var picks=[0,1,2]
		var via="S"+first.code
		while picks:
			var j=picks.pop_at(rng.randi_range(0,picks.size()-1))
			board.block=edge(via[j],via[j+1])
			if evaluate(board,first.code,true).ok:continue
			var second=best(board,true)
			if second and second.code!=first.code and second.spare.back()<=12:return board
	return {"roads":[5,7,10,6,7,5],"close":[17,22,22],"extra":9,"block":0}

static func daily(stamp):
	return puzzle(760001+int(stamp)*2749)

static func assess(board,original,replanned,number):
	var first=best(board,false)
	var last=best(board,true)
	var chosen=evaluate(board,replanned,true)
	if not chosen or original not in ROUTES:return {}
	var gap=chosen.spare.back()
	return {"initial":int(first.code==original),"replan":int(last.code==replanned),"math":int(number==gap),"spare":gap}
