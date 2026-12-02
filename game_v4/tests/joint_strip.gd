extends SceneTree
## Close-ups of the knee and the elbow (near arm/leg) in many poses (fix_joints):
##   godot --path game_v4 -s tests/joint_strip.gd -- --who=arsam --out=a.png
const POSES := ["run0", "run1", "run2", "run3", "run4", "run5", "jump", "fall", "land", "slide", "glide", "vine", "crouch", "work", "measure", "bow"]
func _init() -> void:
	var who := "grandfather"
	var out := "user://joints.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who = a.trim_prefix("--who=")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var rows: Array[Image] = []
	for joint in ["knee", "elbow"]:
		for p in POSES:
			var r: PartRig = GrandfatherRig.new() if who == "grandfather" else ArsamRig.new()
			r.position = Vector2(300, 640)
			r.set_base_scale(0.7)
			root.add_child(r)
			r.on_floor = true
			r.facing = 1.0
			var ph := 0.0
			if p.begins_with("run"):
				r.vel = Vector2(430, 0)
				ph = int(p.substr(3)) / 6.0
			match p:
				"jump": r.vel = Vector2(200, -300); r.on_floor = false
				"fall": r.vel = Vector2(200, 500); r.on_floor = false
				"land": r.vel = Vector2(0, 0)
				"slide": r.vel = Vector2(380, 0); r.sliding = true
				"glide": r.vel = Vector2(250, 120); r.on_floor = false; r.gliding = true
				"vine": r.on_vine = true; r.on_floor = false
				"work": if who == "grandfather": r.work = 1.0; r.work_swing = -0.3
				"measure": if who == "grandfather": r.measure = 1.0
				"bow": if who == "arsam": r.bow_w = 1.0; r.bow_pull = 1.0
			for k in 40:
				r.phase = ph
				await process_frame
			if p == "land":
				r.landed(900.0)
				for k in 4:
					await process_frame
			var part := "thigh_n" if joint == "knee" else ("arm_n" if who == "grandfather" else "sleeve_n")
			var child := "shin_n" if joint == "knee" else "forearm_n"
			var at := Vector2(float(r.data.parts[child].at[0]), float(r.data.parts[child].at[1]))
			var c := r.to_global(r.rig_point(part, at))
			var img := root.get_viewport().get_texture().get_image()
			var reg := Rect2i(int(c.x) - 100, int(c.y) - 100, 200, 200).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
			var tile := Image.create(200, 200, false, Image.FORMAT_RGBA8)
			tile.fill(Color("a9d3c2"))
			tile.blit_rect(img, reg, Vector2i(0, 0) + (reg.position - Vector2i(int(c.x) - 100, int(c.y) - 100)))
			tile.resize(300, 300, Image.INTERPOLATE_LANCZOS)
			rows.append(tile)
			r.queue_free()
			await process_frame
	var n := POSES.size()
	var sheet := Image.create(300 * 8, 300 * 4, false, Image.FORMAT_RGBA8)
	for i in rows.size():
		sheet.blit_rect(rows[i], Rect2i(0, 0, 300, 300), Vector2i((i % 8) * 300, (i / 8) * 300))
	sheet.save_png(out)
	quit()
