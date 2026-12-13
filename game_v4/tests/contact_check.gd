extends SceneTree
## TASK_28 A1 + A2: does everything that stands really TOUCH the ground, as SEEN?
## Every standing thing of level 1 is rendered ALONE on a magenta screen; the lowest visible pixel of each column is compared with the
## VISIBLE ground there (the top of the painted grass, Scenery.surface_rise above the walking line; a branch's walking line).
## Fails: the deepest point is not at least SINK_MIN px into the ground, or some point of the foot stands more than AIR_MAX px over it.
##   godot --path game_v4 --fixed-fps 60 -s res://tests/contact_check.gd [-- --shots=C:/dir [--step=400]]
## --shots also saves, every <step> px of each level, the clean picture (x.png), the picture with the ground line and one dot per
## standing thing (x_overlay.jpg) and where the camera stood (index.json; read by tools/scene_white_check.py). NOT headless.
const STANDING := ["l1_deco", "l1_bush", "l1_item", "l1_spring", "l1_nest", "l1_house", "l1_mush", "l1_lamp", "l1_train", "l1_log",
	"l1_rope", "l1_guard", "l1_berry", "l1_lure", "l1_pilogate"]
const FLOATING_OK := ["lily_bud", "berry_branch", "smoke_col_a", "smoke_col_b", "cliff_b", "cliff_a", "slide_fork"]
const SINK_MIN := 2.5
const SINK_MAX := 40.0
const AIR_MAX := 4.0
const FOOT := 8.0                      ## the foot = what lies within this of the lowest point

var args := {}
var bad := 0
var checked := 0


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_contact.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_contact_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	var index := []
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Flow.play(self, id)
		await create_timer(2.0, true, false, true).timeout
		var level: Node2D = current_scene
		var cam: Camera2D = level.cam
		cam.position_smoothing_enabled = false
		cam.limit_left = -100000
		cam.limit_top = -100000
		cam.limit_right = 100000
		cam.limit_bottom = 100000
		paused = true
		var marks := []
		var clear := RenderingServer.get_default_clear_color()
		RenderingServer.set_default_clear_color(Color(1, 0, 1))
		var objects := _objects(level)
		var state := []
		for o in objects:                       # (a thing inside another one, like the hero's puppet, must come back too)
			for n in o.nodes:
				state.append([n, "visible", n.visible])
		state.append_array(_hide_all(level))
		for o in objects:
			var r: Dictionary = await _measure(level, cam, o)
			if r.is_empty():                       # a thing that could not be measured is a failure, never silently skipped
				checked += 1
				bad += 1
				print("CONTACT %s %-26s x=%5d  NOT MEASURED (nothing of it is drawn, or there is no ground under it)" % [id, o.name, int(o.pos.x)])
				continue
			checked += 1
			var ok: bool = r.sink >= SINK_MIN and r.sink <= SINK_MAX and r.air <= AIR_MAX
			if not ok and args.has("search"):
				await _search(level, cam, o, id)
			if not ok:
				bad += 1
				print("CONTACT %s %-26s x=%5d  into ground %5.1f px, foot in the air %5.1f px" % [id, o.name, int(o.pos.x), r.sink, r.air])
			marks.append([r.at, ok, o.name])
		_restore(state)
		RenderingServer.set_default_clear_color(clear)
		paused = false
		cam.enabled = true
		if args.has("shots"):
			await _shots(level, cam, id, marks, index)
	if args.has("shots"):
		var f := FileAccess.open("%s/index.json" % args.shots, FileAccess.WRITE)
		f.store_string(JSON.stringify(index))
	print("contact_check: %d standing things, %d not touching the ground properly" % [checked, bad])
	quit(1 if bad > 0 or checked == 0 else 0)          # nothing measured is a failure too


