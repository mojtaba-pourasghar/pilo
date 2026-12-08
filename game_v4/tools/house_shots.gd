extends SceneTree
## TASK_32 B (level B): the house rope puzzle (OUT=/tmp/x prefix)
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_" + n + ".png")


func _fire(lv: Node, hero: HeroBody, x: float) -> void:
	for n in get_nodes_in_group("strikeable"):
		if absf(n.global_position.x - x) < 90.0 and not (n is Enemy):
			hero.facing = 1.0
			lv.control.strike_at = n.hit_center()


func _run() -> void:
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	hero.global_position = Vector2(8650, 900)
	await create_timer(1.0, true, false, true).timeout
	shot("1_before")
	_fire(lv, hero, 8800)
	await create_timer(0.55, true, false, true).timeout
	shot("2_roof_falling")
	await create_timer(1.3, true, false, true).timeout
	shot("3_roof_on")
	hero.global_position = Vector2(8950, 900)
	await create_timer(0.8, true, false, true).timeout
	shot("3b_curtain_before")
	_fire(lv, hero, 9300)
	await create_timer(0.6, true, false, true).timeout
	shot("4_curtain_falling")
	await create_timer(1.6, true, false, true).timeout
	shot("5_done")
	print("house ", lv.l1.get("house"))
	quit()
