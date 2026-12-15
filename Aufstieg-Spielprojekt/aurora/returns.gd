extends RefCounted

## A post-flight challenge is separate from the flight record, the exam
## schedule and the personal checks. Persist only the supplied call and
## progress flags. Free typing stays in the editor and is never archived.
const Search=preload("res://aurora/search.gd")
const Beacon=preload("res://aurora/return_beacon.gd")
const Numeric=preload("res://aurora/return_numbers.gd")
const Grade=preload("res://learning/retention.gd")
const Grammar=preload("res://learning/grammar_practice.gd")
const SOURCES=["return_german","return_radio","return_hunt"]
const KEEP=3
const STATIONS=5
static var language={}

static func load_texts():
	if language.is_empty():
		for source in SOURCES:
			var rows=JSON.parse_string(FileAccess.get_file_as_string("res://aurora/"+source+".json"))
			if rows is Array:
				for row in rows:language[row.id]=row
	return language

static func available(info):
	return info.get("charts",[]) is Array and not info.get("charts",[]).is_empty()

static func has_comet(info):
	return int(info.get("constellations",0))>0

# Make a compact, independent copy as each district is delivered. Never
# expose future offers, the pilot's draft, or distractors from the radar.
static func record(m):
	var original={"id":m.id,"domain":m.domain,"kind":m.kind,"title":m.title,"prompt":m.prompt,
		"ask":m.ask,"answer":str(m.answers[0]),"why":m.why}
	if m.has("scan"):
		var scan=m.scan
		original.signal={"location":Search.location(scan),"contact":scan.cols[int(scan.col)],"task":scan.task,
			"reading":scan.reading,"col_why":scan.col_why,"row_why":scan.row_why,
			"family":int(scan.get("family",-1)),"value":int(scan.get("value",0))}
	return original

static func archive(info,run):
	if run.results.size()!=STATIONS:return false
	if not info.get("charts") is Array:info.charts=[]
	if available(info) and int(info.charts[0].trip)==int(info.wins):return false
	var chart={"trip":int(info.wins),"seed":int(run.seed),"en":run.en,"day":run.day,"stations":[]}
	for district in STATIONS:
		var result=run.results[district]
		if not result.get("radio") is Dictionary:return false
		var m=result.radio
		var scan=m.get("signal",{})
		var split=int(scan.get("family",-1))>=0 and int(scan.get("value",0))>0
		chart.stations.append({"source":m.duplicate(true),"first":bool(result.first),"storm":bool(result.storm),
			"parts":2 if split else 1,"done":0,"miss":0,"help":false})
	info.charts.push_front(chart)
	while info.charts.size()>KEEP:info.charts.pop_back()
	return true

static func deck(chart,idx):
	if idx<0 or idx>=chart.stations.size():return []
	var job=chart.stations[idx]
	var old=job.source
	var seed_number=int(chart.seed)+int(chart.trip)*7919+(idx+1)*10181
	var cards=[]
	if old.kind=="number":
		var m=Numeric.make(old.id,idx,chart.en,seed_number)
		if m:cards.append(m)
	else:
		var follow=load_texts().get(old.id,{}).duplicate(true)
		if not follow:return []
		if old.has("signal"):
			var sig=old.signal
			follow.prompt=follow.prompt.format({"name":sig.contact})
			if int(job.parts)==2:
				var number=Beacon.question(int(sig.family),int(sig.value),job.storm,chart.en,seed_number)
				if not number:return []
				cards.append(number)
		cards.append(follow)
	return cards

static func lit(job):
	return int(job.done)>=int(job.parts)

static func total(chart):
	var count=0
	for job in chart.stations:count+=int(lit(job))
	return count

static func direct(job):
	return lit(job) and not job.help and int(job.miss)==0

# Give priority to a repair already in progress, then to the calls
# where the pilot needed help. Each station can also be chosen freely.
static func next(chart,after=-1):
	var best=-1
	var max_score=-1
	for step in STATIONS:
		var i=(after+step+1)%STATIONS
		var job=chart.stations[i]
		if lit(job):continue
		var score=2*int(int(job.done)>0)+int(not job.first)
		if score>max_score:
			best=i
			max_score=score
	return best

static func matches(value,m):
	if m.kind=="number":return Grade.correct(value,m)
	return Grammar.matches(value,m.answers)

# Return status instead of mutating any of the original flight results.
# A stale click, even after a save/load, cannot relight the same star.
static func answer(info,chart,idx,part,value,skip=false):
	if idx<0 or idx>=STATIONS:return ""
	var row=chart.stations[idx]
	if part!=int(row.done) or lit(row):return ""
	var cards=deck(chart,idx)
	if cards.size()!=int(row.parts) or (not skip and value.strip_edges().is_empty()):return ""
	if skip or not matches(value,cards[part]):
		row.miss=int(row.miss)+1
		row.retry=part
		return "repair"
	row.done=int(row.done)+1
	if not lit(row):return "signal"
	if total(chart)==STATIONS:
		info.constellations=int(info.get("constellations",0))+1
		return "complete"
	return "star"
