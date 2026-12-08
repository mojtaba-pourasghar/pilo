extends SceneTree
## TASK_31 row 4: the lift of level B. The hero stands on the hanging plank: it carries him up to the ledge; he steps off onto the ledge;
## left alone it comes back down. godot --headless --path game_v4 --fixed-fps 60 -s res://tests/lift_check.gd
var fails := 0
var checks := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func _init() -> void:
	OS.set_environment("DEEDS_PATH", "/tmp/lift_check_deeds.json")
	Flow.level = "ch01_l1_b"
	_run.call_deferred()


func _run() -> void:
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(1.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	var lift: Node2D
	for n in lv.get_children():
		if n.has_method("_place") and n.get("_wy") != null:
			lift = n
	ok(lift != null, "the lift exists")
	hero.global_position = Vector2(lift.global_position.x, 900.0)
	hero.velocity = Vector2.ZERO
	await create_timer(1.0, true, false, true).timeout
	ok(hero.is_on_floor() and hero.global_position.y > 840.0, "he stands on the plank at the foot (y %d)" % hero.global_position.y)
	await create_timer(0.8, true, false, true).timeout
	print("   k=", lift.get("_k"), " stand=", lift.get("_stand"), " going=", lift.get("_going"), " hero=", hero.global_position, " lift=", lift.global_position, " top=", lift.get("_top"))
	var mid := false
	for i in 400:
		await physics_frame
		if hero.global_position.y < 800.0 and hero.global_position.y > 640.0:
			mid = true
			ok(hero.is_on_floor(), "in the middle of the way he is still carried (y %d)" % hero.global_position.y)
			break
	await create_timer(4.0, true, false, true).timeout
	ok(absf(hero.global_position.y - 560.0) < 24.0 and hero.is_on_floor(), "at the top he stands on the ledge height (y %d)" % hero.global_position.y)
	ok(bool(lv.l1.get("cage_rope", false)), "the puzzle step «rope» is done")
	# step off to the right onto the ledge
	for i in 90:
		lv.control.run = 1.0
		await physics_frame
	lv.control.run = 0.0
	await create_timer(0.6, true, false, true).timeout
	ok(hero.global_position.x > lift.global_position.x + 110.0 and hero.is_on_floor() and hero.global_position.y < 600.0, "he steps off onto the ledge (%d, %d)" % [hero.global_position.x, hero.global_position.y])
	# nobody on it: it comes back
	hero.global_position = Vector2(lift.global_position.x + 600.0, 560.0)
	await create_timer(10.0, true, false, true).timeout
	ok(lift.get("_k") < 0.05, "left empty, it comes back down")
	print("lift_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)
