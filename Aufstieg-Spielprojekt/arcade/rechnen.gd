extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Independent arithmetic engine for Ringflug. No recognition shortcuts.
## Input, drawing and the flight path are handled by rennen.gd and flug.gd.
const TRACKS=["Mix","Plus & Minus","Mal & Geteilt","Prozente","Brüche","Gleichungen","Terme","Steigungen"]
const LEVELS=["Basis","Aufbau","Profi"]
const MODES=["Ohne Uhr","Rennen","Limit","60 s","Rush"]
const MINUTE=3
const RUSH=4
const SHARE=6.0
const COUNT=10
const BASE=[0.0,6.0,6.0,8.0,8.0,9.0,10.0,10.0]
const Pace=preload("res://arcade/pace.gd")
const Review=preload("res://learning/review.gd")
const GAPS=Review.GAPS
const SETTINGS={"track":0,"level":0,"timer":1,"rush":false,"warm":true,"keys":false,"focus":false,"adaptive":true}
var rng:=RandomNumberGenerator.new()
var g
var profile={}
var race={}
var round_best=false

func setup(game):
	g=game
	rng.randomize()
	if not g.s.has("ringflug"):g.s.ringflug={}
	profile=g.s.ringflug
	profile.merge({"config":{},"best":{},"pace":{},"skills":{},"rounds":0,"recent":[],"history":[],"last":{},"current":{},"last_series":{}})
	profile.config.merge(SETTINGS)
	for k in ["track","level","timer"]:profile.config[k]=int(profile.config[k])
	race=profile.current
	if not race.is_empty():
		for k in ["track","level","timer","score","streak","chain","warm"]:race[k]=int(race[k])
		if race.has("q"):race.q.type=int(race.q.type)
		if race.has("series"):
			for k in ["n","hits","blocks","timeouts","shown"]:race.series[k]=int(race.series[k])

static func number(n):
	if n==int(n):return str(int(n))
	return ("%.2f"%n).replace(".",",").trim_suffix("0")

static func term(n):
	return (" − " if n<0 else " + ")+number(abs(n))

# Persist Rush as a variant of Limit so older installs can still display
# this profile. Give it a distinct leaderboard and comparison history.
static func clock_mode(config):
	return RUSH if int(config.timer)==2 and config.get("rush",false) else int(config.timer)

static func set_mode(config,index:int):
	config.timer=2 if index==RUSH else index
	config.rush=index==RUSH

static func can_adapt(config):
	return clock_mode(config) in [1,RUSH]

static func pace_key(config):
	# Individual and mixed tracks share evidence for the same operation,
	# but a faster mode or a different difficulty starts independently.
	return str(int(config.level))+"-"+str(clock_mode(config))

static func record_key(config):
	var key=str(int(config.track))+"-"+pace_key(config)
	if can_adapt(config) and config.has("adaptive"):
		key+="-auto" if config.adaptive else "-fixed"
	return key

static func target(config):
	return 9 if clock_mode(config)==RUSH else 8

static func skill_key(subject:int,level:int):
	return str(subject)+"-"+str(level)

func prepare(config):
	race={"track":config.track,"level":config.level,"timer":config.timer,"log":[],"warm":0,
		"rush":clock_mode(config)==RUSH,"adaptive":can_adapt(config) and config.get("adaptive",false),
		"streak":0,"chain":0,"score":0,"age":0.0,"phase":"count","phase_time":0.0,
		"factor":.66 if config.timer==2 else 1.,
		"retry":[],"warm_log":[],"was_warm":false,"bank":0.0,"used":0.0}
	# The active clock lives with the race. Saves and prefix rollback then
	# capture it atomically, including a change on the tenth answer.
	if race.adaptive:race.pace=profile.pace.get(pace_key(config),{}).duplicate(true)
	profile.current=race
	round_best=false

func start(no_intro=false,infinite=false):
	var config=profile.config
	prepare(config)
	if infinite:
		race.series={"n":0,"hits":0,"blocks":0,"seconds":0.,"right_seconds":0.,"timeouts":0,"shown":0,"tail":[],
			"first_n":0,"first_correct":0}
	if config.timer!=0 and config.warm and not no_intro and not race.rush:race.warm=2
	deal()
	if race.warm>0:race.phase="solve"
	g.save_game()

