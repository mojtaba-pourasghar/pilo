extends SceneTree
## TASK_32 B (level A): the egg carried through the garden to the nest in the tree (OUT=/tmp/x prefix)
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_" + n + ".png")


func _run() -> void:
	Flow.level = "ch01_l1_a"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	hero.egg = true
	lv.l1["egg"] = true
	hero.global_position = Vector2(21500, 860)
	await create_timer(0.8, true, false, true).timeout
	shot("1_garden_carry")
	lv.control.run = 1.0
	for i in 900:
		await physics_frame
		if hero.global_position.x > 22650:
			break
	shot("2_guard_spring")
	for i in 900:
		await physics_frame
		if hero.global_position.y < 600 and hero.is_on_floor():
			break
	shot("3_first_branch")
	for i in 900:
		await physics_frame
		if hero.global_position.x > 23380 and hero.is_on_floor():
			lv.control.jump_power = 1.0
			lv.control.jump_dir = 1.0
			break
	for i in 25:
		await physics_frame
	shot("4_gap")
	for i in 900:
		await physics_frame
		if hero.global_position.x > 24000 and hero.is_on_floor():
			break
	await create_timer(0.8, true, false, true).timeout
	shot("5_place")
	await create_timer(1.1, true, false, true).timeout
	shot("6_egg_flying")
	await create_timer(1.0, true, false, true).timeout
	shot("7_glow")
	await create_timer(1.5, true, false, true).timeout
	shot("8_done")
	print("nest ", lv.l1.get("nest"), " egg ", hero.egg)
	quit()
