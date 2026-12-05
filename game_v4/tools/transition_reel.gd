extends SceneTree
## TASK_16 item C: one zone transition recorded at 60 fps (frames to OUT): the hero starts BEFORE the border and runs through
## it (the real physics): LEVEL=..., BX=border x, OUT=dir:  tools/transition_reel.gd  (xvfb, --fixed-fps 60)
func _init() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var bx := float(OS.get_environment("BX"))
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 8:
		await process_frame
	level.control.set_process(false)
	level.hero.global_position = Vector2(bx - 900.0, level.hero.global_position.y - 300.0)
	level.hero.velocity = Vector2.ZERO
	var frame := 0
	var t := 0.0
	while t < 6.0:
		level.control.run = 1.0 if t > 0.6 else 0.0
		await process_frame
		root.get_viewport().get_texture().get_image().save_jpg("%s/f%05d.jpg" % [out, frame], 0.86)
		frame += 1
		t += 1.0 / 60.0
	quit()
