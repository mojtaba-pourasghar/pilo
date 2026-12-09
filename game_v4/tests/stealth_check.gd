extends SceneTree
## TASK_24: the stealth rules of the smoke guards (level 1 A): seen in the open cone, hidden by a bush or by the cloak (standing still), safe behind
## the guard, the carried egg's light leaks only close by. The route robot blinds the guards (it is no stealth player): this test is the stealth proof.
##   godot --headless --path game_v4 -s res://tests/stealth_check.gd
var fails := 0
var n := 0


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_stealth_deeds.json")
	await process_frame
	Flow.play(self, "ch01_l1_a")
	await create_timer(1.5, true, false, true).timeout
	var lv: Node2D = current_scene
	lv.control.set_process(false)
	var hero: HeroBody = lv.hero
	var g = null
	for q in get_nodes_in_group("l1_guard"):
		if absf(q.global_position.x - 4800.0) < 200.0:
			g = q
	_ok(g != null, "the first guard exists")
	for other in get_nodes_in_group("l1_guard"):
		if other != g:
			other.set_process(false)                       # (only the first guard plays here)
	g._x0 = -1.0e9
	g._x1 = 1.0e9                                          # (no turning at the patrol ends while the guard is moved around)
	g._speed = 0.0
	g._wait = 0.0
	g.facing = 1.0
	var bush = null
	for b in get_nodes_in_group("l1_bush"):
		if absf(b.global_position.x - 5150.0) < 60.0:
			bush = b
	# 1: in the open cone, standing: caught
	await _case(lv, hero, g, 220.0, "open", true, "standing in the open cone is seen and caught")
	# 2: behind the guard
	await _case(lv, hero, g, -200.0, "open", false, "behind the guard is safe")
	# 3: far outside the cone
	await _case(lv, hero, g, 700.0, "open", false, "outside the cone's reach is safe")
	# 4: cloak, still
	await _case(lv, hero, g, 220.0, "cloak", false, "under the cloak, standing still, is hidden")
	# 5: cloak with the egg, 200 px away (the light leaks only close by)
	hero.egg = true
	await _case(lv, hero, g, 200.0, "cloak", false, "cloak + egg at 200 px is hidden")
	await _case(lv, hero, g, 60.0, "cloak", true, "cloak + egg at 60 px is seen (the egg's light leaks)")
	hero.egg = false
	# 6: a bush
	if bush != null:
		g.global_position = Vector2(bush.global_position.x - 220.0, bush.global_position.y)
		await _case_at(lv, hero, g, bush.global_position + Vector2(0, 0), "bush", false, "crouching in a bush is hidden")
	print("%d checks, %d failed" % [n, fails])
	quit(1 if fails > 0 else 0)


func _ok(c: bool, what: String) -> void:
	n += 1
	if c:
		print("ok   ", what)
	else:
		fails += 1
		print("FAIL ", what)


func _case(lv: Node2D, hero: HeroBody, g, dx: float, mode: String, want_caught: bool, what: String) -> void:
	g.global_position = Vector2(4800.0, g.global_position.y)
	await _case_at(lv, hero, g, g.global_position + Vector2(dx, 0), mode, want_caught, what, dx)


func _case_at(lv: Node2D, hero: HeroBody, g, pos: Vector2, mode: String, want_caught: bool, what: String, dx := 0.0) -> void:
	while bool(lv.get("_rescuing")):
		await create_timer(0.3, true, false, true).timeout
	for rb in lv.get_children():
		if rb is RescueBubble:
			await create_timer(0.7, true, false, true).timeout
	await create_timer(0.8, true, false, true).timeout            # (a pop of the bubble, the guard's blindness after a rescue)
	while bool(lv.get("_rescuing")):
		await create_timer(0.3, true, false, true).timeout
	if mode == "cloak":
		g.global_position = Vector2(pos.x - dx + 1800.0, g.global_position.y)        # (the guard is far while the cloak is being spread)
	hero.global_position = pos + Vector2(0, -30)
	hero.velocity = Vector2.ZERO
	hero.cloak = false
	g.alerted = false
	g._seen_t = 0.0
	g._blind = 0.0
	await create_timer(0.3, true, false, true).timeout
	if mode == "cloak":
		# the cloak is spread BEFORE the guard comes (it needs 0.45 s of stillness), the guard walks up afterwards
		var gy: float = g.global_position.y
		hero.cloak = true
		lv.l1["cloak_t"] = 0.0
		await create_timer(0.8, true, false, true).timeout
		g._seen_t = 0.0
		g.facing = 1.0
		g.global_position = Vector2(pos.x - dx, gy)
	var caught := false
	var t := 0.0
	while t < 2.2:
		await create_timer(0.1, true, false, true).timeout
		t += 0.1
		if bool(lv.get("_rescuing")):
			caught = true
			break
	_ok(caught == want_caught, "%s (%s)" % [what, "caught" if caught else "not caught"])
