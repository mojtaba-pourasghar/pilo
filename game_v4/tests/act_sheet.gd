extends SceneTree
## TASK_35 row 6: the hero's actions made of the hero's OWN puppet. For each action a row of 6 frames cut round the hero, from the level itself.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/act_sheet.gd -- --out=C:/dir [--level=ch01_l1_a] [--acts=take,place,...] [--x=6100]
const CUT := Vector2i(300, 300)
var out := ""
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	out = String(args.out)
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, args.get("level", "ch01_l1_a"), false)
	await create_timer(2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	var acts: PackedStringArray = String(args.get("acts", "take,take2,place,tap,offer,cheer,think,reach,grab,pull,crouch,look_up")).split(",")
	var x := float(args.get("x", "6100"))
	for a in acts:
		level.control.run = 0.0
		hero.global_position = Vector2(x, float(args.get("y", "880")))
		hero.velocity = Vector2.ZERO
		hero.facing = 1.0
		hero.egg = a == "place" or a == "hold"
		await _frames(60)
		hero.pose = a
		var len := float(ActPose.LENGTH.get(a, 1.2))
		for i in 6:
			await _frames(int(round(len * 60.0 / 6.0)))
			await RenderingServer.frame_post_draw
			var im: Image = get_root().get_viewport().get_texture().get_image()
			var view: Vector2 = get_root().get_visible_rect().size
			im.resize(int(view.x), int(view.y), Image.INTERPOLATE_LANCZOS)
			var at := Vector2i(hero.get_global_transform_with_canvas().origin) - Vector2i(CUT.x / 2, CUT.y - 40)
			im.get_region(Rect2i(at, CUT)).save_png("%s/%s_%d.png" % [out, a, i])
		hero.pose = ""
		hero.egg = false
		await _frames(30)
	quit()
