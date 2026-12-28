extends Node
## TASK_25 damage checks (headless): godot --headless --path game_v4 res://tests/damage_check.tscn
## The real level scene: a hit takes a heart, blinks 1.5 s (no second hurt), knocks back, the last heart sends him to the checkpoint;
## level 1 (both parts) has hearts too but no lives (TASK_37 row 1); enemies hurt through push_hero, the stump guard (never hostile) does not.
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


## level 2 (TASK_45): hearts, safety, knock-back, a real smoke bolt, the helper's safety, defeat and the checkpoint, a life lost
func _v6(id: String) -> void:
	load("res://tests/safe_save.gd").use("damage")
	OS.set_environment("NO_INTRO", "1")
	Economy._ensure()
	Economy.state = {"coins": 30, "diamonds": 0, "hearts": 5, "regen_at": 0.0, "stars": {}, "dew_total": 0, "clockets_total": 0, "finished": {}, "arrows": 12}
	var l: Node = _level(id)
	await _frames(20)
	var h: HeroBody = l.hero
	for c in l.get_children():
		if c is Enemy:
			c.queue_free()
	await _frames(3)
	ok(l.health == 6 and l.lives_on(), "%s starts with 3 full hearts and it is a paid level" % id)
	var x0: float = h.global_position.x
	ok(l.hurt(x0 + 100.0, "test"), "a dangerous touch hurts")
	ok(l.health == 4 and Economy.hearts() == 5, "one heart of health (%d), no life yet (%d)" % [l.health, Economy.hearts()])
	ok(h.invuln > 1.1 and h.velocity.x < 0.0 and h.velocity.y < -300.0, "blink, knock-back away from the danger")
	ok(not l.hurt(x0 + 100.0, "test"), "no second hurt during the safety")
	await _frames(int(Engine.physics_ticks_per_second * 1.6))
	# a real bolt of a murkling takes half a heart
	var e := Enemy.make("murkling", h.global_position + Vector2(380, 0), l, 10.0)
	l.add_child(e)
	await _frames(3)
	e.hero = h
	var before: int = l.health
	var t := 0.0
	while t < 9.0 and l.health == before:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	ok(l.health == before - 1 and int(l.hits_by.get("murkling", 0)) == 1, "a murkling's bolt really lands: half a heart (%d -> %d after %.1f s)" % [before, l.health, t])
	e.queue_free()
	await _frames(3)
	# the helper's turn: the hero is safe
	if l.v6.party != null and not l.v6.party.posts.is_empty():
		var p: Dictionary = l.v6.party.posts[0]
		var at: Vector2 = l.v6.party.place(p) if l.v6.party is PartyCall else (p.node as Node2D).global_position      # step 129: a work place, nobody waits there
		var was: Vector2 = h.global_position
		h.global_position = Vector2(at.x, float(l.floor_below(at.x, at.y - 120.0)) - 4.0)
		h.velocity = Vector2.ZERO
		h.invuln = 0.0
		await _frames(60)
		ok(l.v6.party.switch_to_near(), "at a helper post the control goes to the helper")
		before = l.health
		ok(not l.hurt(h.global_position.x + 50.0, "test") and l.health == before, "while the helper works the hero takes no harm")
		l.v6.party.switch_back("test")
		await _frames(10)
		h.global_position = was
	# the last heart: defeated, then back at the checkpoint with full hearts, one life paid
	l.health = 1
	h.invuln = 0.0
	var lives0: int = Economy.hearts()
	l.hurt(h.global_position.x + 10.0, "test")
	ok(l.health == 0 and l._defeated, "at 0 hearts he is defeated")
	for i in int(Engine.physics_ticks_per_second * 6.0):
		await get_tree().physics_frame
		if get_tree().paused:
			break
	ok(Economy.hearts() == lives0 - 1, "a defeat costs one life (%d -> %d)" % [lives0, Economy.hearts()])
	ok(l.death_window_on() or (not l._defeated and l.health == 6), "then the death window, or back at the save point with full hearts")
	get_tree().paused = false
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _ready() -> void:
	var only := OS.get_environment("LEVEL")
	if only.begins_with("ch01_l2") or only.begins_with("ch01_l8"):
		OS.unset_environment("FREE_MODE")
		OS.set_environment("ECON_TEST", "1")
		OS.set_environment("NO_CARD", "1")
		_v6(only)
		return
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
	# TASK_37 row 1 (rule 20): health is 3 hearts (6 halves) inside the level; a hit takes a heart, no economic life
	ok(l.health == 6, "the level starts with 3 full hearts (%d halves)" % l.health)
	var x0: float = h.global_position.x
	ok(l.hurt(x0 + 100.0, "test"), "a dangerous touch hurts")
	ok(l.health == 4 and Economy.hearts() == 5, "it took one heart of health (%d) and no life (%d)" % [l.health, Economy.hearts()])
	ok(h.invuln > 1.1 and h.hurt_t > 0.2, "1.2 s of blinking safety and a short control lock start")
	ok(h.velocity.y < -300.0 and h.velocity.x < 0.0, "the knock-back goes away from the danger (up and left)")
	ok(not l.hurt(x0 + 100.0, "test"), "no second hurt during the safety")
	ok(l.health == 4, "and no second heart is taken")
	await _frames(int(Engine.physics_ticks_per_second * 0.4))
	ok(h.modulate.a < 1.0, "the hero blinks (alpha %.2f)" % h.modulate.a)
	await _frames(int(Engine.physics_ticks_per_second * 1.0))
	ok(h.invuln == 0.0 and h.modulate.a == 1.0, "after 1.2 s the safety ends and he is solid again")
	ok(l.hurt(x0 - 100.0, "drip", 1) and l.health == 3, "a light hit takes half a heart (%d)" % l.health)
	h.invuln = 0.0
	# enemies: an attack hurts, the never-hostile stump guard only blocks
	var bs := Enemy.make("barkshield", h.global_position + Vector2(200, 0), l, 100.0)
	l.add_child(bs)
	await _frames(3)
	bs.hero = h
	var before: int = l.health
	bs.push_hero(1.0, 720.0)
	ok(l.health == before - 2 and int(l.hits_by.get("barkshield", 0)) == 1, "a Barkshield charge takes a heart and is counted by kind")
	h.invuln = 0.0
	var sg := Enemy.make("stumpguard", h.global_position + Vector2(300, 0), l, 100.0)
	l.add_child(sg)
	await _frames(3)
	sg.hero = h
	before = l.health
	sg.push_hero(1.0, 420.0, false)
	ok(l.health == before and h.velocity.x > 300.0, "the stump guard shoves but never hurts")
	# the last heart: defeated, back to the checkpoint with full hearts; in this (paid) level a life is lost too
	h.invuln = 0.0
	h.global_position += Vector2(900, -100)
	var lives0: int = Economy.hearts()
	l.hurt(h.global_position.x, "test")
	ok(l.health == 0 and l._defeated, "at 0 hearts he is defeated")
	await _frames(int(Engine.physics_ticks_per_second * 3.0))
	var cp: Array = l.CHECKPOINTS[l._checkpoint]
	ok(not l._defeated and l.health == 6 and absf(h.global_position.x - float(cp[0])) < 150.0, "then back at the last checkpoint with full hearts (def %s, hp %d, x %.0f vs %.0f)" % [l._defeated, l.health, h.global_position.x, float(cp[0])])
	ok(Economy.hearts() == lives0 - 1, "a defeat in a paid level costs one life (%d -> %d)" % [lives0, Economy.hearts()])
	# a fall (water / abyss) is counted too
	var lost0: int = l.lives_lost
	l.respawn()
	ok(l.lives_lost == lost0 + 1 and int(l.hits_by.get("fall", 0)) == 1 and l.health == 4, "a fall takes a heart")
	l.queue_free()
	await _frames(3)
	# TASK_26: the moving root lashes out when it becomes solid: under it costs a heart, on top of it nothing
	Economy.state.hearts = 5
	# (TASK_51: every part from L2 on is V6 now; no level has a moving root any more, so one is put above the ground at L3-A's start)
	var l4: Node = _level("ch01_l3_a")
	await _frames(20)
	var h4: HeroBody = l4.hero
	var root_x: float = h4.global_position.x + 260.0
	var root_d := {"type": "pulse_root", "x": root_x, "y": h4.global_position.y - 260.0, "w": 200, "period": 3.0, "phase": 0.0}
	var made: Node2D = Props.make(root_d, l4)
	if made != null:
		made.position = Vector2(root_d.x, root_d.y)
		l4.add_child(made)
	await _frames(3)
	var pr: Node = null
	for n in l4.get_children():
		if n.has_method("solid_left") and n.has_method("period") and absf(n.position.x - root_x) < 1.0:
			pr = n
			break
	ok(pr != null, "a moving root stands (old-style prop)")
	if pr != null:
		pr._t = pr.period() - 0.02                        # just before it is pulled in again and re-extends
		h4.velocity = Vector2.ZERO
		h4.global_position = pr.global_position + Vector2(0, 70.0)           # under it
		h4.invuln = 0.0
		var b4: int = l4.health
		await _frames(int(Engine.physics_ticks_per_second * 0.4))
		ok(l4.health == b4 - 2 and int(l4.hits_by.get("root", 0)) == 1, "the root's lash took a heart from the one under it")
		h4.invuln = 0.0
		pr._t = pr.period() - 0.02
		h4.global_position = pr.global_position + Vector2(0, -60.0)          # on top of it
		h4.velocity = Vector2.ZERO
		b4 = l4.health
		await _frames(int(Engine.physics_ticks_per_second * 0.3))
		ok(l4.health == b4, "standing on top of the root is safe (%s)" % str(l4.hits_by))
	h4.invuln = 0.0
	l4.hurt(h4.global_position.x + 100.0, "test")
	await _frames(3)
	var hv: Node = null
	for n in h4.get_children():
		if n is HeroView:
			hv = n
	ok(hv != null and hv.rig.visible and hv.rig.ouch_t > 0.0 and hv.rig.current.get("eye") == "closed", "Arsam's puppet says 'ouch' (eyes shut, jolt) while hurt")
	# the text queue: lines never show together, a repeat is dropped, at most 3 wait
	l4._text_q.clear()
	l4._text_t = 0.0
	l4._banner("a")
	l4._banner("b")
	l4._banner("b")
	l4._banner("c")
	l4._banner("d")
	ok(l4.text_busy() and l4._text_q.size() <= 3, "the queue holds the waiting lines (%d), one shows" % l4._text_q.size())
	l4.queue_free()
	await _frames(3)
	# level 1 (both parts): hearts too (rule 20), but a defeat only carries him back: no life is lost (rule 6)
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Economy.state.hearts = 5
		var l1: Node = _level(id)
		await _frames(20)
		var h1: HeroBody = l1.hero
		ok(l1.health == 6 and l1.hurt(h1.global_position.x + 100.0, "test") and l1.health == 4, "%s: a hit takes a heart" % id)
		h1.invuln = 0.0
		l1.hurt(h1.global_position.x + 100.0, "test")
		h1.invuln = 0.0
		l1.hurt(h1.global_position.x + 100.0, "test")
		ok(l1.health == 0 and l1._defeated, "%s: at 0 hearts he is defeated" % id)
		await _frames(int(Engine.physics_ticks_per_second * 5.0))
		ok(not l1._defeated and l1.health == 6 and Economy.hearts() == 5, "%s: back at the save point with full hearts, no life lost" % id)
		l1.queue_free()
		await _frames(3)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
