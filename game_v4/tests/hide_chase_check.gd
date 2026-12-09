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


func _run() -> void:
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
