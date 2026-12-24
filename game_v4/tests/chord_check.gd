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
	# Q156: a spare flask bought in the shop (the supplies tab) pours itself into the lantern when it runs low
	var night: Node = get_first_node_in_group("v6_night")
	var had := Inventory.supply("lamp_oil")
	Inventory.add_supply("lamp_oil", 1)
	level.v6.set_flag("lantern_on")
	night.set("oil", 0.2)
	await secs(0.5)
	ok(Inventory.supply("lamp_oil") == had and float(night.get("oil")) > 0.8, "the spare oil pours in at low oil and is used up")
	await unload()
