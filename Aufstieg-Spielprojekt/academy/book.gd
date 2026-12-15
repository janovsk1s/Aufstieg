extends RefCounted

## Shared lesson ids 0–92 are the stable BRP catalogue indices. The other
## courses are foundations, German precision writing and Latvian editing.
const Latvian = preload("res://learning/latvian.gd")
const Grammar = preload("res://learning/grammar_practice.gd")
const Recall = preload("res://learning/recall_set.gd")
const SUBJECTS = ["ma", "de", "en", "bw", "gr", "lv"]
const NAMES = [
	["Mathematik", "Maths"], ["Deutsch", "German"], ["Englisch", "English"],
	["BWRW", "Business"], ["Grammatik", "Grammar"], ["Latviešu", "Latvian"]]
const OFFSETS = [7, 30, 90]
const FOLD = ["äáāàâ", "čç", "ēéèê", "ģ", "īí", "ķ", "ļ", "ņ", "öó", "š", "üūú", "ž"]
const PLAIN = "acegiklnosuz"
var g
var order = []
var data = {}
var edges = {}
var labs = {}
var questions = {}
var german = []
var latvian = []
var progress = {}

static func read(file):
	return JSON.parse_string(FileAccess.get_file_as_string("res://academy/" + file + ".json"))

static func subject(id):
	if id.is_valid_int():
		var n = int(id)
		if n < 51: return "ma"
		if n < 67: return "de"
		if n < 79: return "en"
		return "bw"
	return {"m":"ma","d":"de","e":"en","b":"bw","g":"gr","l":"lv","v":"lv"}[id[0]]

static func fold(raw):
	var a = Latvian.normalize(raw).to_lower().replace("ß","ss").replace("−","-")
	for i in FOLD.size():
		for c in FOLD[i]: a = a.replace(c, PLAIN[i])
	for c in "·_/(),.:–—?\n": a = a.replace(c, " ")
	return " ".join(a.split(" ",false))

func setup(game):
	g = game
	if not g.s.get("academy") is Dictionary: g.s.academy = {}
	progress = g.s.academy
	if not progress.get("items") is Dictionary: progress.items = {}
	if not order.is_empty(): return
	german = Grammar.bank()
	latvian = JSON.parse_string(FileAccess.get_file_as_string("res://learning/latvian.json"))
	for r in read("math") + read("text"):
		var id = r.id
		r.area = subject(id)
		var title_parts = []
		var body_parts = []
		for k in ["de","en","lesson"]:
			if r.has(k):
				title_parts.append(r[k][0])
				body_parts.append(" ".join(r[k]))
		if id.is_valid_int():
			r.ref = g.syllabus[int(id)].source
			r.topic = g.syllabus[int(id)].topic
			title_parts.append(r.topic)
		else:
			r.ref = ""
			r.topic = ""
		if r.area == "lv": r.ref = "https://valodasrokasgramata.lv/"
		if r.area == "gr": r.ref = "https://grammis.ids-mannheim.de/"
		var section = NAMES[SUBJECTS.find(r.area)]
		r.heading = fold(" ".join(title_parts))
		r.keywords = fold(r.aliases + " " + " ".join(section) + " " + r.area + " " + id)
		r.body = fold(" ".join(body_parts))
		data[id] = r
		order.append(id)
		edges[id] = []
	for id in order:
		for prev in data[id].prev: edges[prev].append(id)

func lesson(id):
	var r = data[id]
	return r.get("lesson", r.get("en" if g.english else "de"))

func title(id):
	return lesson(id)[0]

func example(id):
	var r = data[id]
	return r.get("ex", r.get("ex_en" if g.english else "ex_de"))

func name_of(id):
	return NAMES[SUBJECTS.find(data[id].area)][int(g.english)]

func language(id):
	var area = data[id].area
	if area == "ma": return "en" if g.english else "de"
	if area == "de" or area == "gr" or area == "bw": return "de"
	return area

func quiz(id, i):
	if questions.is_empty(): questions = read("practice")
	var r = questions[id]
	return (r.native if r.has("native") else r[language(id)])[i]

func lab(id):
	if labs.is_empty(): labs = read("labs")
	return labs[id]

func search(term, scope):
	var q = fold(term)
	var result = []
	for id in order:
		var r = data[id]
		var item = get_item(id)
		if scope in SUBJECTS and r.area != scope: continue
		if scope == "pins" and not item.get("pin",false): continue
		if scope == "due" and not task(id): continue
		var rank = 0
		if q:
			for word in q.split(" ", false):
				if word in r.heading: rank += 6
				elif word in r.keywords: rank += 4
				elif word in r.body: rank += 1
				else:
					rank = -1
					break
			if rank < 0: continue
			if q in r.heading: rank += 20
			if q in r.keywords: rank += 10
			if q == fold(title(id)) or q == id: rank += 50
		result.append([id,rank,order.find(id)])
	if q:
		result.sort_custom(func(a,b): return a[1] > b[1] if a[1] != b[1] else a[2] < b[2])
	elif scope == "due":
		result.sort_custom(func(a,b): return task(a[0]).day < task(b[0]).day)
	return result.map(func(x): return x[0])

func get_item(id):
	return progress.items.get(id, {})

func active(id):
	if not progress.items.get(id) is Dictionary: progress.items[id] = {}
	return progress.items[id]

