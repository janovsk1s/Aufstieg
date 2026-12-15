extends RefCounted

const Trace=preload("res://learning/answer_journal.gd")

## Each bank entry is [question, answer, alternative, alternative, explanation,
## optional exact number]. Options are permuted independently of the course.
## This practice history is deliberately separate from seals, exams and the
## reserved review questions in more_*.json.
const Trainer=preload("res://sprint/trainer.gd")
const PACE=["Locker","Flow","Rush"]
const SPEED=[14.,20.,25.]
const GAPS=[1,3,7,14,30]
const FIRST=["ma0","en0","de1","bw0","ma2"]
const MIX=["ma","en","de","bw"]
const SKINS=["Neon","Glut","Kobalt","Flieder"]
const TARGETS=[0,1,3,6]
const LIGHT=["Mittag","Abend","Nacht"]
const OPTIONS={"pace":1,"subject":"","assist":false,"sky":0,"suit":0,"recall":false,"signals":true}
# Keep the original word limits on completed and interrupted pre-2.3.1
# tasks. Their explanations and hints refer to the former draft lengths.
const PREVIOUS={
	"de10.0":{"item":["In einer Probe sind 300 bis 360 Wörter verlangt. Du hast 278. Wie viele fehlen zum Minimum?","22","82","32","Die Untergrenze ist 300. Ergänze mindestens 22 inhaltlich sinnvolle Wörter und prüfe dann den Gesamtumfang.",22],"hints":["82 Wörter fehlen bis zur Obergrenze von 360. Gefragt ist die Untergrenze.","Mit 32 weiteren Wörtern wärst du schon bei 310."]},
	"de10.2":{"item":["Ein Text hat 432 Wörter. In der Probe sind höchstens 405 erlaubt. Wie viele musst du mindestens streichen?","27","17","37","Die Obergrenze liegt 27 Wörter unter dem Entwurf. Kürze Wiederholungen und erhalte die verlangten Inhalte.",27],"hints":["Nach 17 Streichungen blieben 415 Wörter. Das sind noch zehn zu viel.","Mit 395 Wörtern wärst du unter der Grenze. Zehn Streichungen könntest du sparen."]}
}
# New practice questions were first released in 2.3.1. Reopen their
# original text and distractors when reviewing an older attempt.
const PRACTICE_231={
	"ma0.7":{"item":["Ein Laden verkauft x Stück zu je 8 €. Seine Kosten sind K(x) = 60 + 2x + 0,01x² in Euro. Welcher Gewinn bleibt bei 20 Stück?","56 €","60 €","104 €","Erlös E(20) = 160 €. Die Kosten betragen 60 + 40 + 4 = 104 €. Gewinn G = E − K, also 56 €.",56],"hints":["Der quadratische Kostenanteil beträgt noch 4 €.","104 € sind die Kosten, noch kein Gewinn."]},
	"ma5.5":{"item":["Die Höhe eines Wasserstrahls über dem Boden ist h(t) = −t² + 3t + 4 in Metern. Nach wie vielen Sekunden trifft er den Boden?","4 s","−1 s","3 s","Setze h(t) = 0. Aus −(t − 4)(t + 1) = 0 erhältst du 4 und −1. Nur 4 liegt nach dem Start.",4],"hints":["Die negative Zeit liegt vor dem Start.","Bei drei Sekunden sind es noch vier Meter."]},
	"ma12.6":{"item":["Ein Tank erhält 3 Minuten lang je 4 l und verliert dann 2 Minuten lang je 5 l. Wie groß ist die Nettoänderung mit Vorzeichen?","2 l","22 l","−2 l","Zufluss ist positiv, Abfluss negativ. Das orientierte Integral der Rate ergibt 3 × 4 − 2 × 5 = 2 Liter.",2],"hints":["22 Liter zählen beide Bewegungen mit positivem Betrag.","Die größere Teilmenge ist der Zufluss."]},
	"de6.3":{"item":["In einer Teambesprechung reden zwei Personen durcheinander. Welche Formulierung gibt beiden Raum und bringt die Diskussion zum Punkt?","Erst das Risiko, dann dein Vorschlag.","Wer lauter spricht, hat jetzt Vorrang.","Das Risiko habt ihr wohl geklärt.","Mit Reihenfolge und Aufgabe bekommen beide einen klaren Redeauftrag. Fasse anschließend zusammen und frage, ob du beide richtig verstanden hast."],"hints":["Lautstärke macht es schwerer, beide zu hören.","Die offene Frage wird voreilig geschlossen."]},
	"en1.3":{"item":["A town has 500 guest nights but only 200 different visitors. What was the average length of stay?","2.5 nights","0.4 nights","3 nights","Divide guest nights by visitors. 500 ÷ 200 = 2.5. An average can include a fraction even if people book whole nights.",2.5],"hints":["You divided visitors by nights.","Rounding to a whole night loses information."]},
	"en2.3":{"item":["A return train ticket costs €70. A shared car costs €108 in total, plus €12 to park. Two colleagues split the bill equally. What is the car cost per person?","60 €","54 €","66 €","First add the common costs, then split them. (€108 + €12) ÷ 2 = €60 per traveller. Check whether both prices include the return trip.",60],"hints":["The parking cost is missing.","You charged the full parking bill to each colleague."]},
	"en3.3":{"item":["A campaign gets 24 orders from 600 visits. Which percentage of visits led to an order?","4 %","2.5 %","40 %","24 ÷ 600 = 0.04. Multiply by 100 to get 4%. State the base when reporting a conversion rate.",4],"hints":["600 ÷ 24 gives 25 visits per order.","Check the decimal place when converting to a percentage."]},
	"en5.3":{"item":["A supplier quotes €12 per item for 40 items plus €80 delivery. What is the delivered cost per item?","14 €","12 €","20 €","The goods cost €480. Add €80 and divide the €560 total by 40. The delivered price is €14 each.",14],"hints":["That price excludes transport.","Divide the shipping charge across all 40 items."]}
}
var library={}
var hints={}
var profile={}
var game
var lang=preload("res://i18n/language.gd").new()
var archived_232={}
var draw:=RandomNumberGenerator.new()

