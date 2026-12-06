extends SceneTree
## TASK_21 group 4 screenshots: OUT=dir xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/g4_shots.gd
func _init() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	for k in 2:
		var n: Node = Loadout.new() if k == 0 else GhostRace.new()
		root.add_child(n)
		for i in 40:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, "loadout" if k == 0 else "ghost_race"])
		n.queue_free()
		await process_frame
	quit()
