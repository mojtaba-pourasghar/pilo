extends SceneTree
## TASK_16 item D: the guidance UI of the first level (old part) in a real run: the 3 story panels, the start card, the
## goal bar, every tutorial step (the hero is placed where its step is due), the guide arrow:
##   LEVEL=ch01_l1_a OUT=dir  tools/ui_shots2.gd  (xvfb)
func _find(n: Node) -> Node:
	if n is Guidance:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null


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
	for k in 3:
		await create_timer(0.6, true, false, true).timeout
		await shot.call("story%d" % (k + 1))
		await tap.call()
	await create_timer(1.0, true, false, true).timeout
	await shot.call("start_card")
	await create_timer(3.4, true, false, true).timeout
	level.control.set_process(false)
	level.hero.set_physics_process(false)
	var g: Guidance = _find(level) as Guidance
	var places := [[0, 700.0, "step1_move"], [1, 760.0, "step2_jump"], [2, 1300.0, "step3_dew"], [3, 5250.0, "step4_spring"], [4, 10100.0, "step5_strike"], [5, 3300.0, "step6_key"], [6, 9600.0, "step7_gate"]]
	for p in places:
		g._tut_i = int(p[0])
		g._tut_t = 0.0
		if int(p[0]) == 6:
			level.has_key = true
		level.hero.global_position = Vector2(float(p[1]), level.snap_y(float(p[1]), 900.0) - 4.0)
		level.hero.velocity = Vector2.ZERO
		await create_timer(1.2, true, false, true).timeout
		await shot.call(String(p[2]))
	g._tut_i = 99
	level.has_key = false
	g._still = 11.0
	level.hero.global_position = Vector2(700.0, level.snap_y(700.0, 900.0) - 4.0)
	await create_timer(1.2, true, false, true).timeout
	await shot.call("guide_arrow")
	quit()
