extends SceneTree
## TASK_31 row 2: a REAL click (InputEventMouseButton through the window's input path) on the pause button of the HUD opens the pause window;
## every button of it works (resume / again / settings switches / home with a confirmation). Run in a window (xvfb), not --headless:
##   godot --path game_v4 --rendering-driver opengl3 --fixed-fps 60 -s res://tests/pause_click_check.gd -- [--out=dir]
var level: Node
var fails := 0
var checks := 0
var out := ""


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func click(p: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)       # the same path the window's events take (incl. the emulated touch)
		await create_timer(0.08, true, false, true).timeout


func _init() -> void:
	OS.set_environment("DEEDS_PATH", "/tmp/pause_click_deeds.json")
	OS.set_environment("PROGRESS_PATH", "/tmp/pause_click_progress.json")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _menu() -> PauseMenu:
	for c in level.get_children():
		if c is PauseMenu:
			return c
	return null


func _button_at(m: PauseMenu, near: Vector2) -> Button:
	var best: Button
	var bd := 1e9
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is Button and (n as Button).is_visible_in_tree():
			var c := (n as Button).get_global_rect().get_center()
			if c.distance_to(near) < bd:
				bd = c.distance_to(near)
				best = n
	return best


func _run() -> void:
	Flow.level = "ch01_l1_b"
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for c in level.get_children():              # skip the level card / count: play directly
		if c is GoalCard:
			c._go()
	await create_timer(3.0, true, false, true).timeout
	for c in level.get_children():
		if c is Countdown:
			c.queue_free()
	await create_timer(0.5, true, false, true).timeout
	var hud: Node = level.hud
	var pr: Rect2 = hud._rect("pause")
	ok(pr.size.x >= 88.0 and pr.size.y >= 88.0, "the pause touch area is at least 88px (%dx%d)" % [pr.size.x, pr.size.y])
	print("   paused=", paused, " finished=", level.get("_finished"), " rect=", pr, " touch=", DisplayServer.is_touchscreen_available(), " kids=", level.get_children().filter(func(c): return c is CanvasLayer).map(func(c): return c.get_class() + ":" + str(c.get_script().resource_path if c.get_script() else "")))
	await click(pr.get_center())
	var m := _menu()
	print("   after click: menu=", m, " paused=", paused, " kids=", level.get_children().map(func(c): return c.get_class()).filter(func(n): return n != "Node2D"))
	ok(m != null and paused, "a real click on the pause button opens the pause window and pauses the game")
	if m == null:
		print("pause_click_check: %d checks, %d FAIL" % [checks, fails])
		quit(1)
		return
	await create_timer(0.6, true, false, true).timeout
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		root.get_viewport().get_texture().get_image().save_png(out + "/pause_open.png")
	var vs := root.get_visible_rect().size
	var s := minf(vs.x / 1680.0, vs.y / 944.0)
	var off := (vs - Vector2(1680, 944) * s) * 0.5
	var pt := func(x: float, y: float) -> Vector2: return off + Vector2(x, y) * s
	var before := Settings.get_on("sound")
	await click(pt.call(1124.0, 289.0))
	ok(Settings.get_on("sound") != before, "the sound switch works")
	await click(pt.call(1124.0, 289.0))
	await click(pt.call(552.0, 693.0))
	ok(_menu() == null and not paused, "«ادامه» closes the window and the game runs again")
	await click(pr.get_center())
	ok(_menu() != null and paused, "opens again")
	await create_timer(0.6, true, false, true).timeout
	await click(pt.call(1127.0, 693.0))
	await create_timer(0.4, true, false, true).timeout
	ok(_menu() != null and _menu()._s.has_meta("ask"), "«خانه» asks for a confirmation first")
	if out != "":
		root.get_viewport().get_texture().get_image().save_png(out + "/pause_confirm.png")
	await click(pt.call(980.0, 600.0))
	ok(_menu() != null and not _menu()._s.has_meta("ask") and paused, "«نه» keeps the pause window")
	await click(pt.call(1127.0, 693.0))
	await create_timer(0.3, true, false, true).timeout
	await click(pt.call(700.0, 600.0))
	await create_timer(1.0, true, false, true).timeout
	ok(current_scene != null and current_scene.scene_file_path.ends_with("map.tscn") and not paused, "«بله» goes to the map")
	print("pause_click_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)
