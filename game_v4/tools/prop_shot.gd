extends SceneTree
## TASK_31: pictures of puzzle props in the level itself. DEEDS_PATH etc. as level_shot. Args:
##   --level=ch01_l1_b --hitx=13650,14550 (trigger the strikeable props standing there) --at=x:y (hero) --out=file.png [--wait=2] [--hd] [--zoom=z]
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	Flow.play(self, String(args.get("level", "ch01_l1_b")), false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	for hx in String(args.get("hitx", "")).split(",", false):
		for n in get_nodes_in_group("strikeable"):
			if absf((n as Node2D).global_position.x - float(hx)) < 60.0 and n.has_method("hit"):
				n.call("hit", null)
	for step in String(args.get("steps", "")).split(";", false):   # x:y@wait,x:y@wait ... a picture after each
		var q := step.split("@")
		var p := q[0].split(":")
		hero.global_position = Vector2(float(p[0]), float(p[1]))
		hero.velocity = Vector2.ZERO
		await create_timer(float(q[1]) if q.size() > 1 else 1.5, true, false, true).timeout
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("%s_%d.png" % [String(args.out), int(p[0])])
	quit()
