extends SceneTree
## TASK_41 row 1: pictures of the two falls (always pouring for the photo). godot --path game_v4 -s res://tests/fall_shot.gd -- --out=DIR
var out := "/tmp/fall_shot"
var hero: HeroBody
var hold := Vector2.INF
func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_fall.json")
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
	for f in get_nodes_in_group("l1_fall"):
		f.set("_t", float(f.get("d").get("phase", 0.0)) if false else 0.3)
	await wait(1.2)
	for f in get_nodes_in_group("l1_fall"):
		f.set("_t", 0.5)
	await wait(0.6)
	if OS.get_environment("TINT") != "":
		for f in get_nodes_in_group("l1_fall"):
			f.get("_col").modulate = Color(1, 0.1, 0.1, 1)
		await wait(0.3)
	for f in get_nodes_in_group("l1_fall"):
		print("FALL ", f.global_position, " on=", f.pouring(), " a=", f.get("_col").modulate.a, " vis=", f.is_visible_in_tree(), " z=", f.z_index)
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
	await at(13100, 720, "a_fall1")
	await at(13560, 720, "b_fall2")
	current_scene.cam.zoom = Vector2(0.62, 0.62)
	await at(13330, 600, "c_both_wide")
	quit()
