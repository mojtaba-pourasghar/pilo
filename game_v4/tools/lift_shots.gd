extends SceneTree
## TASK_31 row 4: pictures of the lift in the level: bottom, middle, top, the ledge beyond. OUT=/tmp/x (prefix)
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _run() -> void:
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	var out := OS.get_environment("OUT")
	hero.global_position = Vector2(14680, 900)
	hero.velocity = Vector2.ZERO
	await create_timer(0.6, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png(out + "_1_bottom.png")
	for i in 600:
		await physics_frame
		if hero.global_position.y < 760.0:
			break
	root.get_viewport().get_texture().get_image().save_png(out + "_2_middle.png")
	await create_timer(3.0, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png(out + "_3_top.png")
	lv.control.run = 1.0
	await create_timer(2.2, true, false, true).timeout
	lv.control.run = 0.0
	root.get_viewport().get_texture().get_image().save_png(out + "_4_beyond.png")
	quit()