## {name, nodes (what to show), pos, surface_y (the branch it stands on, or INF)}
func _objects(level: Node2D) -> Array:
	var out := []
	for n in level.get_children():
		var d: Variant = n.get("d")
		if d is Dictionary and (d as Dictionary).has("type") and (d as Dictionary).has("x"):
			var t := String(d.type)
			if not (t in STANDING):
				continue
			if t == "l1_deco" and String(d.get("art", "")) in FLOATING_OK:
				continue
			if bool(d.get("wall", false)) or bool(d.get("hang", false)) or bool(d.get("float", false)):
				continue
			var branch := INF
			for q in level.data.props:
				if String(q.type) == "l1_branch" and absf(float(q.x) - n.global_position.x) < float(q.get("w", 300)) * 0.5 and absf(float(q.y) - n.global_position.y) < 24.0:
					branch = float(q.y)
			out.append({"name": "%s:%s" % [t, d.get("art", d.get("kind", ""))], "nodes": [n], "pos": n.global_position, "surface": branch})
		elif n is Enemy and not String(n.id).ends_with("moth"):
			out.append({"name": "enemy:" + String(n.id), "nodes": [n], "pos": n.global_position, "surface": INF})
		elif n is Sprite2D and n.texture != null and n.texture.resource_path.ends_with("sign_clock.png"):
			out.append({"name": "checkpoint sign", "nodes": [n], "pos": n.global_position, "surface": INF})
	out.append({"name": "hero", "nodes": [level.hero, level.rig], "pos": level.hero.global_position, "surface": INF})
	return out


func _hide_all(level: Node2D) -> Array:
	var state := [[level, "self_modulate", level.self_modulate]]
	level.self_modulate.a = 0.0
	for c in level.get_children():
		_hide(c, state)
	for c in get_root().get_children():
		if c != level:
			_hide(c, state)
	return state


## hides what is drawn at or under `n` (the painted world sits in CanvasLayers under plain nodes)
func _hide(n: Node, state: Array) -> void:
	if n is CanvasItem or n is CanvasLayer:
		state.append([n, "visible", n.visible])
		n.visible = false
		return
	for c in n.get_children():
		_hide(c, state)


func _restore(state: Array) -> void:
	for s in state:
		if is_instance_valid(s[0]):
			s[0].set(s[1], s[2])


## glows, light cones and contact shadows are not the thing's body
func _strip(n: Node, state: Array) -> void:
	for c in n.get_children():
		if c is CanvasItem:
			var soft: bool = c.name.begins_with("contact_shadow") or c.modulate.a * c.self_modulate.a < 0.35 \
				or (c.material is CanvasItemMaterial and c.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD)
			if soft:
				state.append([c, "visible", c.visible])
				c.visible = false
				continue
		_strip(c, state)


func _measure(level: Node2D, cam: Camera2D, o: Dictionary) -> Dictionary:
	var pos: Vector2 = o.pos
	var zoom := cam.zoom
	cam.enabled = false                      # a paused camera does not move the picture: place the view directly
	get_root().canvas_transform = Transform2D(Vector2(zoom.x, 0), Vector2(0, zoom.y), get_root().get_visible_rect().size * 0.5 - (pos + Vector2(0, -150)) * zoom)
	var state := []
	for n in o.nodes:
		state.append([n, "visible", n.visible])
		n.visible = true
		_strip(n, state)
		var has_child_art := false
		for c in n.get_children():
			if (c is Sprite2D or c is Polygon2D or c is Node2D) and c.visible:
				has_child_art = true
		if has_child_art:                              # its own _draw is the soft shadow: not the body
			state.append([n, "self_modulate", n.self_modulate])
			n.self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_root().get_viewport().get_texture().get_image()
	_restore(state)
	for n in o.nodes:
		n.visible = false
	var to_screen := get_root().get_final_transform() * get_root().get_canvas_transform()
	var to_world := to_screen.affine_inverse()
	var a: Vector2 = to_screen * (pos + Vector2(-620, -700))
	var b: Vector2 = to_screen * (pos + Vector2(620, 90))
	var cols := []                                     # [world point of the lowest visible pixel of a column]
	for x in range(maxi(0, int(a.x)), mini(img.get_width(), int(b.x)), 2):
		for y in range(mini(img.get_height() - 1, int(b.y)), maxi(0, int(a.y)), -1):
			var c := img.get_pixel(x, y)
			if absf(c.r - 1.0) > 0.065 or c.g > 0.065 or absf(c.b - 1.0) > 0.065:
				cols.append(to_world * Vector2(x, y + 1))
				break
	if cols.is_empty():
		return {}
	var low: float = -INF
	for p in cols:
		low = maxf(low, p.y)
	var sink := -INF
	var air := -INF
	var at := Vector2.ZERO
	for p in cols:
		var surf := _surface(level, p.x, o)
		if surf == INF:
			continue
		if p.y - surf > sink:
			sink = p.y - surf
			at = p
		if p.y >= low - FOOT:
			air = maxf(air, surf - p.y)
	if sink == -INF:
		return {}
	return {"sink": sink, "air": maxf(air, 0.0), "at": at}


