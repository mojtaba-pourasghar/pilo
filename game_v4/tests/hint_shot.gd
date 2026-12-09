extends SceneTree
## TASK_35 row 5: pictures of the three layers of help for a task: (1) the comment, (2) the ring + arrow after 8 s, (3) the dotted line after 20 s
## and the lit lamp button. From the level itself.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/hint_shot.gd -- --level=ch01_l1_a --goal=a_goal_nest --x=23000 --y=900 [--egg] --out=C:/dir --name=nest
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args.out, args.name, name])


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(String(args.out))
	Flow.play(self, args.get("level", "ch01_l1_a"), false)
	await _wait(2.0)
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	level.control.run = 0.0
	hero.global_position = Vector2(float(args.x), float(args.y))
	hero.velocity = Vector2.ZERO
	hero.egg = args.has("egg")
	await _wait(1.5)
	level.hints.on_goal(String(args.goal))
	level.l1_goal(String(args.goal))
	await _wait(10.0)
	await _shot("1_comment")
	level.hints.idle = 8.2
	await _wait(1.2)
	await _shot("2_cue")
	level.hints.idle = 20.5
	await _wait(1.2)
	await _shot("3_dotted")
	level.hints.idle = 0.0
	level.hints.request()
	await _wait(1.0)
	await _shot("4_lamp")
	quit()
