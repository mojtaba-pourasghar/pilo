extends SceneTree
## TASK_38 row 7 photos FROM THE GAME: the chasing smoke beast (level 1 A) walks on the real ground, winds up (orb at its mouth, 0.4 s) and spits a smoke
## bolt that lands on the hero (a heart less); the hero stands in the open (not hidden).
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/chase_bolt_shot.gd -- --out=C:/dir [--x=16600] [--gap=520]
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
	level.l1["egg"] = true
	hero.egg = true
	var wall: Node2D = get_first_node_in_group("l1_smoke")
	var x := float(args.get("x", 18320.0))
	hero.global_position = Vector2(x, float(level.call("snap_y", x, 940.0)) - 4.0)
	hero.velocity = Vector2.ZERO
	await _wait(1.0)
	wall.wx = x - float(args.get("gap", 400.0))
	wall.start()
	var every := float(args.get("every", 0.25))
	var t := 0.0
	var i := 0
	var hp0: int = level.health
	while t < 7.0:
		var w0 := 0.0
		while w0 < every:
			await process_frame
			w0 += get_root().get_process_delta_time()
			if hero.is_on_floor():
				hero.global_position.x = x
			wall.wx = x - float(args.get("gap", 400.0))             # (it keeps its distance: the photo is about the bolt)
		t += every
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [args.out, i])
		i += 1
		if level.health < hp0:
			hp0 = level.health
			print("hit at frame ", i, " health ", level.health)
	quit()
