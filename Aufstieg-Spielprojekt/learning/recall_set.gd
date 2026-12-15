extends RefCounted

## Shared by the two independent practice sets. One first attempt per skill
## per local day is evidence. A same-day repeat is still useful practice,
## but can neither erase a miss nor supply another delayed success.
const Review=preload("res://learning/review.gd")

static func init(profile):
	for k in ["items","pending"]:
		if not profile.get(k) is Dictionary:profile[k]={}
	return profile

static func priority(row,now):
	if row.is_empty():return 2
	if int(row.due)<=now:return int(row.independent)
	if int(row.review_day)<now:return 3 if not row.independent else 4
	return 5 if not row.independent else 6

static func order(bank,profile,now):
	var rows=[]
	for i in bank.size():
		var row=profile.items.get(bank[i].id,{})
		rows.append({"i":i,"p":priority(row,now),"due":int(row.get("due",0)),"count":int(row.get("n",0))})
	rows.shuffle()
	rows.sort_custom(func(a,b):
		if a.p!=b.p:return a.p<b.p
		if a.due!=b.due:return a.due<b.due
		return a.count<b.count)
	return rows.map(func(x):return x.i)

static func variant(row,length):
	# A fresh variant for a later check whenever one is available. If all
	# were used, select the least recently attempted one.
	var seen=row.get("seen",[]).map(func(x):return int(x))
	var fresh=[]
	for i in length:
		if i not in seen:fresh.append(i)
	return int(seen.front()) if fresh.is_empty() else fresh.pick_random()

static func record(profile,id,which,today,unaided):
	var row=profile.items.get(id,{})
	var first=int(row.get("review_day",-1))!=today
	var last=int(row.get("last_practice",today))
	var delayed=first and not row.is_empty() and int(row.due)<=today
	var evidence=first and Review.record(row,today,unaided)
	if delayed and today-last>=7:
		row.week=int(row.get("week",0))+1
		row.week_hit=int(row.get("week_hit",0))+int(unaided)
	if not first and not unaided:
		row.due=today+1
		row.step=0
		row.independent=false
	row.n=int(row.get("n",0))+1
	row.last_practice=today
	row.seen=row.get("seen",[]).map(func(x):return int(x))
	row.seen.erase(which)
	row.seen.append(which)
	profile.items[id]=row
	return {"delayed":delayed,"extended":evidence,"first":first,"due":row.due}

static func summary(profile,now):
	var s={"due":0,"seen":0,"late":0,"hit":0,"week":0,"week_hit":0}
	for row in profile.get("items",{}).values():
		s.seen+=1
		s.due+=int(int(row.due)<=now)
		s.late+=int(row.get("later_attempts",0))
		s.hit+=int(row.get("later_correct",0))
		s.week+=int(row.get("week",0))
		s.week_hit+=int(row.get("week_hit",0))
	return s
