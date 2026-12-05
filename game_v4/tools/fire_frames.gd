extends SceneTree
## TASK_18: 4 frames of a shot with the fire button of the HUD (LEVEL=ch01_l1_b OUT=dir; xvfb): the hero is put near the first
## creature, the button is "pressed" (HudV4._trigger), frames at the draw, the release, the flight and the freed creature.
func _init() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	level.control.set_process(false)
	var e: Node2D = get_nodes_in_group("enemy")[0]
	level.hero.global_position = Vector2(e.global_position.x - 520.0, e.global_position.y - 4.0)
	level.hero.velocity = Vector2.ZERO
	level.hero.facing = 1.0
	for i in 40:
		await process_frame
	print("ammo before ", level.hero.ammo, " enemy released ", e.released)
	level.hud._trigger("fire_btn")
	var marks := [8, 20, 34, 70]
	var n := 0
	for f in 90:
		await process_frame
		if n < 4 and f == marks[n]:
			root.get_viewport().get_texture().get_image().save_png("%s/shot_%d.png" % [out, n + 1])
			n += 1
	print("ammo after ", level.hero.ammo, " enemy released ", e.released)
	quit()
