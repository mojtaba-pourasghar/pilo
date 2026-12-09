extends SceneTree
## TASK_30 row 2: every vine of a level: it reaches the ground; holding climbs to the top and ends standing on the ledge.
## With OUT=<dir> it also saves 8 pictures of one hand-over-hand cycle on the first vine.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/climb_check.gd
var fails := 0


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_climb.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_climb_deeds.json")
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("OUT")
	var first := true
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		var count := 0
		var i := 0
		while true:
			Flow.play(self, id, false)
			await create_timer(1.5, true, false, true).timeout
			var vines := get_nodes_in_group("l1_climb")
			count = vines.size()
			if i >= count:
				break
			var v: L1.Climb = vines[i]
			var level: Node = current_scene
			var hero: HeroBody = level.hero
			level.control.set_process(false)
			for g in get_nodes_in_group("l1_guard"):
				g.process_mode = Node.PROCESS_MODE_DISABLED
			var x := float(v.d.x)
			var y0 := float(v.d.y0)
			hero.global_position = Vector2(x, v._foot - 4.0)
			hero.velocity = Vector2.ZERO
			await create_timer(0.8, true, false, true).timeout
			var tip: float = v.chain.top + v.chain.length + v.position.y - v._foot
			_ok(tip >= 10.0 and tip <= 20.0, "%s vine at %d: the tip is %d px into the soil" % [id, int(x), int(tip)])
			level.control.holding = true
			var climbed := false
			var shot := 0
			var t := 0.0
			while t < 5.0:
				await create_timer(0.05, true, false, true).timeout
				t += 0.05
				if hero.climbing:
					climbed = true
					if first and out != "" and shot < 8 and hero.global_position.y < v._foot - 60.0:
						await RenderingServer.frame_post_draw
						root.get_viewport().get_texture().get_image().save_png("%s/cycle_%d.png" % [out, shot])
						shot += 1
				elif climbed:
					break
			level.control.holding = false
			await create_timer(1.2, true, false, true).timeout
			var stands := hero.is_on_floor() and hero.global_position.y < y0 + 60.0 and not hero.climbing
			_ok(climbed and stands, "%s vine at %d: climbed and stands on the ledge (hero %s, state %s)" % [id, int(x), hero.global_position.round(), hero.state])
			if first and out != "":
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/landed.png" % out)
			first = false
			i += 1
	print("%d failed" % fails)
	quit(1 if fails else 0)


func _ok(c: bool, text: String) -> void:
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + text)
