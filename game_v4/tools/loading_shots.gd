extends SceneTree
## TASK_33 row 1: the loading screen at 0 %, ~60 % and 100 %. OUT=/tmp/x prefix, LEVEL=ch01_l1_b
func _init() -> void:
	Flow.level = OS.get_environment("LEVEL") if OS.get_environment("LEVEL") != "" else "ch01_l1_b"
	var sc: Node = load("res://scenes/loading.tscn").instantiate()
	root.add_child(sc)
	_run.call_deferred(sc)


func _run(sc: Node) -> void:
	var out := OS.get_environment("OUT")
	var got := {"0": false, "60": false, "100": false}
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while is_instance_valid(sc) and sc.is_inside_tree() and not (got["0"] and got["60"] and got["100"]):
		await process_frame
		var k: float = sc._shown
		frames += 1
		if not got["0"] and frames >= 4:
			got["0"] = true
			root.get_viewport().get_texture().get_image().save_png(out + "_0.png")
			print("shot 0 shown=", k, " real=", sc.progress())
		elif not got["60"] and k >= 0.55:
			got["60"] = true
			root.get_viewport().get_texture().get_image().save_png(out + "_60.png")
			print("shot 60 shown=", k, " real=", sc.progress(), " t=", Time.get_ticks_msec() - t0)
		elif not got["100"] and k >= 0.995:
			got["100"] = true
			root.get_viewport().get_texture().get_image().save_png(out + "_100.png")
			print("shot 100 shown=", k, " real=", sc.progress(), " t=", Time.get_ticks_msec() - t0)
	for i in 120:
		await process_frame
	print("current scene: ", current_scene.scene_file_path if current_scene else "none", " elapsed ms=", Time.get_ticks_msec() - t0)
	quit()
