extends SceneTree
## TASK_37 row 3 photos FROM THE GAME: godot --path game_v4 --resolution 1280x720 -s res://tests/berry_shot.gd -- --x=7300 --out=C:/dir
## near the berry, the reach, the berry in the hand, into the pouch (+ the counter), the bush without it.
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
	Flow.play(self, "ch01_l1_b", false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	DirAccess.make_dir_recursive_absolute(String(args.out))
	level.control.set_process(false)
	var bx := float(args.get("x", "7300"))
	for b in level.get_tree().get_nodes_in_group("l1_berry"):
		if absf(b.global_position.x - bx) < 40.0 and not b.done:
			b.hit()                                   # (a hanging berry: an arrow brings it down first)
	hero.global_position = Vector2(bx - 230.0, 800)
	hero.facing = 1.0
	await create_timer(1.6, true, false, true).timeout
	await _snap("1_near")
	hero.global_position = Vector2(bx - 70.0, hero.global_position.y)
	var shots := {"2_reach": 0.3, "3_in_hand": 0.85, "4_pouch": 1.3, "5_counter": 3.0}
	var t := 0.0
	for k in ["2_reach", "3_in_hand", "4_pouch", "5_counter"]:
		var wait: float = shots[k] - t
		var t0 := Time.get_ticks_msec()
		var game_t := 0.0
		while game_t < wait:                       # in GAME time (the photo run renders slower than the clock)
			await process_frame
			game_t += get_root().get_process_delta_time()
		t = shots[k]
		await _snap(k)
	print("CHIP ", level._light_chip.size, " ", level._light_chip.position, " cnt ", level._berry_count.text, " vis ", level._berry_count.visible, " rect ", level._berry_count.get_rect(), " icon ", level._berry_icon.get_rect(), " lc ", level._light_count.get_rect())
	print("ts ", Engine.time_scale, " berries ", level.l1.get("berries"), " held ", level.l1.get("berries_held"))
	quit()
