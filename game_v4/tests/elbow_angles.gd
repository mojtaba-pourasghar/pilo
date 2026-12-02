extends SceneTree
## The near arm of Arsam bent to 0, 45, 80, 110, 130, 140 degrees (hand-set angles), enlarged: tests/elbow_angles.gd -- --out=a.png
func _init() -> void:
	var out := "user://elbow_angles.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var tiles: Array[Image] = []
	for deg in [0, 45, 80, 110, 130, 140]:
		var r := ArsamRig.new()
		r.position = Vector2(300, 700)
		r.set_base_scale(1.1)
		root.add_child(r)
		r.on_floor = true
		for k in 20:
			await process_frame
		r.set_process(false)
		r.set_angle("forearm_n", -deg_to_rad(float(deg)))
		r.set_angle("arm_n", -0.5)
		(r.sprites["elbow_cap_n"] as Sprite2D).modulate.a = smoothstep(deg_to_rad(60.0), deg_to_rad(80.0), deg_to_rad(float(deg)))
		r.update_skins()
		await process_frame
		await process_frame
		var c: Vector2 = r.to_global(r.rig_point("sleeve_n", Vector2(float(r.data.parts.forearm_n.at[0]), float(r.data.parts.forearm_n.at[1]))))
		var img := root.get_viewport().get_texture().get_image()
		var t := Image.create(300, 300, false, Image.FORMAT_RGBA8)
		t.fill(Color("a9d3c2"))
		var reg := Rect2i(int(c.x) - 150, int(c.y) - 150, 300, 300).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
		t.blit_rect(img, reg, reg.position - Vector2i(int(c.x) - 150, int(c.y) - 150))
		tiles.append(t)
		r.queue_free()
		await process_frame
	var sheet := Image.create(300 * tiles.size(), 300, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(0, 0, 300, 300), Vector2i(i * 300, 0))
	sheet.save_png(out)
	quit()
