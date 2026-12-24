extends RefCounted
## All player-facing text and quest steps, read from story.json.

const PATH := "res://story.json"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("Cannot read %s" % PATH)
	return _data


static func text(key: String) -> String:
	return data().get("ui", {}).get(key, key)


## Steps of every chapter in play order.
static func steps() -> Array:
	var all := []
	for chapter: Dictionary in data().get("chapters", []):
		all.append_array(chapter["steps"])
	return all
