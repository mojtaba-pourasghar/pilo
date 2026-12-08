extends SceneTree
## TASK_28 A4: "under the water is not empty". Each pond of level 1 is rendered with only the ground (picture B) and with the ground and
## the water (picture A) on a magenta screen. Down every column, from the surface to the bed, each pixel must be ground (not magenta in
## B) or water (A differs from B). Anything else is a hole.   godot --path game_v4 --fixed-fps 60 -s res://tests/water_check.gd
const STEP := 40.0
var bad := 0
var columns := 0
var ponds := 0


func _init() -> void:
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_water.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_water_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Flow.play(self, id)
		await create_timer(2.0, true, false, true).timeout
		var level: Node2D = current_scene
		level.cam.enabled = false
		paused = true
		RenderingServer.set_default_clear_color(Color(1, 0, 1))
		var waters := []
		var ground := []
		for c in level.get_children():
			var d: Variant = c.get("d")
			if d is Dictionary and String((d as Dictionary).get("type", "")) == "l1_water":
				waters.append(c)
			elif c is Scenery.MossTerrain:
				ground.append(c)
		level.self_modulate.a = 0.0
		_hide_except(level, ground + waters)
		for w in waters:
			ponds += 1
			await _pond(level, id, w)
		paused = false
	print("water_check: %d ponds, %d columns, %d with a hole under the surface" % [ponds, columns, bad])
	quit(1 if bad > 0 or columns == 0 else 0)


func _hide_except(level: Node, keep: Array) -> void:
	for c in level.get_children() + get_root().get_children():
		if c == level or c in keep:
			continue
		_hide(c)


func _hide(n: Node) -> void:
	if n is CanvasItem or n is CanvasLayer:
		n.visible = false
		return
	for c in n.get_children():
		_hide(c)


func _grab(centre: Vector2, zoom: float) -> Image:
	get_root().canvas_transform = Transform2D(Vector2(zoom, 0), Vector2(0, zoom), get_root().get_visible_rect().size * 0.5 - centre * zoom)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return get_root().get_viewport().get_texture().get_image()


static func _magenta(c: Color) -> bool:
	return absf(c.r - 1.0) < 0.07 and c.g < 0.07 and absf(c.b - 1.0) < 0.07


func _pond(level: Node2D, id: String, w: Node2D) -> void:
	var x0 := float(w.d.x0)
	var x1 := float(w.d.x1)
	var top := float(w.d.y)
	var deep := float(w.d.floor)
	var zoom := minf(1.0, 640.0 / (deep - top + 160.0))
	var width := 1200.0 / zoom
	var from := x0
	var holes := []
	while from < x1:
		var centre := Vector2(from + width * 0.5, (top + deep) * 0.5)
		w.visible = true
		var a: Image = await _grab(centre, zoom)
		w.visible = false
		var b: Image = await _grab(centre, zoom)
		var to_screen := get_root().get_final_transform() * get_root().canvas_transform
		var x := from + STEP * 0.5
		while x < minf(x1, from + width):
			columns += 1
			var bed: float = level.floor_below(x, top + 4.0)
			if bed == INF or bed > deep + 40.0:
				bed = deep
			var worst := 0.0
			var run := 0.0
			var y := top + 14.0
			while y < bed - 4.0:
				var p: Vector2 = to_screen * Vector2(x, y)
				if p.x >= 0 and p.x < a.get_width() and p.y >= 0 and p.y < a.get_height():
					var ca := a.get_pixelv(Vector2i(p))
					var cb := b.get_pixelv(Vector2i(p))
					var wet := absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.12
					run = 0.0 if wet or not _magenta(cb) else run + 6.0
					worst = maxf(worst, run)
				y += 6.0
			if worst > 12.0:
				bad += 1
				holes.append(int(x))
			x += STEP
		from += width
	w.visible = true
	if not holes.is_empty():
		print("WATER %s pond %d..%d: holes in %d columns, from x=%d to x=%d" % [id, x0, x1, holes.size(), holes[0], holes[-1]])
