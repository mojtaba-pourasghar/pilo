extends SceneTree
## Turn frames of the grandfather (TASK_12): tests/gf_turn.gd -- --out=DIR  (one PNG per frame of a run-turn and an idle-turn, zoomed)
func _init() -> void:
	var out := "user://turn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	var r := GrandfatherRig.new()
	r.position = Vector2(640, 600)
	r.on_floor = true
	root.add_child(r)
	var n := 0
	for mode in ["run", "idle"]:
		r.facing = 1.0
		r.vel = Vector2(430, 0) if mode == "run" else Vector2.ZERO
		for k in 60:
			r.phase = fmod(r.phase + (0.018 if mode == "run" else 0.0), 1.0)
			await process_frame
		r.facing = -1.0
		if mode == "run":
			r.vel = Vector2(-430, 0)
		for k in 22:
			r.phase = fmod(r.phase + (0.018 if mode == "run" else 0.0), 1.0)
			await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [out, mode, k])
	quit()
