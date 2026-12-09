extends SceneTree
## TASK_30 row 5: the run of the young grandfather OUT OF THE LEVEL ITSELF: 8 frames of one cycle (cut round the hero) without and
## with the egg, one frame each of idle / walk / jump / land, and a row of consecutive frames for a GIF made outside the repository.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/run_sheet.gd -- --out=C:/dir [--x=6100] [--gif]
const CUT := Vector2i(300, 300)

var out := ""
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	out = String(args.out)
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, args.get("level", "ch01_l1_a"), false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	var x := float(args.get("x", "6100"))
	for egg in [false, true]:
		var tag := "carry" if egg else "run"
		await _place(level, hero, x, egg)
		await _save(hero, "%s_idle" % tag)
		level.control.run = 0.4
		await _frames(40)
		await _save(hero, "%s_walk" % tag)
		level.control.run = 1.0
		await _frames(50)
		var rig: Node = level.rig.rig
		var posed: bool = level.rig.pose_view.wanted() != ""
		var k := int(fposmod(rig.phase, 1.0) * 8.0)
		var got := 0
		var guard := 0
		while got < 8 and guard < 400:
			guard += 1
			await process_frame
			var now := int(fposmod(rig.phase, 1.0) * 8.0)
			if posed:                                   # painted clips have no rig phase: every 4th frame
				if guard % 4 != 0:
					continue
			elif got == 0:
				if not (now == 0 and k != 0):
					k = now
					continue
			elif now != got:
				continue
			k = now
			await _save(hero, "%s_%d" % [tag, got])
			got += 1
		if args.has("gif"):
			for i in 40:
				await process_frame
				await _save(hero, "%s_gif_%02d" % [tag, i])
		level.control.jump_power = 1.0
		level.control.jump_dir = 1.0
		await _frames(16)
		await _save(hero, "%s_jump" % tag)
		var wait := 0
		while not hero.is_on_floor() and wait < 200:
			wait += 1
			await process_frame
		await _frames(3)
		await _save(hero, "%s_land" % tag)
		level.control.run = 0.0
	quit()


func _place(level: Node, hero: HeroBody, x: float, egg: bool) -> void:
	level.control.run = 0.0
	hero.global_position = Vector2(x, 880.0)
	hero.velocity = Vector2.ZERO
	hero.facing = 1.0
	hero.egg = egg
	await _frames(90)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(hero: HeroBody, name: String) -> void:
	await RenderingServer.frame_post_draw
	var im: Image = get_root().get_viewport().get_texture().get_image()
	var view: Vector2 = get_root().get_visible_rect().size
	im.resize(int(view.x), int(view.y), Image.INTERPOLATE_LANCZOS)          # canvas pixels = picture pixels
	var at := Vector2i(hero.get_global_transform_with_canvas().origin) - Vector2i(CUT.x / 2, CUT.y - 40)
	im.get_region(Rect2i(at, CUT)).save_png("%s/%s.png" % [out, name])
