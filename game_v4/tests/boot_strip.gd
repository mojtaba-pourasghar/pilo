extends SceneTree
## Strip of the lower legs in run phases, a jump, a fall and a slide, enlarged (boot fix):
##   godot --path game_v4 -s tests/boot_strip.gd -- --who=grandfather --out=a.png
func _init() -> void:
	var who := "grandfather"
	var out := "user://boots.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who = a.trim_prefix("--who=")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var cases := []
	for i in 8:
		cases.append(["run", i / 8.0])
	cases += [["jump", 0.0], ["fall", 0.0], ["slide", 0.0], ["idle", 0.0]]
	var tiles: Array[Image] = []
	for c in cases:
		var r: PartRig = GrandfatherRig.new() if who == "grandfather" else ArsamRig.new()
		r.position = Vector2(300, 600)
		r.set_base_scale(0.5)
		root.add_child(r)
		r.on_floor = c[0] in ["run", "idle", "slide"]
		r.facing = 1.0
		match c[0]:
			"run": r.vel = Vector2(430, 0)
			"jump": r.vel = Vector2(200, -300)
			"fall": r.vel = Vector2(200, 500)
			"slide": r.vel = Vector2(380, 0); r.sliding = true
		for k in 40:
			r.phase = c[1]
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		var foot: float = r.rig_point("boot_n", Vector2(60, 300)).y * 0.5 + 600 if false else 600.0
		tiles.append(img.get_region(Rect2i(150, 380, 300, 260)))
		r.queue_free()
		await process_frame
	var sheet := Image.create(300 * 6, 260 * 2, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(0, 0, 300, 260), Vector2i((i % 6) * 300, (i / 6) * 260))
	sheet.save_png(out)
	quit()
