class_name Quality
extends RefCounted
## The "low quality" option for phones (TASK_09 item 5): fewer particles, no foreground layer, no living scenery,
## no rim light. On when the player picks it (user://settings.cfg, [game] quality="low") or QUALITY=low (tests).
## Not measured on a phone: the owner must try the Android build (nothing here is called "smooth on mobile").

static var low: bool = _read()


static func _read() -> bool:
	if OS.get_environment("QUALITY") == "low":
		return true
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		return String(cf.get_value("game", "quality", "normal")) == "low"
	return false


static func set_low(v: bool) -> void:
	low = v
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("game", "quality", "low" if v else "normal")
	cf.save("user://settings.cfg")
