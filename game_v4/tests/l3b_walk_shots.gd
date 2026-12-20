extends "res://tests/v6_base.gd"
## TASK_46 part B: L3-B pictures along the way, one every 400 px (rule 16), the hero standing on the main route at that x; plus
## the places the review needs (the dip, the slides, the gorge floor, the chasm and Quorin, the cloud nest, the upper ledge, the
## fish hatch, the lit mural, the full canal, the plate, the pool with and without the deed, the eel, the arena door, the shaft).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game_v4 --resolution 1280x720 --fixed-fps 60 \
##     -s res://tests/l3b_walk_shots.gd -- --out=/abs/dir
## tools/l3a_review_sheets.py <dir> review_l3b turns them into the jpgs of docs/screens/baseline/review_l3b/.

var out := ""

const ROUTE := [[0, 900], [480, 900], [760, 940], [1060, 940], [1250, 900], [1330, 945], [1760, 1080], [1900, 1100], [2300, 1230],
	[3250, 1230], [3420, 1400], [4880, 1400], [5390, 1400], [5400, 1350], [7700, 1350], [7720, 1100], [8600, 1100]]


func route_y(x: float) -> float:
	for i in ROUTE.size() - 1:
		if x >= ROUTE[i][0] and x <= ROUTE[i + 1][0]:
			return lerpf(ROUTE[i][1], ROUTE[i + 1][1], (x - ROUTE[i][0]) / float(ROUTE[i + 1][0] - ROUTE[i][0]))
	return 1100.0


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	OS.set_environment("KEY_SEED", "1")
	OS.set_environment("FOX_STAGE", "2")
	for p in ["P1", "Q1", "W2", "P2", "Q2", "W3"]:
		Pieces.grant(p)
	Deeds.set_done("new_channel")
	await load_level("ch01_l3_b")
	level.v6.set_flag("b_log")
	OS.set_environment("NO_ARENA", "1")             # (the arena does not open on the walk: its own photo comes at the end)
	var x := 0.0
	var n := 0
	while x <= 8400.0:
		x = minf(x, 8300.0)                          # (the last one short of the exit at 8450: there the level ends and its window covers the rest)
		await at(x, route_y(x) - 60.0)
		await shot("walk_%02d_x%04d" % [n, int(x)])
		x += 400.0
		n += 1
	for p in [["dip", 820.0, 880.0], ["slide", 1600.0, 900.0], ["gorge", 1700.0, 1450.0], ["chasm_quorin", 2420.0, 1150.0], ["cloud_nest", 2330.0, 1000.0],
			["upper_ledge", 3420.0, 880.0], ["fish_hatch", 3620.0, 1300.0], ["arena_door", 6980.0, 1300.0]]:
		await at(float(p[1]), float(p[2]))
		await shot("place_%s" % p[0])
	level.v6.set_flag("s4_lit")
	await secs(0.5)
	await at(4560.0, 1300.0)
	await shot("place_mural_lit")
	level.v6.set_flag("gates_ok")
	await secs(4.0)
	await at(4860.0, 1300.0)
	await shot("place_canal_full")
	level.companion.call("set_form", 2)
	await at(5500.0, 1250.0)
	await shot("place_plate_form2")
	await at(6200.0, 1300.0)
	await shot("place_pool_deed")
	await at(7900.0, 1900.0)
	await shot("place_shaft")
	DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	await load_level("ch01_l3_b")
	await at(6200.0, 1250.0)
	await shot("place_pool_nodeed")
	await at(6150.0, 1750.0)
	await shot("place_eel_nodeed")
	var ar := Arena.make("arena_l3_b_nodeed", level)
	ar.manual = true
	level.add_child(ar)
	for i in 90:
		ar.step(1.0 / 60.0)
		await process_frame
	await shot("place_arena")


func at(x: float, y: float) -> void:
	put(x, y)
	level.cam.call("snap")
	await secs(1.2)


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("shot ", name)
