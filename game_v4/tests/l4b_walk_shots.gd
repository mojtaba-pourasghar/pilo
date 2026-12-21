extends "res://tests/v6_base.gd"
## TASK_47 part B: L4-B pictures, one every 400 px (rule 16) along the climb - the crystal hall, the shaft (every 400 px up,
## three columns in view), the spore corridor, Perin's roof, the drum room, the arena door and the surface - plus the places the
## review needs (the altar, the sleeping roots without W4, the held root, the ladder, the knots with W4's marks, the arena).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game_v4 --resolution 1280x720 --fixed-fps 60 \
##     -s res://tests/l4b_walk_shots.gd -- --out=/abs/dir

var out := ""


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	OS.set_environment("KEY_SEED", "1")
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("NO_ARENA", "1")
	OS.set_environment("FOX_STAGE", "2")
	Pieces.grant("Q3")
	await load_level("ch01_l4_b")
	await at(820.0, 3990.0)
	await shot("place_sleeping_roots_no_w4")
	for w in get_nodes_in_group("trace_window"):
		w.call("close")
	paused = false
	Pieces.grant("W4")
	level.v6.set_flag("roots_awake")
	for g in ["v6_beetle", "v6_pods"]:
		for n in get_nodes_in_group(g):
			n.set_physics_process(false)
			n.set_process(false)
	var n := 0
	for x in range(-200, 1001, 400):
		await at(float(x), 3990.0)
		await shot("hall_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for y in range(3900, 1999, -400):
		await at(1300.0, float(y))
		await shot("shaft_%02d_y%04d" % [n, y])
		n += 1
	n = 0
	for x in range(1700, 3101, 400):
		await at(float(x), 1990.0)
		await shot("corridor_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for x in range(2300, 3101, 400):
		await at(float(x), 1490.0)
		await shot("roof_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for x in range(3300, 3801, 400):
		await at(float(x), 1990.0)
		await shot("drums_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for x in range(4000, 5401, 400):
		await at(float(x), 1100.0)                        # (from above the slope: from 1390 the floor search started inside its soil)
		await shot("surface_%02d_x%04d" % [n, x])
		n += 1
	await at(560.0, 3990.0)
	await shot("place_altar")
	level.v6.set_flag("s2_hold")
	await at(1300.0, 3190.0)
	await shot("place_held_root")
	level.v6.set_flag("s3_ladder")
	await at(1300.0, 2790.0)
	await shot("place_ladder")
	await at(1130.0, 1670.0)
	await shot("place_perin_perch")
	level.v6.set_flag("s4_lit")
	await at(2100.0, 1990.0)
	await shot("place_corridor_lit")
	await at(3540.0, 1990.0)
	await shot("place_knots_w4")
	var ar := Arena.make("arena_l4_b", level)
	ar.manual = true
	level.add_child(ar)
	for i in 150:
		ar.step(1.0 / 60.0)
		await process_frame
	await shot("place_arena")


func at(x: float, y: float) -> void:
	var a: HeroBody = level.v6.actor()
	var fy: float = level.floor_below(x, y - 20.0)
	a.global_position = Vector2(x, (fy if fy < 1e8 else y) - 2.0)
	a.velocity = Vector2.ZERO
	level.control.run = 0.0
	level.cam.call("snap")
	await secs(1.0)


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("shot ", name)
