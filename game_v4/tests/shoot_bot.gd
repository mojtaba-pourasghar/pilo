extends SceneTree
## Shoots the light bow in the sample level: the hero stands near the first smoke creature, a tap-strike toward it
## draws and releases an arrow (arrow flies, the creature is freed). RECORD=dir saves every frame.
##   godot --path game_v4 --fixed-fps 60 -s res://tests/shoot_bot.gd
var level: Node2D
var hero: HeroBody
var t := 0.0
var rec := ""
var frame := 0
var murk: Node2D
var shots := 0
var freed_at := -1.0


func _init() -> void:
	rec = OS.get_environment("RECORD")
	level = _sample_level().instantiate()
	root.add_child(level)
	await process_frame
	hero = level.hero
	level.control.set_process(false)
	level.control.set_process_unhandled_input(false)
	hero.global_position = Vector2(760, 800)
	hero.velocity = Vector2.ZERO
	for n in get_nodes_in_group("strikeable"):
		if n is CharacterBody2D and absf(n.global_position.x - 1200.0) < 200.0:
			murk = n
	if rec != "":
		DirAccess.make_dir_recursive_absolute(rec)
	physics_frame.connect(_phys)
	process_frame.connect(_frame)


func _phys() -> void:
	t += 1.0 / Engine.physics_ticks_per_second
	var c: TouchControl = level.control
	c.run = 0.0
	c.holding = false
	# 1.0 s: shoot the creature; 4.0 s: shoot up and ahead at nothing; 6.2 s: turn left and shoot; end 8.5 s
	if absf(t - 1.0) < 0.005:
		print("murk: ", murk, " at ", murk.global_position if murk else "-", " hero ", hero.global_position, " state ", hero.state)
	if absf(t - 1.0) < 0.005 and murk != null:
		c.strike_at = murk.global_position + Vector2(0, -40)
		shots += 1
	if absf(t - 4.0) < 0.005:
		c.strike_at = hero.global_position + Vector2(700, -420)
		shots += 1
	if t > 5.6 and t < 5.9:
		c.run = -1.0
	if absf(t - 6.4) < 0.005:
		c.strike_at = hero.global_position + Vector2(-600, -100)
		shots += 1
	if murk != null and freed_at < 0.0 and murk.get("freed") == true:
		freed_at = t
		print("creature freed at t=%.2f" % t)
	if t > 8.6:
		print("shots requested: %d  creature freed: %s" % [shots, str(freed_at > 0.0)])
		quit(0 if freed_at > 0.0 else 1)


func _frame() -> void:
	frame += 1
	if rec != "":
		root.get_viewport().get_texture().get_image().save_png("%s/f%05d.png" % [rec, frame])


## This robot measures the sample level (its coordinates): it keeps it whatever the default level is (TASK_08).
func _sample_level() -> PackedScene:
	if OS.get_environment("LEVEL") == "":
		OS.set_environment("LEVEL", "sample")
	return load("res://scenes/main.tscn")
