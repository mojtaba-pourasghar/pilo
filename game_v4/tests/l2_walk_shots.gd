extends "res://tests/v6_base.gd"
## The "every 400 px" pictures of both level-2 parts, the whole length: the closed ways and the guardian are taken away
## first, so the hero really stands in the scenes behind them (baseline_check's own pictures stop at the first closed way).
##   godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 -s res://tests/l2_walk_shots.gd -- --out=C:/dir
## then  python tools/l2_walk_sheets.py C:/dir


func run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	Economy.add_coins(1000)
	for part in ["a", "b"]:
		if part == "b":
			Pieces.clear()
			Pieces.grant("W2")
			Deeds.set_done("bridge_wedges")
		Inventory.buy_tool("wedge_rope_kit")
		Inventory.awaken("pilo_elder")
		await load_level("ch01_l2_" + part)
		for g in level.data.get("goals", []):
			level.v6.flags[String(g.until)] = true
		for c in get_nodes_in_group("v6_arena"):
			level.v6.flags[String(c.d.flag)] = true
			c.queue_free()
		for c in get_nodes_in_group("v6_gate"):
			c.queue_free()
		for x in range(300, 8000, 400):
			if level.hero.vine != null:
				level.hero.vine.call("let_go")
				level.hero.vine = null
			level._text_q.clear()
			level._text_t = 0.0
			paused = false
			put(float(x), 300.0)
			level.cam.call("snap")
			await secs(1.6)
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%05d.png" % [out, part, x])