func setup(g,locale=null):
	game=g
	if locale:lang=locale
	library=JSON.parse_string(FileAccess.get_file_as_string("res://sprint/fragen.json"))
	hints=JSON.parse_string(FileAccess.get_file_as_string("res://sprint/irrwege.json"))
	archived_232=JSON.parse_string(FileAccess.get_file_as_string("res://sprint/archiv232.json"))
	draw.randomize()
	var initial={"runs":0,"best":0,"total":0,"cells":0,"clean":0,"skills":{},"history":[],"config":{},"current":{},"last":{},"records":{}}
	if not g.s.has("sprint"):g.s.sprint={}
	profile=g.s.sprint
	profile.merge(initial)
	profile.merge({"bookmarks":[],"practice":{},"practice_cfg":{"subject":"","known":false},"last_practice":{}})
	if not profile.bookmarks is Array:profile.bookmarks=[]
	profile.bookmarks=profile.bookmarks.filter(valid_bookmark)
	profile.practice_cfg.merge({"subject":"","known":false})
	if profile.practice_cfg.subject not in MIX:profile.practice_cfg.subject=""
	profile.config.merge(OPTIONS)
	for k in ["pace","sky","suit"]:profile.config[k]=int(profile.config[k])
	if profile.config.subject!="" and not profile.config.subject in MIX:profile.config.subject=""
	for lap in [profile.current,profile.practice]:
		if lap.is_empty():continue
		for key in ["seed","score","cells","best_chain","clean","hits","combo","charge","perfect","races","wins"]:
			lap[key]=int(lap.get(key,0))
		if lap.get("continuous",false):
			for key in ["blocks","n","solved","guesses","skipped","reviews","slow"]:lap[key]=int(lap.get(key,0))
		if lap.has("question"):
			for key in ["variant","correct"]:lap.question[key]=int(lap.question[key])
	# Upgrade earlier sprint entries once so that "guessed" can be edited
	# even after playing in the other, independent save slot.
	for i in profile.history.size():
		var row=profile.history[i]
		if not row.has("token"):row.token=int(profile.total)-profile.history.size()+i+1
		var m=profile.skills.get(row.id,{})
		if not m.has("token") or int(row.token)>int(m.token):
			m.token=int(row.token)
			if m.get("weak",false):m.reason="guess" if row.guess else ("skip" if row.get("skipped",false) else "miss")
	if profile.current.has("feedback") and not profile.current.feedback.has("token"):
		profile.current.feedback.token=int(profile.total)

