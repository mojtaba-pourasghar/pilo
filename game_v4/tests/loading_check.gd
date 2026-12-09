extends SceneTree
## TASK_33 row 1: the loading screen is REAL. It must: (1) request the game scene and art on worker threads (more than one request),
## (2) show a progress that never goes back and follows the real one (never ahead of it), (3) stay at least 0.8 s, (4) end in the game scene.
##   godot --headless --fixed-fps 60 -s res://tests/loading_check.gd
var bad := 0


func _ok(c: bool, msg: String) -> void:
	print(("  ok   " if c else "  FAIL ") + msg)
	if not c:
		bad += 1


func _init() -> void:
	Flow.level = "ch01_l1_b"
	Flow.intro = true
	var sc: Node = load("res://scenes/loading.tscn").instantiate()
	root.add_child(sc)
	_run.call_deferred(sc)


func _run(sc: Node) -> void:
	var t0 := Time.get_ticks_msec()
	var last := -1.0
	var back := false
	var ahead := false
	var samples := 0
	var requests: int = sc._paths.size()
	var ended_at := 0
	while is_instance_valid(sc) and sc.is_inside_tree() and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		if is_instance_valid(sc) and sc._done and ended_at == 0:      # (Q83: it hands over the level it built in the same frame)
			ended_at = int(float(sc.done_at) * 1000.0)
		if not is_instance_valid(sc) or not sc.is_inside_tree() or (current_scene != null and current_scene.scene_file_path == Flow.GAME):
			break
		var shown: float = sc._shown
		var real: float = sc.progress()
		samples += 1
		if shown < last - 0.0001:
			back = true
		if shown > real + 0.001:
			ahead = true
		last = shown
		if sc._done and ended_at == 0:
			ended_at = Time.get_ticks_msec() - t0
	ended_at = int(float(sc.done_at) * 1000.0) if is_instance_valid(sc) else (int(float(get_meta("loading_done_at", 0.0)) * 1000.0) if ended_at == 0 else ended_at)
	for i in 60:
		await process_frame
	var total := Time.get_ticks_msec() - t0
	_ok(requests > 1, "real threaded requests: %d (the scene + the level's art)" % requests)
	_ok(not back, "the bar never goes back (%d samples)" % samples)
	_ok(not ahead, "the bar is never ahead of the real progress")
	_ok(ended_at >= 800, "shown at least 0.8 s (ended at %d ms)" % ended_at)
	_ok(current_scene != null and current_scene.scene_file_path == Flow.GAME, "ends in the game scene (%s)" % (current_scene.scene_file_path if current_scene else "none"))
	print("loading_check: ", "OK" if bad == 0 else "%d FAIL" % bad, " total ms=", total)
	quit(1 if bad > 0 else 0)
