extends SceneTree
## The grandfather's blink, close up: open - half - closed - half (TASK_12-4):  godot --path game_v4 --rendering-driver opengl3 -s res://tests/gf_blink.gd -- --out=a.png
func _init() -> void:
	var out := "user://gf_blink.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var r := GrandfatherRig.new()
	r.set_base_scale(1.1)
	r.position = Vector2(300, 1050)
	r.on_floor = true
	root.add_child(r)
	for i in 6:
		await process_frame
	var tiles: Array[Image] = []
	for lid in ["open", "half", "closed", "half", "open"]:
		r._blink_in = 99.0
		r._blink_t = -1.0
		for i in 3:
			await process_frame
		r.set_variant("eye", lid)
		r.set_process(false)
		await process_frame
		var img := root.get_viewport().get_texture().get_image()
		r.set_process(true)
		var head: Vector2 = r.bones["head"].global_position
		tiles.append(img.get_region(Rect2i(int(head.x) - 90, int(head.y) - 215, 300, 300)))
	var sheet := Image.create(300 * tiles.size(), 300, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(0, 0, 300, 300), Vector2i(i * 300, 0))
	sheet.save_png(out)
	quit()
