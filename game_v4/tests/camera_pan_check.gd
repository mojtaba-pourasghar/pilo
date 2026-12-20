extends "res://tests/v6_base.gd"
## Q141: entering the lever room of L3-A, the camera eases over to show all three levers at the same zoom for 2 s and comes back,
## with no cut (rule 16), and it does not happen a second time.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/camera_pan_check.gd


func run() -> void:
	await load_level("ch01_l3_a")
	var cam: Camera2D = level.cam
	var h := put(2560.0, 900.0)
	await secs(1.0)
	h.global_position = Vector2(2720.0, 999.0)
	await frames(3)
	ok(level.v6.has("at_s3") and bool(cam.call("panning")), "entering the lever room starts the look-around")
	var lever_x := [2900.0, 3105.0, 3620.0]
	var view := cam.get_viewport_rect().size / cam.zoom
	var saw_all := false
	var jump := 0.0
	var last := cam.global_position
	var t := 0.0
	while bool(cam.call("panning")) and t < 4.0:
		await frames(1)
		t += 1.0 / 60.0
		jump = maxf(jump, cam.global_position.distance_to(last))
		last = cam.global_position
		var left := cam.global_position.x - view.x * 0.5
		var right := cam.global_position.x + view.x * 0.5
		saw_all = saw_all or (lever_x.all(func(x): return x > left + 30.0 and x < right - 30.0))
	ok(saw_all, "at the middle of it all three levers are in view at the same zoom (%.2f)" % cam.zoom.x)
	ok(t > 1.8 and t < 2.3, "it lasts about 2 s (%.2f s)" % t)
	ok(jump < 40.0, "no cut: the view moves at most %.1f px a frame" % jump)
	await secs(0.5)
	ok(absf(cam.global_position.x - (h.global_position.x + cam.get("_ahead"))) < 120.0, "and the view is back on the hero")
	h.global_position = Vector2(2560.0, 1000.0)
	await secs(0.5)
	h.global_position = Vector2(2720.0, 999.0)
	await secs(0.3)
	ok(not bool(cam.call("panning")), "the second time into the room: no look-around")
	await unload()
