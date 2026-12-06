extends SceneTree
## TASK_23B: one sheet per fox stage: every animation, 5 frames each (rows) -> OUT/fox_s?_anim.jpg
const ST := ["idle", "walk", "run", "jump", "fall", "attack", "hit", "happy"]
func _init() -> void:
	RenderingServer.set_default_clear_color(Color("60788c"))
	var out := "user://fa"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	for sid in ["fox_s1", "fox_s2", "fox_s3"]:
		var sheet := Image.create(5 * 300, 8 * 250, false, Image.FORMAT_RGB8)
		sheet.fill(Color("60788c"))
		for row in ST.size():
			for col in 5:
				var r := FoxRig.new()
				r.build(sid)
				r.position = Vector2(170, 225)
				r.scale = Vector2.ONE * 0.21
				root.add_child(r)
				r.anim(ST[row], float(col) * 0.2 + 0.05, 0.0)
				await process_frame
				await process_frame
				var img := root.get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, 300, 250))
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, 300, 250), Vector2i(col * 300, row * 250))
				r.queue_free()
				await process_frame
		sheet.save_jpg("%s/%s_anim.jpg" % [out, sid], 0.85)
		print("sheet ", sid)
	quit()
