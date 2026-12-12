extends RefCounted

## Local scheduling only. A seen city case and a gate answer both count
## as exposure. A city seal is never awarded by this practice mode.
const REASON={"miss":"Fehler","skip":"Ausgelassen","guess":"Geraten","due":"Heute fällig","pace":"Tempo üben","case":"Stadtfall","new":"Neu","keep":"Festigen"}
const RING_TOPICS={"ma28":1,"ma27":2,"ma2":3,"ma3":5,"ma0":6,"ma10":7}

static func candidate(memory,id):
	var skill=memory.profile.skills.get(id,{})
	var city=memory.game.mark(id)
	if not skill.is_empty():
		if skill.weak:return skill.get("reason","miss")
		if int(skill.due)<=memory.game.stamp:return "due"
		if skill.get("slow",false):return "pace"
		return "keep"
	if city.get("seen",false) or city.get("seal",false):
		return "due" if int(city.get("due",9999999))<=memory.game.stamp else "case"
	return "new"

static func overview(memory,subject):
	var counts={"known":0,"due":0,"weak":0,"slow":0,"total":0}
	for id in memory.library:
		if subject!="" and not id.begins_with(subject):continue
		counts.total+=1
		var why=candidate(memory,id)
		if why!="new":counts.known+=1
		if why in ["miss","guess","skip"]:counts.weak+=1
		elif why=="due":counts.due+=1
		elif why=="pace":counts.slow+=1
	return counts

static func from_ring(memory,id):
	# A related example may be *introduced* after an arithmetic mistake.
	# It does not become "known" until the player has actually seen it.
	if not RING_TOPICS.has(id):return false
	var ring=memory.game.s.get("ringflug",{}).get("skills",{})
	for level in 3:
		if ring.get(str(RING_TOPICS[id])+"-"+str(level),{}).get("trouble",false):return true
	return false

# A bookmark requests one exact prompt, without manufacturing an attempt.
# The same filter and two-topic gap apply as in the regular practice queue.
static func bookmarks(memory,cfg):
	var selections=[]
	for key in memory.profile.bookmarks:
		var id=key.get_slice(".",0)
		if cfg.subject!="" and not id.begins_with(cfg.subject):continue
		if cfg.known and candidate(memory,id)=="new":continue
		selections.append(key)
	return selections

static func select(memory,lap):
	var p=memory.profile
	var recent={}
	var limit=mini(24,p.history.size())
	for i in limit:
		var id=p.history[p.history.size()-i-1].id
		if not recent.has(id):recent[id]=i
	if int(lap.n)%3==0:
		for key in bookmarks(memory,lap):
			var id=key.get_slice(".",0)
			if int(recent.get(id,99))>=2:
				return {"id":id,"variant":int(key.get_slice(".",1)),"cue":"Vorgemerkt","reason":"bookmark"}
	var count=overview(memory,lap.subject)
	var intro=not lap.known and (count.known<3 or int(lap.n)%5==4)
	var highest=-INF
	var choice={}
	var subject_index=(int(lap.n)+int(lap.seed))%4
	for id in memory.library:
		if lap.subject!="" and not id.begins_with(lap.subject):continue
		var gap=int(recent.get(id,99))
		if gap<2:continue
		var reason=candidate(memory,id)
		if lap.known and reason=="new":continue
		var m=p.skills.get(id,{})
		var priority=memory.draw.randf()*3.
		match reason:
			"miss","guess","skip":
				priority+=140.+minf(24.,gap*.9)
				# Revisit the mistake with fresh material after two topics.
				if gap==2:priority+=30.
			"due":priority+=110.+clampf(memory.game.stamp-int(m.get("due",memory.game.stamp)),0.,18.)
			"pace":priority+=91.
			"case":priority+=69.+(10. if memory.game.mark(id).get("assist",false) else 0.)
			"new":
				priority+=(155. if intro else 4.)-minf(9.,memory.game.bank[id.left(2)].find(id)*.6)
				if from_ring(memory,id):priority+=13.
			"keep":
				priority+=44.-minf(16.,float(m.get("due",memory.game.stamp))-memory.game.stamp)
				priority-=minf(12.,float(m.get("stage",0))*2+int(m.get("total",0))*.4)
		# Constrain immediate retries, rotate the mixed subjects and leave
		# a route back to mastered topics as other items become familiar.
		if gap<15 and reason not in ["miss","skip","guess"]:priority-=(15-gap)*2.
		if lap.subject=="" and id.begins_with(memory.MIX[subject_index]):priority+=10.
		if priority>highest:
			highest=priority
			choice={"id":id,"cue":REASON.get(reason,"Festigen"),"reason":reason}
			if reason=="new" and from_ring(memory,id):choice.cue="Aus Ringflug"
	return choice

static func slower(history,entry):
	if not entry.has("pace") or not entry.correct or entry.guess:return false
	var pace=entry.pace
	if pace.get("extended",0)>0 or (pace.goal>0 and pace.seconds>pace.goal):return true
	if pace.seconds<4.:return false
	# Compare only like inputs within one subject. An ungraded guess is
	# never a personal speed target. A slow hit is still a correct answer.
	var previous=[]
	for i in range(history.size()-2,-1,-1):
		var row=history[i]
		if not row.correct or row.get("guess",false) or not row.has("pace"):continue
		if row.typed!=entry.typed or row.id.left(2)!=entry.id.left(2):continue
		if row.pace.seconds>=.4:previous.append(row.pace.seconds)
		if previous.size()>=15:break
	if previous.size()<5:return false
	previous.sort()
	var half=previous.size()/2
	var median=.5*(previous[half]+previous[(previous.size()-1)/2])
	return pace.seconds>maxf(median*1.65,median+3.)

static func note(memory,lap,entry):
	var slow=slower(memory.profile.history,entry)
	entry.slow=slow
	memory.profile.skills[entry.id].slow=slow
	if not lap.get("continuous",false):return
	entry.training=true
	lap.n+=1
	lap.elapsed+=entry.get("pace",{}).get("seconds",0.)
	if entry.correct:
		lap.solved+=1
		lap.right_seconds+=entry.get("pace",{}).get("seconds",0.)
		if slow:lap.slow+=1
	if entry.skipped:lap.skipped+=1
	if lap.question.get("reason","")!="new":lap.reviews+=1

static func guessed(lap,entry):
	if not lap.get("continuous",false):return
	lap.solved=maxi(0,lap.solved-1)
	lap.right_seconds=maxf(0.,lap.right_seconds-entry.get("pace",{}).get("seconds",0.))
	lap.guesses+=1
	if entry.get("slow",false):lap.slow=maxi(0,lap.slow-1)
	lap.score=maxi(0,int(lap.score)-int(entry.awarded))
	entry.awarded=0
	entry.slow=false
