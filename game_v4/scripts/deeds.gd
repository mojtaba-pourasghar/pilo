class_name Deeds
extends RefCounted
## The deeds of the old world (TASK_10; docs/SCENARIO.md §3): what the young grandfather does in a level's OLD part
## (CH01_LV01_A) changes its NEW part (CH01_LV01_B). One way only: B never changes A. Stored in user://deeds.json
## as {"root_bridge": true, "egg_opened": true}; nothing is set until the old part has been played, so by default
## the new part runs WITHOUT its deed (a longer, harder way, never a dead end).
## Tests: DEEDS_PATH=<file> keeps them out of the real save; DEEDS=none|root_bridge,egg_opened overrides the file.

const DEFAULT_PATH := "user://deeds.json"


static func _path() -> String:
	var p := OS.get_environment("DEEDS_PATH")
	return p if p != "" else DEFAULT_PATH


static func all() -> Dictionary:
	var ov := Dev.env("DEEDS")
	if ov != "":
		var d := {}
		if ov != "none":
			for k in ov.split(","):
				d[k.strip_edges()] = true
		return d
	if not FileAccess.file_exists(_path()):
		return {}
	var f := FileAccess.open(_path(), FileAccess.READ)
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


static func has(key: String) -> bool:
	return bool(all().get(key, false))


static func set_done(key: String) -> void:
	var d := all()
	if Dev.env("DEEDS") != "":
		d = {}
		var f0 := FileAccess.open(_path(), FileAccess.READ) if FileAccess.file_exists(_path()) else null
		if f0 != null:
			var v: Variant = JSON.parse_string(f0.get_as_text())
			d = v if v is Dictionary else {}
	d[key] = true
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


## (Q168: the owner's test menu) switches one deed on or off in the save
static func set_value(key: String, on: bool) -> void:
	if on:
		set_done(key)
		return
	var d := all()
	d.erase(key)
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


static func clear() -> void:
	if FileAccess.file_exists(_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path()))
