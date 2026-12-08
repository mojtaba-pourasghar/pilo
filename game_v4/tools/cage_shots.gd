extends SceneTree
## TASK_33 row 6: the hero comes to the cage having skipped the earlier errands. OUT=/tmp/x prefix
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_cage_deeds.json")
	_run.call_deferred()


func _run() -> void:
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	var out := OS.get_environment("OUT")
	for s in [["1_below", Vector2(14500, 930)], ["2_beside", Vector2(15150, 930)], ["3_ledge", Vector2(15540, 500)]]:
		hero.global_position = s[1]
		hero.velocity = Vector2.ZERO
		hero.frozen = true
		lv.cam.call("snap")
		await create_timer(1.2, true, false, true).timeout
		root.get_viewport().get_texture().get_image().save_png(out + "_" + s[0] + ".png")
		print(s[0], " goal=", lv._goal_label.text)
	quit()
