extends SceneTree
## GEP-41: pictures of the raised path of key 2. godot --rendering-driver opengl3 --path game_v4 -s res://tests/k2_loop_shot.gd -- --out=DIR
var out := "/tmp/k2_loop"
var hero: HeroBody
var hold := Vector2.INF
func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_bl.json")
	physics_frame.connect(func():
		if hero != null and hold != Vector2.INF:
			hero.global_position = hold
			hero.velocity = Vector2.ZERO)
	_run.call_deferred()
func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout
func at(x: float, y: float, n: String) -> void:
	hold = Vector2(x, y)
	hero.global_position = hold
	current_scene.cam.call("snap")
	await wait(1.6)
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)
func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, "ch01_l1_b", false)
	await wait(2.0)
	hero = current_scene.hero
	current_scene.control.set_process(false)
	await at(7950, 940, "1_stone")
	await at(9400, 940, "2_foot")
	await at(9900, 720, "3_ramp_top")
	await at(10160, 720, "4_gap")
	await at(10800, 720, "5_log")
	await at(11500, 720, "6_falls")
	await at(11800, 720, "7_alcove")
	await at(12050, 880, "8_down")
	quit()
