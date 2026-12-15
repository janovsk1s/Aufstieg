extends RefCounted

## Each report can be the requested delivery. Draw the request separately
## from the names, the order heard on the radio and the radar columns.
const SOURCE="res://aurora/contacts.json"
const NAMES=[
	["Anna","Ruth","Fiona","Nina","Mara","Sarah","Lisa","Nora","Jasmin","Ina","Klara","Ida"],
	["Eva","Ella","Vera","Jana","Lea","Alina","Sofia","Petra","Linda","Tina","Mira","Alma"]
]
const LATVIAN=[
	["Zane","Līga","Inese","Liene","Elza","Dace","Aija","Marta","Ilze","Līva","Agnese","Baiba"],
	["Anda","Laima","Ieva","Māra","Anita","Irita","Vija","Gunta","Dina","Maija","Laila","Rūta"]
]
static var _routes:Dictionary={}

static func _shuffle(values:Array,rng:RandomNumberGenerator) -> Array:
	var mixed=values.duplicate()
	for i in range(mixed.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=mixed[i]
		mixed[i]=mixed[j]
		mixed[j]=tmp
	return mixed

## Menu language never changes the language of a radio exercise.
@warning_ignore("unused_parameter")
static func make(leg:int,risk:int,en:bool,rng:RandomNumberGenerator) -> Dictionary:
	if leg<0 or leg>4 or risk not in [0,1] or rng==null:return {}
	if _routes.is_empty():
		var bank=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
		if not bank is Array:return {}
		for story in bank:
			var key=2*int(story.leg)+int(story.risk)
			if not _routes.has(key):_routes[key]=[]
			_routes[key].append(story)
	var options=_routes.get(2*leg+risk,[])
	if options.is_empty():return {}
	var story=options[rng.randi_range(0,options.size()-1)]
	# The two stories on each route have disjoint rosters. Choosing a fresh
	# story therefore changes the recipient even across consecutive flights.
	var pool=LATVIAN if story.domain=="lv" else NAMES
	var contacts=_shuffle(pool[int(story.pool)],rng).slice(0,3)
	var cols:Array[String]=[]
	cols.assign(_shuffle(contacts,rng))
	var wanted=rng.randi_range(0,2)
	var clue=story.reports[wanted]
	var terms={"name":contacts[wanted],"item":clue.item}
	var lines=PackedStringArray()
	for i in _shuffle([0,1,2],rng):
		lines.append(story.reports[i].line.format({"name":contacts[i]}))
	lines.append(clue.question)
	var answers:Array[String]=[]
	answers.assign(story.answers)
	return {
		"id":story.id,"domain":story.domain,"title":story.title,"task":" ".join(lines),"report":wanted,
		"hint":story.hint,"reason":clue.reason.format(terms),"cols":cols,"correct":cols.find(terms.name),
		"prompt":story.prompt.format(terms),"ask":story.ask,"answers":answers,"tip":story.tip,
		"why":story.why,"payoff":story.payoff.format(terms)
	}
