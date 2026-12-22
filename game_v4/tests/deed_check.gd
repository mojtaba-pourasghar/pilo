extends Node
## Row 20 of the baseline (rule 2): what the OLD part (A) does is SEEN in the NEW part (B). Headless:
##   LEVEL=ch01_l1_b godot --headless --path game_v4 --fixed-fps 60 res://tests/deed_check.tscn     (an A id checks its B pair)
## For every deed listed in B's data: B is opened without it and with it; the pictures standing in the level must differ. That B can be FINISHED
## without the deed is the robot's job (tests/l1_bot.gd with DEEDS=none).
var _n := 0
var _fails := 0


func ok(c: bool, m: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + m)


## which picture stands how often, counting only what can be seen
func _signature(n: Node, into: Dictionary) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is Sprite2D and (n as Sprite2D).texture != null and (n as Sprite2D).modulate.a > 0.05:
		var key := (n as Sprite2D).texture.resource_path
		if key != "":
			into[key] = int(into.get(key, 0)) + 1
	if n is CollisionShape2D and (n as CollisionShape2D).one_way_collision:
		var key2 := "board"                               # (TASK_48 L5-B: the deed adds bark handholds: code-drawn boards, no sprite)
		into[key2] = int(into.get(key2, 0)) + 1
	for c in n.get_children():
		_signature(c, into)


func _open(id: String, deeds: String) -> Dictionary:
	OS.set_environment("LEVEL", id)
	OS.set_environment("DEEDS", deeds)
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	for i in 90:
		await get_tree().physics_frame
	var sig := {}
	_signature(l, sig)
	l.queue_free()
	for i in 5:
		await get_tree().physics_frame
	return sig


func _ready() -> void:
	var id := OS.get_environment("LEVEL")
	if id == "":
		id = "ch01_l1_b"
	id = id.trim_suffix("_a") + "_b" if id.ends_with("_a") else id
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("KEY_SEED", "1")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/deed_check.json")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/deed_check_progress.json")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % id))
	var deeds: Array = (data.get("deeds", {}) as Dictionary).keys()
	ok(not deeds.is_empty(), "%s lists at least one deed of its old part" % id)
	var without := await _open(id, "none")
	for d in deeds:
		var with_it := await _open(id, String(d))
		var diff := []
		for k in without.keys() + with_it.keys():
			if int(without.get(k, 0)) != int(with_it.get(k, 0)) and not diff.has(k.get_file()):
				diff.append(k.get_file())
		ok(not diff.is_empty(), "deed %s is seen in %s (%s)" % [d, id, ", ".join(diff.slice(0, 5))])
	print("deed_check: %d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
