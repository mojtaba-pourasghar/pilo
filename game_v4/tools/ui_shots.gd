extends SceneTree
## TASK_16 item D: screenshots of the guidance UI in a REAL (non-robot) run: tools/ui_shots.gd  (LEVEL=..., OUT=dir; under xvfb)
##   the story panels, the start card, the goal bar, a tutorial step, the guide arrow.
func _init() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 12:
		await process_frame
	var n := [0]
	var shot := func(tag: String):
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n[0], tag])
		n[0] += 1
	var tap := func():
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = Vector2(640, 360)
		Input.parse_input_event(ev)
		await create_timer(0.4, true, false, true).timeout
	if level.level_id == "ch01_l1_a":
		for k in 3:
			await create_timer(0.5, true, false, true).timeout
			await shot.call("story%d" % (k + 1))
			await tap.call()
	await create_timer(1.2, true, false, true).timeout
	await shot.call("card")
	await create_timer(3.3, true, false, true).timeout
	await shot.call("goalbar")
	# the tutorial: walk right (the hero is driven by the finger control's own value)
	level.control.run = 1.0
	await create_timer(1.5, true, false, true).timeout
	await shot.call("tutorial_move")
	level.control.run = 0.0
	level.control.jump_power = 1.0
	await create_timer(0.8, true, false, true).timeout
	await shot.call("tutorial_after_jump")
	# standing still for 11 s: the guide arrow
	await create_timer(11.0, true, false, true).timeout
	await shot.call("arrow")
	quit()
