extends SceneTree
## TASK_30 row 3: how far every picture of level 1 is magnified on a 1080p screen, measured in the running level (the camera is
## walked along it). Lists what is over 1.5x (soft or pixelated). Textures painted with _draw() are not seen by this.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/upscale_audit.gd
const LIMIT := 1.5
const DEVICE := 1.5                 ## 1280x720 logical -> 1920x1080

var worst := {}                     ## path -> [magnification, level, x]


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_audit.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_audit_deeds.json")
	_run.call_deferred()


func _run() -> void:
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Flow.play(self, id, false)
		await create_timer(2.0, true, false, true).timeout
		var level: Node = current_scene
		var hero: HeroBody = level.hero
		var end := float(level.data.get("exit", [24000])[0])
		var x := 300.0
		while x < end:
			hero.global_position = Vector2(x, 400.0)
			hero.velocity = Vector2.ZERO
			await create_timer(0.5, true, false, true).timeout
			_look(root, id, int(x))
			x += 900.0
	var rows: Array = []
	for p in worst:
		if worst[p][0] > LIMIT:
			rows.append([worst[p][0], p, worst[p][1], worst[p][2]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows:
		print("OVER %.2fx  %s  (%s x=%d)" % [r[0], String(r[1]).trim_prefix("res://art/"), r[2], r[3]])
	print("%d pictures seen, %d over %.1fx" % [worst.size(), rows.size(), LIMIT])
	quit()


func _look(n: Node, id: String, x: int) -> void:
	if n is CanvasItem and (n as CanvasItem).visible:
		var tex: Texture2D = null
		var k := 0.0
		if n is Sprite2D:
			tex = (n as Sprite2D).texture
			k = _scale(n)
		elif n is TextureRect and (n as TextureRect).texture != null:
			var t := n as TextureRect
			tex = t.texture
			k = _scale(n) * maxf(t.size.x / tex.get_width(), t.size.y / tex.get_height())
		elif n is Polygon2D:
			var p := n as Polygon2D
			tex = p.texture
			k = _scale(n) / maxf(0.001, p.texture_scale.x)
		if tex != null and k > 0.0:
			var path := tex.resource_path
			if tex is AtlasTexture:
				path = (tex as AtlasTexture).atlas.resource_path
			if path.begins_with("res://art") and k * DEVICE > worst.get(path, [0.0])[0]:
				worst[path] = [k * DEVICE, id, x]
	elif n is CanvasItem:
		return
	for c in n.get_children():
		_look(c, id, x)


func _scale(n: CanvasItem) -> float:
	var s := n.get_global_transform_with_canvas().get_scale().abs()
	return maxf(s.x, s.y)
