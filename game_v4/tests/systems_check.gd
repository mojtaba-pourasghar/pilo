extends Node
## TASK_42 row 2 / Q121 headless: a level's shared systems and its being free of the life economy are two separate things.
##   godot --headless --path game_v4 res://tests/systems_check.tscn
var _n := 0
var _fails := 0


func ok(c: bool, m: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + m)


func _level(id: String) -> Node:
	var l: Node = load("res://scripts/level.gd").new()      # (not added to the tree: only its data and its two questions are used)
	l.level_id = id
	l.data = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % id))
	return l


func _ready() -> void:
	Economy._ensure()
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		var l := _level(id)
		ok(not l.lives_on(), "%s is free of the life economy" % id)
		for s in l.SHARED_SYSTEMS:
			ok(l.has_system(s), "%s has the shared system %s (l1 = all)" % [id, s])
		l.free()
	for id in ["ch01_l2_a", "ch01_l2_b"]:
		var l := _level(id)
		ok(l.lives_on(), "%s costs lives (rule 6)" % id)
		l.data["systems"] = ["camera"]
		ok(l.has_system("camera") and not l.has_system("scarcity"), "%s: only what its data lists is on" % id)
		l.data["systems"] = l.SHARED_SYSTEMS
		ok(l.has_system("scarcity") and l.lives_on(), "%s: with every shared system it still costs lives" % id)
		l.free()
	print("systems_check: %d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
