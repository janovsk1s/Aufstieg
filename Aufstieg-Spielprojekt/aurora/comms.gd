extends RefCounted

## Each flight gets its own copy. Keep the four fragments in reading order
## here so the flight controller can shuffle them without changing the key.
const SOURCE="res://aurora/comms.json"

static func all() -> Array:
	var rows=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	if not rows is Array:return []
	# Godot reads JSON numbers as floats. Match integer level filters and keys.
	for row in rows:
		row.level=int(row.level)
	return rows
