extends SceneTree
## TASK_30 row 11: Arsam in profile, large (100%+), in four states: idle, run, jump, fall. godot --path game_v4 -s res://tests/arsam_closeup.gd -- --out=/tmp/x.png
func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp/arsam_closeup.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var back := ColorRect.new()
	back.color = Color(0.55, 0.7, 0.5)
	back.size = Vector2(4000, 3000)
	root.add_child(back)
	var rigs: Array = []
	var states := [["idle", Vector2.ZERO, true], ["run", Vector2(420, 0), true], ["jump", Vector2(260, -700), false], ["fall", Vector2(200, 600), false]]
	for i in states.size():
		var r := ArsamRig.new()
		root.add_child(r)
		r.set_base_scale(0.9)
		r.position = Vector2(170 + i * 320, 600)
		r.vel = states[i][1]
		r.on_floor = states[i][2]
		rigs.append(r)
	for f in 70:
		await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
