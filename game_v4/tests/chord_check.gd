extends "res://tests/v6_base.gd"
## TASK_50 shared infrastructure for L7-B / L8-B: several members' notes must sound together (v6_chord). Tried in L7-A's hall
## with three stones added for the test only.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/chord_check.gd


func run() -> void:
	await load_level("ch01_l7_a")
	var chord: Node2D = V6.make({"type": "v6_chord", "x": 2000, "y": 2000, "set": "test_chord", "window": 2.0, "stones": [
		{"x": 2000, "y": 2000, "by": "hero", "note": 0}, {"x": 2200, "y": 2000, "by": "companion", "note": 1},
		{"x": 2400, "y": 2000, "by": "helper", "note": 2}]}, level)
	chord.set("level", level)
	level.add_child(chord)
	await frames(3)
	var c: Node2D = level.companion
	c.set_physics_process(false)
	c.global_position = Vector2(300, 2000)
	level.hero.struck.emit(Vector2(2000, 1940))
	await secs(0.3)
	ok(not level.v6.has("test_chord"), "one note alone does nothing")
	c.global_position = Vector2(2200, 2000)
	level.hero.struck.emit(Vector2(2000, 1940))
	await secs(0.3)
	ok(not level.v6.has("test_chord"), "the hero and the waiting companion, without the helper's box: not yet")
	await secs(3.0)
	ok((chord.get("sounded") as Dictionary).is_empty(), "a note fades after its window")
	level.v6.set_flag("test_chord_box")
	level.hero.struck.emit(Vector2(2000, 1940))
	await secs(0.3)
	ok(level.v6.has("test_chord"), "all three sound together: the chord is made")
	await unload()
