extends RefCounted

## Assessment forms stay separate from the teaching and sprint banks.
## IDs survive translations and reordering. Never reuse a retired form ID.
## A string is in the task language. Pairs contain German and English.
const SOURCE="res://learning/check_bank.json"

static func _text(value,english:bool) -> String:
	return value[int(english)] if value is Array else value

static func all(english:bool,source_path=SOURCE) -> Array:
	# Each caller receives independent dictionaries. The first option is
	# the key before shuffling, never the default display position.
	var bank=JSON.parse_string(FileAccess.get_file_as_string(source_path))
	if not bank is Array:return []
	for skill in bank:
		skill.title=_text(skill.title,english)
		skill.practice=_text(skill.practice,english)
		for item in skill.variants:
			for field in ["prompt","ask","why"]:
				item[field]=_text(item[field],english)
			for i in item.options.size():
				item.options[i]=_text(item.options[i],english)
	return bank
