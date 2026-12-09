extends SceneTree
## Q83: the scene-name banner and the line of words never lie on a branch / the house / its knots / the nest / the cage / the hero.
## For each spot: the hero stands there, the scene banner and a line are shown, then the boxes are compared with the props' screen rectangles.
## OUT=dir (pictures), prints overlaps per spot and a total.   xvfb-run ... godot --rendering-driver opengl3 -s res://tools/words_dodge_shots.gd
var total := 0


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_dodge_deeds.json")
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	for case in [["ch01_l1_a", [Vector2(8350, 900), Vector2(9700, 800), Vector2(23000, 850), Vector2(25200, 850)]],
			["ch01_l1_b", [Vector2(8700, 900), Vector2(9100, 900), Vector2(14200, 900), Vector2(15400, 900)]]]:
		Flow.level = case[0]
		var lv: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(lv)
		await create_timer(1.5, true, false, true).timeout
		for c in lv.get_children():
			if c is GoalCard or c is Countdown:
				c.queue_free()
		paused = false                          # (the goal card pauses the game)
		lv.control.set_process(false)
		var hero: HeroBody = lv.hero
		for at in case[1]:
			hero.global_position = at
			hero.velocity = Vector2.ZERO
			lv.cam.call("snap")
			await create_timer(0.8, true, false, true).timeout
			lv.l1["scene"] = ""
			lv._show_banner(Strings.t("b_line_rope"), 3.0)
			await create_timer(1.4, true, false, true).timeout
			var rects: Array = lv._avoid_rects()
			var n := 0
			var boxes := []
			if is_instance_valid(lv._sign_holder) and lv._sign_holder.get_child_count() > 0:
				boxes.append((lv._sign_holder.get_child(0) as Control).get_global_rect())
			if is_instance_valid(lv._last_banner):
				boxes.append(lv._last_banner.get_global_rect())
			for b in boxes:
				for r in rects:
					if b.intersects(r):
						n += 1
						if OS.get_environment("VERBOSE") != "":
							print("   box ", b, " hits ", r)
			total += n
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, case[0], int(at.x)])
			print("%s x=%d boxes=%d overlaps=%d" % [case[0], int(at.x), boxes.size(), n])
			if OS.get_environment("VERBOSE") != "":
				for r in rects: print("     rect ", r)
				print("   sign_dy ", lv._sign_dy, " dx ", lv._sign_dx, " holder y ", lv._sign_holder.position.y if is_instance_valid(lv._sign_holder) else -1.0, " line_y ", lv._line_y)
		lv.queue_free()
		await process_frame
	print("words_dodge: overlaps total = %d" % total)
	quit()
