extends SceneTree
## TASK_39 row 3 (+ the missing photos of TASK_38 row 5) FROM THE GAME (level 1 A): the reed on land (in the belt), going in (in the lips), at the allowed depth
## (tip out of the water), deeper than the reed is long (short of the air, the warning) -- and the brass air gauge without the reed, drowning, with the reed.
##   godot --path game_v4 --resolution 1280x720 -s res://tests/reed_shot.gd -- --out=C:/dir
var args := {}
var _level: Node2D
var _hero: HeroBody


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _hold(at: Vector2, sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += get_root().get_process_delta_time()
		if at.x > 0.0:
			_hero.global_position = at
			_hero.velocity = Vector2.ZERO


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, tag])


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(String(args.out))
	Flow.play(self, "ch01_l1_a", false)
	await _hold(Vector2(-1, 0), 2.0)
	_level = current_scene
	_hero = _level.hero
	_level.control.set_process(false)
	for n in get_nodes_in_group("l1_water"):
		for c in _level.get_children():
			if c is L1W.Fish:
				c.queue_free()
	var x := 13000.0
	var surf := 1400.0
	# 1 on land with the reed in the belt
	_hero.reed = true
	for r in get_nodes_in_group("l1_reed"):
		r.visible = false                                     # (he has it: the one on the shore is gone)
	_hero.global_position = Vector2(11180.0, float(_level.call("snap_y", 11180.0, 1000.0)) - 4.0)
	await _hold(Vector2(-1, 0), 1.2)
	await _shot("1_land")
	# 2 going in: the head just under the surface
	await _hold(Vector2(x, surf + 130.0), 0.9)
	await _shot("2_in_the_lips")
	# 3 the allowed depth
	await _hold(Vector2(x, surf + 70.0 + 190.0), 1.0)
	await _shot("3_allowed_depth")
	# 4 deeper than the reed is long
	await _hold(Vector2(x, surf + 70.0 + 340.0), 1.0)
	await _shot("4_too_deep")
	# 5 without the reed: the air runs out, then the hearts
	_hero.reed = false
	_hero.breath = HeroBody.BREATH_MAX
	_level.health = 6
	await _hold(Vector2(x, surf + 150.0), 4.0)
	await _shot("5a_gauge_without_reed")
	await _hold(Vector2(x, surf + 150.0), 5.5)
	await _shot("5b_drowning")
	# 6 with the reed: the gauge stays full
	_hero.reed = true
	_level.health = 6
	await _hold(Vector2(x, surf + 150.0), 3.0)
	await _shot("6_gauge_with_reed")
	quit()
