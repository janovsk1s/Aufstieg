extends RefCounted

## English is an optional presentation layer. The German content remains the
## source of IDs, answer keys, deadlines, numeric tolerances and score data.
## Never run player text, names or saved drafts through the UI dictionary.
var english=false
var labels={}
var gates={}
var missions={}
var practice={}
var original_cards={}
var original_reviews={}
var original_rows=[]
var original_pairs={}

func setup(game,enabled:bool):
	original_cards=game.cards
	original_reviews=game.alt
	original_rows=game.syllabus
	original_pairs=game.praxis.pairs
	select(game,enabled)

func select(game,enabled:bool):
	english=enabled
	if not english:
		game.cards=original_cards
		game.alt=original_reviews
		game.syllabus=original_rows
		game.praxis.pairs=original_pairs
		return
	if labels.is_empty():
		labels=load_table("labels")
		gates=load_table("gates")
		missions=load_table("missions")
		practice=load_table("practice")
	game.cards=original_cards.duplicate()
	game.alt=original_reviews.duplicate()
	for id in missions:
		var record=missions[id]
		game.cards[id]=original_cards[id].merged(record.case_text,true)
		game.alt[id]=original_reviews[id].merged(record.recall,true)
	game.syllabus=original_rows.duplicate()
	game.praxis.pairs=original_pairs.duplicate()
	for i in original_rows.size():
		var topic=original_rows[i]
		if topic.id not in practice:continue
		var copy=practice[topic.id]
		game.syllabus[i]=topic.merged({"topic":copy.topic,"gap":copy.gap},true)
		game.praxis.pairs[topic.id]=original_pairs[topic.id].merged({"change":copy.change,"reason":copy.reason},true)

func load_table(name:String):
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://i18n/"+name+".en.json"))
	return data if data is Dictionary else {}

func text(source:String) -> String:
	return labels.get(source,source) if english else source

# Only substitute known game-authored parts. The player's own answer may be
# in any language, even when it happens to contain words in our dictionary.
func journal_answer(entry):
	var saved=entry.antwort
	if not english or entry.id not in missions:return saved
	var source=original_cards[entry.id]
	var words=missions[entry.id]
	match entry.phase:
		"Vermutung","Übung":
			var field="choices" if entry.phase=="Vermutung" else "opts"
			var slot=source[field].find(saved)
			if slot>=0:return words.case_text[field][slot]
		"Abruf":
			for pair in [[source,words.case_text],[original_reviews[entry.id],words.recall]]:
				for i in 3:
					var prefix=pair[0].review+"\n"+pair[0].answers[i]+"\n"
					if saved.begins_with(prefix):
						return pair[1].review+"\n"+pair[1].answers[i]+"\n"+saved.trim_prefix(prefix)
		"Transfer":
			if entry.ergebnis!="Zahl falsch":
				var suffix="\nSelbstkontrolle   "
				var pos=saved.rfind(suffix)
				if pos>=0:return saved.left(pos)+text(suffix)+saved.substr(pos+suffix.length())
	return saved
