extends "res://tests/v6_base.gd"
## TASK_46: L3-A pictures along the way, one every 400 px (rule 16), the hero standing on the route at that x; plus the places
## the review needs (fountain, ledges, levers, pool high, curtain, latch, arena door, deed). A window is needed:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game_v4 --resolution 1280x720 --fixed-fps 60 \
##     -s res://tests/l3a_walk_shots.gd -- --out=/abs/dir
## tools/l3a_review_sheets.py turns them into the jpgs of docs/screens/baseline/review_l3a/.

var out := ""

## the height the route runs at around x (so the hero stands on the main way, not on a ledge above or a pit below)
const ROUTE := [[0, 2600], [1440, 2380], [1640, 2380], [2000, 2200], [2300, 2000], [2650, 900], [3150, 900], [3450, 900], [3700, 900],
	[4100, 900], [4300, 900], [4400, 1400], [5000, 1400], [5120, 900], [7800, 900]]


func route_y(x: float) -> float:
	for i in ROUTE.size() - 1:
		if x >= ROUTE[i][0] and x <= ROUTE[i + 1][0]:
			return lerpf(ROUTE[i][1], ROUTE[i + 1][1], (x - ROUTE[i][0]) / float(ROUTE[i + 1][0] - ROUTE[i][0]))
	return 900.0


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	OS.set_environment("KEY_SEED", "1")
	Economy.add_coins(1000)
	Inventory.buy_tool("lever_hook")
	Inventory.awaken("pilo_elder")
	await load_level("ch01_l3_a")
	var x := 0.0
	var n := 0
	while x <= 7600.0:
		await at(x, route_y(x) - 60.0)
		await shot("walk_%02d_x%04d" % [n, int(x)])
		x += 400.0
		n += 1
	for p in [["fountain", 1700.0, 2380.0], ["zigzag", 2450.0, 1700.0], ["levers", 3000.0, 900.0], ["s4_treasure", 3100.0, 500.0], ["curtain", 4150.0, 900.0],
			["underwater", 4800.0, 1300.0], ["latch", 5180.0, 900.0], ["guardian", 5560.0, 900.0], ["deed", 6820.0, 900.0]]:
		await at(float(p[1]), float(p[2]))
		await shot("place_%s" % p[0])
	level.v6.set_flag("g1_open")
	await secs(4.0)
	await at(3480.0, 900.0)
	await shot("place_pool_high")


func at(x: float, y: float) -> void:
	put(x, y)
	level.cam.call("snap")
	await secs(1.2)


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("shot ", name)
