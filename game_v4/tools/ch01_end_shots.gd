extends SceneTree
## Screenshots of the chapter-1 ending through the real flow: finish ch01_l8_b from the menus' Flow -> three panels -> result -> map.
## env: OUT=dir. Run under xvfb (needs rendering).
func _init() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("PROGRESS_PATH", "/tmp/ce_progress.json")
	OS.set_environment("EC_PATH", "/tmp/ce_econ.json")
	OS.set_environment("DEEDS_PATH", "/tmp/ce_deeds.json")
	OS.set_environment("ECON_TEST", "1")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	for f in ["/tmp/ce_progress.json", "/tmp/ce_econ.json", "/tmp/ce_deeds.json"]:
		DirAccess.remove_absolute(f)
	OS.set_environment("LEVEL", "ch01_l8_b")
	Flow.level = "ch01_l8_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	for i in 30:
		await physics_frame
	lv.dew = 20
	lv.finish()
	var ce: Node = null
	while ce == null:
		await process_frame
		for c in lv.get_children():
			if c is ChapterEnd:
				ce = c
	var shot := func(name: String):
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	for k in 3:
		await create_timer(3.2 if k != 1 else 2.0).timeout
		shot.call("panel_%d" % (k + 1))
		if k == 1:
			await create_timer(3.0).timeout
			shot.call("panel_2b")
		ce._skip = true
		await create_timer(2.6).timeout
	var res: Node = null
	while res == null:
		await process_frame
		for c in lv.get_children():
			if c is ResultScreen:
				res = c
	await create_timer(1.5).timeout
	shot.call("result")
	res.queue_free()
	lv.queue_free()
	await process_frame
	var map: Node = load("res://scenes/map.tscn").instantiate()
	root.add_child(map)
	for i in 30:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/map.png" % out)
	quit()
