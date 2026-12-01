extends SceneTree
## A video of one enemy in the sample level (TASK_07): the hero stands in front of it, the creature goes through
## patrol -> telegraph -> attack -> recover, and the light arrow frees it. Barkshield and Spinroot first show the shot
## that GLANCES OFF (shield up / rolled into a ball); the freeing shot comes while it is tired.
##   KIND=murkling RECORD=dir xvfb-run godot --path game_v4 --rendering-driver opengl3 --fixed-fps 60 -s res://tests/enemy_show.gd
var level: Node2D
var hero: HeroBody
var e: Enemy
var kind := "murkling"
var t := 0.0
var rec := ""
var frame := 0
var phase_i := 0
var shot_t := -9.0
var done_t := -1.0
var blocked_shot := false


func _init() -> void:
	kind = OS.get_environment("KIND") if OS.get_environment("KIND") != "" else "murkling"
	rec = OS.get_environment("RECORD")
	level = _sample_level().instantiate()
	root.add_child(level)
	await process_frame
	hero = level.hero
	level.control.set_process(false)
	level.control.set_process_unhandled_input(false)
	for n in root.get_tree().get_nodes_in_group("enemy"):
		if n.id == kind:
			e = n
			break
	e.home_x = e.global_position.x
	var y := 0.0 if kind != "murkmoth" else 120.0
	hero.global_position = Vector2(e.global_position.x - 430.0, e.global_position.y + (0.0 if kind != "murkmoth" else 0.0))
	hero.velocity = Vector2.ZERO
	hero.facing = 1.0
	level.cam.snap()
	if rec != "":
		DirAccess.make_dir_recursive_absolute(rec)
	physics_frame.connect(_phys)
	process_frame.connect(_frame)


func _phys() -> void:
	t += 1.0 / Engine.physics_ticks_per_second
	var c: TouchControl = level.control
	c.run = 0.0
	c.holding = false
	# keep the hero where he stands (the creature's pushes are allowed to move him, he walks back)
	if absf(hero.global_position.x - (e.global_position.x - 430.0)) > 90.0 and not e.released and hero.is_on_floor():
		c.run = signf((e.global_position.x - 430.0) - hero.global_position.x) * 0.5
	if e.released:
		if done_t < 0.0:
			done_t = t
			print("%s freed at t=%.2f; history %s" % [kind, t, str(e.history.map(func(h): return "%s@%.2f" % [h[0], h[1]]))])
		if t - done_t > 2.2:
			quit(0)
		return
	if t - shot_t < 1.2:
		return
	var aim := e.hit_center()
	# the glancing shots first (barkshield: the shield is up; spinroot: it is a ball), then the freeing shot
	if (kind == "barkshield" and not blocked_shot and e.state == "attack") or (kind == "spinroot" and not blocked_shot and e.state == "attack"):
		c.strike_at = aim
		blocked_shot = true
		shot_t = t
		return
	if e.state == "recover" and e.state_t > 0.25:
		c.strike_at = aim
		shot_t = t
		return
	if t > 14.0:
		print("%s: not freed in time" % kind)
		quit(1)


func _frame() -> void:
	frame += 1
	if rec != "":
		root.get_viewport().get_texture().get_image().save_png("%s/f%05d.png" % [rec, frame])


## This robot measures the sample level (its coordinates): it keeps it whatever the default level is (TASK_08).
func _sample_level() -> PackedScene:
	if OS.get_environment("LEVEL") == "":
		OS.set_environment("LEVEL", "sample")
	return load("res://scenes/main.tscn")
