extends "res://tests/v6_base.gd"
## TASK_47 part A: L4-A pictures, one every 400 px (rule 16) along each band of the hub - S1's shelf, the west tunnel / hall /
## arena / grove floor, the deep tunnel, the upper tunnel and the flooded tunnel - plus the places the review needs.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game_v4 --resolution 1280x720 --fixed-fps 60 \
##     -s res://tests/l4a_walk_shots.gd -- --out=/abs/dir [--band=s1|floor|deep|up|lane|places]

var out := ""
var only := ""

const BANDS := {"s1": [-600, 1000, 940], "floor": [-600, 5200, 1640], "deep": [1300, 2900, 2440], "up": [1400, 2900, 740], "lane": [1500, 2900, 2900]}


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--band="):
			only = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	OS.set_environment("KEY_SEED", "1")
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("NO_ARENA", "1")
	Inventory.awaken("pilo_elder")
	Pieces.grant("P3")
	Economy.add_coins(500)
	Inventory.buy_tool("rhythm_hammer")
	await load_level("ch01_l4_a")
	for g in ["v6_stump", "v6_beetle"]:          # (the guard does not send him back and no beetle bites while the photos are taken)
		for n in get_nodes_in_group(g):
			n.set_physics_process(false)
			n.set_process(false)
	for b in ["s1", "floor", "deep", "up", "lane"]:
		if only != "" and only != b:
			continue
		var r: Array = BANDS[b]
		var x := float(r[0])
		var n := 0
		while x <= float(r[1]):
			await at(x, float(r[2]))
			await shot("%s_%02d_x%04d" % [b, n, int(x)])
			x += 400.0
			n += 1
	if only == "" or only == "places":
		for p in [["s1_beats", 520.0, 900.0], ["hall_drums", 1980.0, 1600.0], ["west_pit", 560.0, 1600.0], ["deep_dark", 2150.0, 2400.0],
				["w4_room", 1620.0, 2400.0], ["chimney", 2610.0, 1300.0], ["guard", 1900.0, 700.0], ["flooded_mouth", 2830.0, 2400.0],
				["treasure", 1820.0, 2950.0], ["air_pocket", 2250.0, 2950.0], ["door", 2850.0, 1600.0], ["grove", 4700.0, 1600.0]]:
			await at(float(p[1]), float(p[2]))
			await shot("place_%s" % p[0])
		level.v6.set_flag("drums_read")
		for f in ["rh1", "rh2", "rh3"]:
			level.v6.set_flag(f)
		await at(1980.0, 1600.0)
		await shot("place_drums_fenwyl")
		var ar := Arena.make("arena_l4_a", level)
		ar.manual = true
		level.add_child(ar)
		for i in 150:
			ar.step(1.0 / 60.0)
			await process_frame
		await shot("place_arena")


func at(x: float, y: float) -> void:
	var a: HeroBody = level.v6.actor()
	var fy: float = level.floor_below(x, y)
	a.global_position = Vector2(x, (fy if fy < 1e8 else y) - 2.0)
	a.velocity = Vector2.ZERO
	level.control.run = 0.0
	level.cam.call("snap")
	await secs(1.0)


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("shot ", name)
