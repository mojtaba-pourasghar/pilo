class_name Snd
extends RefCounted
## Safe front for the Sfx autoload: does nothing when it is absent (headless test robots run as `-s` scripts without autoloads).

static func _a() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("Sfx") if t != null else null


## tests: when `log` is not null every effect asked for is noted here (works without the Sfx autoload)
static var log: Array = []
static var log_on := false


static func play(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	if log_on:
		log.append(name)
	var a := _a()
	if a != null:
		a.call("play", name, vol_db, pitch)


static func voice(id: String) -> void:
	var a := _a()
	if a != null:
		a.call("play_voice", id)


## Like voice(), but answers whether a clip was started or queued (tests).
static func voice_ok(id: String) -> bool:
	var a := _a()
	return a != null and bool(a.call("play_voice", id))


static func voice_stop() -> void:
	var a := _a()
	if a != null:
		a.call("stop_voice")


static func ambient(env: String) -> void:
	var a := _a()
	if a != null:
		a.call("ambient", env)


static func music(name: String) -> void:
	var a := _a()
	if a != null:
		a.call("music", name)


## A looping player of an effect for a node to own (null where there is no Sfx autoload or no file).
static func loop(name: String) -> AudioStreamPlayer:
	var a := _a()
	return a.call("make_loop", name) as AudioStreamPlayer if a != null else null


static func underwater(on: bool) -> void:
	if log_on:
		log.append("underwater:%d" % int(on))
	var a := _a()
	if a != null:
		a.call("set_underwater", on)
