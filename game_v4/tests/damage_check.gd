extends Node
## TASK_25 damage checks (headless): godot --headless --path game_v4 res://tests/damage_check.tscn
## The real level scene: a hit takes a heart, blinks 1.5 s (no second hurt), knocks back, the last heart sends him to the checkpoint;
## level 1 (both parts) has no damage at all; enemies hurt through push_hero, the stump guard (never hostile) does not.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _level(id: String) -> Node:
	OS.set_environment("LEVEL", id)
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	return l


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	OS.unset_environment("FREE_MODE")
	OS.set_environment("ECON_TEST", "1")
	OS.set_environment("EC_PATH", "/tmp/damage_check_econ.json")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	Economy._ensure()
	Economy.state = {"coins": 30, "diamonds": 0, "hearts": 5, "regen_at": 0.0, "stars": {}, "dew_total": 0, "clockets_total": 0, "finished": {}}
	var l: Node = _level("ch01_l3_a")
	await _frames(20)
	var h: HeroBody = l.hero
	ok(l.lives_on(), "level 3 has lives")
	var x0: float = h.global_position.x
	ok(l.hurt(x0 + 100.0, "test"), "a dangerous touch hurts")
	ok(Economy.hearts() == 4, "it took one heart (%d)" % Economy.hearts())
	ok(h.invuln > 1.4 and h.hurt_t > 0.2, "1.5 s of blinking safety and a short control lock start")
	ok(h.velocity.y < -300.0 and h.velocity.x < 0.0, "the knock-back goes away from the danger (up and left)")
	ok(not l.hurt(x0 + 100.0, "test"), "no second hurt during the safety")
	ok(Economy.hearts() == 4, "and no second heart is taken")
	await _frames(int(Engine.physics_ticks_per_second * 0.4))
	ok(h.modulate.a < 1.0, "the hero blinks (alpha %.2f)" % h.modulate.a)
	await _frames(int(Engine.physics_ticks_per_second * 1.2))
	ok(h.invuln == 0.0 and h.modulate.a == 1.0, "after 1.5 s the safety ends and he is solid again")
	ok(l.hurt(x0 - 100.0, "test") and Economy.hearts() == 3, "a new hurt takes the next heart")
	h.invuln = 0.0
	# enemies: an attack hurts, the never-hostile stump guard only blocks
	var bs := Enemy.make("barkshield", h.global_position + Vector2(200, 0), l, 100.0)
	l.add_child(bs)
	await _frames(3)
	bs.hero = h
	var before: int = Economy.hearts()
	bs.push_hero(1.0, 720.0)
	ok(Economy.hearts() == before - 1 and int(l.hits_by.get("barkshield", 0)) == 1, "a Barkshield charge takes a heart and is counted by kind")
	h.invuln = 0.0
	var sg := Enemy.make("stumpguard", h.global_position + Vector2(300, 0), l, 100.0)
	l.add_child(sg)
	await _frames(3)
	sg.hero = h
	before = Economy.hearts()
	sg.push_hero(1.0, 420.0, false)
	ok(Economy.hearts() == before and h.velocity.x > 300.0, "the stump guard shoves but never hurts")
	# the last heart: back to the checkpoint
	h.invuln = 0.0
	Economy.state.hearts = 1
	h.global_position += Vector2(900, -100)
	l.hurt(h.global_position.x, "test")
	var cp: Array = l.CHECKPOINTS[l._checkpoint]
	ok(Economy.hearts() == 0 and h.global_position.distance_to(Vector2(cp[0], cp[1])) < 2.0, "at 0 hearts he is back at the last checkpoint")
	# a fall (water / abyss) is counted too
	var lost0: int = l.lives_lost
	l.respawn()
	ok(l.lives_lost == lost0 + 1 and int(l.hits_by.get("fall", 0)) == 1, "a fall counts as a lost heart")
	l.queue_free()
	await _frames(3)
	# level 1: nothing at all (both parts)
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Economy.state.hearts = 5
		var l1: Node = _level(id)
		await _frames(20)
		ok(not l1.lives_on() and not l1.hurt(0.0, "test") and Economy.hearts() == 5 and l1.lives_lost == 0, "%s: no lives, no damage" % id)
		l1.queue_free()
		await _frames(3)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
