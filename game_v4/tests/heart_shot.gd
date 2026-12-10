extends SceneTree
## TASK_37 row 1 photos FROM THE GAME: godot --path game_v4 --resolution 1280x720 -s res://tests/heart_shot.gd -- --level=ch01_l1_a --x=2400 --out=C:/dir
## 1 three hearts, 2 a hit (knock-back, blink, the heart swells), 3 one heart left, 4 the defeat (on his knees), 5 back at the save point, full.
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _snap(name: String) -> void:
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, name])


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	Flow.play(self, String(args.get("level", "ch01_l1_a")), false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	DirAccess.make_dir_recursive_absolute(String(args.out))
	level.control.set_process(false)
	hero.global_position = Vector2(float(args.get("x", "2400")), float(args.get("y", "400")))
	await create_timer(1.5, true, false, true).timeout
	await _snap("1_full")
	level.hurt(hero.global_position.x + 120.0, "test")
	await create_timer(0.25, true, false, true).timeout
	await _snap("2_hit")
	print("health after hit: ", level.health)
	await create_timer(2.6, true, false, true).timeout
	level.hurt(hero.global_position.x + 120.0, "test", 1)
	await create_timer(2.6, true, false, true).timeout
	await _snap("3_one_and_half")
	print("health: ", level.health)
	level.hurt(hero.global_position.x - 120.0, "test", 1)
	await create_timer(2.6, true, false, true).timeout
	await _snap("3b_one")
	level.hurt(hero.global_position.x - 120.0, "test")
	await create_timer(1.5, true, false, true).timeout
	await _snap("4_defeat")
	print("defeated: ", level._defeated, " health ", level.health)
	await create_timer(3.6, true, false, true).timeout
	await _snap("5_back")
	print("back at ", hero.global_position, " health ", level.health, " defeats ", level.defeats)
	quit()
