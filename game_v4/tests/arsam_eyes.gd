extends SceneTree
## TASK_28 row 2: Arsam's head large, once with each of the eye pictures (open, half, closed, wink = happy).
##   godot --path game_v4 --resolution 1280x720 -s res://tests/arsam_eyes.gd -- --out=C:/file.png


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var back := ColorRect.new()
	back.color = Color(0.55, 0.7, 0.5)
	back.size = Vector2(4000, 3000)
	root.add_child(back)
	var rigs: Array = []
	var i := 0
	for eye in ["open", "half", "closed", "wink"]:
		var r := ArsamRig.new()
		root.add_child(r)
		r.set_base_scale(1.35)
		r.position = Vector2(160 + i * 320, 1500)
		rigs.append([r, eye])
		i += 1
	await process_frame
	await process_frame
	for e in rigs:
		var r: ArsamRig = e[0]
		r.set_process(false)
		r.set_variant("eye", e[1])
		var head: Node2D = r.bones["head"]
		r.position += Vector2(160.0 + rigs.find(e) * 320.0, 520.0) - head.global_position
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
