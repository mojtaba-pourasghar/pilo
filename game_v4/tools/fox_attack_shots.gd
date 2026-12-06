extends SceneTree
## TASK_19 screenshots: the fox next to the hero, then sent at the nearest creature (attack), frames saved.
##   LEVEL=ch01_l1_b FOX_STAGE=1 OUT=dir xvfb-run godot --path game_v4 --rendering-driver opengl3 -s res://tools/fox_attack_shots.gd
func _init() -> void:
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await process_frame
	level.control.set_process(false)
	level.control.set_process_unhandled_input(false)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var e: Node2D = null
	for n in root.get_tree().get_nodes_in_group("enemy"):
		if absf(n.global_position.x - 3350.0) < 5.0:
			e = n
	level.hero.global_position = e.global_position + Vector2(-420, -250)
	level.hero.velocity = Vector2.ZERO
	level.hero.facing = 1.0
	level.cam.snap()
	for k in 150:
		await physics_frame
	level.cam.snap()
	level.companion.global_position = level.hero.global_position + Vector2(-110, 0)
	for k in 20:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/0_beside.png")
	print("command_attack = ", level.companion.command_attack())
	var shots := 0
	for k in 160:
		await physics_frame
		if k % 20 == 10 and shots < 6:
			await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/1_attack_%d.png" % [out, shots])
			shots += 1
	print("enemy released = ", e.released)
	quit()
