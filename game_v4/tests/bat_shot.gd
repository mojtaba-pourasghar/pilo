extends SceneTree
## TASK_36 row 2: pictures of the bat (Murkmoth in level 1 A): the wing beat (contact sheet), the warning, the dive. From the level itself.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/bat_shot.gd -- --out=C:/dir [--hero=near|far] [--every=0.1] [--secs=8]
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
	level.control.run = 0.0
	var moth: Enemy = null
	for n in get_nodes_in_group("strikeable"):
		if n is Enemy and n.id == "murkmoth":
			moth = n
	print("moth ", moth, " at ", moth.global_position if moth else "-")
	hero.global_position = Vector2(moth.global_position.x - (700.0 if args.get("hero", "far") == "far" else 150.0), moth.global_position.y + 480.0)
	hero.velocity = Vector2.ZERO
	var every := float(args.get("every", 0.1))
	var t := 0.0
	var i := 0
	var last := ""
	while t < float(args.get("secs", 8.0)):
		await create_timer(every, true, false, true).timeout
		t += every
		hero.global_position = Vector2(moth.home_x - (700.0 if args.get("hero", "far") == "far" else 150.0) if false else hero.global_position.x, moth.home_y + 280.0)       # the hero hangs in the air under the bat so the camera sees both
		hero.velocity = Vector2.ZERO
		level.cam.set_process(false)
		level.cam.global_position = moth.global_position + Vector2(180.0, 160.0)
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/%03d_%s.png" % [args.out, i, moth.state])
		i += 1
	quit()
