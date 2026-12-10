extends SceneTree
## TASK_39 row 1: the painted cage closed, door ajar, door wide open (a picture of the real level). OUT=C:/dir
func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_cage5_deeds.json")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_cage5.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	lv.control.set_process(false)
	var cage: Node2D = get_nodes_in_group("l1_cage_b")[0]
	lv.hero.global_position = cage.global_position + Vector2(-200, 330)
	await create_timer(1.5, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png(out + "/1_closed.png")
	cage.call("_swing_open")
	await create_timer(0.5, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png(out + "/2_ajar.png")
	await create_timer(1.6, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png(out + "/3_open.png")
	quit()