func valid_bookmark(value):
	if not value is String or value.get_slice_count(".")!=2:return false
	var id=value.get_slice(".",0)
	var pos=value.get_slice(".",1)
	if id not in library or not pos.is_valid_int():return false
	return str(int(pos))==pos and int(pos)>=0 and int(pos)<library[id].size()

func toggle_bookmark(id,variant):
	var key=id+"."+str(int(variant))
	if not valid_bookmark(key):return
	if key in profile.bookmarks:profile.bookmarks.erase(key)
	else:profile.bookmarks.append(key)

func outstanding(subject=""):
	var n=0
	for key in profile.skills:
		if subject!="" and not key.begins_with(subject):continue
		var m=profile.skills[key]
		if m.weak or int(m.due)<=game.stamp:n+=1
	return n

# English starts new runs on math. Choosing a subject in one language
# must not replace the other language's preference or a saved run.
func sprint_subject():
	if not lang.english:return profile.config.subject
	var subject=profile.config.get("subject_en","ma")
	return subject if subject in MIX or subject=="" else "ma"

func practice_options():
	if not lang.english:return profile.practice_cfg
	if not profile.get("practice_en") is Dictionary:
		profile.practice_en={"subject":"ma","known":false}
	var cfg=profile.practice_en
	cfg.merge({"subject":"ma","known":false})
	if cfg.subject!="" and cfg.subject not in MIX:cfg.subject="ma"
	return cfg

func create_run(continuous:=false):
	var initial=profile.total==0 and not continuous
	var lap={"seed":int(draw.randi()),"first":initial,"results":[],"subject":sprint_subject(),
		"score":0,"cells":0,"best_chain":0,"clean":0,"hits":0,"combo":0,"charge":0,"perfect":0,
		"assist":profile.config.assist,"races":0,"wins":0}
	if continuous:
		var cfg=practice_options()
		lap.subject=cfg.subject
		lap.merge({"continuous":true,"known":cfg.known and Trainer.overview(self,cfg.subject).known>=3,
			"blocks":0,"n":0,"solved":0,"slow":0,"guesses":0,"skipped":0,"reviews":0,"elapsed":0.,"right_seconds":0.})
		profile.practice=lap
	else:profile.current=lap
	return lap

func next_block(lap):
	lap.blocks+=1
	lap.results=[]
	lap.seed=int(draw.randi())

func end_practice():
	var lap=profile.practice
	if lap.is_empty():return
	if lap.n>0:
		var summary={"day":game.day}
		for key in ["n","solved","slow","guesses","skipped","reviews","elapsed","right_seconds","subject","score","cells","best_chain","blocks","known"]:
			summary[key]=lap[key]
		profile.last_practice=summary
	profile.practice={}

func subject_label(subject):
	return lang.text(game.NAMES.get(subject,"Alle Fächer"))

func pick_topic(lap):
	var route=lap.subject
	var index=lap.results.size()
	var ids=[]
	for prev in lap.results:ids.append(prev.id)
	var current=""
	var high=-INF
	var recent=[]
	for n in mini(2,profile.history.size()):
		recent.append(profile.history[profile.history.size()-1-n].id)
	var order_start=int(lap.seed)%4
	var primary=MIX[(index+order_start)%4]
	var subjects_done=ids.map(func(k):return k.left(2))
	for id in library:
		var subject=id.left(2)
		if route!="" and subject!=route:continue
		if id in recent:continue
		var data=profile.skills.get(id,{})
		if id in ids and (not data.get("weak",false) or ids.count(id)>1):continue
		var value=draw.randf()*3.
		if route=="" and not subject in subjects_done:value+=11.
		if subject==primary:value+=3.
		if game.days_to_exam(subject)<=21:value+=4.
		# Favor the concepts used in currently open and previously difficult cases.
		if game.open_case(id):value+=3.
		if game.mark(id).get("assist",false):value+=3.
		if data.is_empty():
			# One slot can introduce a new concept despite a large review queue.
			# Recent mistakes retain priority even in that slot.
			if index==2 and not lap.first:value+=69.
			value+=36.-minf(8.,game.bank[subject].find(id)*.6)
			if lap.first and route=="" and id==FIRST[index]:value+=28.
			if lap.first and route!="" and id==game.bank[subject][index]:value+=28.
		elif data.weak:
			value+=110.+minf(9.,game.stamp-int(data.last))
		elif int(data.due)<=game.stamp:
			value+=76.+minf(18.,game.stamp-int(data.due))
		else:
			value-=float(data.due)-game.stamp
			value-=int(data.total)*.75
		if value>high:
			high=value
			current=id
	return current

