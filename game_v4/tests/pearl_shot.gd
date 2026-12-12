extends SceneTree
## TASK_40 row 2: real pictures of the grandfather's pearl of light: a guard fish and its cone, hiding in the weed, the shell open with the pearl,
## the pearl in his hand, the socket with the order shown, a wrong lamp, the right order (all burn) and the keeper gone to the light.
## godot --rendering-driver opengl3 --path game_v4 -s res://tests/pearl_shot.gd -- --out=DIR
var out := "/tmp/pearl_shot"
var level: Node2D
var hero: HeroBody
var hold := Vector2.INF


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_p.json")
	physics_frame.connect(func():
		if hero != null and hold != Vector2.INF:
			hero.global_position = hold
			hero.velocity = Vector2.ZERO)
	_run.call_deferred()


func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func shot(n: String) -> void:
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, "ch01_l1_a", false)
	await wait(2.0)
	level = current_scene
	hero = level.hero
	level.control.set_process(false)
	hero.reed = true
	level.l1["reed"] = true
	var sh: Node2D = get_first_node_in_group("l1_shell")
	var fish: Array = get_nodes_in_group("l1_fishguard")
	var f0: Node2D = fish[0]
	# 1. a guard fish patrols with its cone; he waits hidden in the weed by the shell
	hold = Vector2(13600, 1730)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.5)
	await shot("1_hidden_in_weed")
	# 2. the shell open, the pearl glowing in it
	sh.state = "shut"
	sh.st = sh.SHUT - 0.2
	await wait(0.6)
	await shot("2_shell_open")
	# 3. seen: a fish winds up at him (the cone red)
	for f in fish:
		f.set("_cool", 99.0)
	hold = Vector2(13300, 1720)
	f0.global_position = Vector2(13050, 1720)
	f0.facing = 1.0
	f0.state = "tele"
	f0.st = 0.0
	await wait(0.35)
	await shot("3_fish_sees")
	f0.state = "recover"
	# 4. unseen at the open shell: the pearl is his
	for f in fish:
		f.global_position.x = 12000.0 if f == f0 else 15000.0
		f.state = "recover"
		f.st = 0.0
	sh.state = "open"
	sh.st = 0.0
	hold = sh.global_position + Vector2(-40, -10)
	await wait(0.5)
	hold = sh.global_position + Vector2(-60, -140)
	await wait(1.0)
	await shot("4_pearl_in_hand")
	# 5. the socket on the island
	hold = Vector2(15228, 1245)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(1.4)
	await shot("5_socket_empty")
	var so: Node2D = get_first_node_in_group("l1_socket")
	hold = Vector2.INF
	hero.global_position = Vector2(so.global_position.x - 30, 1245)
	await wait(1.2)
	hold = Vector2(15196, 1272)
	await wait(1.0)
	await shot("6_socket_order_a")
	await wait(0.7)
	await shot("6_socket_order_b")
	var ord: Array = so.get("order")
	var lamps: Array = so.get("lamps")
	(lamps[int(ord[1])] as Node).call("hit", hero)
	await wait(0.4)
	await shot("7_wrong_lamp")
	await wait(3.2)
	for i in 3:
		(lamps[int(ord[i])] as Node).call("hit", hero)
		await wait(0.5)
	await wait(0.4)
	await shot("8_lamps_lit")
	await wait(3.0)
	await shot("9_keeper_lured")
	hold = Vector2(15470, 1245)
	await wait(1.6)
	await shot("10_egg_free")
	quit()