## --search: for a failing thing, try small moves (dx along the ground, dy down) and print the first that passes (sink and air both ok)
func _search(level: Node2D, cam: Camera2D, o: Dictionary, id: String) -> void:
	var n: Node2D = o.nodes[0]
	var home: Vector2 = n.global_position
	var best := []
	for dx in [0, -10, 10, -20, 20, -30, 30, -40, 40, -60, 60, -80, 80, -120, 120]:
		for dy in [0, 2, 4, 6, 8, 10, 14, 18, 22]:
			n.global_position = home + Vector2(dx, dy)
			var o2: Dictionary = o.duplicate()
			o2.pos = n.global_position
			var r: Dictionary = await _measure(level, cam, o2)
			if not r.is_empty() and r.sink >= SINK_MIN + 1.0 and r.sink <= SINK_MAX - 3.0 and r.air <= AIR_MAX - 1.0:
				best.append([dx, dy])
				break
		if not best.is_empty():
			break
	n.global_position = home
	print("   SEARCH %s %s x=%d -> %s" % [id, o.name, int(home.x), str(best)])


func _surface(level: Node2D, x: float, o: Dictionary) -> float:
	if o.surface != INF:
		return o.surface
	var y: float = o.pos.y
	var walk: float = level.snap_y(x, y)
	if absf(walk - y) >= 69.0 or walk == y:
		var below: float = level.floor_below(x, y - 60.0)
		if below < y + 200.0:
			walk = below
		elif walk != y:
			return INF
	return walk - Scenery.surface_rise(true)


func _shots(level: Node2D, cam: Camera2D, id: String, marks: Array, index: Array) -> void:
	DirAccess.make_dir_recursive_absolute(String(args.shots))
	var step := float(args.get("step", "400"))
	var runs: Array = level.data.ground
	var end := 0.0
	for r in runs:
		var pts: Array = r.pts if r is Dictionary else r
		end = maxf(end, float(pts[pts.size() - 1][0]))
	var overlay := Overlay.new()
	overlay.level = level
	overlay.marks = marks
	overlay.z_index = 100
	level.add_child(overlay)
	cam.set_process(false)                    # the camera stays where we put it; the world behind keeps following it
	cam.set_physics_process(false)
	level.hero.set_physics_process(false)
	var x := 400.0
	var y := 940.0
	while x < end:
		var best := INF                          # the ground nearest to where the way was a step ago
		for run in level._smooth_runs:
			for i in run.size() - 1:
				if run[i].x <= x and x <= run[i + 1].x and run[i + 1].x > run[i].x:
					var at: float = lerpf(run[i].y, run[i + 1].y, (x - run[i].x) / (run[i + 1].x - run[i].x))
					if best == INF or absf(at - y) < absf(best - y):
						best = at
		if best < INF:
			y = best
		cam.global_position = Vector2(x, y - 150.0)
		level.hero.global_position = Vector2(x - 220.0, y - 2.0)      # the hero walks along, as in play
		await create_timer(0.9, true, false, true).timeout
		var name := "%s_%05d" % [id.trim_prefix("ch01_"), int(x)]
		overlay.visible = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.shots, name])
		overlay.visible = true
		overlay.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_root().get_viewport().get_texture().get_image().save_jpg("%s/%s_overlay.jpg" % [args.shots, name], 0.82)
		var w := (get_root().get_final_transform() * get_root().get_canvas_transform()).affine_inverse()
		var tl: Vector2 = w * Vector2.ZERO
		var br: Vector2 = w * Vector2(1280, 720)
		index.append({"shot": name + ".png", "level": id, "x0": tl.x, "y0": tl.y, "x1": br.x, "y1": br.y})
		x += step
	overlay.queue_free()


class Overlay extends Node2D:
	var level: Node2D
	var marks: Array = []

	func _draw() -> void:
		for run in level._smooth_runs:
			var pts := PackedVector2Array()
			for p in run:
				pts.append(p + Vector2(0, -Scenery.surface_rise(true)))
			draw_polyline(pts, Color(0.1, 1.0, 1.0), 2.0)
		for m in marks:
			draw_circle(m[0], 7.0, Color(0.1, 0.9, 0.1) if m[1] else Color(1.0, 0.1, 0.1))
			if not m[1]:
				draw_string(ThemeDB.fallback_font, m[0] + Vector2(-60, -14), m[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.2, 0.2))
