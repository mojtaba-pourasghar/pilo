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
	await at(7950, 940, "01_stone")
	await at(9400, 940, "02_foot")
	await at(10100, 720, "03_canopy")
	await at(10850, 720, "04_canopy_spring")
	await at(11050, 720, "05_canopy_to_log_a")
	await at(11200, 720, "06_transition_1_mid")
	await at(11500, 720, "07_log_start")
	await at(11850, 720, "08_log_mud")
	await at(12450, 720, "09_log_end")
	await at(12600, 720, "10_transition_2_mid")
	await at(12900, 720, "11_falls_start")
	await at(13300, 720, "12_falls_curtain")
	await at(13850, 720, "13_falls_alcove")
	await at(14150, 800, "14_down")
	await at(14350, 940, "15_cage_mouth")
	quit()
