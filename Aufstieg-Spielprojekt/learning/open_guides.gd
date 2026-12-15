extends RefCounted

## Model fragments for comparison only. Never return a grade or send text.
static var _items = {}

static func get_note(id: String, english=false) -> String:
	if _items.is_empty():
		_items = JSON.parse_string(FileAccess.get_file_as_string("res://learning/answer_guides.json"))
	var row = _items.get(id, [])
	if row.is_empty(): return ""
	return row[1] if english and row.size()>1 else row[0]

static func hall_id(pools, key, prompt) -> String:
	for i in pools.get(key, []).size():
		var choice = pools[key][i].find(prompt)
		if choice>=0: return "hall/%s/%d/%d" % [key, i, choice]
	return ""

static func hall_note(pools, record, index) -> String:
	if record.key=="DM" and record.has("stimulus"):
		if index<1: return ""
		return get_note("presentation/de/"+str(record.stimulus)+("/"+str(index-1) if index>1 else ""))
	return get_note(hall_id(pools, record.key, record.chunks[index][2]))
