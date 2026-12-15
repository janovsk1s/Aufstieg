extends RefCounted

## In a search, a contact and one instrument reading together identify the
## destination. No location or flight is worth credit in the learning log.
const Contacts=preload("res://aurora/contacts.gd")
const Readings=preload("res://aurora/readings.gd")
const CHANNEL=6
const NAME="search"

static func make(leg,risk,en,rng,recent):
	var call=Contacts.make(leg,risk,en,rng)
	# Prefer a different dispatch on the next visit to this station.
	for i in 12:
		if call.id not in recent:break
		call=Contacts.make(leg,risk,en,rng)
	var instrument=Readings.instrument(leg,risk,en,rng)
	var gauge=instrument.reading
	var m={"id":call.id,"domain":call.domain,"kind":"text","title":call.title,"prompt":call.prompt,
		"ask":call.ask,"answers":call.answers,"hint":call.tip,"why":call.why,"payoff":call.payoff}
	m.scan={"task":call.task,"report":call.report,"cols":call.cols,"col":call.correct,"col_hint":call.hint,"col_why":call.reason,
		"family":instrument.family,"value":instrument.value,
		"reading":gauge.task,"rows":gauge.rows,"row":gauge.correct,"row_hint":gauge.hint,"row_why":gauge.reason}
	return m

static func key(chart):
	return int(chart.row)*3+int(chart.col)

static func code(index):
	return "ABC"[index%3]+str(int(index/3)+1)

static func location(chart):
	return code(key(chart))+"    /    "+chart.cols[int(chart.col)]+"    ·    "+chart.rows[int(chart.row)]

static func move_contact(chart,rng):
	# A correction still uses the same evidence, but copying a highlighted
	# square can never solve it. Keep the labels paired with their answers.
	for pair in [["col","cols"],["row","rows"]]:
		var old=int(chart[pair[0]])
		var next=(old+1+rng.randi_range(0,1))%3
		var axis=chart[pair[1]]
		var tmp=axis[old]
		axis[old]=axis[next]
		axis[next]=tmp
		chart[pair[0]]=next
