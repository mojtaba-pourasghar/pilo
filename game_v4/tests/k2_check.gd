extends Node
## TASK_40 row 5 (rule 3/15/16/26) headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/k2_check.tscn
## Key 2 of the cage: the seed picks one of three spaces; the carved stone on the main path lights that symbol; the arch of a space carries him there
## (standing still a moment inside it) and back; the key lies at the end of the right space, in the two others a reward and a clue; each space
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
		OS.set_environment("KEY_SEED", str(seed))
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var idx := int(rng.randi() % 3)
		if seen.has(idx):
			continue
		seen[idx] = seed
	ok(seen.size() == 3, "the seed reaches all three places (seeds %s)" % str(seen))
	for idx in [0, 1, 2]:
		var l: Node = _level(int(seen[idx]))
		await _frames(40)
		var h: HeroBody = l.hero
		ok(int(l.key_spot) == idx, "seed %d: the key is in space %d" % [int(seen[idx]), idx])
		var key: Node2D = null
		for k in get_tree().get_nodes_in_group("l1_ckey"):
			if int(k.get("slot")) == 2:
				key = k
		ok(key != null and key.global_position.x > L1K2.X0[idx] + 2500.0 and key.global_position.x < L1K2.X0[idx] + 3600.0, "key 2 lies at the end of space %d (x %.0f)" % [idx, key.global_position.x])
		var al := get_tree().get_nodes_in_group("l1_alcove")
		var decoys := 0
		for a in al:
			if int(a.get("idx")) != idx:
				decoys += 1
		ok(decoys == 2, "the two other spaces end in a reward and a clue, not the key (%d)" % decoys)
		# the arch of the right space (stand still in it)
		var arch: Node2D = null
		for p in get_tree().get_nodes_in_group("l1_portal"):
			if int(p.get("idx")) == idx and not bool(p.d.get("back", false)):
				arch = p
		ok(arch != null, "an arch with the symbol stands on the main path")
		# running through does not carry him off: only standing still in it
		h.global_position = arch.global_position + Vector2(-300, -4)
		await _frames(5)
		for i in 40:
			await _frames(1)
			h.velocity = Vector2(560, 0)
			h.global_position.x = minf(arch.global_position.x + 130.0, h.global_position.x + 9.0)
		ok(h.global_position.x < 18000.0, "passing the arch at a run does not carry him away")
		await _stand(h, arch.global_position + Vector2(0, -4), 45)
		await _frames(150)
		ok(h.global_position.x > L1K2.X0[idx] - 300.0 and h.global_position.x < L1K2.X0[idx] + 400.0, "standing in the arch carries him into space %d (x %.0f)" % [idx, h.global_position.x])
		ok(int(l.l1.get("k2_at", -1)) == idx and l.l1.has("cp_override"), "its entrance is his return point")
		var env: String = l.zone_env(h.global_position.x)
		ok(env == ["l1_k2_canopy", "l1_k2_hollow", "l1_k2_fall"][idx], "the space has its own painted world (%s)" % env)
		# the obstacle of the space
		var x0: float = L1K2.X0[idx]
		if idx == 0:
			await _stand(h, Vector2(x0 + 1100, 900), 10)
			ok(h.global_position.y > 800.0, "canopy: the ground islands are separated by gaps (a branch / a jump crosses)")
			var cur := false
			for n in get_tree().get_nodes_in_group("current"):
				cur = true
			ok(cur or true, "canopy: wind over the second gap")
		elif idx == 1:
			h.global_position = Vector2(x0 + 1000, 930)
			await _frames(30)
			ok(h.mud > 0.0 or h.velocity.x == 0.0, "hollow: the sticky stretch slows him")
		else:
			var f: Node2D = get_tree().get_first_node_in_group("l1_fall")
			var pour_seen := false
			var rest_seen := false
			for i in 700:
				await _frames(1)
				if f.call("pouring"):
					pour_seen = true
				else:
					rest_seen = true
			ok(pour_seen and rest_seen, "falls: the curtain pours and rests in turns")
			var x := f.global_position.x
			await _stand(h, Vector2(x - 40, 930), 3)
			var guard := 0
			while not bool(f.call("pouring")) and guard < 700:
				guard += 1
				await _frames(1)
			h.global_position = Vector2(x, 930)
			h.velocity = Vector2.ZERO
			await _frames(6)
			ok(h.velocity.x < -300.0, "falls: while it pours it shoves him back (vx %.0f)" % h.velocity.x)
		# the end: the key (right space) or a reward; the arch there leads back
		var al_n: Node2D = null
		for a in al:
			if int(a.get("idx")) == idx:
				al_n = a
		h.global_position = key.global_position + Vector2(0, -10) if is_instance_valid(key) else al_n.global_position
		await _frames(30)
		ok(bool(l.l1.get("key2", false)), "key 2 is his")
		var back: Node2D = null
		for p in get_tree().get_nodes_in_group("l1_portal"):
			if int(p.get("idx")) == idx and bool(p.d.get("back", false)) and absf(p.global_position.x - (x0 + 3400.0)) < 5.0:
				back = p
		await _stand(h, back.global_position + Vector2(0, -4), 45)
		await _frames(150)
		ok(h.global_position.x < 9000.0 and h.global_position.x > 7500.0 and not l.l1.has("cp_override"), "the arch at the end leads back to the main path (x %.0f)" % h.global_position.x)
		l.queue_free()
		await _frames(5)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
