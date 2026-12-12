class_name Strings
extends RefCounted
## Persian texts (CLAUDE.md rule 11): data/strings_fa.json.

static var _d: Dictionary = {}
static var _used: Dictionary = {}     ## STRINGS_USED=<file>: every key a run asked for is written there (TASK_41 row 6: the lines really shown, for the voice recording)


static func t(key: String) -> String:
	if _d.is_empty():
		var f := FileAccess.open("res://data/strings_fa.json", FileAccess.READ)
		_d = JSON.parse_string(f.get_as_text()) if f else {}
	var v := String(_d.get(key, key))
	if key != "" and not _used.has(key) and OS.get_environment("STRINGS_USED") != "":
		_used[key] = true
		var f2 := FileAccess.open(OS.get_environment("STRINGS_USED"), FileAccess.WRITE)
		f2.store_string(JSON.stringify(_used.keys()))
	var chosen := Profile.hero_name()
	return v if chosen == "آرسام" else v.replace("آرسام", chosen)


## The text exactly as in the file (no hero-name replacement) - for the name list itself.
static func raw(key: String) -> String:
	t("")
	return String(_d.get(key, key))
