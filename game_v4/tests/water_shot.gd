extends SceneTree
## TASK_38 row 5 photos FROM THE GAME (level 1 A): --what=reed (the reed on the shore, picking it up) | fish (the fierce fish winds up, dashes and bites) |
## air (the brass gauge while he is under water without / with the reed)
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/water_shot.gd -- --what=fish --out=C:/dir [--every=0.25] [--reed]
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


func _shot(i: int, tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [args.out, i, tag])


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(String(args.out))
	Flow.play(self, String(args.get("level", "ch01_l1_a")), false)
	await _wait(2.0)
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	var every := float(args.get("every", 0.25))
	var what := String(args.get("what", "fish"))
	if what == "reed":
		var reed: Node2D = get_first_node_in_group("l1_reed")
		var x := reed.global_position.x - 420.0
		hero.global_position = Vector2(x, float(level.call("snap_y", x, 800.0)) - 4.0)
		await _wait(1.0)
		for i in 10:
			level.control.run = 0.6 if absf(hero.global_position.x - reed.global_position.x) > 60.0 else 0.0
			await _wait(every)
			await _shot(i, "reed_%s" % str(hero.reed))
		quit()
		return
	if args.has("reed"):
		hero.reed = true
	var fx := float(args.get("x", 13000.0))
	hero.global_position = Vector2(fx, 1520.0)
	hero.velocity = Vector2.ZERO
	var t := 0.0
	var i := 0
	var hp0: int = level.health
	var total := float(args.get("t", 7.0))
	while t < total:
		var w0 := 0.0
		while w0 < every:
			await process_frame
			w0 += get_root().get_process_delta_time()
			if what == "fish" and hero.swimming and level.health == hp0:
				hero.velocity.x = 0.0
		t += every
		var fs := get_nodes_in_group("l1_water")
		await _shot(i, what)
		i += 1
		if level.health != hp0:
			print("health ", hp0, " -> ", level.health, " at ", snappedf(t, 0.01), " breath ", snappedf(hero.breath, 0.1))
			hp0 = level.health
	quit()
