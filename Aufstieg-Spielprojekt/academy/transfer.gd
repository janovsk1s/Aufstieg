extends RefCounted

## Shared Academy data only. Phone rounds, Windows saves, API keys, workshop
## drafts and unrelated settings never enter a lesson transfer file.
const FORMAT = "flux.academy.1"
const STAGES = ["learn","lab","example","guided","solo","apply"]
const OFFSETS = [0,7,30,90]
const MAX_BYTES = 12 * 1024 * 1024
const COMMON = ["pin","worked","notes","visit","read","solo","repair","offset","guided","tries"]
const LANG = ["de","en","lv"]

static func valid_int(x,low=0,high=200000):
	return (x is int or x is float) and is_finite(float(x)) and x==int(x) and x>=low and x<=high

static func small_text(x,limit):
	return x is String and x.length()<=limit

static func pack_item(o):
	var d = {}
	for k in COMMON:
		if o.has(k): d[k] = o[k]
	if o.has("last_check"): d.lastCheck = o.last_check
	if o.has("step"): d.step = maxi(0,STAGES.find(o.step))
	if o.has("position"): d.lab = o.position
	for n in 2:
		var s = o.get("answer"+str(n),{})
		if s:
			d["a"+str(n)] = {"day":s.day,"draft":s.get("draft",""),"hint":s.get("hint",false),"seen":s.get("help",false)}
	if o.has("open"):
		var j = o.open
		d.open = {"slot":j.slot,"offset":j.offset,"day":j.day,"shown":j.shown,"lang":j.lang,"draft":j.get("draft",""),"hint":j.get("help",false)}
	if o.has("checks"):
		d.checks = []
		for c in o.checks:
			d.checks.append({"day":c.day,"slot":c.slot,"offset":c.offset,"lang":c.lang,"ok":c.hit,"help":c.help,"credit":c.counted})
	return d

static func packet(book):
	var doc = {"format":FORMAT,"last":"","items":{}}
	for key in book.progress.items:
		if key in book.data:
			var d = pack_item(book.get_item(key))
			if d: doc.items[key] = d
	var last = book.progress.get("last","")
	if last in doc.items: doc.last = last
	return doc

static func unpack_item(d,lab_count):
	if not d is Dictionary: return {}
	var o = {}
	for k in ["visit","read","solo","repair","tries"]:
		if d.has(k):
			if not valid_int(d[k],0,100000000 if k=="tries" else 200000): return {}
			o[k] = int(d[k])
	for k in ["pin","guided"]:
		if d.has(k):
			if not d[k] is bool: return {}
			o[k] = d[k]
	if d.has("notes"):
		if not small_text(d.notes,12000): return {}
		o.notes = d.notes
	if d.has("worked"):
		if not valid_int(d.worked,0,3): return {}
		o.worked = int(d.worked)
	if d.has("lab"):
		if not valid_int(d.lab,0,lab_count-1): return {}
		o.position = int(d.lab)
	if d.has("step"):
		if not valid_int(d.step,0,5): return {}
		o.step = STAGES[int(d.step)]
	if d.has("lastCheck"):
		if not valid_int(d.lastCheck): return {}
		o.last_check = int(d.lastCheck)
	for n in 2:
		var k = "a"+str(n)
		if d.has(k):
			var s = d[k]
			if not s is Dictionary or not valid_int(s.get("day")) or not small_text(s.get("draft"),250): return {}
			if not s.get("hint",false) is bool or not s.get("seen",false) is bool: return {}
			o["answer"+str(n)] = {"draft":s.draft,"day":int(s.day),"help":s.get("seen",false) or s.get("hint",false),"hint":s.get("hint",false)}
	if d.has("checks") or d.has("offset"):
		if not d.get("checks") is Array or d.checks.size()>3 or not d.has("solo"): return {}
		o.checks = []
		var previous = 0
		for c in d.checks:
			if not c is Dictionary or not valid_int(c.get("slot"),2,4): return {}
			if not valid_int(c.get("day")) or c.get("lang") not in LANG: return {}
			var off = OFFSETS[int(c.slot)-1]
			if c.get("offset")!=off or off<=previous or c.day<d.solo+off: return {}
			if not c.get("credit") is bool or not c.get("ok") is bool or not c.get("help") is bool: return {}
			if c.credit and (not c.ok or c.help): return {}
			o.checks.append({"day":int(c.day),"slot":int(c.slot),"offset":off,"lang":c.lang,"hit":c.ok,"help":c.help,"counted":c.credit,"seconds":0})
			previous = off
		if not previous or d.get("offset")!=previous: return {}
		o.offset = previous
	if d.has("open"):
		var j = d.open
		if not j is Dictionary or not valid_int(j.get("slot"),1,4) or not valid_int(j.get("day")) or not valid_int(j.get("shown")): return {}
		if j.get("lang") not in LANG or not small_text(j.get("draft",""),250) or not j.get("hint",false) is bool: return {}
		var off = OFFSETS[int(j.slot)-1]
		if off!=j.get("offset") or j.shown<j.day: return {}
		if off and (not o.has("solo") or off<=o.get("offset",0) or j.day!=o.solo+off): return {}
		if not off and j.day!=o.get("repair",-1): return {}
		o.open = {"day":int(j.day),"shown":int(j.shown),"slot":int(j.slot),"offset":off,"draft":j.get("draft",""),"help":j.get("hint",false),"lang":j.lang}
	return o

static func parse(book,raw):
	var parser = JSON.new()
	if parser.parse(raw)!=OK: return {}
	var d = parser.data
	if not d is Dictionary or d.get("format")!=FORMAT or not d.get("items") is Dictionary: return {}
	if d.items.is_empty() or d.items.size()>book.order.size() or not d.get("last","") is String: return {}
	var res = {"items":{},"last":d.get("last",""),"added":0,"overlap":0}
	if res.last and res.last not in d.items: return {}
	for key in d.items:
		if key not in book.data: return {}
		var n = book.lab(key).states.size() if book.data[key].area=="ma" else 3
		var o = unpack_item(d.items[key],n)
		if not o: return {}
		res.items[key] = o
		if book.get_item(key): res.overlap += 1
		else: res.added += 1
	return res

static func merge(progress, incoming, replace):
	var combined = progress.duplicate(true)
	var added_last = false
	for k in incoming.items:
		if not replace and combined.items.get(k,{}): continue
		combined.items[k] = incoming.items[k].duplicate(true)
		if k==incoming.last: added_last = true
	if added_last: combined.last = incoming.last
	return combined
