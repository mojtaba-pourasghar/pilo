extends SceneTree
## TASK_30 row 10: a rock is an obstacle with the collision on the visible top edge. LEVEL=ch01_l1_a godot --headless --path game_v4 --fixed-fps 60 -s res://tests/rock_check.gd
## The hero walks into the foot of each solid rock and jumps: he must end up STANDING ON the top edge (feet on it), never inside the body.
var level: Node
var hero: HeroBody
var ctl: Node
var fails := 0
var checks := 0


func _init() -> void:
	OS.set_environment("DEEDS_PATH", "/tmp/rock_check_deeds.json")
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	hero = level.hero
	ctl = level.control
	ctl.set_process(false)
	ctl.set_process_unhandled_input(false)
	var rocks: Array = []
	for n in level.get_children():
		if n.has_method("_make_solid") and not n.solid_poly.is_empty():
			rocks.append(n)
	print("rock_check: %d solid rocks" % rocks.size())
	for r in rocks:
		await _try(r)
	print("rock_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _try(r: Node2D) -> void:
	var left: Vector2 = r.global_position + r.top_left
	var right: Vector2 = r.global_position + r.top_right
	var poly := _world(r)
	var mid := (left + right) * 0.5
	# A: dropped onto the middle of the top: he must stand ON the top edge (feet within 8px of the polygon's top there), never inside
	hero.global_position = Vector2(mid.x, mid.y - 260.0)
	hero.velocity = Vector2.ZERO
	for i in 90:
		await physics_frame
	checks += 1
	var hp := hero.global_position
	var top_y := _top_y(poly, hp.x)
	if not hero.is_on_floor() or absf(hp.y - top_y) > 8.0:
		fails += 1
		print("FAIL rock at %d (drop): hero (%d,%d) floor=%s top there y %d" % [r.global_position.x, hp.x, hp.y, hero.is_on_floor(), top_y])
	else:
		print("ok   rock at %d: standing on the top edge (feet %d, edge %d)" % [r.global_position.x, hp.y, top_y])
	# B: from the ground in front: run at it and jump; he may land on top or fall back, but never ends inside the body or hangs in the air
	hero.global_position = Vector2(left.x - 300.0, left.y - 40.0)
	hero.velocity = Vector2.ZERO
	for i in 40:
		await physics_frame
	var jumped := false
	for i in 300:
		ctl.run = 1.0 if hero.global_position.x < left.x + 30.0 else 0.0
		ctl.holding = false
		if not jumped and hero.is_on_floor() and hero.global_position.x > left.x - 110.0:
			ctl.jump_power = 1.0
			ctl.jump_dir = 1.0
			jumped = true
		await physics_frame
	ctl.run = 0.0
	for i in 40:
		await physics_frame
	checks += 1
	hp = hero.global_position
	if not hero.is_on_floor() or Geometry2D.is_point_in_polygon(hp - Vector2(0, 6), poly):
		fails += 1
		print("FAIL rock at %d (jump): hero (%d,%d) floor=%s" % [r.global_position.x, hp.x, hp.y, hero.is_on_floor()])


func _top_y(poly: PackedVector2Array, x: float) -> float:
	var best := INF
	for i in poly.size() - 2:                 # the last two points are the bottom corners
		var a := poly[i]
		var b := poly[i + 1]
		if a.x <= x and x <= b.x:
			best = minf(best, a.y + (b.y - a.y) * (x - a.x) / maxf(b.x - a.x, 0.001))
	return best


func _world(r: Node2D) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in r.solid_poly:
		o.append(p + r.global_position)
	return o
