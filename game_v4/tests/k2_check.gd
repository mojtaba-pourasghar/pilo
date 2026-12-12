extends Node
## TASK_40 row 5 (rule 3/15/16/26) headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/k2_check.tscn
## Key 2 of the cage: the seed picks one of three spaces; the carved stone on the main path lights that symbol; the arch of a space carries him there
## ; GEP-41: no teleport, a raised path; the key lies at the end of the right space, in the two others a reward and a clue; each space
## has its own painted world and obstacle (canopy: gaps + wind, hollow log: sticky stretches with a way over, falls: a curtain pouring in turns).
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _level(seed: int) -> Node:
	OS.set_environment("LEVEL", "ch01_l1_b")
	OS.set_environment("KEY_SEED", str(seed))
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/k2_check.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/k2_check_deeds.json")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	return l


func _stand(h: HeroBody, at: Vector2, n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		h.velocity = Vector2.ZERO
		h.global_position = at


func _ready() -> void:
	var seen := {}
	var seed := 0
	while seen.size() < 3 and seed < 40:
		seed += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var idx := int(rng.randi() % 3)
		if not seen.has(idx):
			seen[idx] = seed
	ok(seen.size() == 3, "the seed reaches all three stretches (seeds %s)" % str(seen))
	for idx in [0, 1, 2]:
		var l: Node = _level(int(seen[idx]))
		await _frames(40)
		var h: HeroBody = l.hero
		ok(int(l.key_spot) == idx, "seed %d: the key is in stretch %d" % [int(seen[idx]), idx])
		var key: Node2D = null
		for k in get_tree().get_nodes_in_group("l1_ckey"):
			if int(k.get("slot")) == 2:
				key = k
		ok(key != null and absf(key.global_position.x - float(L1K2.ALC_X[idx])) < 5.0 and key.global_position.y < 800.0, "key 2 lies at the end of stretch %d, on the raised path" % idx)
		var decoys := 0
		for a in get_tree().get_nodes_in_group("l1_alcove"):
			if int(a.get("idx")) != idx:
				decoys += 1
		ok(decoys == 2, "the two other stretches end in a reward and a clue (%d)" % decoys)
		var entries := 0
		var arches := 0
		for p in get_tree().get_nodes_in_group("l1_portal"):
			if bool(p.d.get("entry", false)):
				entries += 1
			else:
				arches += 1
		ok(entries == 1 and arches == 3, "one sign at the foot of the way and one arch with a symbol at each stretch (%d/%d)" % [entries, arches])
		# the ramp is walkable: put him at its foot and walk right: he must climb to the raised path and stay on it
		h.global_position = Vector2(9400, 930)
		h.velocity = Vector2.ZERO
		await _frames(5)
		for i in 240:
			h.velocity.x = 320.0
			await _frames(1)
		ok(h.global_position.y < 760.0 and h.global_position.x > 9800.0, "walking right from the foot he climbs the ramp and is up on the path (%.0f, %.0f)" % [h.global_position.x, h.global_position.y])
		# the way down: from the end of the path to the main path, no wall
		h.global_position = Vector2(11800, 700)
		h.velocity = Vector2.ZERO
		await _frames(5)
		for i in 200:
			h.velocity.x = 320.0
			await _frames(1)
		ok(h.global_position.y > 900.0 and h.global_position.x > 12100.0, "the ramp at the end brings him back to the main path (%.0f, %.0f)" % [h.global_position.x, h.global_position.y])
		l.queue_free()
		await _frames(5)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
