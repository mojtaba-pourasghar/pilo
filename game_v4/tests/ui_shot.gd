extends SceneTree
## Pictures of every screen of the interface, from the running program:
##   godot --path game_v4 --fixed-fps 60 -s res://tests/ui_shot.gd -- --out=C:/dir [--only=menu,map,...]
## menu (3 moments), map, loadout, settings, pause, name, hearts, parent, daily, shop, ghost, goal, story (6), count, lesson, result.
var args := {}


func _init() -> void:
	OS.set_environment("OWNER_MENU", "0")          # Q170: no test menu in the pictures and checks
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for k in ["PROGRESS_PATH", "DEEDS_PATH", "TUTORIAL_PATH"]:
		var f := OS.get_user_data_dir() + "/pilo_ui_shot_%s" % k.to_lower()
		DirAccess.remove_absolute(f)
		OS.set_environment(k, f)
	_run.call_deferred()


func _want(name: String) -> bool:
	return not args.has("only") or name in String(args.only).split(",")


func _wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, name])


## one screen laid over the menu or the map
func _over(name: String, make: Callable, wait := 1.2) -> void:
	if not _want(name):
		return
	var n: Node = make.call()
	current_scene.add_child(n)
	await _wait(wait)
	await _shot(name)
	n.queue_free()
	paused = false
	await _wait(0.2)


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(String(args.out))
	Engine.set_meta("menu_seen", true)
	change_scene_to_file(Flow.MENU)
	await _wait(1.5)
	if _want("menu"):
		await _shot("menu")
		await _wait(1.3)
		await _shot("menu_2")
		await _wait(1.3)
		await _shot("menu_3")
	await _over("loadout", func(): return Loadout.new())
	await _over("settings", func():
		var p := PauseMenu.new()
		p.settings_only = true
		return p)
	await _over("name", func(): return NameEntry.new())
	await _over("hearts", func(): return HeartsOut.new())
	await _over("parent", func(): return ParentGate.new())
	await _over("daily", func(): return DailyReward.new())
	await _over("shop", func(): return Shop.new())
	await _over("ghost", func(): return GhostRace.new())
	if _want("story"):
		var story := StoryReel.new()
		current_scene.add_child(story)
		for i in StoryReel.PANELS.size():
			await _wait(2.5)
			await _shot("story_%d" % (i + 1))
			story._next()
		await _wait(0.8)
	if _want("map"):
		change_scene_to_file(Flow.MAP)
		await _wait(1.5)
		await _shot("map")
	if _want("goal"):
		await _over("goal", func():
			var g := GoalCard.new()
			g.level_id = "ch01_l1_a"
			return g)
	if _want("count") or _want("lesson"):
		Flow.play(self, "ch01_l1_a", true)
		await _wait(1.2)
		await _shot("card_in_level")
		for c in current_scene.get_children():
			if c is GoalCard:
				c._go()
		await _wait(1.9)
		await _shot("count")
		await _wait(3.4)
		await _shot("lesson")
	if _want("pause") or _want("result"):
		Flow.play(self, "ch01_l1_a")
		await _wait(2.0)
		await _over("pause", func():
			var p := PauseMenu.new()
			p.level_id = "ch01_l1_a"
			return p)
		if _want("result"):
			current_scene.finish()
			await _wait(3.5)
			await _shot("result")
	quit()
