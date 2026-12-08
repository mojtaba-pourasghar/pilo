extends SceneTree
## TASK_31 row 6: pick up -> carry -> place -> grown house (OUT=/tmp/x prefix). Item "sticks" at 7750, the house at 9050 (level B).
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_" + n + ".png")


func _run() -> void:
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	var items := lv.get_tree().get_nodes_in_group("l1_item")
	var house: Node = lv.get_tree().get_nodes_in_group("l1_house")[0]
	items.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var it: Node2D = items[0]
	print("item ", it.global_position, " house ", house.global_position)
	hero.global_position = it.global_position + Vector2(-120, -20)
	await create_timer(0.6, true, false, true).timeout
	lv.control.set_process(false)
	lv.control.run = 1.0
	for i in 200:
		await physics_frame
		if String(lv.l1.get("carry", "")) != "" or it.get("taken"):
			break
	lv.control.run = 0.0
	shot("1_pick")
	await create_timer(0.3, true, false, true).timeout
	shot("2_fly")
	await create_timer(0.5, true, false, true).timeout
	shot("3_carry")
	hero.global_position = house.global_position + Vector2(-500, -20)
	await create_timer(0.5, true, false, true).timeout
	lv.control.run = 1.0
	for i in 600:
		await physics_frame
		if house.get("_busy"):
			break
	lv.control.run = 0.0
	shot("4_walk_place")
	await create_timer(0.55, true, false, true).timeout
	shot("5_place_fly")
	await create_timer(1.2, true, false, true).timeout
	shot("6_stage1")
	print("stage ", house.stage, " carry '", lv.l1.get("carry"), "'")
	quit()
