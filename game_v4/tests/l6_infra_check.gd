extends "res://tests/v6_base.gd"
## TASK_49 infrastructure that L6-A's own route does not reach: Tasho's golden hooks, Capling's spring, the arena's spring secret.
## Run: godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l6_infra_check.gd


func run() -> void:
	await load_level("ch01_l6_a")
	var a: HeroBody = level.hero
	await frames(30)
	var from := a.global_position
	var z := V6Root.HelperZone.new()
	z.d = {"type": "v6_helper_zone", "helper": "tasho", "x0": from.x - 500.0, "x1": from.x + 900.0,
		"points": [[from.x + 150.0, from.y - 300.0]], "reach": 420.0}
	z.level = level
	z.lent = true
	z.position = from
	level.add_child(z)
	await frames(5)
	a.velocity = Vector2(0, -HeroBody.JUMP_V)
	a.state = "jump"
	var top := a.global_position.y
	for i in 90:
		await frames(1)
		top = minf(top, a.global_position.y)
	ok(z.hooks == 1, "Tasho: a jump beside a golden hook pulls him up to it (hooks %d)" % z.hooks)
	ok(from.y - top > 300.0, "Tasho: the hook carries him higher than it hangs (rose %d px)" % int(from.y - top))
	z.queue_free()

	await load_level("ch01_l6_a")
	a = level.hero
	await frames(30)
	var cap := AuxMate.spawn(level, "capling", false)
	await frames(5)
	ok(level.has_meta("soft_fall"), "Capling: the perk turns off fall harm")
	var y0 := a.global_position.y
	ok(cap.use(), "Capling: its spring grows under his feet on the floor")
	var high := y0
	for i in 60:
		await frames(1)
		high = minf(high, a.global_position.y)
	ok(y0 - high > 200.0, "Capling: the spring throws him up (%d px)" % int(y0 - high))
	await unload()

	OS.set_environment("KEY_SEED", "1")
	var ar := Arena.make("arena_l6_a", root)
	ar.manual = true
	root.add_child(ar)
	await frames(10)
	var p: Vector2 = ar.springs[0].pos
	ar.hero().pos = p
	ar.do_attack()
	ok(float(ar.springs[0].t) > 0.0, "arena: his press at a planting place plants a seed")
	for i in 150:
		ar.boss.state = "idle"
		ar.boss.t = 5.0
		ar.boss.pos = Vector2(3.5, 3.5)
		ar.step(1.0 / 60.0)
	ok(float(ar.springs[0].t) == 0.0, "arena: the spring mushroom grows")
	ar.boss.pos = p
	var flung := bool(ar.call("_on_spring"))
	ok(flung and ar.flings == 1 and float(ar.boss.stuck) > 2.5, "arena: its jump landing on the spring is thrown off (stuck %.1f s)" % float(ar.boss.stuck))