func deal(lap):
	if lap.has("question"):return lap.question
	var choice=Trainer.select(self,lap) if lap.get("continuous",false) else {}
	var id=choice.id if not choice.is_empty() else pick_topic(lap)
	var skill=profile.skills.get(id,{})
	var variant=(int(skill.get("variant",-1))+1)%library[id].size()
	if choice.has("variant"):variant=int(choice.variant)
	var data=library[id][variant]
	var order=[1,2,3]
	for i in [2,1]:
		var swap=draw.randi_range(0,i)
		var prev=order[i]
		order[i]=order[swap]
		order[swap]=prev
	var note="Neu"
	if not skill.is_empty():
		note="Noch einmal" if skill.weak else ("Heute fällig" if int(skill.due)<=game.stamp else "Zusatzrunde")
	lap.question={"id":id,"variant":variant,"text":data[0],"options":[data[order[0]],data[order[1]],data[order[2]]],
		"correct":order.find(1),"why":data[4],"cue":note,"draft":"","revealed":false}
	if not choice.is_empty():
		lap.question.cue=choice.cue
		lap.question.reason=choice.reason
	if data.size()==6:
		lap.question["number"]=float(data[5])
		lap.question.unit=unit_of(data[1])
	return lap.question

static func unit_of(formatted:String):
	if formatted.ends_with("°"):return "°"
	if formatted.begins_with("€"):return "€"
	if formatted.ends_with("%"):return "%"
	if not formatted.contains(" "):return ""
	var suffix=formatted.get_slice(" ",formatted.get_slice_count(" ")-1)
	return "" if numeric(suffix)!=null else suffix

static func parse_entry(value:String,unit:String):
	var v:=value.strip_edges().trim_prefix("Um ").trim_prefix("Nach ")
	if unit=="€":v=v.trim_prefix("€")
	if not unit.is_empty() and v.ends_with(unit):v=v.trim_suffix(unit)
	return numeric(v)

## Auto-submit only complete decimal entries. Leave partial signs and
## decimal separators alone, also when the expected answer is zero.
static func matches_number(raw:String,expected:float,tolerance:=.00001):
	var clean=raw.strip_edges()
	if clean.is_empty() or not clean.right(1).is_valid_int() or "e" in clean.to_lower():return false
	var parsed=numeric(clean)
	return parsed!=null and absf(parsed-expected)<tolerance

static func numeric(v:String):
	var string:=v.strip_edges().replace(",",".").replace("−","-").replace(" ","").replace(" ","")
	if string.is_empty() or not string.is_valid_float() or not is_finite(string.to_float()):return null
	return string.to_float()

