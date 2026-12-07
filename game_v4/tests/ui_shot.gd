extends SceneTree
## Pictures of the menu, the story reel and the result screen: godot --path game_v4 -s res://tests/ui_shot.gd -- --out=C:/dir
var args := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_ui_shot.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(String(args.out))
	change_scene_to_file(Flow.MENU)
	await create_timer(1.5).timeout
	await _shot("menu")
	var story := StoryReel.new()
	current_scene.add_child(story)
	for i in StoryReel.PANELS.size():
		await create_timer(2.5).timeout
		await _shot("story_%d" % (i + 1))
		story._next()
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_ui_shot_deeds.json")
	Flow.play(self, "ch01_l1_a")                 # the result of a finished level
	await create_timer(2.0).timeout
	current_scene.finish()
	await create_timer(3.5, true, false, true).timeout
	await _shot("result")
	quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, name])
