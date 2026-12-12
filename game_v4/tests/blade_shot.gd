extends SceneTree
## TASK_40 row 3: real pictures of the light blade (B): the hill with the hollow log and its keeper, the bell mushroom down the slope,
## the ring (the keeper flees), the blade taken, the cut button in the HUD, the swing with its arc of light.
## godot --rendering-driver opengl3 --path game_v4 -s res://tests/blade_shot.gd -- --out=DIR
var out := "/tmp/blade_shot"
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
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_bl.json")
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
	Flow.play(self, "ch01_l1_b", false)
	await wait(2.0)
	level = current_scene
	hero = level.hero
	level.control.set_process(false)
	var lg: Node2D = get_first_node_in_group("l1_hollowlog")
	var bell: Node2D = get_first_node_in_group("l1_bell")
	var kp: Node2D = get_first_node_in_group("l1_bladekeeper")
	# 1. the hill: the log, the keeper in front of its mouth (he blocks it), the bell mushroom down the slope
	hold = Vector2(1330, 785)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("1_hill_keeper")
	# 2. the keeper holds him off; he stands at the mouth: no blade
	hold = lg.call("mouth") + Vector2(-60, 20)
	await wait(1.0)
	await shot("2_blocked_keeper_attacks")
	# 3. the bell mushroom by hand (the ring waves), then 4. an arrow from far rings it again: the keeper shudders and flees into the mist
	hold = bell.global_position + Vector2(-70, -4)
	level.cam.call("snap")
	await wait(0.8)
	hero.facing = 1.0
	hero.call("_fire")
	await wait(0.12)
	await shot("3_bell_rings_by_hand")
	level.l1["blade_keeper_gone"] = false
	hold = Vector2(1330, 785)
	level.cam.call("snap")
	await wait(0.6)
	hero.facing = 1.0
	hero.call("_strike", bell.call("hit_center"))
	await wait(0.5)
	await shot("4_keeper_scared_by_arrow_bell")
	await wait(0.6)
	await shot("5_keeper_flees")
	await wait(2.2)
	# 6. the blade
	hold = Vector2(float(lg.call("mouth").x) - 30.0, 740.0)
	level.cam.call("snap")
	await wait(0.6)
	await shot("6_taking_blade")
	await wait(1.4)
	await shot("7_cut_button")
	# 8. the swing
	hold = Vector2(1600.0, 740.0)
	level.cam.call("snap")
	await wait(1.4)
	hero.facing = 1.0
	hero.slash()
	await wait(0.07)
	await shot("8_swing_raise")
	await wait(0.09)
	await shot("9_swing_cut")
	await wait(0.1)
	await shot("10_swing_end")
	quit()
