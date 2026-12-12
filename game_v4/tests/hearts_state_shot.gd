extends SceneTree
## TASK_41 row 2: the three hearts of the HUD in every state of the real game (6..0 halves) + the seconds after a hit. OUT=dir
func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_hs.json")
	_run.call_deferred()
func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout
func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, "ch01_l1_b", false)
	await wait(2.0)
	var lv = current_scene
	lv.control.set_process(false)
	lv.hero.global_position = Vector2(2400, 400)
	await wait(1.0)
	for h in [6, 5, 4, 3, 2, 1]:
		lv.health = h
		await wait(1.0)
		get_root().get_viewport().get_texture().get_image().get_region(Rect2i(110, 20, 320, 90)).save_png("%s/h_%d.png" % [out, h])
	lv.health = 6
	await wait(1.0)
	lv.hurt(lv.hero.global_position.x + 100.0, "test")
	for i in 6:
		await wait(0.35)
		get_root().get_viewport().get_texture().get_image().get_region(Rect2i(110, 20, 320, 90)).save_png("%s/hit_%d.png" % [out, i])
	quit()
