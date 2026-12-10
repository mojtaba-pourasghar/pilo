extends SceneTree
## TASK_37 row 2 photos FROM THE GAME: godot --path game_v4 --resolution 1280x720 -s res://tests/ammo_shot.gd -- --x=2400 --out=C:/dir
## the quiver full (12), low (2), empty (the line + the guide to a pack), after a pack from the shop (+25), and the pack lying on the ground.
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	OS.set_environment("EC_PATH", OS.get_user_data_dir() + "/pilo_shot_econ.json")
	_run.call_deferred()


func _snap(name: String) -> void:
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, name])


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	Economy._ensure()
	Economy.state.arrows = 12
	Economy.state.coins = 200
	Flow.play(self, "ch01_l1_b", false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	DirAccess.make_dir_recursive_absolute(String(args.out))
	level.control.set_process(false)
	hero.global_position = Vector2(float(args.get("x", "2350")), 700)
	await create_timer(1.5, true, false, true).timeout
	await _snap("1_full")
	hero.ammo = 2.0
	await create_timer(0.5, true, false, true).timeout
	await _snap("2_low")
	hero.ammo = 0.0
	hero.bow_busy = false
	hero._strike(hero.global_position + Vector2(600, -80))
	await create_timer(2.2, true, false, true).timeout
	await _snap("3_empty")
	Economy.buy_arrows(1)
	hero.ammo = float(Economy.arrows())
	level.ammo_flash = 0.8
	await create_timer(0.3, true, false, true).timeout
	await _snap("4_bought")
	print("after buy: ", Economy.arrows(), " coins ", Economy.coins())
	hero.global_position = Vector2(2450, 700)
	await create_timer(1.5, true, false, true).timeout
	await _snap("5_pack")
	quit()
