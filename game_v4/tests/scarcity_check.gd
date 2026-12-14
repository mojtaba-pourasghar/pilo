extends Node
## TASK_38 row 8 (rule 23) headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/scarcity_check.tscn
## Hearts and arrows are scarce on the main path (at most 1 heart and 1 pack of arrows per zone), the rest lies on optional side paths that
## carry a visible mark (l1_sidemark) and hold >= 2 hearts; a save point gives back exactly one heart.
## "Side" = a pickup within 2200 px after a mark and at least 150 px above the lowest ground-level pickup/checkpoint line of its level.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _is_side(p: Dictionary, marks: Array) -> bool:
	for m in marks:
		var dx := float(p.x) - float(m.x)
		if dx > -300.0 and dx < 2200.0:
			return true
	return false


## level 2: "side" = a pickup at least 150 px above the ground line under it (the optional upper branches), each one marked, and reachable
func _ground_y(d: Dictionary, x: float) -> float:
	for run in d.ground:
		for i in run.size() - 1:
			var a: Array = run[i]
			var b: Array = run[i + 1]
			if x >= float(a[0]) and x <= float(b[0]) and float(b[0]) > float(a[0]):
				return lerpf(float(a[1]), float(b[1]), (x - float(a[0])) / (float(b[0]) - float(a[0])))
	return 1e9                                   # over a ravine: nothing of the main way


func _v6(id: String) -> void:
	load("res://tests/safe_save.gd").use("scarcity")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % id))
	var marks: Array = []
	var side: Array = []
	var main_h := {}
	var main_a := {}
	for p in d.props:
		if p.type == "l1_sidemark":
			marks.append(p)
	for p in d.props:
		if p.type != "pickup" or not (p.get("kind", "") == "heart" or p.get("kind", "") == "arrows"):
			continue
		var gy := _ground_y(d, float(p.x))
		if gy < 1e8 and float(p.y) < gy - 150.0:
			side.append(p)
		else:
			var z := 0
			for i in d.zones.size():
				if float(p.x) >= float(d.zones[i][0]):
					z = i
			var m: Dictionary = main_h if p.kind == "heart" else main_a
			m[z] = int(m.get(z, 0)) + 1
	var mh: int = main_h.values().max() if not main_h.is_empty() else 0
	var ma: int = main_a.values().max() if not main_a.is_empty() else 0
	ok(mh <= 1 and ma <= 1, "%s: main path: at most 1 heart (%d) and 1 pack of arrows (%d) per zone" % [id, mh, ma])
	var side_h := side.filter(func(p): return p.kind == "heart").size()
	ok(side_h >= 2, "%s: the side path holds %d hearts" % [id, side_h])
	var marked := side.all(func(p): return marks.any(func(m): return float(p.x) - float(m.x) > -100.0 and float(p.x) - float(m.x) < 800.0))
	ok(marks.size() >= 1 and marked, "%s: every side pickup lies behind a visible mark (%d marks)" % [id, marks.size()])
	OS.set_environment("LEVEL", id)
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	for i in 30:
		await get_tree().physics_frame
	for c in l.get_children():
		if c is Enemy:
			c.queue_free()
	var h: HeroBody = l.hero
	l.control.set_process(false)
	l.health = 2                                 # (first: a save point only counts the first time he reaches it)
	var cp: Array = l.CHECKPOINTS[1]
	h.global_position = Vector2(float(cp[0]) + 60.0, float(cp[1]) - 40.0)
	h.velocity = Vector2.ZERO
	for i in 60:
		await get_tree().physics_frame
	ok(l.health == 4, "a save point returns exactly one heart (2 -> %d halves)" % l.health)
	# each side pickup is really reached with a finger's inputs: walk and jump from the ground before the branch
	var got := {}
	var start_x: float = float(marks[0].x) - 60.0
	for lead in [20.0, 60.0, 100.0, 140.0]:
		for hold in [0.55, 1.0]:
			h.global_position = Vector2(start_x, float(l.call("snap_y", start_x, float(marks[0].y))) - 4.0)
			h.velocity = Vector2.ZERO
			for i in 30:
				await get_tree().physics_frame
			var next := 0
			var ledges: Array = d.props.filter(func(p): return p.type == "v6_solid" and (p.needs as Array).is_empty() and float(p.x0) > start_x - 100.0 and float(p.x0) < start_x + 900.0)
			for i in 900:
				await get_tree().physics_frame
				for p in get_tree().get_nodes_in_group("pickup"):
					if bool(p.get("_taken")):
						got[p.get_instance_id()] = p.global_position
				if next >= ledges.size():
					l.control.run = hold if h.global_position.x < float(ledges[-1].x1) - 30.0 else 0.0
					continue
				var led: Dictionary = ledges[next]
				if h.is_on_floor() and absf(h.global_position.y - float(led.y)) < 20.0 and h.global_position.x > float(led.x0) - 10.0:
					next += 1
					continue
				var takeoff: float = float(led.x0) - float(lead)
				l.control.run = hold if h.global_position.x < float(led.x0) + 80.0 else -hold
				if h.is_on_floor() and h.global_position.x >= takeoff:
					l.control.jump_power = 1.0
					l.control.jump_dir = 1.0
			l.control.run = 0.0
	var taken := 0
	for p in got:
		var at: Vector2 = got[p]
		if side.any(func(q): return absf(float(q.x) - at.x) < 40.0):
			taken += 1
	ok(taken >= side.size(), "%s: the side pickups can be reached by jumping (%d of %d) got %s" % [id, taken, side.size(), str(got.values())])
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _ready() -> void:
	var only := OS.get_environment("LEVEL")
	if only.begins_with("ch01_l2"):
		_v6(only)
		return
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % id))
		var marks: Array = []
		var pick: Array = []
		for p in d.props:
			if p.type == "l1_sidemark":
				marks.append(p)
			elif p.type == "pickup" and (p.get("kind", "") == "heart" or p.get("kind", "") == "arrows"):
				pick.append(p)
		var zones: Array = d.zones
		var main_h := {}
		var main_a := {}
		var side_h := 0
		for p in pick:
			var z := 0
			for i in zones.size():
				if float(p.x) >= float(zones[i][0]):
					z = i
			var side := _is_side(p, marks)
			if p.kind == "heart":
				if side:
					side_h += 1
				else:
					main_h[z] = int(main_h.get(z, 0)) + 1
			elif not side:
				main_a[z] = int(main_a.get(z, 0)) + 1
		var mh := 0
		for z in main_h:
			mh = maxi(mh, int(main_h[z]))
		var ma := 0
		for z in main_a:
			ma = maxi(ma, int(main_a[z]))
		ok(mh <= 1, "%s: at most 1 heart per zone on the main path (max %d)" % [id, mh])
		ok(ma <= 1, "%s: at most 1 pack of arrows per zone on the main path (max %d), Q98 answer (a)" % [id, ma])
		ok(marks.size() >= 1 and side_h >= 2, "%s: %d marked side path(s) hold %d hearts" % [id, marks.size(), side_h])
	# a save point gives back one heart
	OS.set_environment("LEVEL", "ch01_l1_b")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	for i in 30:
		await get_tree().physics_frame
	l.health = 2
	var cp: Array = l.CHECKPOINTS[1]
	l.hero.global_position = Vector2(float(cp[0]) + 60.0, float(cp[1]) - 40.0)
	for i in 40:
		await get_tree().physics_frame
	ok(l.health == 4, "a save point returns exactly one heart = 2 half-hearts (2 -> %d)" % l.health)
	l.queue_free()
	await get_tree().physics_frame
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
