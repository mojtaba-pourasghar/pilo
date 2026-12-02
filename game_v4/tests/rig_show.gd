extends SceneTree
## Renders the puppet (who=arsam|grandfather) in a few poses on a flat floor, one PNG: tests/rig_show.gd -- --who=grandfather --out=a.png
func _init() -> void:
	var who := "grandfather"
	var out := "user://rig.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who = a.trim_prefix("--who=")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var poses := ["idle", "run", "jump", "fall", "glide", "slide", "work", "measure"]
	var rigs := []
	for i in poses.size():
		var r: PartRig = GrandfatherRig.new() if who == "grandfather" else ArsamRig.new()
		r.position = Vector2(90 + i * 150, 560)
		root.add_child(r)
		r.call("set_base_scale", 0.3)
		rigs.append(r)
	await process_frame
	for i in poses.size():
		var r = rigs[i]
		match poses[i]:
			"run":
				r.vel = Vector2(480, 0)
			"jump":
				r.vel = Vector2(300, -700)
				r.on_floor = false
			"fall":
				r.vel = Vector2(200, 700)
				r.on_floor = false
			"glide":
				r.vel = Vector2(300, 100)
				r.on_floor = false
				r.gliding = true
			"slide":
				r.on_floor = true
				r.sliding = true
				r.vel = Vector2(400, 0)
			"measure":
				if who == "grandfather":
					r.measure = 1.0
			"work":
				if who == "grandfather":
					r.work = 1.0
					r.work_swing = -0.3
	for k in 70:
		for i in poses.size():
			rigs[i].phase = 0.125 + (0.0 if poses[i] != "run" else 0.0)
			if poses[i] == "run":
				rigs[i].phase = 0.15
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
