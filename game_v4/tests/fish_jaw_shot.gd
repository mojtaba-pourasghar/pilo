extends SceneTree
## TASK_39 row 5: the fierce fish's jaws in three states (closed, half open, wide open) from the real game (level 1 A). OUT=C:/dir
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += get_root().get_process_delta_time()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(String(args.out))
	Flow.play(self, "ch01_l1_a", false)
	await _wait(2.0)
	var level: Node2D = current_scene
	level.control.set_process(false)
	var fish: L1W.Fish = null
	for c in level.get_children():
		if c is L1W.Fish:
			fish = c
			break
	fish.set_process(false)
	fish.state = "patrol"
	fish.position = Vector2(13360.0, 1570.0)
	fish.facing = -1.0
	level.hero.global_position = Vector2(13050.0, 1560.0)
	for i in 50:
		level.hero.global_position = Vector2(13050.0, 1560.0)
		level.hero.velocity = Vector2.ZERO
		await process_frame
	var k := 0
	for o in [0.0, 0.45, 1.0]:
		for i in 14:
			level.hero.global_position = Vector2(13050.0, 1560.0)
			level.hero.velocity = Vector2.ZERO
			fish._open = o
			fish._t += 0.05
			fish._animate(0.016)
			await process_frame
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/open_%d.png" % [args.out, k])
		k += 1
	quit()
