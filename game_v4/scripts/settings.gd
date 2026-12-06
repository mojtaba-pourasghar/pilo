class_name Settings
extends RefCounted
## Sound / music / vibration switches (user://settings.json). "sound" mutes the master bus; the others are stored for the systems that use them.

static var _d := {}


static func _path() -> String:
	var p := OS.get_environment("SETTINGS_PATH")
	return p if p != "" else "user://settings.json"


static func _load() -> void:
	if not _d.is_empty():
		return
	_d = {"sound": true, "music": true, "vibration": true}
	if FileAccess.file_exists(_path()):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path()))
		if v is Dictionary:
			_d.merge(v, true)
	_apply()


static func get_on(key: String) -> bool:
	_load()
	return bool(_d.get(key, true))


static func toggle(key: String) -> bool:
	_load()
	_d[key] = not bool(_d.get(key, true))
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(_d))
	_apply()
	return bool(_d[key])


static func _apply() -> void:
	AudioServer.set_bus_mute(0, not bool(_d.get("sound", true)))
