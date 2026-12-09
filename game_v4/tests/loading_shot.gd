extends SceneTree
## Pictures of the loading screen at four aspect ratios (16:9, 18:9, 20:9, 4:3), for both levels and the longest tip.
##   godot --path game_v4 --fixed-fps 60 -s res://tests/loading_shot.gd -- --out=C:/dir [--tip=3] [--level=ch01_l1_b]
var args := {}
const RATIOS := {"16x9": Vector2i(1280, 720), "18x9": Vector2i(1440, 720), "20x9": Vector2i(1600, 720), "4x3": Vector2i(960, 720)}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(String(args.out))
	Flow.level = String(args.get("level", "ch01_l1_b"))
	Flow.intro = true
	for r in RATIOS:
		get_root().size = RATIOS[r]
		var sc: Node = load("res://scenes/loading.tscn").instantiate()
		root.add_child(sc)
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/loading_%s.png" % [args.out, r])
		sc.queue_free()
		await process_frame
	quit()
