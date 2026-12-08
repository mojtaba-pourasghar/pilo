extends SceneTree
## TASK_33 row 5: «ردّ نور را دنبال کن» must have a light to follow. Checks on level B:
##  1. the visible points of light (nodes) = the level's real count = the number in the goal counter (n/N);
##  2. the trail of light is continuous (no gap > 200 px) from the first scene to the cage and each dot lies on the ground;
##  3. hitting a point lights the counter (1/N, 2/N ...), and the goal moves on only after the last one (or when the scene is left).
##   godot --headless --fixed-fps 60 -s res://tests/light_trail_check.gd
var bad := 0


func _ok(c: bool, msg: String) -> void:
	print(("  ok   " if c else "  FAIL ") + msg)
	if not c:
		bad += 1


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_trail_deeds.json")
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	_run.call_deferred(lv)


func _run(lv: Node) -> void:
	await create_timer(1.0, true, false, true).timeout
	var pts := get_nodes_in_group("l1_light_point")
	var total: int = lv.light_total()
	_ok(pts.size() == total and total > 0, "visible points of light = real points (%d nodes, %d in the level)" % [pts.size(), total])
	var fa: String = lv._fa(0) + "/" + lv._fa(total)
	_ok(lv._goal_label.text == Strings.t("b_goal_light") and lv._goal_count.text == fa, "the goal «%s» counter reads %s (wanted %s)" % [lv._goal_label.text, lv._goal_count.text, fa])
	# the trail
	var trails := get_nodes_in_group("l1_trail")
	_ok(trails.size() == 1, "one trail of light in the level")
	if trails.size() == 1:
		var xs: Array = trails[0]._xs
		var gap := 0.0
		for i in xs.size() - 1:
			gap = maxf(gap, float(xs[i + 1]) - float(xs[i]))
		var cage_x := 0.0
		for pd in lv.PROPS:
			if String(pd.type) == "l1_cage":
				cage_x = float(pd.x)
		_ok(gap <= 200.0, "no gap in the trail (largest %d px)" % int(gap))
		_ok(float(xs[0]) < 800.0 and float(xs[xs.size() - 1]) > cage_x - 900.0, "the trail runs from the first scene (%d) to the cage (%d); it ends at %d" % [int(xs[0]), int(cage_x), int(xs[xs.size() - 1])])
		var off := 0
		for i in xs.size():
			var y: float = trails[0]._ground[i].position.y + 10.0
			if lv.snap_y(float(xs[i]), y) - y > 40.0 or y - lv.snap_y(float(xs[i]), y) > 40.0:
				off += 1
		_ok(off == 0, "every dot lies on the ground (%d off)" % off)
	# the counter follows the real hits
	var n := 0
	for p in pts:
		p.hit()
		n += 1
		await create_timer(0.1, true, false, true).timeout
		if n < total:
			_ok(lv._goal_count.text == lv._fa(n) + "/" + lv._fa(total) and lv._goal_key == "b_goal_light", "after point %d the counter reads %s" % [n, lv._goal_count.text])
	_ok(lv._goal_key == "b_goal_food", "after the last point the goal moves on (%s)" % lv._goal_key)
	print("light_trail_check: ", "OK" if bad == 0 else "%d FAIL" % bad)
	quit(1 if bad > 0 else 0)
