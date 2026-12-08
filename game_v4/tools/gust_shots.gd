extends SceneTree
## Q79-3: the gust in front of the curtain knot (calm / warning / blow, and a blocked arrow). OUT=/tmp/x
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds3.json")
	_run.call_deferred()


func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_" + n + ".png")


func _run() -> void:
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	var knot: Node2D
	for n in get_nodes_in_group("strikeable"):
		if absf(n.global_position.x - 9300) < 90.0 and not (n is Enemy):
			knot = n
	lv.l1["house"] = 2
	for h in get_nodes_in_group("l1_house"):
		h.set("stage", 2)
	hero.global_position = Vector2(8750, 900)
	await create_timer(0.5, true, false, true).timeout
	for i in 2000:
		await physics_frame
		if knot.call("_gust_phase") < 0.1:
			break
	await create_timer(0.8, true, false, true).timeout
	shot("1_calm")
	for i in 600:
		await physics_frame
		if knot.call("_gust_phase") > 2.0:
			break
	shot("2_warning")
	for i in 600:
		await physics_frame
		if knot.call("_gust_phase") > 2.7:
			break
	lv.control.strike_at = knot.hit_center()
	await create_timer(0.35, true, false, true).timeout
	shot("3_blow_blocks_arrow")
	print("done ", knot.done)
	quit()
