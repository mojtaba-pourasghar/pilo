extends SceneTree
## TASK_38 rows 9-10 + TASK_40 row 6: real pictures of the keeper in front of the cage, the mirrors, the tablet and the two-key lock.
## godot --rendering-driver opengl3 --path game_v4 -s res://tests/keeper_shot.gd -- --out=DIR
var out := "/tmp/keeper_shot"
var level: Node2D
var hero: HeroBody


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_k.json")
	_run.call_deferred()


func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func shot(n: String) -> void:
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func put(x: float, y: float) -> void:
	hero.global_position = Vector2(x, y)
	hero.velocity = Vector2.ZERO
	await process_frame
	level.cam.call("snap")


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, "ch01_l1_b", false)
	await wait(2.0)
	level = current_scene
	hero = level.hero
	level.control.set_process(false)
	for k in ["night", "night_done", "cage_log", "cage_lamp", "cage_gate", "house_done"]:
		level.l1[k] = true
	level.l1["scene"] = "l1_cage"
	level.health = level.HEALTH_MAX
	var keeper: Node2D = get_nodes_in_group("l1_keeper")[0]
	var mirrors := {}
	for m in get_nodes_in_group("l1_mirror"):
		mirrors[int(m.sym)] = m
	var ord: Array = L1K.order(level)
	# 1. the tablet: the order of the three symbols
	print("order ", ord)
	await put(15450, 940)
	await wait(1.5)
	await shot("01_tablet")
	# 2. the mirrors (none turned yet) and the keeper waiting behind them
	await put(16900, 940)
	await wait(1.5)
	await shot("02_mirrors")
	# 3. the keeper in front of the cage, on the ledge: his bar, his body before the bars
	await put(17700, 560)
	level.health = level.HEALTH_MAX
	await wait(0.3)
	keeper._cd = 0.25
	keeper._next = 0
	await wait(0.75)
	await shot("03_keeper_wind")
	await wait(0.45)
	await shot("04_keeper_bolt")
	await wait(0.8)
	await shot("05_keeper_hit_hero")
	keeper._cd = 0.25
	keeper._next = 1
	await wait(0.9)
	await shot("06_keeper_shock")
	await wait(0.5)
	await shot("07_keeper_wave")
	# 4. a wrong mirror: the light hits his shield
	hero.invuln = 99.0
	var wrong: Node2D = mirrors[int(ord[1])]
	await put(wrong.global_position.x - 90.0, 940)
	await wait(0.6)
	wrong.tilt = wrong.right
	wrong._settle = 0.45
	await wait(0.6)
	await shot("08_wrong_mirror")
	# 5. the right order: three beams, three stages
	await wait(1.6)
	for i in range(3):
		var m: Node2D = mirrors[int(ord[i])]
		if i < 2:
			await put(m.global_position.x - 90.0, 940)
		else:
			await put(17750, 560)                # (the last light: watch it from the ledge)
		await wait(0.4)
		m.tilt = m.right
		m._settle = 0.45
		await wait(0.65 if i < 2 else 0.5)
		await shot("%02d_beam_stage_%d" % [9 + i, i + 1])
		await wait(2.4)                          # (each line holds 2.9 s in the queue)
		await shot("%02d_beam_stage_%d_line" % [9 + i, i + 1])
		print("stage ", i, " keeper stages=", keeper.stages, " next=", level.l1.get("mirror_next"), " freed=", keeper.freed, " locked=", m.locked)
		await wait(1.2)
	# 6. freed: the gold glow (the hero on the ledge as the third light lands)
	await wait(0.1)
	await shot("12_keeper_freed")
	await wait(2.5)
	await shot("13_cage_reachable")
	# 7. the lock: 0/2, then the keys
	var cage: Node2D = get_nodes_in_group("l1_cage")[0] if not get_nodes_in_group("l1_cage").is_empty() else null
	for k in ["key1", "key2"]:
		level.l1.erase(k)
	level.l1["keys"] = 0
	await put(18010, 560)
	await wait(0.8)
	await shot("14_lock_0of2")
	await wait(3.0)
	level.on_cage_key(1)
	await wait(3.0)
	await shot("15_lock_1of2")
	level.on_cage_key(2)
	await wait(3.0)
	await shot("16_lock_2of2_chip")
	await put(18050, 560)
	for t in range(10):
		await wait(0.6)
		await shot("17_open_%02d" % t)
	await wait(2.0)
	await shot("18_after")
	print("cage ", cage)
	quit()