## Score a response exactly once. A same-day repeat cannot extend the interval.
## Inaccurate or self-flagged guesses have priority after two other concepts.
func commit(lap,lane:int,input:String=""):
	if lap.has("feedback"):return lap.feedback
	var q=lap.question
	var typed=input!=""
	var skipped=lane==-2 and not typed
	var ok=lane==int(q.correct)
	if skipped:lane=-1
	elif typed:
		var number=parse_entry(input,q.get("unit",""))
		if not q.has("number") or number==null or q.revealed:return {}
		ok=absf(number-q.number)<.00001
		lane=int(q.correct) if ok else -1
	elif lane<0 or lane>2:return {}
	var id=q.id
	if lap.get("continuous",false):profile.bookmarks.erase(id+"."+str(int(q.variant)))
	var m=profile.skills.get(id,{"total":0,"stage":0,"due":0,"last":-1,"later":0,"hits":0,"miss":0})
	var later=int(m.last)>=0 and int(m.last)<game.stamp and game.stamp>=int(m.due)
	if ok:
		m.hits=int(m.hits)+1
		if later:
			m.stage=mini(GAPS.size()-1,int(m.stage)+1)
			m.later=int(m.later)+1
		if int(m.total)==0 or later or m.get("weak",false):
			m.due=game.stamp+GAPS[int(m.stage)]
		m.weak=false
	else:
		m.weak=true
		m.stage=0
		m.miss=int(m.miss)+1
		m.due=game.stamp+1
	m.variant=int(q.variant)
	m.last=game.stamp
	m.total=int(m.total)+1
	profile.skills[id]=m
	profile.total=int(profile.total)+1
	m.token=profile.total
	m.reason="skip" if skipped else ("miss" if not ok else "keep")
	m.slow=false
	var awarded=0
	if ok:
		awarded=200+(60 if typed else 0)
		lap.hits+=1
		lap.score+=awarded
		lap.charge=mini(6,int(lap.charge)+2)
	var entry={"id":id,"token":profile.total,"variant":int(q.variant),"day":game.day,"date":game.stamp,"correct":ok,
		"guess":false,"later":ok and later,"due":m.due,"typed":typed,"awarded":awarded,
		"answer":"Ausgelassen" if skipped else (input if typed else q.options[lane]),"skipped":skipped,"lane":lane,"selected":q.options[int(q.correct)]}
	var edition_key=id+"."+str(int(q.variant))
	var current=library[id][int(q.variant)]
	entry["edition"]=int(q.get("text","")==current[0])
	if edition_key in PRACTICE_231:
		entry.edition=2 if q.get("text","")==current[0] and current[1] in q.options else 1
	if edition_key in archived_232:entry.edition=1 if from_232(q,edition_key) else 2
	if not ok and not skipped:entry["hint"]=diagnosis(entry)
	var key_id="gate/"+edition_key
	var prior_version=(edition_key in archived_232 or edition_key in PRACTICE_231) and entry.edition==1
	var clock=null
	if prior_version and "answer_log" in game:clock=game.answer_log.seconds(key_id)
	Trace.mark(game,"legacy/"+edition_key if prior_version else key_id,ok,clock,q.has("number") and q.get("revealed",false),
		{"kind":"skip" if skipped else "answer","review":later,"choice":lane if not typed else null,"instant_mode":q.has("number")})
	lap.feedback=entry
	lap.results.append(entry)
	profile.history.append(entry)
	while profile.history.size()>300:profile.history.pop_front()
	return entry

# A live question from 2.3.2 can keep the same stem, answer and id after
# an alternative changed. Match all three options before attaching a hint.
func from_232(row,key):
	if key not in archived_232:return false
	if row.has("edition"):return int(row.edition)<2
	if row.has("options"):
		var record=archived_232[key].item
		return row.get("text","")==record[0] and record[2] in row.options and record[3] in row.options
	return row.has("selected") or row.has("date")

func item_for(row):
	var key=row.id+"."+str(int(row.variant))
	if from_232(row,key):return archived_232[key].item
	if int(row.get("edition",0))==0 and key in PREVIOUS:return PREVIOUS[key].item
	if int(row.get("edition",2))==1 and key in PRACTICE_231:return PRACTICE_231[key].item
	return library[row.id][int(row.variant)]

# A live question, a practice pair and an archived result share id + variant.
# The shuffled order, the score and any typed text stay in the original save.
func gate_text(row):
	if not lang.english or not row.id.begins_with("ma"):return []
	var key=row.id+"."+str(int(row.variant))
	if from_232(row,key):return archived_232[key].en
	var legacy=key in PRACTICE_231 and int(row.get("edition",2))==1
	if row.has("text") and not row.has("edition") and key in PRACTICE_231:
		legacy=row.text!=library[row.id][int(row.variant)][0]
	return lang.gates.get(key+("@1" if legacy else ""),[])

func display_item(row):
	var item=item_for(row)
	var words=gate_text(row)
	if words.is_empty():return item
	var copy=words.slice(0,5)
	if item.size()==6:copy.append(item[5])
	return copy

