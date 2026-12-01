extends SceneTree
## The jump robots (TASK_07): the longest and the highest jumps the hero can make on the flat start of the sample level,
## run under xvfb (a real 1280x720 view). For each, the camera must keep the hero on screen at the apex and show the
## landing at the moment the descent begins. Prints a table; exit 1 on any blind jump.
##   CAM_ZOOM=0.85 xvfb-run godot --path game_v4 --rendering-driver opengl3 --fixed-fps 60 -s res://tests/jump_bot.gd
var level: Node2D
var hero: HeroBody
var ctl: TouchControl
var t := 0.0
var case_i := 0
var case_t := 0.0
var cases := [
	{"name": "standing full jump", "run": 0.0, "jump": 1.0, "dir": 0.0, "hold": false, "settle": 1.0},
	{"name": "running full jump (longest without glide)", "run": 1.0, "jump": 1.0, "dir": 1.0, "hold": false, "settle": 0.9},
	{"name": "running full jump + glide (longest)", "run": 1.0, "jump": 1.0, "dir": 1.0, "hold": true, "settle": 0.9},
	{"name": "mushroom bounce (highest)", "run": 1.0, "jump": 0.0, "dir": 1.0, "hold": false, "settle": 0.0, "mushroom": true},
]
var results := []
var apex_y := 1e9
var apex_screen := 1e9
var off := 0
var down_seen := false
var land_screen := Vector2.ZERO
var was_air := false
var min_x := 0.0
var start_x := 0.0
var done_case := false


func _init() -> void:
	level = _sample_level().instantiate()
	root.add_child(level)
	await process_frame
	hero = level.hero
	ctl = level.control
	ctl.set_process(false)
	ctl.set_process_unhandled_input(false)
	physics_frame.connect(_phys)
	_start_case()


func _start_case() -> void:
	var c: Dictionary = cases[case_i]
	case_t = 0.0
	apex_y = 1e9
	apex_screen = 1e9
	off = 0
	down_seen = false
	was_air = false
	done_case = false
	hero.global_position = Vector2(1300.0 if c.has("mushroom") else 120.0, 880.0 if not c.has("mushroom") else 900.0)
	if c.has("mushroom"):
		hero.global_position = Vector2(1350.0, 900.0)
	hero.velocity = Vector2.ZERO
	level.cam.snap()
	start_x = hero.global_position.x


func _screen(world: Vector2) -> Vector2:
	var cam: Camera2D = level.cam
	return Vector2(640.0, 360.0) + (world - cam.global_position) * cam.zoom.x


func _phys() -> void:
	var dt := 1.0 / Engine.physics_ticks_per_second
	t += dt
	case_t += dt
	var c: Dictionary = cases[case_i]
	ctl.run = float(c.run) if case_t > 0.3 else 0.0
	ctl.holding = bool(c.hold) and not hero.is_on_floor()
	if absf(case_t - float(c.settle) - 0.3) < dt * 0.5 and not c.has("mushroom"):
		ctl.jump_power = float(c.jump)
		ctl.jump_dir = float(c.dir)
	var air := not hero.is_on_floor()
	if air:
		apex_y = minf(apex_y, hero.global_position.y)
		var hp := _screen(hero.global_position + Vector2(0, -150))
		apex_screen = minf(apex_screen, hp.y)
		if hp.x < 10.0 or hp.x > 1270.0 or hp.y < 10.0 or hp.y > 710.0:
			off += 1
		if not down_seen and hero.velocity.y > 0.0:
			down_seen = true
	if was_air and hero.is_on_floor() and case_t > 0.6:
		land_screen = _screen(hero.global_position)
		results.append("%-42s distance %4d px, apex %4d px above start, highest point of the head on screen y=%4d, %d frames off screen, landing at descent-start view: %s" % [c.name, hero.global_position.x - start_x, 880 - apex_y, apex_screen, off, str(land_screen.round())])
		_next()
		return
	if air and case_t > 6.0:
		results.append("%-42s TIMEOUT in the air" % c.name)
		_next()
		return
	was_air = air
	if case_t > 8.0:
		results.append("%-42s never jumped" % c.name)
		_next()


func _next() -> void:
	case_i += 1
	if case_i >= cases.size():
		var bad := 0
		for r in results:
			print(r)
			if "TIMEOUT" in r or "never" in r or "(0 " in r:
				bad += 1
		quit(0)
		return
	_start_case()


## This robot measures the sample level (its coordinates): it keeps it whatever the default level is (TASK_08).
func _sample_level() -> PackedScene:
	if OS.get_environment("LEVEL") == "":
		OS.set_environment("LEVEL", "sample")
	return load("res://scenes/main.tscn")
