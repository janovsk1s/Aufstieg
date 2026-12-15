extends RefCounted

## Independent lake flight. The courier has inertia, a finite charge and
## continuous lateral steering. No runner code, scene, paths or scores.
const EDGE=15.
const ALT=3.45
const STEP=1./120.
const BURST_COST=.285
const BASE_RADIUS=2.65
const BOOST_RADIUS=4.6
const STORM_RADIUS=2.9
const GAP=30.
const SPEED=26.
var rank=0
var risk=0
var first=false
var orbs=[]
var gusts=[]
var distance=0.
var total=0.
var x=0.
var velocity=0.
var lean=0.
var throttle=0.
var fuel=0.
var clock=0.
var remaining=0.
var count=0
var goal=0
var hits=0
var lost=0
var combo=0
var best_combo=0
var next=0
var next_gust=0
var points=0
var stopped=false
var done=false
var events=[]
var assist=false

static func quota(level,storm):
	var n=14+2*level
	return ceili(n*(.66 if storm else .47))

func create(seed_number:int,level:int,storm:int,clean:bool,guide=false):
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_number
	rank=level
	risk=storm
	first=clean
	assist=guide
	orbs=[]
	gusts=[]
	distance=0.
	x=0.
	velocity=0.
	lean=0.
	throttle=0.
	clock=0.
	remaining=0.
	fuel=1. if clean else .48
	count=0
	hits=0
	lost=0
	combo=0
	best_combo=0
	next=0
	next_gust=0
	points=0
	done=false
	stopped=false
	events=[]
	goal=quota(rank,risk)
	var path=0.
	var direction=-1. if rng.randi()%2 else 1.
	var width=4.15+rank*.71+storm*1.9
	for i in 14+rank*2:
		var at=52.+i*GAP
		if i>0:
			if absf(path)>7.:direction=-signf(path)
			elif rng.randf()<.49:direction=-direction
			path=clampf(path+direction*rng.randf_range(width*.52,width),-12.4,12.4)
		var prev=orbs.back().x if orbs else 0.
		# Gusts occupy the *other* side of the safe line, never an orb.
		# A stable approach to the next pickup always leaves a clear path.
		if i>0 and rng.randf()<.38+.065*rank+.225*storm:
			var offset=rng.randf_range(-4.,4.)
			var safe=lerpf(prev,path,clampf(1.+offset/GAP,0.,1.))
			var sign_x=-signf(safe) if absf(safe)>4. else (-1. if rng.randf()>.5 else 1.)
			var danger=clampf(safe+sign_x*rng.randf_range(6.7,9.2),-14.,14.)
			gusts.append({"x":danger,"at":at+offset})
		orbs.append({"x":path,"at":at})
	total=orbs.back().at+34.

func energy():
	return maxi(0,count+int(first)-lost)

func success():
	return energy()>=goal

func result():
	if not done or not success():return {}
	var perfect=hits==0 and count>=ceili(orbs.size()*.85)
	return {"stars":1+int(first)+int(perfect and not assist),"lights":energy(),
		"picked":count,"n":orbs.size(),"hits":hits,"combo":best_combo,"first":first,
		"score":points+100+100*int(first)+risk*120+int(perfect and not assist)*100,
		"storm":risk,"guided":assist}

func update(dt,axis,burst):
	events.clear()
	if done or stopped:return
	remaining+=minf(dt,.12)
	while remaining>=STEP and not done:
		step(STEP,axis,burst)
		remaining-=STEP

func step(dt,input_axis,burst):
	var a=clampf(input_axis,-1.,1.)
	if assist and next<orbs.size() and absf(a)<.1:
		a=clampf((orbs[next].x-x)*.24-velocity*.018,-1.,1.)
	var boosting=burst and fuel>.003
	throttle=move_toward(throttle,1. if boosting else 0.,dt*5.2)
	fuel=clampf(fuel-dt*BURST_COST if boosting else fuel,0.,1.)
	var rate=(SPEED+rank*2.35+risk*3.)*(1.+throttle*.285)
	var before=distance
	distance=minf(total,distance+dt*rate)
	clock+=dt
	var old=x
	velocity=lerpf(velocity,a*(21.+4.*throttle),1.-exp(-dt*(13.6 if absf(a)>.1 else 18.)))
	x=clampf(x+velocity*dt,-EDGE,EDGE)
	if absf(x)>=EDGE:velocity=0.
	lean=lerpf(lean,velocity/25.,1.-exp(-dt*11.))
	# Test the interpolated crossing at the marker plane, even under a
	# long render frame. Resolve events in world order, including ties.
	while true:
		var orb_at=orbs[next].at if next<orbs.size() else INF
		var gust_at=gusts[next_gust].at if next_gust<gusts.size() else INF
		var at=minf(orb_at,gust_at)
		if at>distance:break
		var cross=lerpf(old,x,clampf((at-before)/maxf(.0001,distance-before),0.,1.))
		if orb_at<=gust_at:
			var separation=absf(cross-orbs[next].x)
			var radius=lerpf(BASE_RADIUS,BOOST_RADIUS,throttle)+(.8 if assist else 0.)
			if separation<=radius:
				count+=1
				combo+=1
				best_combo=maxi(best_combo,combo)
				var award=10+mini(combo,8)*3+int(boosting)*8
				points+=award
				fuel=minf(1.,fuel+.125)
				events.append(["take",next,award])
			else:
				combo=0
				events.append(["miss",next,0])
			next+=1
		else:
			if absf(cross-gusts[next_gust].x)<STORM_RADIUS:
				if boosting and throttle>.35:
					fuel=maxf(0.,fuel-.13)
					events.append(["block",next_gust,0])
				else:
					combo=0
					if energy()>0:lost+=1
					hits+=1
					events.append(["storm",next_gust,0])
			next_gust+=1
	if distance>=total:done=true
