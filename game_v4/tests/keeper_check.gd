extends SceneTree
## TASK_38 rows 9-10 + TASK_40 row 6, in the real level B (headless): the keeper's body stands in front of the cage so the cage cannot be reached until
## he is freed; a mirror out of the stone's order does nothing; the right order takes him down in three stages; then ONE key does not open the cage, two do.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/keeper_check.gd
var fails := 0
var checks := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_kc.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_kc_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	Flow.play(self, "ch01_l1_b", false)
	await wait(2.0)
	var level: Node2D = current_scene
	level.control.set_process(false)
	for k in ["night", "night_done", "cage_log", "cage_lamp", "cage_gate", "house_done"]:
		level.l1[k] = true
	level.l1["scene"] = "l1_cage"
	var hero: HeroBody = level.hero
	hero.invuln = 99.0
	var keeper: Node2D = get_nodes_in_group("l1_keeper")[0]
	var cage: Node2D = get_nodes_in_group("l1_cage_b")[0]
	var mirrors := {}
	for m in get_nodes_in_group("l1_mirror"):
		mirrors[int(m.sym)] = m
	var ord: Array = L1K.order(level)
	ok(mirrors.size() == 3 and ord.size() == 3, "three mirrors and a stone order of three symbols")
	ok(keeper.global_position.x < cage.global_position.x and absf(keeper.global_position.x - cage.global_position.x) < 400.0, "the keeper stands in front of the cage")
	ok(not bool(cage.call("reachable")), "the cage cannot be touched while the keeper stands before it")
	ok(not bool(cage.call("open_ok")), "...and it cannot be opened")
	# a mirror out of order does nothing
	var wrong: Node2D = mirrors[int(ord[1])]
	hero.global_position = Vector2(wrong.global_position.x - 90.0, 940.0)
	wrong.tilt = wrong.right
	wrong._settle = 0.45
	await wait(1.5)
	ok(int(level.l1.get("mirror_next", 0)) == 0 and int(keeper.stages) == 3, "a mirror out of the stone's order does not hurt him (stages %d, next %d)" % [keeper.stages, level.l1.get("mirror_next", 0)])
	await wait(2.0)
	# the right order: 3 stages
	for i in range(3):
		var m: Node2D = mirrors[int(ord[i])]
		hero.global_position = Vector2(m.global_position.x - 90.0, 940.0)
		await wait(0.4)
		m.tilt = m.right
		m._settle = 0.45
		await wait(2.0)
		ok(int(keeper.stages) == 2 - i, "right mirror %d takes a stage (stages left %d)" % [i + 1, keeper.stages])
	ok(bool(keeper.freed), "after the three lights the keeper is freed")
	await wait(2.0)
	ok(bool(cage.call("reachable")), "the cage is reachable now")
	# the two-key lock
	for k in ["key1", "key2"]:
		level.l1.erase(k)
	level.l1["keys"] = 0
	ok(not bool(cage.call("open_ok")), "0 of 2 keys: it does not open")
	level.on_cage_key(1)
	ok(not bool(cage.call("open_ok")), "1 of 2 keys: it does not open")
	level.on_cage_key(2)
	ok(bool(cage.call("open_ok")), "2 of 2 keys: it can open")
	print("keeper_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)
