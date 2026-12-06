extends SceneTree
func _init() -> void:
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 30:
		await physics_frame
	var x := float(OS.get_environment("AT_X"))
	var y := float(OS.get_environment("AT_Y"))
	level.hero.global_position = Vector2(x, y)
	level.hero.velocity = Vector2.ZERO
	level.cam.call("snap")
	level.control.set_process(false)
	for i in 40:
		await physics_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
