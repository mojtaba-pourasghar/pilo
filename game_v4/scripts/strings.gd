class_name Strings
extends RefCounted
## Persian texts (CLAUDE.md rule 11): data/strings_fa.json.

static var _d: Dictionary = {}


static func t(key: String) -> String:
	if _d.is_empty():
		var f := FileAccess.open("res://data/strings_fa.json", FileAccess.READ)
		_d = JSON.parse_string(f.get_as_text()) if f else {}
	var v := String(_d.get(key, key))
	var chosen := Profile.hero_name()
	return v if chosen == "آرسام" else v.replace("آرسام", chosen)


## The text exactly as in the file (no hero-name replacement) - for the name list itself.
static func raw(key: String) -> String:
	t("")
	return String(_d.get(key, key))
