extends "res://tests/v6_base.gd"
## TASK_48 part A: L5-A pictures, one every 400 px (rule 16) along the three floors - the spring and the upper floor (gutters,
## crows, the beehive hollow), the middle floor (the chute's end, the wheel, the channels), the flower ledge, the root cave
## (under water), the sapling yard - plus the places the review needs (dry and wet gutters, Fenwyl's trail, a crow's warning, the
## turning wheel, a wrong channel with its smoke pit, the hatch, the arena gate, the arena, the watered sapling).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game_v4 --resolution 1280x720 --fixed-fps 60 \
##     -s res://tests/l5a_walk_shots.gd -- --out=/abs/dir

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
	OS.set_environment("NO_INTRO", "1")
	Pieces.grant("P4")
	Economy.add_coins(400)
	Inventory.buy_tool("gutter_kit")
	await load_level("ch01_l5_a")
	for n in get_nodes_in_group("v6_crow"):
		n.set_process(false)
		n.set_physics_process(false)
	await at(700.0, 700.0)
	await shot("place_spring_dry")
	var n := 0
	for x in range(-200, 2001, 400):
		await at(float(x), 700.0)
		await shot("top_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for x in range(2200, 3901, 400):
		await at(float(x), 1680.0)
		await shot("middle_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for x in range(3300, 3801, 400):
		await at(float(x), 1280.0)
		await shot("ledge_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for x in range(4100, 5601, 400):
		await at(float(x), 2520.0)
		await shot("cave_%02d_x%04d" % [n, x])
		n += 1
	n = 0
	for x in range(5700, 8301, 400):
		await at(float(x), 1980.0)
		await shot("yard_%02d_x%04d" % [n, x])
		n += 1
	# the review's places
	var st = level.v6
	st.set_flag("kit_out")
	var g1: Node2D = prop("v6_gutters", func(d): return String(d.get("id", "")) == "g1")
	for r in g1.cells.size():
		for c in g1.cols():
			g1.placed[r][c] = true
	g1.refresh()
	await at(600.0, 700.0)
	await shot("place_g1_dripping")
	st.set_flag("w1")
	st.set_flag("s2_posts")
	var g2: Node2D = prop("v6_gutters", func(d): return String(d.get("id", "")) == "g2")
	for r in g2.cells.size():
		for c in g2.cols():
			g2.placed[r][c] = true
	g2.refresh()
	await at(1650.0, 900.0)
	await shot("place_g2_spilling")
	var crow: Node2D = prop("v6_crow")
	crow.set_process(true)
	crow.set_physics_process(true)
	crow.t = 0.05
	for i in 90:
		await process_frame
		if crow.state == "wings":
			break
	await shot("place_crow_wings")
	g2.show_trail()
	await secs(0.5)
	await shot("place_fenwyl_trail")
	for k in g2.trail:
		var cr: PackedStringArray = String(k).split(",")
		g2.rots[int(cr[1])][int(cr[0])] = int(g2.trail[k])
	g2.refresh()
	await secs(0.5)
	await shot("place_g2_wet")
	await at(2060.0, 900.0)
	await shot("place_beehive")
	await at(2600.0, 900.0)
	await shot("place_chute_wet")
	st.set_flag("wheel_on")
	await at(3100.0, 1680.0)
	await shot("place_wheel_turning")
	var ch: Node2D = prop("v6_channels")
	ch.open((int(ch.right) + 1) % 3)
	await at(3700.0, 1680.0)
	await shot("place_wrong_channel")
	st.set_flag("flower_wet")
	await at(3500.0, 1280.0)
	await shot("place_flower_open")
	await at(5260.0, 2520.0)
	await shot("place_hatch")
	st.set_flag("hatch_open")
	await at(5900.0, 1980.0)
	await shot("place_arena_gate")
	st.set_flag("w3")
	st.set_flag("boss_free")
	st.set_flag("sap_wet")
	st.set_flag("pollen_in")
	await secs(2.0)
	await at(7600.0, 1980.0)
	await shot("place_sapling_watered")
	var ar := Arena.make("arena_l5_a", level)      # (last: a manual arena keeps the camera and hides the hero)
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
