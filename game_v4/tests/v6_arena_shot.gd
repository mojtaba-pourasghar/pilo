extends SceneTree
## Pictures of the arenas (TASK_44 row 2): godot --rendering-driver opengl3 -s res://tests/v6_arena_shot.gd -- <out dir>


func _init() -> void:
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("KEY_SEED", "4")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var host := Node2D.new()
	get_root().add_child(host)
	var n := 0
	for id in ["arena_l2_a", "arena_l2_b"]:
		var a := Arena.make(id, host)
		host.add_child(a)
		for at in [0.5, 2.2, 3.4]:
			while float(n) / 100.0 < at:
				await process_frame
				n += 1
				if paused == false:
					break
			# wait for a warning to be on the floor
			var guard := 0
			while at > 1.0 and String(a.boss.state) != "tele" and guard < 400:
				await process_frame
				guard += 1
			await RenderingServer.frame_post_draw
			get_root().get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, id, int(at * 10)])
		n = 0
		a.queue_free()
		paused = false
		await process_frame
	quit()
