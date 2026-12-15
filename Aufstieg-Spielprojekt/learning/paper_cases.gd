extends RefCounted

## Each structure has an ordinary practice record. The attempt counter rotates
## examples without changing the save schema. Evidence uses the exact instance.
const ORDER=[17,46,"model",12,4,40,41,21,35,22,43,50,42,13]
var groups={}
var by_topic={}

static func key(topic,form):
	if str(topic)=="model":return "pair-ma-model-%d"%int(form)
	return "pair-ma-%02d-%d"%[int(topic),int(form)]

func setup(studio,rows):
	for standard in studio.math_items:
		var cat=int(standard.catalogue)
		if not by_topic.has(cat):by_topic[cat]=[]
		by_topic[cat].append(standard.id)
	for row in rows:
		var id=key(row.get("track",row.catalogue),row.form)
		if not groups.has(id):
			groups[id]=[]
			studio.by_id[id]={"id":id,"kind":row.kind,"paper":true,"catalogue":int(row.catalogue),
				"de":[row.de[0]],"en":[row.en[0]]}
		groups[id].append(row)

func draw(studio,id):
	var pool=groups[id]
	var tries=int(studio.item_state(id).get("attempts",0))
	# Keep the paired prompts from sharing the complete input tuple.
	var offset=2 if int(pool[0].form)==1 else 0
	return pool[(tries+offset)%pool.size()]

func needs_practice(studio,cat):
	for id in by_topic.get(cat,[]):
		var state=studio.item_state(id)
		if state.get("result","") in ["miss","shown"]:return true
	return false

## Offer at most one different case for a concrete miss in the existing
## 28-day practice view. Revealing a solution is not a diagnosis.
func recent_miss(studio):
	var history=studio.g.s.get("studio",{}).get("history",[])
	var handled={}
	for i in range(history.size()-1,-1,-1):
		var r=history[i]
		var item=studio.by_id.get(r.get("id",""),{})
		if not item.has("kind") or item.has("paper"):continue
		var cat=int(item.get("catalogue",-1))
		if cat in handled or cat not in ORDER:continue
		var age=studio.g.stamp-int(r.get("date",0))
		if age<0 or age>=28:continue
		handled[cat]=true
		if r.get("result","")!="miss":continue
		var id=key(cat,0)
		if not studio.item_state(id):return id
	return ""

func pick(studio,avoid=-1):
	var best=-INF
	var next=""
	for track in ORDER:
		var cat=13 if str(track)=="model" else int(track)
		var base=studio.item_state(key(track,0))
		for form in 2:
			var id=key(track,form)
			var state=studio.item_state(id)
			var score=0.
			if not state:
				if form==1:
					# Reading the model alone doesn't open the changed problem.
					if base.get("result","") not in ["hit","miss"]:continue
					score=80.
				else:score=60. if needs_practice(studio,cat) else 40.
			elif int(state.due)<=studio.g.stamp:
				score=100.+minf(20.,studio.g.stamp-int(state.due))
			else:
				# Once every skill has been tried, rotate the least practised.
				score=-minf(50.,int(state.attempts))
				if state.get("result","")=="shown":score=20.
			if cat==avoid:score-=200.
			if score>best:
				best=score
				next=id
	return draw(studio,next)
