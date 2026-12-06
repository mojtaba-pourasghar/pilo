extends SceneTree
## TASK_23B: the interim sprites: idle / walk / attack / hit / free (3 frames each) -> OUT/interim_enemies.jpg
func _init() -> void:
	RenderingServer.set_default_clear_color(Color("60788c"))
	var out := "user://ie"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/interim_sprites.json"))
	var ids: Array = d.enemies.keys()
	var sts := ["idle", "walk", "attack", "hit", "free"]
	var sheet := Image.create(sts.size() * 3 * 160, ids.size() * 200, false, Image.FORMAT_RGB8)
	sheet.fill(Color("60788c"))
	for row in ids.size():
		for si in sts.size():
			for k in 3:
				var s := InterimSprite.new()
				s.tex = load(String(d.enemies[ids[row]].murk))
				s.h = 150.0
				s.position = Vector2(80, 180)
				root.add_child(s)
				s.state = sts[si] if sts[si] != "hit" and sts[si] != "free" else "idle"
				var steps := int(float(k) * 0.28 / 0.016) + 4
				if sts[si] == "hit":
					s.hit()
				if sts[si] == "free":
					s.free_it()
				for i in steps:
					await process_frame
				var img := root.get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, 160, 200))
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, 160, 200), Vector2i((si * 3 + k) * 160, row * 200))
				s.queue_free()
				await process_frame
	sheet.save_jpg(out + "/interim_enemies.jpg", 0.85)
	print("done ", ids)
	quit()
