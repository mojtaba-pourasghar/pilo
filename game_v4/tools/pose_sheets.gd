extends SceneTree
## TASK_23: four poses of every intake rig (rest, walk, attack, hit) next to x_assembled.png -> OUT/<id>_poses.jpg
## Generic procedural poses by part-name patterns (the rigs have no animation yet): xvfb godot --path game_v4 -s tools/pose_sheets.gd
const IDS := ["fox_s1", "fox_s2", "fox_s3", "en01_murkling_murk", "en01_murkling_freed", "en02_barkshield_murk", "en02_barkshield_freed", "en06_spinroot_murk", "en06_spinroot_freed",
	"en05_murkmoth_murk", "en05_murkmoth_freed", "en03_murkangler_murk", "en03_murkangler_freed", "antlerion_calm", "antlerion_murk", "antlerion_freed", "verdlin",
	"en04_stiltmurk_murk", "en04_stiltmurk_freed", "en07_stumpguard"]


func _pose(r: PartRig, kind: String, t: float) -> void:
	var s := sin(t * TAU)
	for n in r.bones:
		var a := 0.0
		var nm: String = String(n)
		match kind:
			"rest":
				a = 0.0
			"walk":
				if nm.begins_with("leg_f") or nm.begins_with("foot_near") or nm.begins_with("leg_b_far"):
					a = 0.5 * s if (nm.ends_with("near") or nm.ends_with("far")) else 0.0
				if nm.begins_with("leg_") or nm.begins_with("foot_") or nm.begins_with("arm_"):
					a = 0.45 * s * (1.0 if (nm.ends_with("near") != nm.begins_with("leg_b")) else -1.0)
				if nm.begins_with("tail"):
					a = 0.12 * s
				if nm.begins_with("wing"):
					a = 0.2 * s
			"attack":
				if nm == "head" or nm.begins_with("antler") or nm == "snout":
					a = -0.3
				if nm.begins_with("leg_f") or nm.begins_with("arm_near"):
					a = -0.6
				if nm.begins_with("wing"):
					a = -0.7 if nm.ends_with("near") else 0.7
				if nm.begins_with("tail"):
					a = 0.3
				if nm == "body" or nm == "shell":
					a = 0.08
			"hit":
				if nm == "head":
					a = 0.45
				if nm == "body" or nm == "shell" or nm == "neck":
					a = -0.12
				if nm.begins_with("tail") or nm.begins_with("wing"):
					a = -0.4
				if nm.begins_with("leg_"):
					a = 0.15
		r.set_angle(n, a * 1.7)


func _init() -> void:
	RenderingServer.set_default_clear_color(Color("60788c"))
	var out := "user://poses"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	for id in IDS:
		if not only.is_empty() and not only.has(id):
			continue
		var tiles: Array[Image] = []
		for k in 4:
			var r := PartRig.new()
			if not r.build(id):
				break
			var mx := 0.0
			var d: Dictionary = r.data.parts
			var sc := 420.0 / maxf(float(r.data.get("size", [600, 600])[1]) if r.data.has("size") else 600.0, 1.0)
			r.position = Vector2(230, 470)
			r.scale = Vector2.ONE * 0.5
			root.add_child(r)
			_pose(r, ["rest", "walk", "attack", "hit"][k], 0.2 if k == 1 else 0.0)
			await process_frame
			await process_frame
			var img := root.get_viewport().get_texture().get_image()
			var tile := img.get_region(Rect2i(0, 0, 460, 520))
			tile.convert(Image.FORMAT_RGB8)
			tiles.append(tile)
			r.queue_free()
			await process_frame
		var xa := "res://art/rig/%s/x_assembled.png" % id
		var sheet := Image.create(460 * 5, 520, false, Image.FORMAT_RGB8)
		sheet.fill(Color("60788c"))
		for i in tiles.size():
			sheet.blit_rect(tiles[i], Rect2i(0, 0, 460, 520), Vector2i(i * 460, 0))
		if ResourceLoader.exists(xa):
			var ti: Image = (load(xa) as Texture2D).get_image()
			ti.convert(Image.FORMAT_RGBA8)
			sheet.convert(Image.FORMAT_RGBA8)
			var f := minf(440.0 / ti.get_width(), 500.0 / ti.get_height())
			ti.resize(int(ti.get_width() * f), int(ti.get_height() * f))
			sheet.blend_rect(ti, Rect2i(0, 0, ti.get_width(), ti.get_height()), Vector2i(4 * 460 + 10, 10))
		sheet.convert(Image.FORMAT_RGB8)
		sheet.save_jpg("%s/%s_poses.jpg" % [out, id], 0.85)
		print("pose sheet ", id)
	quit()
