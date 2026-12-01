extends SceneTree
## Screenshots of LV1-B at chosen places: the hero is put at each x (on the ground there, found by a short fall) and a
## frame is saved. Run under xvfb (a real 1280x720 view).
##   SPOTS="1500,3000,9000:1380" OUT=dir xvfb-run godot --path game_v4 --rendering-driver opengl3 -s res://tools/lvshots.gd
## "x" drops the hero from y=300 at that x; "x:y" starts at that y (caves).
var level: Node2D


func _init() -> void:
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await process_frame
	level.control.set_process(false)
	level.control.set_process_unhandled_input(false)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var i := 0
	for spot in OS.get_environment("SPOTS").split(","):
		var p := spot.split(":")
		var x := float(p[0])
		var y := float(p[1]) if p.size() > 1 else 300.0
		level.hero.global_position = Vector2(x, y)
		level.hero.velocity = Vector2.ZERO
		level.hero.facing = 1.0
		level.cam.snap()
		for k in 150:
			await physics_frame
		level.cam.snap()
		for k in 20:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%02d_x%d.png" % [out, i, x])
		i += 1
	quit()
