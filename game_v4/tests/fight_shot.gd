extends SceneTree
## TASK_28 row 5: one big murk of level 1 B struck until it is free: a picture before, after the first and second strike, and freed.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/fight_shot.gd -- --out=C:/dir


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_fight.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_fight_deeds.json")
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, "ch01_l1_b", false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	hero.global_position = Vector2(12130, 920)
	await create_timer(1.5, true, false, true).timeout
	var foe: Enemy = null
	for n in get_nodes_in_group("strikeable"):
		if n is Enemy and (foe == null or n.global_position.distance_to(hero.global_position) < foe.global_position.distance_to(hero.global_position)):
			foe = n
	for i in 4:
		if i > 0:
			foe.hit(hero)
			await create_timer(0.3, true, false, true).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/f%d.png" % [out, i])
		print("strike %d power %d/%d freed %s coins %d" % [i, foe.power, foe.power_max, foe.released, level.coins_got])
	quit()
