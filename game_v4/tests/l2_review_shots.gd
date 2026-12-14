extends "res://tests/v6_base.gd"
## Q129: the pictures the project manager looks at for baseline rows 2 (camera at the changes), 15 (hints), 17 (interface) and
## 18 (loading and story) of level 2. A window is needed; the saves are the throw-away ones of v6_base.
##   godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 -s res://tests/l2_review_shots.gd -- --out=C:/dir
## Writes PNGs named <row>_<part>_<nn>_<what>.png; tools/l2_review_sheets.py makes the jpgs in docs/screens/baseline/review_l2.

var out := ""


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	Economy.add_coins(1000)
	await camera()
	await hints()
	await interface()
	await story()


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("shot ", name)


## the hero at x, the camera on him, a moment for the lines to show
func at(x: float, wait := 1.4, y := 200.0) -> void:
	paused = false
	level.control.run = 0.0
	put(x, y)
	level.cam.call("snap")
	await secs(wait)


func part(id: String, deeds := true) -> void:
	if id.ends_with("_b"):
		Pieces.clear()
		if deeds:
			Pieces.grant("W2")
			Deeds.set_done("bridge_wedges")
	Inventory.buy_tool("wedge_rope_kit")
	Inventory.awaken("pilo_elder")
	await load_level(id)


## a jump along the level is not a walk: the jobs well behind this place count as done (the goal chip and the gates follow),
## and no line said at an earlier picture is left waiting
func story_to(x: float) -> void:
	for g in level.data.get("goals", []):
		if float(g.x) < x - 400.0:
			level.v6.flags[String(g.until)] = true
	level._text_q.clear()
	level._text_t = 0.0
	for c in level.get_children():
		if c is CanvasLayer:
			for l in c.find_children("*", "Label", true, false):
				if l == level.get("_last_bubble") or l == level.get("_last_banner"):
					l.queue_free()


func camera() -> void:
	for spec in [["a", [["zone_shade", 2900.0], ["pond", 3330.0], ["zone_night", 4600.0], ["guardian", 6450.0]]],
			["b", [["first_bridge", 1900.0], ["zone_dark", 5380.0], ["back_to_light", 5850.0], ["falling_bridge", 7150.0]]]]:
		await part("ch01_l2_" + spec[0])
		var n := 1
		for p in spec[1]:
			story_to(float(p[1]))
			await at(float(p[1]), 2.2)
			await shot("row02_%s_%02d_%s" % [spec[0], n, p[0]])
			n += 1


func hints() -> void:
	for spec in [["a", [["start", 260.0], ["tamrel", 800.0], ["beam_job", 1080.0], ["gate_beam", 1290.0], ["platform", 1930.0], ["unfinished_pier", 3900.0],
				["pier_job", 4080.0], ["grooves", 4780.0], ["basket", 5130.0], ["loose_log", 330.0], ["crack_and_stones", 1460.0], ["upper_column_vine", 4960.0],
				["guardian", 6330.0], ["wedges_gate", 7520.0]]],
			["b", [["start", 260.0], ["quorin", 800.0], ["rope_gate", 1530.0], ["plate", 1700.0], ["pipe", 2640.0], ["knot_gate", 3850.0],
				["reed", 1620.0], ["weight_rope", 4490.0], ["dark_gate", 5510.0], ["upper_bough_vine", 6120.0], ["guardian", 6150.0],
				["sling_gate", 6770.0]]]]:
		await part("ch01_l2_" + spec[0])
		var n := 1
		for p in spec[1]:
			story_to(float(p[1]))
			if p[0] == "sling_gate":                       # (it lies past the guardian: shown as after he is freed)
				for d in get_nodes_in_group("v6_arena"):
					level.v6.flags[String(d.d.flag)] = true
					d.queue_free()
			await at(float(p[1]), 2.0)
			await shot("row15_%s_%02d_%s" % [spec[0], n, p[0]])
			n += 1
	# B without what the past should have done: the «trace of time» window
	await part("ch01_l2_b", false)
	await at(2820.0, 0.8)
	var time := 0.0
	while time < 8.0 and get_nodes_in_group("trace_window").is_empty():
		level.control.run = 1.0
		await process_frame
		time += 1.0 / 60.0
	level.control.run = 0.0
	await secs(1.0)
	await shot("row15_b_10_trace_of_time")


