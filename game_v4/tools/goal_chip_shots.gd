extends SceneTree
## TASK_34 row 5: the top bar with a short, a medium and a long goal (level B: «قفس را باز کن», «توت‌های نورانی…», «خانه را آماده کن…»).
## OUT=/dir: chip_short.png, chip_medium.png, chip_long.png (the top of the screen, 2x)
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_chip_deeds.json")
	_run.call_deferred()


func _run() -> void:
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	lv.control.set_process(false)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	for s in [["short", "b_goal_cage"], ["medium", "b_goal_food"], ["long", "b_goal_house"]]:
		lv.l1_goal(s[1])
		await create_timer(0.9, true, false, true).timeout
		var im := root.get_viewport().get_texture().get_image()
		im = im.get_region(Rect2i(240, 0, 800, 150))
		im.resize(1600, 300, Image.INTERPOLATE_LANCZOS)
		im.save_png("%s/chip_%s.png" % [out, s[0]])
		var c: Control = lv._goal_chip
		var pr: Rect2 = lv.hud.progress_rect()
		var cr := Rect2(c.position + c.pivot_offset * (Vector2.ONE - c.scale), c.size * c.scale)
		print("%s: chip %s  bar %s  overlap=%s  font=%d" % [s[0], str(cr), str(pr), str(cr.intersects(pr)), lv._goal_label.get_theme_font_size("font_size")])
	lv._goal_chip.visible = false
	await create_timer(0.3, true, false, true).timeout
	var im2 := root.get_viewport().get_texture().get_image()
	im2 = im2.get_region(Rect2i(240, 0, 800, 150))
	im2.save_png("%s/chip_hidden.png" % out)
	quit()
