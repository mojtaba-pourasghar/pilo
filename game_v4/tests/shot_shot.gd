extends SceneTree
## TASK_38 row 4 photos FROM THE GAME: a Murkling winds up (the orb at its mouth), spits the smoke bolt, the bolt flies with its trail, bursts on the hero
## and a heart is lost. godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/shot_shot.gd -- --out=C:/dir [--x=2400] [--every=0.1]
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
	Flow.play(self, String(args.get("level", "ch01_l1_a")), false)
	await _wait(2.0)
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	var x := float(args.get("x", 2400.0))
	hero.global_position = Vector2(x, float(level.call("snap_y", x, float(args.get("y", 940.0)))) - 4.0)
	hero.velocity = Vector2.ZERO
	await _wait(1.2)
	var gx := x + float(args.get("dx", 330.0))
	var m := Enemy.make("murkling", Vector2(gx, float(level.call("snap_y", gx, hero.global_position.y)) - 4.0), level, 10.0)
	level.add_child(m)
	await _wait(0.3)
	m.hero = hero
	m.facing = -1.0
	var every := float(args.get("every", 0.1))
	var t := 0.0
	var i := 0
	var hp0: int = level.health
	while t < 3.2:
		var w0 := 0.0
		while w0 < every:
			await process_frame
			w0 += get_root().get_process_delta_time()
			hero.global_position.x = x                    # (he stands in the path)
		t += every
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [args.out, i, m.state])
		i += 1
		if level.health < hp0 and t > 0.1:
			hp0 = level.health
			print("hit at frame ", i, " health ", level.health)
	quit()