## A follow-up flight uses fresh operands for the same operation. The original
## graded attempt and its time remain immutable even if a second try succeeds.
func pending():
	var list=[]
	if profile.last.is_empty():return list
	var solved=profile.last.get("corrected",[])
	for i in profile.last.log.size():
		if not profile.last.log[i].ok and not solved.any(func(n):return int(n)==i):list.append(i)
	return list

func practice():
	var queue=pending()
	if queue.is_empty() or not race.is_empty():return false
	prepare({"level":int(profile.last.level),"timer":0,"track":int(profile.last.track)})
	race.practice=queue
	race.size_at_start=queue.size()
	if not profile.last.has("corrected"):profile.last.corrected=[]
	deal()
	set_phase("solve")
	g.save_game()
	return true

# Distinguish opposite operations only when the generator actually uses
# the variant. At lower levels both fraction variants ask for the part.
static func method_id(type:int,level:int,variant:int):
	if type in [3,4] and level<2 or type in [5,6] and level==0:return "0"
	return str(variant)

static func operation(q,level:int):
	return str(int(q.type))+"."+method_id(int(q.type),level,int(q.numbers[3]))

func request():
	if race.has("practice"):return profile.last.log[int(race.practice.front())]
	var total=race.series.n if race.has("series") else race.log.size()
	for item in race.retry:
		if int(item.after)<=total:
			race.retry.erase(item)
			return item
	var type=int(race.track) if race.track!=0 else mixed_type()
	var skill=profile.skills.get(skill_key(type,race.level),{})
	var candidate={}
	for method in skill.get("methods",{}).values():
		var urgent=method.trouble or int(method.due)<=g.stamp
		if not urgent:continue
		if candidate.is_empty() or (method.trouble and not candidate.trouble) or (method.trouble==candidate.trouble and int(method.due)<int(candidate.due)):
			candidate=method
	if not candidate.is_empty():
		return {"type":type,"variant":candidate.variant,"form":candidate.form,
			"retry":candidate.trouble and int(candidate.get("review_day",-1))==g.stamp}
	return {"type":type}

func mixed_type():
	var used=[]
	var both=race.warm_log+(race.series.tail if race.has("series") else race.log)
	for row in both:used.append(int(row.type))
	var best=-INF
	var value=1
	for i in range(1,TRACKS.size()):
		if race.retry.any(func(item):return int(item.type)==i):continue
		if not used.is_empty() and i==used[-1]:continue
		if race.has("series") and used.size()>=2 and i==used[-2]:continue
		var m=profile.skills.get(skill_key(i,race.level),{})
		var priority=rng.randf()*3.-used.count(i)*6.
		if m.is_empty():priority+=2.
		elif m.trouble:priority+=7.
		elif int(m.due)<=g.stamp:priority+=4.
		elif race.has("series") and m.get("slow",false):priority+=3.
		if used.is_empty() and i==1 and profile.rounds==0:priority+=16.
		if priority>best:
			best=priority
			value=i
	return value

func deal():
	var original=request()
	var type=int(original.type)
	var task
	var rush=clock_mode(race)==RUSH
	var last=race.get("q",{})
	var fallback={}
	for attempt in (96 if rush else 48):
		task=make_problem(type,race.level,int(original.get("variant",-1)))
		if task.form==original.get("form","") or task.form==last.get("form",""):continue
		if rush:
			if not demanding(task) or task.value==last.get("value"):continue
			# Some topics have fewer than 48 harder forms. Reuse the
			# least recent suitable one before falling back to an easy item.
			if fallback.is_empty() or profile.recent.find(task.form)<profile.recent.find(fallback.form):fallback=task
			if task.form in profile.recent:continue
		if task.form not in profile.recent or attempt>=36:break
	if not fallback.is_empty():task=fallback
	profile.recent.append(task.form)
	if profile.recent.size()>48:profile.recent.pop_front()
	race.q=task
	race.first=not (original.has("after") or original.get("retry",false))
	race.age=0.
	race.draft=""
	race.step=Pace.level(race.pace,operation(task,race.level)) if race.get("adaptive",false) else 0
	race.limit=time_budget(type,race.level,race.factor*Pace.scale(race.step)) if race.timer>0 and race.warm<=0 else 0.
	if rush:race.limit=rush_budget(type,race.level,race.step)
	if race.timer==MINUTE and race.warm<=0:race.limit=SHARE+minf(SHARE,float(race.bank))
	race.phase_time=0.

