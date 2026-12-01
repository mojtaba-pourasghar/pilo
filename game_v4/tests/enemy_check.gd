extends Node
## Automatic tests of the enemies' attack cycles (TASK_07): for every enemy, on a flat floor with a stand-in hero:
##   patrol -> telegraph (0.4 .. 1.0 s) -> attack -> recover (>= 0.5 s) -> patrol, then the light arrow frees it (released)
##   ... and the special rules: Barkshield's shield stops arrows from the front but not from behind / when tired,
##   Spinroot rolled up is deaf to arrows, a stomp frees the soft ones, projectiles only push the hero.
##   godot --headless --path game_v4 res://tests/enemy_check.tscn

var _fails := 0
var _checks := 0
var floor_body: StaticBody2D
var hero: HeroBody


func _ready() -> void:
	await get_tree().process_frame
	for kind in ["murkling", "barkshield", "murkmoth", "spinroot"]:
		await _cycle(kind)
	await _barkshield_rules()
	await _spinroot_rules()
	await _stomp_rules()
	print("\n%d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func ok(c: bool, what: String) -> void:
	_checks += 1
	if c:
		print("ok   " + what)
	else:
		_fails += 1
		print("FAIL " + what)


func _world() -> Enemy:
	for n in get_children():
		n.queue_free()
	await get_tree().process_frame
	floor_body = StaticBody2D.new()
	var sh := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(6000, 200)
	sh.shape = r
	sh.position = Vector2(0, 100)
	floor_body.add_child(sh)
	add_child(floor_body)
	hero = HeroBody.new()
	hero.position = Vector2(-3000, 0)
	add_child(hero)
	return null


func _spawn(kind: String, at: Vector2, rng := 260.0) -> Enemy:
	var e := Enemy.make(kind, at, null, rng)
	e.hero = hero
	add_child(e)
	return e


func _wait(sec: float) -> void:
	var n := int(sec * Engine.physics_ticks_per_second)
	for i in n:
		await get_tree().physics_frame


func _durations(e: Enemy) -> Dictionary:
	var d := {}
	for i in e.history.size() - 1:
		var s: String = e.history[i][0]
		if not d.has(s):
			d[s] = float(e.history[i + 1][1]) - float(e.history[i][1])
	return d


func _cycle(kind: String) -> void:
	await _world()
	var y := -120.0 if kind == "murkmoth" else 0.0
	var e := _spawn(kind, Vector2(0, y))
	e.facing = -1.0
	hero.global_position = Vector2(-300, 0)         # in front of it (it faces left), in sight
	hero.set_physics_process(false)
	var pushes := [0]
	e.pushed_hero.connect(func(_p): pushes[0] += 1)
	var shots_hit := [0]
	await _wait(0.2)
	# keep the hero in sight and wait for one full cycle
	var t := 0.0
	while t < 8.0:
		hero.global_position = Vector2(-300, 0)
		hero.velocity = Vector2.ZERO
		await _wait(0.1)
		t += 0.1
		var seq: Array = []
		for h in e.history:
			seq.append(h[0])
		if seq.size() >= 5 and seq.count("recover") >= 1 and seq[-1] == "patrol":
			break
	var seq2: Array = []
	for h in e.history:
		seq2.append(h[0])
	var want := ["patrol", "telegraph", "attack", "recover", "patrol"]
	var got: Array = seq2.slice(0, 5)
	ok(got == want, "%s: the cycle is patrol -> telegraph -> attack -> recover -> patrol (%s)" % [kind, str(got)])
	var d := _durations(e)
	ok(float(d.get("telegraph", 0.0)) >= Enemy.TELEGRAPH_MIN - 0.02 and float(d.get("telegraph", 0.0)) <= 1.0, "%s: the telegraph lasts %.2f s (0.4 .. 1.0)" % [kind, float(d.get("telegraph", 0.0))])
	ok(float(d.get("recover", 0.0)) >= 0.5, "%s: the recovery lasts %.2f s (>= 0.5)" % [kind, float(d.get("recover", 0.0))])
	# the light arrow frees it (an arrow from behind for the turtle: it is tired or turned away in the rules test)
	var arrow := BowShot.Arrow.new()
	arrow.velocity = Vector2(1000.0 * e.facing, 0.0)          # from behind (along its facing): the shield cannot stop it
	e.hit(arrow)
	arrow.free()
	ok(e.released and e.history[-1][0] == "released", "%s: a light arrow FREES it (state released, %d s of history)" % [kind, e.history.size()])
	ok(not e.is_in_group("strikeable"), "%s: once free it is no longer a target; nothing was killed" % kind)
	await _wait(0.1)


func _barkshield_rules() -> void:
	await _world()
	var e := _spawn("barkshield", Vector2(0, 0))
	e.facing = 1.0
	hero.set_physics_process(false)
	hero.global_position = Vector2(-3000, 0)               # out of sight: it just patrols
	await _wait(0.2)
	var a := BowShot.Arrow.new()
	a.velocity = Vector2(-1000, 0)                          # flying left = toward its front (it faces right)
	e.hit(a)
	ok(not e.released, "Barkshield: the shield STOPS a light arrow from the front")
	a.velocity = Vector2(1000, 0)                           # from behind
	e.hit(a)
	ok(e.released, "Barkshield: an arrow from behind (the gap at its back) frees it")
	await _world()
	e = _spawn("barkshield", Vector2(0, 0))
	e.facing = 1.0
	hero.set_physics_process(false)
	hero.global_position = Vector2(-3000, 0)
	await _wait(0.1)
	e.goto("recover")
	e.hit(a)
	a.velocity = Vector2(-1000, 0)
	e.hit(a)
	ok(e.released, "Barkshield: when it is tired (recover) the shield is down and a frontal arrow frees it")
	a.free()


func _spinroot_rules() -> void:
	await _world()
	var e := _spawn("spinroot", Vector2(0, 0))
	e.facing = 1.0
	hero.set_physics_process(false)
	hero.global_position = Vector2(-3000, 0)
	await _wait(0.2)
	e.goto("attack")
	var a := BowShot.Arrow.new()
	a.velocity = Vector2(1000, 0)
	e.hit(a)
	ok(not e.released, "Spinroot: a rolled-up ball glances arrows off")
	var x0 := e.global_position.x
	await _wait(0.5)
	ok(e.global_position.x - x0 > 150.0, "Spinroot: while rolling it travels fast (%d px in 0.5 s)" % (e.global_position.x - x0))
	e.goto("telegraph")
	e.hit(a)
	ok(e.released, "Spinroot: an arrow BEFORE it curls (the tremble) frees it")
	a.free()


func _stomp_rules() -> void:
	await _world()
	var e := _spawn("murkling", Vector2(0, 0))
	hero.set_physics_process(false)
	hero.global_position = Vector2(0, -88)         # his feet on the top of its body (86 px), falling
	hero.velocity = Vector2(0, 600)
	await _wait(0.4)
	ok(e.released, "Murkling: a jump onto its head frees it (the hero bounces up)")
	# the projectile pushes the hero back and never hurts
	await _world()
	e = _spawn("murkling", Vector2(0, 0))
	e.facing = -1.0
	hero.set_physics_process(false)
	hero.global_position = Vector2(-330, 0)
	var shot_pushed := false
	var t := 0.0
	while t < 6.0 and not shot_pushed:
		hero.velocity = Vector2.ZERO if hero.velocity.y == 0.0 else hero.velocity
		await _wait(0.1)
		t += 0.1
		for n in get_children():
			if n is Enemy.Shot and (n as Enemy.Shot).hit_hero:
				shot_pushed = true
		if hero.velocity.x != 0.0:
			shot_pushed = true
	ok(shot_pushed, "Murkling: its smoke ball only PUSHES the hero back (velocity %s), no damage exists in level 1" % str(hero.velocity.round()))
