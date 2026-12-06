extends SceneTree
## TASK_20: Stiltmurk (telegraph/attack) and Stumpguard (block/aside) screenshots. LEVEL=ch01_l2_b|ch01_l1_b OUT=dir KIND=stiltmurk|stumpguard
func _init() -> void:
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await process_frame
	level.control.set_process(false)
	level.control.set_process_unhandled_input(false)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var e: Enemy = null
	for n in root.get_tree().get_nodes_in_group("enemy"):
		if n.id == OS.get_environment("KIND"):
			e = n
	level.cam.set("look_zones", [])
	level.hero.global_position = e.global_position + Vector2(float(OS.get_environment("DX") if OS.get_environment("DX") != "" else "-380"), -120)
	level.hero.velocity = Vector2.ZERO
	level.hero.facing = 1.0
	level.cam.snap()
	for k in 120:
		await physics_frame
	level.cam.snap()
	var i := 0
	for k in 330:
		await physics_frame
		if k % 40 == 20 and i < 8:
			await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%d.png" % [out, i])
			print(i, " state=", e.state)
			i += 1
		if k == 150 and e.id == "stumpguard":
			e.hit(null)
	print("hero=", level.hero.global_position, " enemy=", e.global_position); print("released=", e.released, " history=", e.history.size())
	quit()
