extends SceneTree
## TASK_41 row 2: photos of the lift and the cage from the real level. godot -s res://tests/lift_cage_shot.gd -- --out=DIR
var out := "/tmp/lift_cage"
var hero: HeroBody
var hold := Vector2.INF
func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_lc.json")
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
	await wait(1.4)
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
	# the branch of the lift: Arsam on it and under it (his body must never be covered by its big leaves)
	for x in [17150, 17300, 17420]:
		await at(float(x), 466.0, "b_%d" % x)
	for x in [17250, 17400]:
		var gy: float = current_scene.floor_below(float(x), 0.0)
		await at(float(x), gy - 4.0, "u_%d" % x)
	quit()
