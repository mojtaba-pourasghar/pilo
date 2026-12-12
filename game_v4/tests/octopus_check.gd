extends Node
## TASK_40 row 4 (rule 4/21/26) headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/octopus_check.tscn
## The octopus of the pond's lair guards key 1: coming near wakes him (the tell), his arm seizes the hero and the air runs down faster than
## usual (reed or not); with the blade three timed cuts on the mist rings free him (a cut out of time frees nothing), the octopus withdraws
## in ink (he is never hurt, the arm never cut), key 1 is then free; without the blade five arrows at his eyes do the same.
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


func _level() -> Node:
	OS.set_environment("LEVEL", "ch01_l1_b")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/octo_check.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/octo_check_deeds.json")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	return l


func _hold(h: HeroBody, at: Vector2, n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		h.global_position = at
		h.velocity = Vector2.ZERO


func _ready() -> void:
	for round in 2:
		var with_blade := round == 0
		var l: Node = _level()
		await _frames(40)
		var h: HeroBody = l.hero
		var o: Node2D = get_tree().get_first_node_in_group("l1_octo")
		ok(o != null, "round %d: the octopus lurks in the pit of the pond" % round)
		var key: Node2D = null
		for k in get_tree().get_nodes_in_group("l1_ckey"):
			if int(k.get("slot")) == 1:
				key = k
		ok(key != null and absf(key.global_position.x - o.global_position.x) < 320.0 and key.global_position.y > 1500.0, "key 1 lies in the niche of the lair, at the bottom of the pit (x %.0f, y %.0f)" % [key.global_position.x, key.global_position.y])
		h.reed = true
		l.l1["reed"] = true
		h.blade = with_blade
		if round == 0:                                       # reaching straight for the key does not take it: it wakes him
			h.global_position = key.global_position + Vector2(0, -20)
			await _frames(30)
			ok(not bool(l.l1.get("key1", false)) and String(o.get("state")) in ["wind", "held"], "a hand on the key while he lurks: no key, the arm comes (%s)" % o.get("state"))
			o.call("_let_go")
			o.set("state", "lurk")
		await _hold(h, Vector2(5600, 1000), 2)
		h.global_position = key.global_position + Vector2(90, -120)     # next to the key, down in the pit, in the water
		h.velocity = Vector2.ZERO
		await _frames(10)
		var guard := 0
		while o.get("state") != "wind" and guard < 200:
			guard += 1
			h.global_position = key.global_position + Vector2(90, -120)
			h.velocity = Vector2.ZERO
			await _frames(1)
		ok(o.get("state") == "wind", "coming near: his eyes open, the tell (state %s)" % o.get("state"))
		guard = 0
		while o.get("state") != "held" and guard < 300:
			guard += 1
			await _frames(1)
		ok(o.get("state") == "held" and h.grip_drain > 1.0, "his arm seizes him; the air runs down fast (drain %.1f)" % h.grip_drain)
		var b0 := h.breath
		await _frames(120)
		ok(h.breath < b0 - 1.5, "with the reed on, the air still runs down while held (%.1f -> %.1f in 1 s)" % [b0, h.breath])
		var arm_there := o.get_node_or_null("../" + o.name) != null
		if with_blade:
			var rings := get_tree().get_nodes_in_group("l1_bladeable")
			ok(rings.size() == 3, "three rings of mist hold the arm (%d)" % rings.size())
			# a cut out of time: when no ring is lit nothing is cut
			o.set("_ht", 2.35 * 0.0 + 0.7)                      # (the gap between window 0 and window 1: phase 0.7 -> 0.7 - 0 = out of 0.15..0.6 and 0.7-0.8 <0)
			await _frames(1)
			var any_lit := false
			for r in rings:
				if r.call("active"):
					any_lit = true
			ok(not any_lit, "between two windows no ring is lit")
			h.slash_t = 0.0
			ok(not h.slash(), "a cut out of time cuts nothing")
			for i in 3:
				o.set("_ht", 0.8 * float(i) + 0.3)              # the middle of ring i's window
				await _frames(1)
				var lit: Node = null
				for r in rings:
					if int(r.get("idx")) == i:
						lit = r
				ok(bool(lit.call("active")), "ring %d lights up in its slot" % i)
				h.slash_t = 0.0
				ok(h.slash(), "the timed cut %d frees a ring" % (i + 1))
				await _frames(2)
			ok(o.get("state") == "gone" and h.grip_drain == 0.0, "the third ring: he lets go and withdraws in ink (state %s)" % o.get("state"))
		else:
			for i in 4:
				o.call("hit")
			ok(o.get("state") == "held", "four arrows: he still holds")
			o.call("hit")
			ok(o.get("state") == "gone" and h.grip_drain == 0.0, "the fifth arrow at the eyes: he lets go and withdraws")
		ok(is_instance_valid(o), "the octopus is unhurt (he only withdrew; nothing was cut off)")
		await _frames(30)
		h.global_position = key.global_position + Vector2(0, -10)
		h.velocity = Vector2.ZERO
		await _frames(30)
		ok(bool(l.l1.get("key1", false)), "key 1 is his")
		l.queue_free()
		await _frames(5)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
