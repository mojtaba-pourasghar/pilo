extends SceneTree
## Screenshots OF THE LEVEL ITSELF (TASK_27): godot --path game_v4 -s res://tests/level_shot.gd -- --level=ch01_l1_a --xs=900,2500,5200 --out=C:/dir [--pose=x]
var args := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var id: String = args.get("level", "ch01_l1_a")
	Flow.play(self, id)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	DirAccess.make_dir_recursive_absolute(String(args.out))
	level.control.set_process(false)
	for xs in String(args.xs).split(","):
		var p2 := String(xs).split(":")
		var x := float(p2[0])
		hero.global_position = Vector2(x, float(p2[1]) if p2.size() > 1 else 400.0)
		hero.velocity = Vector2.ZERO
		if args.has("run"):
			level.control.run = 1.0
		await create_timer(float(args.get("wait", "2.0")), true, false, true).timeout
		if args.has("cloak"):
			hero.cloak = true
			await create_timer(0.4, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/s_%d.png" % [args.out, int(x)])
	quit()