static func time_budget(typ:int,level:int,factor:float):
	return roundf(clampf((float(BASE[typ])+float(level)*2.5)*factor,3.,26.)*10.)/10.

static func rush_budget(typ:int,level:int,step:int):
	var opening=(float(BASE[typ])+float(level)*2.5)*.57
	return roundf(maxf(2.,opening*Pace.scale(step))*10.)/10.

static func demanding(q):
	# Select within the player's topic, level and scheduled operation.
	# Keep the original generators so every question still has a worked
	# example, a visual explanation and a corresponding everyday problem.
	var a=int(q.numbers[0])
	var b=int(q.numbers[1])
	var c=int(q.numbers[2])
	match int(q.type):
		1:return (a%10+b%10>=10) if b>0 else a%10<absi(b)%10
		2:return a>=[6,7,12][q.level] and b>=[6,6,11][q.level] and a%10!=0 and b%10!=0
		3:return a not in [5,10,50] and b%100!=0
		4:return b>=3 and c>=4 and (q.level==0 or a>1 and b!=a*2)
		5:return a-c>=2 and absi(q.value)>=4 and absi(b)>=3
		6:return absi(b)>=3 and c>=3 and absi(q.value)>=7
		7:return absi(b)>=3 and (q.level==0 or absi(c)>=2 and absi(q.value)>=4)
	return false

func pick(a):
	return a[rng.randi_range(0,a.size()-1)]

