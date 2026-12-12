extends SceneTree
## Q100: the hammer hit (owner's sparks, additive) over a dusk ground, three sizes, at 0.05 / 0.14 / 0.3 s.
##   godot -s res://tests/hammer_hit_shot.gd -- --out=DIR
var out := "/tmp"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	get_root().size = Vector2i(1200, 400)
	var bg := TextureRect.new()
	bg.texture = load("res://art/l1/k2/key2_hollowlog_far.jpg")
	bg.size = Vector2(1200, 400)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(bg)
	var n := Node2D.new()
	root.add_child(n)
	var imgs: Array = []
	for t in [0.05, 0.14, 0.3]:
		for c in n.get_children():
			c.free()
		for p in 3:
			HammerHit.spawn(n, Vector2(200 + p * 400, 220), p)
		var el := 0.0
		while el < t:
			await process_frame
			el += 1.0 / 60.0
		await RenderingServer.frame_post_draw
		imgs.append(get_root().get_viewport().get_texture().get_image())
	var sheet := Image.create(1200, 1200, false, Image.FORMAT_RGBA8)
	for i in imgs.size():
		var im: Image = imgs[i]
		im.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(im, Rect2i(0, 0, 1200, 400), Vector2i(0, i * 400))
	sheet.save_png(out + "/hammer_hit.png")
	quit()
