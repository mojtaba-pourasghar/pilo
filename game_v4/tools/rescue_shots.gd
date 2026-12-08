extends SceneTree
## TASK_31 row 5: the rescue sequence (OUT=/tmp/x prefix)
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
	lv.l1["cage_gate"] = true
	hero.global_position = Vector2(15540, 520)
	await create_timer(0.3, true, false, true).timeout
	print("hero ", hero.global_position, " cage ", lv.get_children().filter(func(c): return c is L1B.Cage).map(func(c): return [c.global_position, c.opened]))
	var t0 := 0.0
	for i in [["1_open", 3.6], ["2_out", 4.3], ["3_together", 6.0], ["4_walking", 8.0], ["5_fade", 9.9], ["6_result", 13.5]]:
		if i[0] == "4_walking":
			for k in 900:
				await physics_frame
				if hero.control != lv.control and hero.control != null:
					break
			await create_timer(1.2, true, false, true).timeout
		elif i[0] == "5_fade":
			for k in 900:
				await physics_frame
				var half := false
				for c in lv.get_children():
					if c is CanvasLayer and c.layer == 30 and c.get_child_count() > 0 and (c.get_child(0) as ColorRect).color.a > 0.5:
						half = true
				if half:
					break
		elif i[0] == "6_result":
			await create_timer(3.0, true, false, true).timeout
		else:
			await create_timer(float(i[1]) - t0, true, false, true).timeout
		t0 = float(i[1])
		root.get_viewport().get_texture().get_image().save_png(out + "_" + i[0] + ".png")
	print("finished=", lv._finished, " pilo_y=", (lv.pilo.global_position if lv.pilo else Vector2.ZERO), " hero=", hero.global_position, "frozen=", hero.frozen, " pilo=", null, " goal=", lv.l1.get("goal"))
	quit()