func set_pin(id):
	var item = active(id)
	item.pin = not item.get("pin",false)
	g.save_game()

func exposed_elsewhere(id):
	var n = int(id.substr(1))
	if id.begins_with("g"):
		var de = g.s.get("grammar",{})
		var sid = german[n].id
		return int(de.get("read_on",{}).get(sid,-1)) == g.stamp or int(de.get("items",{}).get(sid,{}).get("last_practice",-1)) == g.stamp
	if id.begins_with("l"):
		var lv = g.s.get("lv",{})
		var sid = latvian[n].id
		return int(lv.get("help",{}).get(sid,-1)) == g.stamp or int(lv.get("items",{}).get(sid,{}).get("last_practice",-1)) == g.stamp
	return false

func note_help(id):
	var item = active(id)
	item.read = g.stamp
	if id.begins_with("g"):
		Grammar.note_help(Grammar.profile(g.s),german[int(id.substr(1))].id,g.stamp)
	elif id.begins_with("l"):
		g.s.lv = Recall.init(g.s.get("lv",{}))
		if not g.s.lv.get("help") is Dictionary: g.s.lv.help = {}
		g.s.lv.help[latvian[int(id.substr(1))].id] = g.stamp

# Once a check has been opened it stays the same on restart. A returned
# question is recorded as resumed if it crosses a day boundary. Only an
# unassisted first answer is a fresh hit. No catch-up batch after an absence.
func task(id):
	var item = get_item(id)
	if item.has("open"): return item.open
	if int(item.get("last_check",-1)) >= g.stamp: return {}
	if item.has("repair"):
		if int(item.repair) <= g.stamp: return {"slot":1,"day":item.repair,"offset":0}
		return {}
	if not item.has("solo"): return {}
	if int(item.get("read",-1)) >= g.stamp or exposed_elsewhere(id): return {}
	var due = {}
	for i in OFFSETS.size():
		var target = int(item.solo) + OFFSETS[i]
		if target <= g.stamp and OFFSETS[i] > int(item.get("offset",0)):
			due = {"slot":i+2, "day":target, "offset":OFFSETS[i]}
	return due

func due():
	if progress.is_empty(): return []
	var ids = []
	for id in progress.items:
		if id in data and task(id): ids.append(id)
	ids.sort_custom(func(a,b): return task(a).day < task(b).day)
	return ids

func begin_check(id):
	var job = task(id)
	if job and not job.has("shown"):
		job.shown = g.stamp
		job.lang = language(id)
		active(id).open = job
		g.save_game()
	return job

func next_date(id):
	var item = get_item(id)
	if item.has("open"): return int(item.open.day)
	if item.has("repair"): return int(item.repair)
	if not item.has("solo"): return -1
	for d in OFFSETS:
		if d > int(item.get("offset",0)):
			var day = int(item.solo) + d
			if int(item.get("read",-1)) >= g.stamp or exposed_elsewhere(id):
				day = maxi(day,g.stamp+1)
			return maxi(day,int(item.get("last_check",-1))+1)
	return -1

func visit(id, stage):
	progress.last = id
	var item = active(id)
	item.step = stage
	item.visit = g.stamp
	if stage in ["learn","lab","example"]: note_help(id)
	g.save_game()

static func matches(id, key, answer):
	var typed = Latvian.normalize(answer).replace("−","-")
	if typed.is_empty(): return false
	var strict_case = id == "55"
	for candidate in str(key).split("~"):
		if candidate.is_valid_float():
			var n = typed.replace(",",".")
			if not n.ends_with(".") and n.is_valid_float() and is_finite(float(n)) and absf(float(n)-float(candidate)) <= 0.00000001:
				return true
		elif "/" in candidate and typed.replace(" ","") == candidate: return true
		elif typed == candidate if strict_case else typed.to_lower() == candidate.to_lower(): return true
	return false

# A delayed check is consumed once. Corrections can only improve practice.
func record(id, slot, hit, aided, review, elapsed):
	var item = active(id)
	var counted = hit and not aided
	var result = {"slot":slot, "day":g.stamp, "hit":hit, "help":aided, "lang":language(id), "seconds":elapsed, "counted":false}
	if review:
		if not item.has("open") or int(item.open.slot) != slot: return {}
		var job = item.open
		result.offset = int(job.offset)
		result.resumed = int(job.shown) != g.stamp
		result.help = aided or int(item.get("read",-1)) >= g.stamp or exposed_elsewhere(id) or job.lang != language(id)
		counted = hit and not result.help and not result.resumed
		if slot >= 2:
			result.counted = counted
			if not item.has("checks"): item.checks = []
			item.checks.append(result)
			item.offset = result.offset
		item.last_check = g.stamp
		item.erase("open")
		item.erase("repair")
		if not counted: item.repair = g.stamp+1
	elif slot == 1:
		if not item.has("baseline"): item.baseline = result
		if not hit or (aided and not item.has("solo")): item.repair = g.stamp+1
		if counted and not item.has("solo"): item.solo = g.stamp
	elif slot == 0:
		item.guided = hit
	if review and slot == 1 and counted and not item.has("solo"): item.solo = g.stamp
	# Save the next step without dismissing the current feedback on screen.
	if hit: item.step = "solo" if slot == 0 else "apply"
	item.attempts = int(item.get("attempts",0)) + 1
	item.latest = result
	note_help(id)
	g.save_game()
	return result
