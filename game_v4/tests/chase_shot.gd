extends SceneTree
## TASK_36 row 4: the smoke chaser and the hiding bush (level 1 A, the chase to the ravine): the smoke creeps closer with its face, the hero runs into a bush
## and crouches behind it (the bush is IN FRONT of him), the smoke hangs about without finding him, then he goes on.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/chase_shot.gd -- --out=C:/dir [--every=0.6]
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(String(args.out))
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
	var bx0: float = bush.global_position.x
	hero.global_position = Vector2(bx0 - 380.0, float(level.call("snap_y", bx0 - 380.0, 940.0)) - 4.0)
	hero.velocity = Vector2.ZERO
	await create_timer(1.0, true, false, true).timeout
	wall.wx = bx0 - 1250.0
	wall.start()
	var every := float(args.get("every", 0.6))
	var t := 0.0
	var i := 0
	while t < 22.0:
		var bx: float = bush.global_position.x
		var phase := "run"
		if hero.global_position.x < bx - 10.0 and t < 9.0:
			level.control.run = 0.8
		else:
			level.control.run = 0.0
			phase = "hide"
		if t > 17.0:
			level.control.run = 1.0
			phase = "go"
		var w0 := 0.0
		while w0 < every:                                 # (checked every frame: he stops IN the bush, not past it)
			await process_frame
			w0 += 1.0 / 60.0
			if phase == "run" and hero.global_position.x >= bx - 10.0:
				level.control.run = 0.0
		t += every
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/%02d_%s_u%s.png" % [args.out, i, phase, str(hero.unseen)])
		i += 1
	quit()
