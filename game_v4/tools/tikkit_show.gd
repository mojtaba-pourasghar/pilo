extends SceneTree
func _init() -> void:
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var out := "user://tikkit.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var r := PartRig.new()
	r.build("tikkit")
	r.scale = Vector2.ONE * 0.9
	r.position = Vector2(320, 520)
	root.add_child(r)
	for i in 6:
		await process_frame
	var names := ""
	for n in r.bones: names += n + " "
	print(names)
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
