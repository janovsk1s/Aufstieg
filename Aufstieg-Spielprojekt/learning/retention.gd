extends RefCounted

## One personal series per domain. Delays are calendar days from the first
## completed check, not a streak, an adaptive drill interval or an exam grade.
const Language=preload("res://learning/latvian.gd")
const VERSION=1
const FIELDS=["ma","de","en","bw","lv","judgement"]
const DOMAINS=["ma","de","en","bw","lv","judgement","arithmetic","memory","reaction"]
const DAYS=[7,30,90]
const PHASES=["base","apply","d7","d30","d90"]
const NAMES={
	"ma":["Mathematik","Mathematics"],"de":["Deutsch","German"],
	"en":["Englisch","English"],"bw":["BWRW","Business & accounts"],
	"lv":["Latviešu valoda","Latviešu valoda"],"judgement":["Entscheiden","Judgement"],
	"arithmetic":["Kopfrechnen","Mental math"],"memory":["Gedächtnis","Memory"],
	"reaction":["Reaktion","Reaction"]
}
const OPS=["+","−","×","÷"]

static func title(domain,en):
	return NAMES[domain][int(en)]

static func phase_name(phase,en):
	if phase=="base":return "Baseline" if en else "Startwert"
	if phase=="apply":return "New context" if en else "Neuer Fall"
	if phase.begins_with("d"):return ("Day " if en else "Tag ")+phase.substr(1)
	return "Complete" if en else "Abgeschlossen"

static func track(state,domain):
	return state.get("checks",{}).get(domain,{})

static func sessions(state,domain):
	return track(state,domain).get("sessions",[])

static func find_phase(past,phase):
	for r in past:
		if r.phase==phase:return r
	return {}

static func status(state,domain,today):
	var history=sessions(state,domain)
	var pending=track(state,domain).get("pending",{})
	var info={"phase":"base","when":-1,"pending":not pending.is_empty(),"due":false,
		"can_apply":false,"next":-1,"closed":false,"missed":[],"history":history}
	if history:
		info.phase=""
		var anchor=int(history[0].day)
		var latest=0
		for row in history:
			if row.phase.begins_with("d"):latest=maxi(latest,int(row.phase.substr(1)))
		for delay in DAYS:
			var code="d"+str(delay)
			if not find_phase(history,code).is_empty():continue
			var date=anchor+delay
			# An earlier missed checkpoint cannot be made up by stacking
			# repeats on the same day. Preserve the actual elapsed time.
			if delay<latest:info.missed.append(code)
			elif today>=date:
				if info.due:info.missed.append(info.phase)
				info.phase=code
				info.due=true
				info.when=date
			elif info.next<0:info.next=date
		if info.due and int(history.back().day)>=today:
			# A resumed old form is never silently relabelled. Wait for a
			# different day before presenting another delayed comparison.
			info.due=false
			info.next=int(history.back().day)+1
			info.when=-1
			info.phase=""
		info.can_apply=domain in FIELDS and find_phase(history,"apply").is_empty() and not info.due and today>=anchor and (info.next!=today+1 or int(history.back().day)<today)
		if info.can_apply:info.phase="apply"
		info.closed=not info.due and not info.can_apply and latest>=90
	if info.pending:
		if pending.phase!=info.phase:
			info.due=false
			info.when=-1
		info.phase=pending.phase
		info.can_apply=false
		info.closed=false
		info.missed.erase(pending.phase)
	return info

static func queue(state,today):
	var jobs=[]
	for d in DOMAINS:
		var s=status(state,d,today)
		if s.pending or s.due:
			jobs.append({"domain":d,"phase":s.phase,"pending":s.pending,"when":s.when if s.when>=0 else today})
	jobs.sort_custom(func(a,b):
		if a.pending!=b.pending:return a.pending
		return a.when<b.when)
	return jobs

