extends SceneTree
## TASK_36 row 3: the V4 guide arrow in its 4 directions (right, left, up, down) + one diagonal, drawn over the level, and the ring.
##   godot --path game_v4 --resolution 1280x720 -s res://tests/arrow_shot.gd -- --out=C:/dir/arrows.png
class Sheet extends Control:
	var t := 0.0

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _draw() -> void:
		var items := [[Vector2(300, 300), 0.0], [Vector2(480, 300), PI], [Vector2(660, 300), -PI * 0.5], [Vector2(840, 300), PI * 0.5], [Vector2(1020, 300), -0.7]]
		for it in items:
			GuideArt.arrow(self, it[0], it[1], 110.0, 1.0, t)
		GuideArt.ring(self, Vector2(640, 520), 150.0, 0.9, t)


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	Flow.play(self, "ch01_l1_a", false)
	await create_timer(2.0, true, false, true).timeout
	var cl := CanvasLayer.new()
	cl.layer = 50
	var sh := Sheet.new()
	sh.size = Vector2(1280, 720)
	cl.add_child(sh)
	root.add_child(cl)
	await create_timer(0.5, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var out := "arrows.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	get_root().get_viewport().get_texture().get_image().save_png(out)
	quit()
