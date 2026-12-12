extends SceneTree
## TASK_40 row 3: real pictures of the light blade (B): the hill with the hollow log and its keeper, the bell mushroom down the slope,
## the ring (the keeper flees), the blade taken, the cut button in the HUD, the swing with its arc of light.
## godot --rendering-driver opengl3 --path game_v4 -s res://tests/k2_shot.gd -- --out=DIR
var out := "/tmp/k2_shot"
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
	await wait(0.1)
	hold = Vector2(8150.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("1_stone_arches")
	hold = Vector2(21300.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("2_canopy_start")
	hold = Vector2(21790.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("3_canopy_gap")
	hold = Vector2(22900.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("4_canopy_wind_gap")
	hold = Vector2(24000.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("5_canopy_end_key")
	hold = Vector2(26300.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("6_hollow_start")
	hold = Vector2(26900.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("7_hollow_sticky")
	hold = Vector2(29000.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("8_hollow_end")
	hold = Vector2(31300.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("9_fall_start")
	hold = Vector2(31850.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("10_fall_curtain")
	hold = Vector2(34000.0, 940.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("11_fall_end")
	quit()
