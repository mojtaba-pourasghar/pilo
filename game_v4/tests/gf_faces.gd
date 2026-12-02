extends SceneTree
## Close-ups of the grandfather's head pictures (calm, up, down, goggles over the eyes, 3/4) and of the hands.
##   godot --path game_v4 --rendering-driver opengl3 -s res://tests/gf_faces.gd -- --out=a.png
func _init() -> void:
	var out := "user://gf_faces.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var heads := ["calm", "up", "down", "gog", "tq"]
	var rigs := []
	for i in heads.size():
		var r := GrandfatherRig.new()
		r.position = Vector2(130 + i * 250, 1000)
		root.add_child(r)
		r.call("set_base_scale", 0.55)
		rigs.append(r)
	var hands := ["relaxed", "fist", "point", "palm", "hammer", "vine", "spread", "tool"]
	await process_frame
	for i in heads.size():
		var r: GrandfatherRig = rigs[i]
		r.set_process(false)
		r.set_variant("head", heads[i])
		for n in r.bones:
			if n not in ["head", "pony", "strand_1", "strand_2", "strand_3", "strand_4", "torso", "hips", "hood"]:
				(r.bones[n] as Node2D).visible = false
		var off: Dictionary = r._head_off.get(heads[i], {"x": 0, "y": 0})
		for n in r._hair_base:
			(r.bones[n] as Node2D).position = (r._hair_base[n] as Vector2) + Vector2(float(off.x), float(off.y)) * (r.scales["head"] as Vector2)
			(r.bones[n] as Node2D).visible = heads[i] != "tq"
	for k in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
