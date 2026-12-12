extends RefCounted

## Practice evidence is separate from marks, seals, the sprint and the hall.
## Store outcomes, dates and optional stopwatch time. Never store written
## answers here. Only a deliberate first submission on a blank later-day
## check can count as a delayed numeric success.
const GAPS=[1,3,7,14,30]

static func record(game,id,second,outcome,language,delayed,seconds,has_work):
	if not game.s.has("practice_review"):game.s.practice_review={"items":{},"events":[]}
	var profile=game.s.practice_review
	var row=profile.items.get(id,{"attempts":0,"due":game.stamp+1,"step":0,"passed":0})
	var today=game.stamp
	var eligible=delayed and second and int(row.get("changed",today))<today and int(row.get("last",-1))<today and int(row.due)<=today
	var passed=eligible and outcome=="number"
	var exposure=second and not row.has("changed")
	row.attempts=int(row.attempts)+1
	row.last=today
	row.outcome=outcome
	row.language=language
	row["changed" if second else "first"]=today
	if passed:
		row.passed=int(row.passed)+1
		row.last_pass=today
		row.step=mini(int(row.step)+1,GAPS.size()-1)
		row.due=today+GAPS[int(row.step)]
	elif outcome in ["miss","shown"]:
		row.step=0
		row.due=today+1
	elif eligible and outcome=="written":
		# An open response can be reviewed again, never machine-certified.
		row.due=today+3
	elif row.due<=today:
		row.due=today+1
	var event={"id":id,"second":second,"date":today,"result":outcome,"language":language,
		"delayed":eligible,"first_change":exposure,"passed":passed,"timed":seconds>0,"seconds":seconds,"work":has_work,"opened":outcome=="shown"}
	profile.events.append(event)
	while profile.events.size()>600:profile.events.pop_front()
	profile.items[id]=row
	return event

static func due(game):
	var items=game.s.get("practice_review",{}).get("items",{})
	var keys=[]
	for id in items:
		if int(items[id].due)<=game.stamp and id in game.praxis.pairs:keys.append(id)
	keys.sort_custom(func(a,b):return items[a].due<items[b].due)
	return keys

static func summary(game):
	var stats={"seen":0,"changed":0,"later":0,"en":0,"de":0,"checks":0,"correct":0,"written":0}
	for info in game.s.get("practice_review",{}).get("items",{}).values():
		stats.seen+=1
		if info.has("changed"):stats.changed+=1
		if int(info.passed)>0:stats.later+=1
	for e in game.s.get("practice_review",{}).get("events",[]):
		if e.passed:
			stats[e.language]+=1
			stats.correct+=1
		if e.delayed:
			if game.praxis.pairs.get(e.id,{}).get("number")!=null:stats.checks+=1
			else:stats.written+=1
	return stats
