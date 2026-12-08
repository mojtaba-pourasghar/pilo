extends SceneTree
## TASK_30 row 12: screenshots of the first-time story flow of one level: OUT=dir LEVEL=ch01_l1_b godot --path game_v4 -s res://tools/story_shots.gd (under xvfb)
func _init() -> void:
	OS.set_environment("STORY_PATH", OS.get_user_data_dir() + "/story_shots_seen.json")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_story_progress.json")
	DirAccess.remove_absolute(OS.get_user_data_dir() + "/story_shots_seen.json")
	_run.call_deferred()


func _shot(name: String) -> void:
	await create_timer(0.7, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), name])


func _run() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var id := OS.get_environment("LEVEL")
	root.size = Vector2i(1280, 720)
	var map: Node = load("res://scenes/map.tscn").instantiate()
	root.add_child(map)
	await create_timer(0.6, true, false, true).timeout
	map.call("_start_level", id)                                  # first start
	await create_timer(1.2, true, false, true).timeout
	await _shot("first_panel_1")
	var reel: StoryReel
	for c in map.get_children():
		if c is StoryReel:
			reel = c
	for k in reel._seq.size() - 1:
		await create_timer(0.5, true, false, true).timeout
		reel._next()
	await _shot("first_last_panel")
	await create_timer(0.5, true, false, true).timeout
	reel._next()                                                  # past the last panel: the story closes, the level card follows
	await create_timer(1.6, true, false, true).timeout
	await _shot("first_card_after_story")
	# second start: no story, straight to the card
	Flow.go(self, Flow.MAP)
	await create_timer(1.0, true, false, true).timeout
	map = current_scene
	map.call("_start_level", id)
	await create_timer(1.8, true, false, true).timeout
	await _shot("second_card_no_story")
	quit()