static func shuffled(values,rng):
	var copy=values.duplicate()
	for i in range(copy.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=copy[i]
		copy[i]=copy[j]
		copy[j]=tmp
	return copy

static func used_ids(state,domain):
	var seen={}
	for session in sessions(state,domain):
		for row in session.get("rows",[]):seen[row.id]=true
	return seen

static func build_questions(state,domain,skills,rng):
	var blocked=used_ids(state,domain)
	var deck=[]
	for skill in skills:
		if skill.domain!=domain:continue
		var choices=skill.variants.filter(func(item):return not blocked.has(item.id))
		if choices.is_empty():return []
		var form=choices[rng.randi_range(0,choices.size()-1)]
		deck.append({"skill":skill.id,"id":form.id,"order":shuffled([0,1,2],rng)})
	return shuffled(deck,rng) if deck.size()==4 else []

# Each of four short blocks samples every operation once. Carry / borrow,
# two-digit addition/subtraction, and multiplication/division difficulty
# are matched by construction. Avoid repeats and commuted duplicates.
static func calculation(op,block,rng):
	var a=0
	var b=0
	if op<2:
		var low=block%2
		a=rng.randi_range(2,5)*10+rng.randi_range(3,8)
		b=rng.randi_range(1,3)*10+(rng.randi_range(10-a%10,9) if low else rng.randi_range(1,9-a%10))
		if op==1:a+=b
	else:
		var small=rng.randi_range(4,8) if block<2 else rng.randi_range(11,15)
		var large=rng.randi_range(6,9)
		a=small if op==2 else small*large
		b=large
	var value=[a+b,a-b,a*b,int(a/b)][op]
	var x=mini(a,b) if op in [0,2] else a
	var y=maxi(a,b) if op in [0,2] else b
	return {"id":"%d_%d_%d"%[op,x,y],"skill":OPS[op],"a":a,"b":b,"value":value}

static func arithmetic(state,rng):
	var deck=[]
	var seen=used_ids(state,"arithmetic")
	for block in 4:
		for op in shuffled([0,1,2,3],rng):
			var item=calculation(op,block,rng)
			var tries=0
			while seen.has(item.id):
				tries+=1
				if tries>500:return []
				item=calculation(op,block,rng)
			seen[item.id]=true
			deck.append(item)
	return deck

static func begin(state,domain,today,english,skills,rng):
	if domain not in FIELDS and domain!="arithmetic":return {}
	var s=status(state,domain,today)
	if s.pending:return track(state,domain).pending
	if s.phase=="":return {}
	var deck=arithmetic(state,rng) if domain=="arithmetic" else build_questions(state,domain,skills,rng)
	if deck.is_empty():return {}
	if not state.has("checks"):state.checks={}
	if not state.checks.has(domain):state.checks[domain]={"sessions":[]}
	var result={"phase":s.phase,"started":today,"en":english,"deck":deck,"rows":[],"locked":{},"split":false,"version":VERSION}
	state.checks[domain].pending=result
	return result

static func normalize(value):
	var line=Language.normalize(str(value)).replace("−","-").replace("’","'").replace("‘","'")
	for i in 6:
		line=line.replace("aouAOU"[i]+char(776),"äöüÄÖÜ"[i])
	return line

static func correct(value,form):
	var text=normalize(value)
	if not text:return false
	if form.kind=="number":
		text=text.replace(",",".")
		# No numeric prefixes, thousands separators, infinities or exponents.
		if text.length()>32 or not text.right(1).is_valid_int() or not text.is_valid_float() or "e" in text.to_lower():return false
		for allowed in form.answers:
			if absf(text.to_float()-str(allowed).replace(",",".").to_float())<0.00000001:return true
	else:
		for allowed in form.answers:
			if normalize(allowed)==text:return true
	return false

static func median(times):
	if times.is_empty():return -1
	times.sort()
	var i=int(times.size()/2)
	if times.size()%2:return times[i]
	return roundi((times[i-1]+times[i])*.5)

static func total(pending,today):
	var result={"day":today,"phase":pending.phase,"started":pending.started,"en":pending.en,
		"version":VERSION,"rows":pending.rows.duplicate(true),"hit":0,"first":0,"why":0,
		"n":pending.rows.size(),"ms":-1,"timed":0,"split":pending.split,"skips":0}
	var times=[]
	for row in pending.rows:
		result.hit+=int(row.hit)
		result.first+=int(row.first)
		result.why+=int(row.reason==0)
		result.skips+=int(row.skip)
		if row.hit and row.ms>=0:times.append(row.ms)
	result.ms=median(times)
	result.timed=times.size()
	return result

static func finish(state,domain,today):
	var slot=track(state,domain)
	var p=slot.get("pending",{})
	if not p or p.rows.size()!=p.deck.size() or not p.locked.is_empty():return {}
	var result=total(p,maxi(today,int(p.started)))
	slot.sessions.append(result)
	slot.erase("pending")
	return result

# Fixed tasks share the schedule, not the free-practice history. Only accept
# complete runs of the defined length. A cancelled test is never a zero.
static func record_metric(state,domain,today,phase,en,run,started=-1):
	if started<0:started=today
	if domain not in ["memory","reaction"] or phase=="" or status(state,domain,started).phase!=phase:return {}
	if not find_phase(sessions(state,domain),phase).is_empty():return {}
	if domain=="memory" and (run.n!=12 or run.late_n!=4 or run.stage!=1):return {}
	if domain=="reaction" and (run.n!=48 or run.device!="keyboard" or run.protocol!=1):return {}
	var result={"day":maxi(started,today),"phase":phase,"version":VERSION,"en":en,"hit":run.hit,"n":run.n,"ms":-1}
	if domain=="memory":
		result.late=run.late
		result.late_n=run.late_n
	else:
		result.layout=run.get("layout","DFJK")
		for k in ["ms","q1","q3","wrong","early","fast","omitted","invalid","protocol","device"]:result[k]=run[k]
	if not state.has("checks"):state.checks={}
	if not state.checks.has(domain):state.checks[domain]={"sessions":[]}
	state.checks[domain].sessions.append(result)
	return result

# Match the same skills on different forms. New successes never compensate
# for a baseline skill that was missed this time.
static func comparison(before,after):
	var result={"both":0,"known":0,"new_hits":0,"unknown":0,"comparable":0}
	for a in before.get("rows",[]):
		for b in after.get("rows",[]):
			if a.skill!=b.skill or a.id==b.id:continue
			result.comparable+=1
			if a.hit:
				result.known+=1
				result.both+=int(b.hit)
			else:
				result.unknown+=1
				result.new_hits+=int(b.hit)
			break
	return result