func make_problem(type:int,level:int,variant:int=-1):
	var q={"type":type,"level":level,"unit":"","ask":"","why":"","form":"","value":0,"numbers":[]}
	var a=0
	var b=0
	var c=0
	var v=0
	var mode=variant if variant in [0,1] else rng.randi_range(0,1)
	match type:
		1:
			a=rng.randi_range([6,19,108][level],[24,94,680][level])
			b=rng.randi_range([2,12,31][level],[15,66,249][level])
			if mode==1:
				if level==0 and b>a:
					var tmp=b
					b=a
					a=tmp
				b=-b
			if level==2:c=pick([-1,1])*rng.randi_range(15,79)
			q.form=number(a)+term(b)+(term(c) if c else "")
			v=a+b+c
			q.ask="Kopfrechnen"
			var next_ten=ceili(absf(b)*.1)*10*signi(b)
			var difference=b-next_ten
			if difference!=0 and level>0:
				q.why="Über den Zehner rechnen. "+str(a)+term(next_ten)+term(difference)+(term(c) if c else "")+" = "+str(v)+"."
			else:q.why="Gegenprobe    "+str(v)+term(-c if c else -b)+(term(-b) if c else "")+" = "+str(a)+"."
		2:
			a=rng.randi_range(2,[10,18,24][level])
			b=rng.randi_range(2,[10,12,19][level])
			if mode==0:
				q.form="%d × %d"%[a,b]
				v=a*b
				var chunk=10 if b>10 else (5 if b>5 else 1)
				q.why="%d × %d = %d. Dazu %d × %d = %d. Zusammen %d."%[a,chunk,a*chunk,a,b-chunk,a*(b-chunk),v]
			else:
				q.form="%d ÷ %d"%[a*b,b]
				v=a
				q.why="Die Gegenprobe ist eine Multiplikation. %d × %d = %d."%[a,b,a*b]
			q.ask="Kopfrechnen"
		3:
			a=pick([10,20,25,50]) if level==0 else pick([5,15,20,25,30,40,60,75])
			b=rng.randi_range(2,[9,15,23][level])*20
			c=int(a*b/100)
			if level==2 and mode==1:
				q.form="%d %% von x = %d"%[a,c]
				v=b
				q.ask="Grundwert x"
				q.why="Der Anteil entspricht %d %%. Teile %d durch %d und multipliziere mit 100. So erhältst du %d."%[a,c,a,v]
			else:
				q.form="%d %% von %d"%[a,b]
				v=c
				q.ask="Prozentwert"
				q.why="Teile %d durch 100 und multipliziere mit %d.  %s × %d = %d."%[b,a,number(b/100.),a,c]
		4:
			b=pick([2,3,4,5]) if level==0 else pick([3,4,5,6,8,10,12])
			a=1 if level==0 else rng.randi_range(1,b-1)
			c=rng.randi_range(2,[12,15,25][level])
			if level==2 and mode==1:
				q.form="%d/%d von x = %d"%[a,b,a*c]
				q.ask="Ganzes x"
				v=b*c
				q.why="%d Teile ergeben %d. Ein Teil ist %d. Für das Ganze brauchst du %d Teile, also %d."%[a,a*c,c,b,v]
			else:
				q.form="%d/%d von %d"%[a,b,b*c]
				q.ask="Anteil berechnen"
				v=a*c
				q.why="%d ÷ %d ergibt %d pro Teil. Nimm davon %d Teile.  %d × %d = %d."%[b*c,b,c,a,c,a,v]
		5:
			a=rng.randi_range(2,[5,9,12][level])
			b=rng.randi_range(2,15)*(1 if level==0 else pick([-1,1]))
			v=rng.randi_range(2,12)*(-1 if level>0 and mode else 1)
			if level==2:c=rng.randi_range(1,a-1)
			var other=(a-c)*v+b
			q.form=str(a)+"x"+term(b)+" = "+(str(c)+"x"+term(other) if c else str(other).replace("-","−"))
			q.ask="Löse nach x auf"
			q.why=("Ziehe %dx auf beiden Seiten ab. "%c if c else "")+"%d x = %d%s = %d. Durch %d teilen ergibt x = %d."%[a-c,other,term(-b),other-b,a-c,v]
		6:
			a=rng.randi_range(2,9)
			b=rng.randi_range(2,8)*(-1 if level>0 and mode else 1)
			c=rng.randi_range(2,[5,9,14][level])
			if level==0:
				q.form="%d + %d × %d"%[a,b,c]
				q.ask="Punkt vor Strich"
				v=a+b*c
				q.why="Zuerst multiplizieren. %d × %d = %d. Dann %d + %d = %d."%[b,c,b*c,a,b*c,v]
			else:
				var extra=-a if level==2 else 0
				q.form="%d × (%d%s)"%[c,a,term(b)]+(term(extra) if extra else "")
				v=c*(a+b)+extra
				q.ask="Klammer zuerst"
				q.why="In der Klammer steht %d.  %d × (%d)%s = %d."%[a+b,c,a+b,term(extra) if extra else "",v]
		7:
			a=rng.randi_range(2,[5,6,9][level])
			b=rng.randi_range(1,11)*(-1 if mode else 1)
			c=rng.randi_range(1,[4,6,5][level])*(-1 if level==2 and mode else 1)
			if level==0:
				q.form="Δy = %d    Δx = %d"%[a*b,a]
				q.ask="Mittlere Steigung"
				v=b
				q.why="Die mittlere Steigung ist Δy ÷ Δx.  %d ÷ %d = %d."%[a*b,a,b]
			else:
				q.form="f(x) = %dx²%sx"%[a,term(b)]
				q.ask="Steigung bei x = "+str(c)
				v=2*a*c+b
				q.why="Leite zuerst ab. f′(x) = %dx%s. Setze %d ein.  %d × (%d)%s = %d."%[2*a,term(b),c,2*a,c,term(b),v]
	q.value=v
	q.numbers=[a,b,c,mode]
	return q

func set_phase(phase):
	race.phase=phase
	race.phase_time=0.

func start_clock():
	if race.phase!="count":return
	set_phase("solve")
	g.save_game()

func skip_warm():
	if race.warm<=0:return
	race.warm=0
	race.retry.clear()
	deal()
	set_phase("count")
	g.save_game()

## A typed integer can be a prefix of a longer answer. Present the next
## question immediately. A second digit in the same burst can undo that
## single step, including its review record and the random draw. No full
## save, history or other lesson data needs to be copied on a keystroke.
func before_hit():
	var key=skill_key(race.q.type,race.level)
	return {"race":race.duplicate(true),"key":key,"method":profile.skills.get(key,{}).duplicate(true),
		"recent":profile.recent.duplicate(),"rng":rng.state}

func extend_entry(before,seconds:float):
	if race.has("practice"):profile.last.corrected.pop_back()
	if before.method.is_empty():profile.skills.erase(before.key)
	else:profile.skills[before.key]=before.method
	rng.state=before.rng
	profile.recent=before.recent
	race.clear()
	race.merge(before.race)
	race.age+=seconds
	race.phase_time+=seconds

