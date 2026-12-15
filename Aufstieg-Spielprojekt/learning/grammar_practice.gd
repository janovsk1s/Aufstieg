extends RefCounted

## Each structure has four practice prompts and three sealed follow-ups.
## The user can retry immediately without replacing the original attempt.
const Recall=preload("res://learning/recall_set.gd")
const R=preload("res://learning/retention.gd")
const DAYS=[7,30,90]
const TRAIN=4
const SIZE=4
const FAMILIES=16

static func bank():
	var data=[]
	for file in ["de_precision","de_style"]:
		data+=JSON.parse_string(FileAccess.get_file_as_string("res://learning/"+file+".json"))
	return data

static func profile(state):
	if not state.has("grammar"):state.grammar={}
	var p=Recall.init(state.grammar)
	if not p.has("writing"):p.writing={}
	return p

static func clean(text):
	var line=R.normalize(text).replace("\n"," ").replace("\r"," ")
	for symbol in ["„","“","”","«","»"]:line=line.replace(symbol,"\"")
	return R.normalize(line)

static func matches(value,answers):
	var typed=clean(value)
	if typed.is_empty():return false
	for option in answers:
		if typed==clean(option):return true
	return false

# Identify the first differing span including word boundaries. Do not label
# other well-formed alternatives as grammatically wrong.
static func contrast(typed,answers):
	var raw=clean(typed)
	var best={"start":-1,"answer":answers[0]}
	for target in answers:
		var correct=clean(target)
		var i=0
		while i<mini(raw.length(),correct.length()) and raw[i]==correct[i]:i+=1
		if i<=best.start:continue
		best={"start":i,"answer":target}
	var changed=clean(best.answer)
	var pos=int(best.start)
	if raw==changed:
		best.snippet=""
		return best
	var left=raw.rfind(" ",maxi(pos-12,0))+1
	if pos<=12:left=0
	var end=changed.find(" ",pos+26)
	if end<0:end=changed.length()
	best.snippet=("…" if left else "")+changed.substr(left,end-left)+("…" if end<changed.length() else "")
	return best

static func latest_offset(item,day):
	if not item.has("baseline"):return 0
	var elapsed=day-int(item.baseline.day)
	var due=0
	for offset in DAYS:
		if elapsed>=offset:due=offset
	return due

static func checkpoint(item,day):
	var due=latest_offset(item,day)
	if due<=int(item.get("last_offset",0)):return 0
	# Yesterday's unfinished exercise or feedback can reveal the rule
	# today. Hold the sealed sentence for a day with no such warm-up.
	if int(item.get("last_practice",-1))>=day or int(item.get("rule_day",-1))>=day:return 0
	if item.get("checks",[]) and int(item.checks.back().day)>=day:return 0
	return due

static func count(state,day):
	var profile_data=state.get("grammar",{})
	var summary={"due":0,"checks":0,"begun":0,"n":0,"hit":0,"paused":not profile_data.get("pending",{}).is_empty(),"base":0,"base_n":0}
	for item in profile_data.get("items",{}).values():
		var sealed=checkpoint(item,day)>0
		summary.begun+=1
		summary.due+=int(sealed or int(item.get("due",day+1))<=day)
		summary.checks+=int(sealed)
		if item.has("baseline") and not item.baseline.assisted:
			summary.base_n+=1
			summary.base+=int(item.baseline.hit)
		for trial in item.get("checks",[]):
			summary.n+=1
			summary.hit+=int(trial.hit)
	return summary

static func next_cards(data,p,day,rng,one=""):
	var ordered=[]
	for skill in data:
		if one!="" and skill.id!=one:continue
		var item=p.items.get(skill.id,{})
		var offset=checkpoint(item,day)
		var rank=-1 if offset else Recall.priority(item,day)
		ordered.append({"id":skill.id,"offset":offset,"rank":rank,"due":int(item.get("due",day)),"noise":rng.randf()})
	ordered.sort_custom(func(a,b):
		if a.rank!=b.rank:return a.rank<b.rank
		if a.due!=b.due:return a.due<b.due
		return a.noise<b.noise)
	var out=[]
	for job in ordered.slice(0,SIZE):
		var history=p.items.get(job.id,{}).get("seen",[]).map(func(a):return int(a))
		var fresh=range(TRAIN).filter(func(i):return i not in history)
		var which=TRAIN+DAYS.find(job.offset)
		if not job.offset:
			if fresh:which=fresh[rng.randi_range(0,fresh.size()-1)]
			else:
				for variant in history:
					if variant<TRAIN:
						which=variant
						break
		out.append({"id":job.id,"which":which,"offset":job.offset})
	return out

static func begin(data,p,day,rng,one=""):
	if not p.pending.is_empty():return p.pending
	var queue=next_cards(data,p,day,rng,one)
	if queue.is_empty():return {}
	p.pending={"queue":queue,"i":0,"results":[],"hint":false,"checked":false}
	return p.pending

static func note_help(p,id,day):
	if not p.has("read_on"):p.read_on={}
	p.read_on[id]=day
	if p.items.has(id):p.items[id].rule_day=day
	if not p.pending.is_empty() and not p.pending.checked:
		var active=p.pending.queue[int(p.pending.i)]
		if active.id==id and not active.offset:p.pending.hint=true

static func note_feedback(p,day):
	if not p.pending.get("checked",false):return false
	# Same-day feedback is already covered by last_practice. Only a
	# reopened answer exposes a rule on a day without a recorded attempt.
	var result=p.pending.results.back()
	if int(result.day)==day:return false
	var id=result.id
	if int(p.items[id].get("rule_day",-1))==day:return false
	note_help(p,id,day)
	return true

static func record(p,day,matched,skipped):
	var session=p.pending
	if session.is_empty() or session.checked:return {}
	var card=session.queue[int(session.i)]
	var offset=int(card.offset)
	var id=card.id
	if int(p.get("read_on",{}).get(id,-1))==day:session.hint=true
	var valid=matched and not session.hint and not skipped
	var outcome=Recall.record(p,id,int(card.which),day,valid)
	var row=p.items[id]
	if not skipped:row.attempted=true
	if not row.has("baseline"):row.baseline={"day":day,"hit":valid,"assisted":session.hint}
	if offset:
		if not row.has("checks"):row.checks=[]
		row.checks.append({"day":day,"offset":offset,"hit":valid,"which":int(card.which)})
		row.last_offset=offset
	var result={"id":id,"which":int(card.which),"assisted":session.hint,"match":matched,"skip":skipped,
		"day":day,"offset":offset,"hit":valid,"due":outcome.due,"fixed":false}
	session.results.append(result)
	session.checked=true
	return result

static func advance(p):
	var session=p.pending
	if session.is_empty() or not session.checked:return false
	session.i=int(session.i)+1
	session.hint=false
	session.checked=false
	if session.i>=session.queue.size():
		p.last=session.results
		p.pending={}
		return true
	return false
