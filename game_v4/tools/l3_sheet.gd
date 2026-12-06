extends SceneTree
## Contact sheet of a level's route: teleports the hero to a list of x positions (on the main ground) and saves a frame each.
## env: LEVEL, XS="300,1500,..." (the y is taken from the ground), OUT=dir, NAME=prefix, ZOOM (optional)
func _init() -> void:
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 30:
		await physics_frame
	level.control.set_process(false)
	DirAccess.make_dir_recursive_absolute(OS.get_environment("OUT"))
	var k := 0
	for xs in OS.get_environment("XS").split(","):
		var parts := xs.split(":")
		var x := float(parts[0])
		var y := float(parts[1]) if parts.size() > 1 else INF
		if y == INF:
			y = level.snap_y(x, 900.0)
			for yy in [900.0, 1000.0, 1100.0, 800.0, 700.0]:
				var s: float = level.snap_y(x, yy)
				if absf(s - yy) < 69.0 and s != yy:
					y = s
					break
		level.hero.global_position = Vector2(x, y - 4.0)
		level.hero.velocity = Vector2.ZERO
		level.cam.call("snap")
		for i in 45:
			await physics_frame
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_environment("OUT"), OS.get_environment("NAME"), k])
		k += 1
	quit()
