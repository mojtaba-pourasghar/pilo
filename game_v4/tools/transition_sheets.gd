extends SceneTree
## TASK_20: for the level in LEVEL, 4 frames around each zone border (-900, -350, 0, +450 px from the border) + a report
## of which borders have a ZoneMouth. OUT=dir. Run under xvfb with --rendering-driver opengl3.
func _init() -> void:
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await process_frame
	level.control.set_process(false)
	level.control.set_process_unhandled_input(false)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var mouths := []
	for c in level.get_children():
		if c is ZoneMouth:
			mouths.append(c)
	var zi := 0
	for z in level.ZONES:
		if zi == 0:
			zi += 1
			continue
		var bx := float(z[0])
		var m: ZoneMouth = null
		for mm in mouths:
			if absf(mm.bx - bx) < 2.0:
				m = mm
		print("BORDER ", z[1], " x=", bx, " mouth=", m != null)
		var gy := m.gy if m != null else 300.0
		var k := 0
		for off in [-900.0, -350.0, 0.0, 450.0]:
			level.hero.global_position = Vector2(bx + off, gy - 400.0)
			level.hero.velocity = Vector2.ZERO
			level.hero.facing = 1.0
			level.cam.snap()
			for f in 90:
				await physics_frame
			level.cam.snap()
			for f in 12:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/z%d_%d.png" % [out, zi, k])
			k += 1
		zi += 1
	quit()