func interface() -> void:
	for spec in [["a", 880.0, 3560.0], ["b", 1100.0, 4950.0]]:
		var p: String = spec[0]
		await part("ch01_l2_" + p)
		await at(300.0, 3.0)
		await shot("row17_%s_01_play" % p)
		await at(float(spec[1]), 1.0)
		await shot("row17_%s_02_switch_offered" % p)
		level.v6.get_meta("hud").press_switch()
		await secs(1.2)
		await shot("row17_%s_03_helper_in_control" % p)
		level.v6.party.switch_back()
		await at(float(spec[2]), 3.0, 1250.0)
		level.hero.global_position = Vector2(float(spec[2]) - 200.0, 1330.0)
		level.cam.call("snap")
		await secs(2.0)
		await shot("row17_%s_04_under_water" % p)
		level._text_q.clear()                      # Q136: a long line under water stands under the goal chip, in two lines
		level._text_t = 0.0
		level._banner(Strings.t("l2%s_goal_%s_hint" % [p, "stones" if p == "a" else "guardian"]) + " " + Strings.t("v6_too_heavy"))
		await secs(1.0)
		await shot("row17_%s_04b_long_line_under_water" % p)
		await part("ch01_l2_" + p)
		await at(600.0, 1.0)
		var menu := PauseMenu.new()
		level.add_child(menu)
		await secs(0.8)
		await shot("row17_%s_05_pause" % p)
		menu.queue_free()
		await frames(3)
		paused = false
		Flow.level = "ch01_l2_" + p          # (the defeat window opens only for a level the menus asked for)
		for i in 8:
			if level.health <= 0:
				break
			level.hero.invuln = 0.0
			level.hurt(level.hero.global_position.x + 50.0, "test", 2)
			await secs(0.15)
		await create_timer(4.2, true, false, true).timeout
		await shot("row17_%s_06_defeat_window" % p)
		Flow.level = ""
		await unload()
		var host := Node2D.new()
		root.add_child(host)
		var arena := Arena.make("arena_l2_" + p, host)
		arena.manual = true
		host.add_child(arena)
		var t := 0.0
		while t < 8.0 and String(arena.boss.state) != "tele":
			arena_drive(arena, "stand" if t > 30.0 else "win")
			arena.step(1.0 / 60.0)
			await process_frame
			t += 1.0 / 60.0
		await frames(3)
		await shot("row17_%s_07_arena_warning" % p)
		t = 0.0
		while t < 120.0 and arena.window_t <= 0.0 and not arena.over:
			arena_drive(arena, "win")
			arena.step(1.0 / 60.0)
			await process_frame
			t += 1.0 / 60.0
		await frames(3)
		await shot("row17_%s_08_arena_chain" % p)
		paused = false
		host.queue_free()
		await frames(3)


func story() -> void:
	await unload()
	var n := 1
	for id in ["ch01_l2_a", "ch01_l2_b"]:
		Flow.level = id
		Flow.intro = true
		var loading: Node = load("res://scenes/loading.tscn").instantiate()
		root.add_child(loading)
		await frames(20)
		await shot("row18_%s_01_loading" % id.right(1))
		if is_instance_valid(loading):          # (it frees itself once the level is loaded)
			loading.queue_free()
		await frames(5)
		if current_scene != null:               # (the loading screen opens the level by itself: it must not stay behind)
			current_scene.queue_free()
			current_scene = null
			await frames(3)
	Flow.level = ""
	await load_level("ch01_l2_a")
	var prep := PrepWindow.new()
	prep.level_id = "ch01_l2_a"
	level.add_child(prep)
	await secs(1.0)
	await shot("row18_a_02_preparation")
	prep.queue_free()
	await frames(3)
	paused = false
	Pieces.grant("W2")
	for what in [["in", "entry"], ["mid", "middle"], ["out", "end"]]:
		var cards := Cards.open(level, "ch01_l2", what[0])
		if cards == null:
			continue
		var i := 1
		var total := cards.keys.size()
		while i <= total:
			await create_timer(0.6, true, false, true).timeout
			cards._text.visible_ratio = 1.0          # (the picture shows the whole line)
			await frames(2)
			await shot("row18_cards_%02d_%s_%d" % [n, what[1], i])
			cards.advance()
			i += 1
			n += 1
		await frames(3)
	Pieces.clear()
	var partial := Cards.open(level, "ch01_l2", "mid")
	if partial != null:
		var i := 1
		var total := partial.keys.size()
		while i <= total:
			await create_timer(0.6, true, false, true).timeout
			partial._text.visible_ratio = 1.0
			await frames(2)
			await shot("row18_cards_%02d_middle_without_past_%d" % [n, i])
			partial.advance()
			i += 1
			n += 1
