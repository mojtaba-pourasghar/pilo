extends SceneTree
## Q79: chase, confusion, reaching the nest (OUT=/tmp/x prefix)
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds2.json")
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
	hero.global_position = Vector2(21280, 860)
	await create_timer(0.5, true, false, true).timeout
	lv.control.run = 0.6
	for i in 400:
		await physics_frame
		if hero.global_position.x > 21520:
			break
	lv.control.run = 0.0
	for i in 600:
		await physics_frame
		if get_nodes_in_group("l1_chaser")[0].global_position.x > hero.global_position.x - 330.0:
			break
	shot("1_chase")
	print("chaser ", get_nodes_in_group("l1_chaser")[0].global_position, " hero ", hero.global_position, " vis ", get_nodes_in_group("l1_chaser")[0].visible)
	lv.control.run = 1.0
	for i in 600:
		await physics_frame
		if hero.global_position.x > 21780:
			break
	lv.control.run = 0.0
	for i in 200:
		await physics_frame
		if get_nodes_in_group("l1_chaser")[0].get("_stun") > 0.0:
			break
	await create_timer(0.3, true, false, true).timeout
	shot("2b_stunned_by_light")
	lv.control.run = 1.0
	for i in 600:
		await physics_frame
		if hero.global_position.x > 21900:
			break
	lv.control.run = 0.0
	var ch: Node2D = get_nodes_in_group("l1_chaser")[0]
	for i in 600:
		await physics_frame
		if ch.get("_stun") > 0.0:
			break
	await create_timer(0.4, true, false, true).timeout
	shot("2_stunned_in_bush")
	print("stun ", ch.get("_stun"), " unseen ", hero.unseen)
	lv.control.run = 1.0
	for i in 900:
		await physics_frame
		if hero.global_position.x > 22700:
			break
	for i in 900:
		await physics_frame
		if hero.global_position.y < 600 and hero.is_on_floor():
			break
	lv.control.run = 0.0
	await create_timer(0.6, true, false, true).timeout
	shot("3_above_it")
	# caught: stand still in the open
	hero.global_position = Vector2(21500, 860)
	ch.global_position.x = 21400
	ch.set("_stun", 0.0)
	await create_timer(0.1, true, false, true).timeout
	lv.control.run = 0.0
	hero.global_position = Vector2(21500, 860)
	for i in 300:
		await physics_frame
		if lv.get("_rescuing"):
			break
	await create_timer(0.4, true, false, true).timeout
	shot("4_caught_bubble")
	print("rescuing ", lv.get("_rescuing"))
	quit()
