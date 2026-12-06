extends Node
## TASK_27 keeper checks (headless): godot --headless --path game_v4 res://tests/antlerion_check.tscn
## Antlerion's slam hurts on the floor and spares the rune platform; the three phases need three song-stone activations;
## the gate stays shut until he is freed; a column stops a wave; level 8 A's host sends only a practice wave.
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


func _ready() -> void:
	OS.set_environment("FREE_MODE", "1")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("DEEDS_PATH", "/tmp/antlerion_check_deeds.json")
	OS.set_environment("LEVEL", "ch01_l8_b")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	await _frames(20)
	var k: Antlerion = get_tree().get_first_node_in_group("keeper")
	ok(k != null and k.mode == "boss" and k.state == "calm" and l.boss_pending, "the keeper stands calm and the level waits for him to be freed")
	var h: HeroBody = l.hero
	var X0: float = float(l.data.x1)
	ok(k.tele_time > 0.85, "telegraph %.2f s" % k.tele_time)
	# phase 1: the slam
	h.global_position = Vector2(X0 + 800.0, 960.0)
	k.hero = h
	k.goto("tele")
	await _frames(int(Engine.physics_ticks_per_second * (k.tele_time + 0.3)))
	ok(k.state == "strike" or k.state == "rest", "the telegraph runs into the strike")
	ok(int(l.hits_by.get("antlerion", 0)) == 1, "the slam on the floor took a heart")
	var hits0: int = int(l.hits_by.get("antlerion", 0))
	# on the rune platform (170 px up) nothing reaches
	h.invuln = 0.0
	h.global_position = Vector2(X0 + 500.0, 980.0 - 175.0)
	h.velocity = Vector2.ZERO
	k.goto("tele")
	k._marks = [[X0 + 500.0, "slam"]]
	k._hit_done = false
	k.goto("strike")
	await _frames(20)
	ok(int(l.hits_by.get("antlerion", 0)) == hits0, "on the rune platform the slam does not reach")
	# a column stops a wave
	k._waves = [[X0 + 1000.0, 1.0]]
	await _frames(int(Engine.physics_ticks_per_second * 0.6))
	ok(k._waves.is_empty(), "a wave dies at the stone column")
	# the three activations free him and open the gate
	l.has_key = true
	for i in 3:
		ok(k.act == i, "activation %d: act counter" % i)
		k.goto("open")
		k.activate()
	ok(k.state == "freed" and l.boss_freed and not l.boss_pending, "the third activation frees him (not kills)")
	ok(l.gate_node != null and not l.gate_node.locked, "the gate opens with the key once he is free")
	l.queue_free()
	await _frames(3)
	# level 8 A: the host only rings a practice wave
	OS.set_environment("LEVEL", "ch01_l8_a")
	var la: Node = load("res://scenes/main.tscn").instantiate()
	add_child(la)
	await _frames(20)
	var ka: Antlerion = get_tree().get_first_node_in_group("keeper")
	ok(ka != null and ka.mode == "ally" and not la.boss_pending, "the old part has a gentle host, no fight")
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
