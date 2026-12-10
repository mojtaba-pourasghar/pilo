extends SceneTree
## TASK_37 row 5: a close look at the threatening smoke beast (level 1 A, the chase): frowning amber eyes, smoke teeth, long arms, the roar.
## The camera is held still on the beast; the hero stands ahead of it.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/beast_shot.gd -- --out=C:/dir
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
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	var wall: Node2D = get_first_node_in_group("l1_smoke")
	var x0 := float(args.get("x", 16000.0))
	hero.global_position = Vector2(x0 + 520.0, float(level.call("snap_y", x0 + 520.0, 940.0)) - 4.0)
	hero.velocity = Vector2.ZERO
	await _wait(0.8)
	wall.wx = x0
	wall.start()
	wall.set("d", (wall.get("d") as Dictionary).merged({"speed": 40.0}, true))   # creep slowly: time to look
	var cam: Camera2D = level.get("cam")
	cam.set_process(false)
	cam.set_physics_process(false)
	for i in 14:
		cam.global_position = Vector2(wall.wx + 180.0, float(level.call("snap_y", wall.wx, 940.0)) - 120.0)
		await _wait(0.35)
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [args.out, i])
	quit()
