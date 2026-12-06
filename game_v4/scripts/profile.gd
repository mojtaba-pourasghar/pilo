class_name Profile
extends RefCounted
## The player's profile: the hero's name. Default "آرسام"; chosen once from a fixed list (CLAUDE.md rule 4: no free typing). Every text
## through Strings.t shows the chosen name in place of the default (Strings.t does the replacement).

const OPTIONS := ["name_opt_1", "name_opt_2", "name_opt_3"]
static var _name := ""


static func _path() -> String:
	var p := OS.get_environment("PROFILE_PATH")
	return p if p != "" else "user://profile.json"


static func _load() -> void:
	if _name != "":
		return
	_name = "آرسام"
	if FileAccess.file_exists(_path()):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path()))
		if v is Dictionary and String(v.get("name", "")) != "":
			_name = String(v.name)


static func hero_name() -> String:
	_load()
	return _name


static func has_name() -> bool:
	return FileAccess.file_exists(_path())


static func set_name(n: String) -> void:
	_name = n
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify({"name": n}))
