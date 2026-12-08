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
	for i in [["1_start", 0.5], ["2_climb", 1.3], ["3_unlock", 1.5], ["4_jump", 1.0], ["5_join", 2.2]]:
		await create_timer(float(i[1]), true, false, true).timeout
		root.get_viewport().get_texture().get_image().save_png(out + "_" + i[0] + ".png")
	await create_timer(2.5, true, false, true).timeout
	print("pilo_y=", lv.pilo.global_position, " hero=", hero.global_position, "frozen=", hero.frozen, " pilo=", lv.pilo.mode if lv.pilo else null, " goal=", lv.l1.get("goal"))
	quit()