## Unanswered problems and mistakes are both counted in the denominator
## but are reported separately. An empty submission is never an attempt.
func check(timed_out=false,show=false,instant=false):
	if race.is_empty() or race.phase!="solve":return false
	var q=race.q
	if not timed_out and not show and not str(race.draft).is_valid_int():return false
	var right=not timed_out and not show and int(race.draft)==int(q.value)
	var warm=race.warm>0
	var bonus=0
	if right and race.limit>0.:
		bonus=roundi(60.*clampf(1.-race.age/race.limit,0.,1.))
	var points=1000+bonus if right and not warm and not race.has("practice") else 0
	var row={"type":q.type,"form":q.form,"value":q.value,"why":q.why,"ask":q.ask,
		"seconds":race.age,"limit":race.limit,"typed":race.draft,"ok":right,"timeout":timed_out,
		"first":race.get("first",true),"step":race.get("step",0),
		"given":show,"points":points,"variant":int(q.numbers[3]),"numbers":q.numbers.duplicate()}
	Trace.mark(g,Trace.instance_id("generator/ring/"+str(int(q.type)-1),[q.level,q.numbers]),right,race.age,show,
		{"kind":"timeout" if timed_out else ("reveal" if show else "answer"),"first":row.first,"automatic":instant,"instant_mode":true})
	race.last=row
	if race.has("practice"):
		var idx=int(race.practice.pop_front())
		if right:
			race.log.append(row)
			profile.last.corrected.append(idx)
		else:
			race.practice.append(idx)
	elif warm:
		race.warm_log.append(row)
		if race.warm_log.size()>6:race.warm_log.pop_front()
		# Two independent correct warm-up answers. A miss gives a new
		# example of that operation before the race can start on its own.
		if right:race.warm-=1
		else:race.retry.push_front({"type":q.type,"variant":row.variant,"form":q.form,"after":0})
	else:
		race.log.append(row)
		if race.get("adaptive",false):
			var op=operation(q,race.level)
			Pace.record(race.pace,op,right,race.age,race.limit,timed_out,row.first)
			row.next_step=Pace.level(race.pace,op)
		if race.timer==MINUTE:
			# One fresh share per ring. Only a hit can save unused time.
			# Borrow at most one extra share from earlier hits per ring.
			race.used=float(race.used)+float(race.age)
			var gain=SHARE-float(race.age)
			race.bank=maxf(0.,float(race.bank)+(gain if right else minf(0.,gain)))
			row.balance=race.bank
			row.used=race.used
		race.score+=points
		race.streak=race.streak+1 if right else 0
		race.chain=maxi(race.chain,race.streak)
		var total=race.log.size()
		if race.has("series"):
			var session=race.series
			session.n+=1
			session.hits+=int(right)
			if row.first and session.has("first_n"):
				session.first_n+=1
				session.first_correct+=int(right)
			session.timeouts+=int(timed_out)
			session.shown+=int(show)
			session.seconds+=race.age
			if right:session.right_seconds+=race.age
			session.tail.append(row)
			if session.tail.size()>COUNT:session.tail.pop_front()
			total=session.n
		if not right and race.track==0:race.retry.append({"type":q.type,"variant":row.variant,"form":q.form,"after":total+2})
		mark(row)
	race.was_warm=warm
	set_phase("boost" if right else "repair")
	if instant:g.delay_save()
	else:g.save_game()
	return true

func mark(row):
	var k=skill_key(row.type,race.level)
	var s=profile.skills.get(k,{"n":0,"ok":0,"step":0,"last":-1,"due":0,"trouble":false,"timeouts":0})
	var today=g.stamp
	# Per-operation review data drives future questions. Family totals remain
	# compatible with old saves and related suggestions in the learning hub.
	if not s.has("methods"):s.methods={}
	var id=method_id(row.type,race.level,row.variant)
	var method=s.methods.get(id,{})
	row.later=Review.record(method,today,row.ok)
	method.trouble=not row.ok
	method.slow=row.ok and row.limit>0. and row.seconds>row.limit*.9
	method.form=row.form
	method.variant=row.variant
	s.methods[id]=method
	s.ok=int(s.ok)+int(row.ok)
	s.timeouts=int(s.timeouts)+int(row.timeout)
	s.trouble=false
	s.slow=false
	s.step=method.step
	s.due=method.due
	for part in s.methods.values():
		s.trouble=s.trouble or part.trouble
		s.slow=s.slow or part.slow
		s.due=mini(s.due,int(part.due))
		s.step=mini(s.step,int(part.step))
	s.last=today
	s.n=int(s.n)+1
	profile.skills[k]=s