func display_question(q):
	var words=gate_text(q)
	if words.is_empty():return q
	var bank=item_for(q)
	var options=[]
	for choice in q.options:
		var slot=bank.find(choice,1)
		if slot<1 or slot>3:return q
		options.append(words[slot])
	var view=q.duplicate()
	view.text=words[0]
	view.options=options
	view.why=words[4]
	if q.has("number"):view.unit=unit_of(words[1])
	return view

func display_answer(row):
	if row.get("skipped",false):return lang.text("Ausgelassen")
	if row.get("typed",false):return row.answer
	var words=gate_text(row)
	if words.is_empty():return row.answer
	var slot=item_for(row).find(row.answer,1)
	return words[slot] if slot in [1,2,3] else row.answer

func display_hint(row):
	if row.get("hint","").is_empty():return ""
	if gate_text(row).is_empty():return row.hint
	return diagnosis(row,true)

## Typed and selected alternative answers share the same specific hint.
func diagnosis(entry,localized:=false):
	var key=entry.id+"."+str(int(entry.variant))
	if not hints.has(key):return ""
	var original=library[entry.id][int(entry.variant)]
	var notes=hints[key]
	if from_232(entry,key):
		original=archived_232[key].item
		notes=archived_232[key].hints
	elif int(entry.get("edition",1))==0 and key in PREVIOUS:
		original=PREVIOUS[key].item
		notes=PREVIOUS[key].hints
	elif int(entry.get("edition",2))==1 and key in PRACTICE_231:
		original=PRACTICE_231[key].item
		notes=PRACTICE_231[key].hints
	if localized:
		var words=gate_text(entry)
		if not words.is_empty():notes=words.slice(5,7)
	for i in 2:
		var distractor=original[i+2]
		if entry.answer==distractor:return notes[i]
		if entry.typed:
			var number=parse_entry(entry.answer,unit_of(original[1]))
			var alternative=parse_entry(distractor,unit_of(distractor))
			if number!=null and alternative!=null and absf(number-alternative)<.00001:return notes[i]
	return ""

func mark_guess(lap):
	if not lap.has("feedback") or not lap.feedback.correct or lap.feedback.guess:return
	var entry=lap.feedback
	entry.guess=true
	var m=profile.skills[entry.id]
	if entry.later:m.later=maxi(0,int(m.later)-1)
	entry.later=false
	m.hits=maxi(0,int(m.hits)-1)
	m.miss=int(m.miss)+1
	if int(m.get("token",-1))==int(entry.token):
		m.weak=true
		m.slow=false
		m.reason="guess"
		m.stage=0
		m.due=game.stamp+1
	entry.due=m.due
	Trainer.guessed(lap,entry)
	lap.results[-1]=entry
	for i in range(profile.history.size()-1,-1,-1):
		if int(profile.history[i].token)==int(entry.token):
			profile.history[i]=entry
			break

func close_gate(lap):
	lap.erase("feedback")
	lap.erase("question")

func finish_run(lap):
	var solved=lap.results.filter(func(item):return item.correct and not item.guess).size()
	profile.runs=int(profile.runs)+1
	profile.cells=int(profile.cells)+lap.cells
	profile.clean=int(profile.clean)+solved
	var record=lap.score>profile.best
	profile.best=maxi(int(profile.best),lap.score)
	var key=lap.subject if lap.subject!="" else "mix"
	profile.records[key]=maxi(int(profile.records.get(key,0)),lap.score)
	profile.last={"solved":solved,"score":lap.score,"cells":lap.cells,"chain":lap.best_chain,"subject":lap.subject,
		"races":lap.races,"wins":lap.wins,"results":lap.results.duplicate(true),"record":record,"day":game.day,"assist":lap.assist,"hits":lap.hits}
	profile.current={}
	return profile.last

func follow_up(results):
	# A related case is a suggestion, never a way around a campaign lock.
	for wrong_first in [true,false]:
		for result in results:
			if wrong_first and result.correct and not result.guess:continue
			if game.open_case(result.id) or game.due(result.id):return result.id
			if wrong_first:return game.candidates(result.id.left(2))[0]
	return game.candidates()[0]
