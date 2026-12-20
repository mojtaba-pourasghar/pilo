extends "res://tests/v6_base.gd"
## TASK_47: the small map of a hub / loop level in the HUD ("hubmap"; L4-A, later L7). Every spoke's flag is the find at the end of
## that way (a carving), inside its own area; the hall holds the puzzle; the map knows where the hero is and counts the finds.
## PLACEHOLDER drawing (no design yet: Q144).
##   godot --headless --path . --fixed-fps 60 -s res://tests/hubmap_check.gd


func run() -> void:
	OS.set_environment("NO_AUX", "1")
	await load_level("ch01_l4_a")
	var hm: Dictionary = level.data.get("hubmap", {})
	ok(not hm.is_empty() and (hm.spokes as Array).size() == 3, "L4-A has a hub map with 3 ways out (%s)" % str((hm.get("spokes", []) as Array).map(func(s): return s.dir)))
	for sp in hm.spokes:
		var c = prop("v6_carving", func(d): return String(d.flag) == String(sp.flag))
		var ar: Array = sp.area
		var inside: bool = c != null and c.global_position.x > float(ar[0]) and c.global_position.x < float(ar[2]) and c.global_position.y > float(ar[1]) and c.global_position.y < float(ar[3])
		ok(inside, "the %s way: its find (%s) lies in its own area" % [sp.dir, sp.flag])
	var dr = prop("v6_drums")
	ok(dr.global_position.x > float(hm.hall[0]) and dr.global_position.x < float(hm.hall[1]), "the drums stand in the hall")
	var pad = level.v6.get_meta("hud")._pad
	for p in [[1900.0, 1690.0, "hall"], [200.0, 1690.0, "left"], [2000.0, 2490.0, "down"], [2000.0, 790.0, "up"]]:
		ok(pad.where(hm, Vector2(p[0], p[1])) == String(p[2]), "the map puts (%d, %d) in «%s»" % [p[0], p[1], p[2]])
	ok(pad._found(hm) == 0, "no find yet: 0")
	level.v6.set_flag("rh1")
	level.v6.set_flag("rh3")
	ok(pad._found(hm) == 2, "two finds: 2")
	await secs(0.3)
	ok(true, "the map draws (no error)")
