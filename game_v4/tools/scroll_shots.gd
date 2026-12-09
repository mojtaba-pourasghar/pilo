extends SceneTree
## TASK_33: the whole level by pictures, one every STEP px (default 400). LEVEL=ch01_l1_a OUT=/tmp/scroll_a STEP=400 godot ... -s res://tools/scroll_shots.gd
## The hero is put on the ground nearest the previous height (the route he would walk) and the camera snaps: the view is what a player sees.
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_scroll_deeds.json")
	_run.call_deferred()


func ground_y(runs: Array, x: float, near: float) -> float:
	var best := INF
	var cands: Array = []
	for r in runs:
		var pts: Array = r["pts"] if r is Dictionary else r
		for i in pts.size() - 1:
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			if float(a[0]) <= x and x <= float(b[0]):
				var y := float(a[1]) + (float(b[1]) - float(a[1])) * (x - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001)
				cands.append(y)
	if cands.is_empty():
		return INF
	# the route a player walks: the highest surface he can step/climb to (<= 700 px above where he was), else the nearest one
	for y in cands:
		if y >= near - 700.0 and (best == INF or y < best):
			best = y
	if best == INF:
		for y in cands:
			if best == INF or absf(y - near) < absf(best - near):
				best = y
	return best


func _run() -> void:
	Flow.level = OS.get_environment("LEVEL")
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var step := float(OS.get_environment("STEP")) if OS.get_environment("STEP") != "" else 400.0
	if OS.get_environment("NO_HUD") != "":           # TASK_34 row 3: the seam check looks at the picture under the buttons too
		for c in lv.find_children("*", "CanvasLayer", true, false):
			if (c as CanvasLayer).layer >= 1:
				(c as CanvasLayer).visible = false
	var runs: Array = lv.data["ground"]
	var b: Array = lv.data["bounds"]
	var near := 900.0
	var x := float(b[0]) + 300.0
	if OS.get_environment("XMIN") != "":
		x = float(OS.get_environment("XMIN"))
	var xmax := float(OS.get_environment("XMAX")) if OS.get_environment("XMAX") != "" else float(b[1])
	var n := 0
	while x < xmax:
		var y := ground_y(runs, x, near)
		if y == INF:
			y = near
		else:
			near = y
		hero.global_position = Vector2(x, y - 8.0)
		hero.velocity = Vector2.ZERO
		hero.frozen = true
		hero.egg = false
		lv.cam.call("snap")
		await create_timer(0.45, true, false, true).timeout
		root.get_viewport().get_texture().get_image().save_png("%s/%03d_x%05d.png" % [out, n, int(x)])
		n += 1
		x += step
	quit()
