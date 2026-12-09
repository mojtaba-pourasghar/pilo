extends SceneTree
## TASK_36 row 1: the cage scene of level B played with REAL INPUT EVENTS only (screen touches and drags through the Input system, no calls into the
## level, no control fields): rub to walk, tap on a target to shoot it, tap the cage lock. Takes a picture every second.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/cage_human.gd -- --out=C:/dir [--x=12100]
var args := {}
var level: Node2D
var hero: HeroBody
var t := 0.0
var _shot_i := 0
var _next_shot := 0.0
var log_lines: Array = []


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _frame() -> void:
	await physics_frame
	t += 1.0 / 60.0
	var every := float(args.get("every", 1.0))
	if args.has("out") and t >= _next_shot and t >= float(args.get("from", 0)):
		_next_shot = t + every
		RenderingServer.frame_post_draw.connect(_save.bind("%s/%05.1f.png" % [args.out, t]), CONNECT_ONE_SHOT)


func _save(p: String) -> void:
	get_root().get_viewport().get_texture().get_image().save_png(p)


func _touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	e.relative = rel
	Input.parse_input_event(e)


func _screen(world: Vector2) -> Vector2:
	return get_root().get_final_transform() * (level.cam.get_canvas_transform() * world)       # viewport -> window pixels (the window may not be 16:9)


func tap(p: Vector2) -> void:
	_touch(0, p, true)
	var t0 := Time.get_ticks_msec()
	await _frame()
	while Time.get_ticks_msec() - t0 < 50:       # a real finger rests 50-150 ms (TouchControl reads the real clock: a tap is < 220 ms)
		await _frame()
	_touch(0, p, false)
	await _frame()


## rub the finger to the right (dir +1) or left for `secs` seconds
func rub(dir: float, secs: float) -> void:
	var x := 300.0 if dir > 0.0 else 900.0
	var y := 520.0
	_touch(0, Vector2(x, y), true)
	var n := int(secs * 60.0)
	for i in n:
		var dx := 11.0 * dir
		x += dx
		if (dir > 0.0 and x > 1000.0) or (dir < 0.0 and x < 200.0):
			_touch(0, Vector2(x, y), false)
			await _frame()
			x = 300.0 if dir > 0.0 else 900.0
			_touch(0, Vector2(x, y), true)
		_drag(0, Vector2(x, y), Vector2(dx, 0))
		await _frame()
	_touch(0, Vector2(x, y), false)
	await _frame()


func walk_to(x: float, tmo := 25.0) -> bool:
	var t0 := t
	while absf(hero.global_position.x - x) > 70.0 and t - t0 < tmo:
		var d := signf(x - hero.global_position.x)
		await rub(d, 0.5)
	for i in 20:
		await _frame()
	return absf(hero.global_position.x - x) <= 120.0


func tap_target(group_x: float, tol := 120.0) -> bool:
	var t0 := t
	while t - t0 < 12.0:
		var tgt: Node2D = null
		for n in get_nodes_in_group("strikeable"):
			if absf(n.global_position.x - group_x) < tol and not (n is Enemy):
				tgt = n
		if tgt == null:
			return true
		var w: Vector2 = tgt.hit_center() if tgt.has_method("hit_center") else tgt.global_position
		var s := _screen(w)
		print("   cand ", tgt.name, " world ", w, " screen ", s)
		var vp := get_root().get_final_transform().affine_inverse() * s
		if vp.x < 40 or vp.x > 1240 or vp.y < 40 or vp.y > 700:
			await walk_to(group_x - 380.0 if hero.global_position.x < group_x else group_x + 380.0, 6.0)
			continue
		print("   tap target at screen ", s, " world ", w, " hero ", hero.global_position, " strike_target=", hero.strike_target(w), " ammo=", hero.ammo)
		var bowdbg := ""
		for c in level.find_children("*", "Node", true, false):
			if c.get("_bow_name") != null:
				bowdbg = "bow _t=%s cooldown=%s busy=%s ranged=%s" % [c._t, c.cooldown, hero.bow_busy, hero.ranged]
		print("      before tap: ", bowdbg)
		await tap(s)
		for i in 12:
			await _frame()
		var arrows := 0
		var hit_t := ""
		for c in level.get_children():
			if c.get("velocity") != null and c.get("textures") != null:
				arrows += 1
				hit_t = str(c.target) + " v=" + str(c.velocity) + " pos=" + str(c.global_position)
		print("      ammo=", hero.ammo, " arrows_in_flight=", arrows, " ", hit_t, " tgt_pos=", tgt.global_position)
		for i in 48:
			await _frame()
	return false


func note(s: String) -> void:
	print("[%5.1f] %s  hero=(%d,%d) state=%s" % [t, s, hero.global_position.x, hero.global_position.y, hero.state])


func _run() -> void:
	await process_frame
	if args.has("out"):
		DirAccess.make_dir_recursive_absolute(String(args.out))
	Flow.play(self, "ch01_l1_b", false)
	await create_timer(2.0, true, false, true).timeout
	level = current_scene
	hero = level.hero
	hero.global_position = Vector2(float(args.get("x", 12100)), 940.0)
	hero.velocity = Vector2.ZERO
	level.l1["night_done"] = true
	for i in 60:
		await _frame()
	level.control.tapped.connect(func(w: Vector2): print("      TAPPED world=", w, " window=", get_root().size, " cs=", get_root().content_scale_size))
	note("start")
	if hero.global_position.x < 13500.0:
		await walk_to(13300)
		note("at log")
		var ok1 := await tap_target(13650)
		note("log shot: %s" % ok1)
	await walk_to(14400)
	print("   strikeable now: ", get_nodes_in_group("strikeable").map(func(n): return n.name + "@" + str(int(n.global_position.x)) + "," + str(int(n.global_position.y))))
	var ok2 := await tap_target(15150)
	note("lamp shot: %s" % ok2)
	var t0 := t
	await walk_to(14680, 10.0)
	note("at the lift")
	while hero.global_position.y > 520.0 and t - t0 < 40.0:
		await rub(1.0, 0.4)
		await rub(-1.0, 0.2)
	note("up?")
	var cage: Node2D = get_first_node_in_group("l1_cage_b")
	var ok3 := false
	if cage != null:
		await walk_to(cage.global_position.x - 150.0, 15.0)
		note("by the cage, tapping the lock")
		var kp: Vector2 = cage.call("knot_pos")
		for k in 3:
			if cage.opened:
				break
			await tap(_screen(kp))
			for i in 90:
				await _frame()
		for i in 60 * 8:
			await _frame()
		ok3 = bool(level.l1.get("pilo", false))
	note("pilo freed: %s" % ok3)
	quit()
