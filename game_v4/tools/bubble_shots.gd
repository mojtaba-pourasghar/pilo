extends SceneTree
## TASK_34 row 4: the return bubble, frame by frame (OUT=dir, LEVEL=ch01_l1_a|b, AT=x:y)
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_bub.json")
	_run.call_deferred()


func _run() -> void:
	Flow.level = OS.get_environment("LEVEL") if OS.get_environment("LEVEL") != "" else "ch01_l1_a"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	var out := OS.get_environment("OUT")
	var at := OS.get_environment("AT").split(":")
	if at.size() == 2:
		hero.global_position = Vector2(float(at[0]), float(at[1]))
	await create_timer(1.0, true, false, true).timeout
	lv.call("rescue", "fall")
	var t := 0.0
	for k in [0.1, 0.3, 0.55, 1.2, 2.0, 99.0]:
		if k == 99.0:
			for i in 600:
				await physics_frame
				if not hero.frozen:
					break
			await create_timer(0.15, true, false, true).timeout
		else:
			await create_timer(k - t, true, false, true).timeout
			t = k
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/bub_%s.png" % [out, str(k)])
	await create_timer(0.6, true, false, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/bub_end.png" % out)
	quit()
