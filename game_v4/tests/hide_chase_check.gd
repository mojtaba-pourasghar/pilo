extends SceneTree
## TASK_36 row 4: the smoke chase vs the real hiding (level 1 A). With his hero walking into a bush and standing still: he is unseen, crouches (rig act),
## the smoke wall stays behind him (no rescue) for 12 s; and he is NOT frozen: walking on works. Outside any bush the wall does catch him.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/hide_chase_check.gd
var fails := 0


func ok(c: bool, m: String) -> void:
	print(("ok   " if c else "FAIL ") + m)
	if not c:
		fails += 1


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_hc.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_hc_deeds.json")
	_run.call_deferred()


## level 2 (no smoke wall): in a bush and still, a murkling neither sees nor hits him; outside it the same murkling does (so the test means something)
func _run_v6(id: String) -> void:
	load("res://tests/safe_save.gd").use("hide")
	OS.unset_environment("LEVEL")
	OS.set_environment("NO_INTRO", "1")
	await process_frame
	Flow.play(self, id, false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.v6.actor()
	level.control.set_process(false)
	for c in level.get_children():
		if c is Enemy:
			c.queue_free()
	for c in get_nodes_in_group("v6_arena"):         # (the guardian's body stands where the test puts its murkling)
		c.queue_free()
	var bushes := get_nodes_in_group("l1_bush")
	ok(bushes.size() >= 2, "%d bushes to hide in" % bushes.size())
	for bush in bushes:
		var bx: float = bush.global_position.x
		var by: float = bush.global_position.y
		var es := -1.0 if bx < 5000.0 else 1.0         # the side with flat ground: he comes from it and the murkling stands there
		hero.global_position = Vector2(bx + es * 260.0, float(level.call("snap_y", bx + es * 260.0, by)) - 4.0)
		hero.velocity = Vector2.ZERO
		level.control.run = -es * 0.55
		var t := 0.0
		while t < 6.0 and (hero.global_position.x - bx) * es > 10.0:
			await create_timer(0.05, true, false, true).timeout
			t += 0.05
		level.control.run = 0.0
		await create_timer(0.8, true, false, true).timeout
		ok(hero.unseen, "bush at x=%d: standing in it he is unseen" % bx)
		var hv: Node = null
		for c in hero.get_children():
			if c is HeroView:
				hv = c
		ok(hv != null and hv.rig.get("act") == "crouch", "bush at x=%d: he crouches with his own rig" % bx)
		var e := Enemy.make("murkling", Vector2(bx + es * 330.0, float(level.call("snap_y", bx + es * 330.0, by)) - 2.0), level, 10.0)
		level.add_child(e)
		e.hero = hero
		e.facing = -es
		var h0: int = level.health
		await create_timer(5.0, true, false, true).timeout
		ok(level.health == h0, "bush at x=%d: a murkling 330 px away does not hit him in 5 s (%d -> %d)" % [bx, h0, level.health])
		hero.global_position = Vector2(bx + es * 150.0, float(level.call("snap_y", bx + es * 150.0, by)) - 4.0)
		level.health = 6
		t = 0.0
		while t < 9.0 and level.health == 6:
			await create_timer(0.1, true, false, true).timeout
			t += 0.1
		ok(level.health < 6, "bush at x=%d: out of the bush the same murkling hits him (after %.1f s)" % [bx, t])
		e.queue_free()
		level.health = 6
		var x0 := hero.global_position.x
		level.control.run = -es
		await create_timer(1.0, true, false, true).timeout
		level.control.run = 0.0
		ok(absf(hero.global_position.x - x0) > 60.0, "bush at x=%d: he is not frozen (%d px)" % [bx, hero.global_position.x - x0])
		await create_timer(1.6, true, false, true).timeout
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)


func _run() -> void:
	var only := OS.get_environment("LEVEL")
	if only.begins_with("ch01_l2"):
		await _run_v6(only)
		return
	await process_frame
	Flow.play(self, "ch01_l1_a", false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	level.l1["egg"] = true
	hero.egg = true
	var wall: Node2D = get_first_node_in_group("l1_smoke")
	var bush: Node2D = null
	for b in get_nodes_in_group("l1_bush"):
		if absf(b.global_position.x - 18700.0) < 50.0:
			bush = b
	var bx: float = bush.global_position.x
	hero.global_position = Vector2(bx - 380.0, float(level.call("snap_y", bx - 380.0, 940.0)) - 4.0)
	hero.velocity = Vector2.ZERO
	await create_timer(1.0, true, false, true).timeout
	wall.wx = bx - 1250.0
	wall.start()
	var t := 0.0
	var rescued := false
	var crouched := false
	while t < 14.0:
		level.control.run = 0.8 if hero.global_position.x < bx - 10.0 and t < 8.0 else 0.0
		await create_timer(0.1, true, false, true).timeout
		t += 0.1
		if bool(level.get("_rescuing")):
			rescued = true
		if hero.unseen:
			var hv: Node = null
			for c in hero.get_children():
				if c is HeroView:
					hv = c
			if hv != null and hv.rig.get("act") == "crouch":
				crouched = true
	ok(hero.unseen, "he is hidden (unseen) in the bush")
	ok(crouched, "he crouches with his own rig (act crouch)")
	ok(not rescued, "the smoke did not catch the hidden hero in 14 s")
	ok(wall.wx < hero.global_position.x + 20.0 and wall.wx > hero.global_position.x - 700.0, "the smoke hangs about behind him (wx %d, hero %d)" % [wall.wx, hero.global_position.x])
	var x0 := hero.global_position.x
	level.control.run = 1.0
	await create_timer(1.5, true, false, true).timeout
	level.control.run = 0.0
	ok(hero.global_position.x > x0 + 60.0, "he is not frozen: he walks on out of the bush (+%d px)" % (hero.global_position.x - x0))
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)