func advance(instant=false):
	if race.is_empty() or race.phase not in ["boost","repair"]:return
	if race.has("practice"):
		if race.practice.is_empty():discard()
		else:
			deal()
			set_phase("solve")
			if instant:g.delay_save()
			else:g.save_game()
		return
	if race.log.size()>=COUNT:
		if not race.has("series"):
			finish()
			return
		race.series.blocks+=1
		race.log=[]
		race.bank=0.
		race.used=0.
	var launch=race.was_warm and race.warm==0
	# Keep a warm-up error on the same operation until the next correct
	# solution. This is separate from the measured ten-item log.
	deal()
	set_phase("count" if launch else "solve")
	if instant:g.delay_save()
	else:g.save_game()

static func median(values):
	if values.is_empty():return -1.
	var ordered=values.duplicate()
	ordered.sort()
	var n=ordered.size()
	if n%2==1:return float(ordered[int(n/2)])
	return (ordered[int(n/2)-1]+ordered[int(n/2)])*.5

static func summarize(rows):
	var right=[]
	var ratios=[]
	var factors=[]
	var first_n=0
	var first_correct=0
	var expired=0
	var shown=0
	var seconds=0.
	var points=0
	for row in rows:
		seconds+=row.seconds
		points+=int(row.points)
		if row.get("first",false):
			first_n+=1
			first_correct+=int(row.ok)
		factors.append(Pace.scale(int(row.get("step",0))))
		if row.ok:
			right.append(row.seconds)
			if row.limit>0.:ratios.append(row.seconds/row.limit)
		elif row.timeout:expired+=1
		elif row.given:shown+=1
	return {"correct":right.size(),"misses":rows.size()-right.size()-expired-shown,"timeouts":expired,
		"shown":shown,"median":median(right),"ratio":median(ratios),"seconds":seconds,"score":points,
		"first_n":first_n,"first_correct":first_correct,"factor":median(factors),
		"rate":right.size()*60./maxf(.1,seconds),"n":rows.size()}

func save_pace():
	if race.get("adaptive",false):profile.pace[pace_key(race)]=race.pace

func close_series():
	if not race.has("series") or race.series.n<=0:return false
	var summary=race.series.duplicate(true)
	summary.merge({"track":race.track,"level":race.level,"timer":race.timer,"rush":clock_mode(race)==RUSH,"score":race.score,"chain":race.chain,"day":g.day})
	if race.has("adaptive"):summary.adaptive=race.adaptive
	profile.last_series=summary
	discard()
	return true

func finish():
	if race.is_empty() or race.log.size()!=COUNT:return
	var stats=summarize(race.log)
	var key=record_key(race)
	var old=profile.best.get(key,{})
	round_best=old.is_empty() or stats.correct>old.correct or (stats.correct==old.correct and stats.median>0. and stats.median<old.median)
	if stats.correct==0:round_best=false
	if round_best:profile.best[key]={"correct":stats.correct,"median":stats.median,"day":g.day}
	save_pace()
	if race.has("adaptive"):stats.adaptive=race.adaptive
	else:
		# Older logs lack retry markers. Keep their original time factor
		# and avoid presenting a partial set as first-attempt evidence.
		stats.factor=race.factor
		stats.erase("first_n")
		stats.erase("first_correct")
	stats.merge({"level":race.level,"track":race.track,"timer":race.timer,"day":g.day,"chain":race.chain,"new":round_best,
		"rush":clock_mode(race)==RUSH,"previous":old,"won":stats.correct>=target(race)})
	profile.history.append(stats.duplicate(true))
	if profile.history.size()>80:profile.history.pop_front()
	stats["corrected"]=[]
	stats["log"]=race.log.duplicate(true)
	profile.last=stats
	profile.rounds=int(profile.rounds)+1
	profile.current={}
	race={}
	g.save_game()

func discard():
	save_pace()
	race={}
	profile.current=race
	g.save_game()
