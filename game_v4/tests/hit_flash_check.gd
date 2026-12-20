extends "res://tests/v6_base.gd"
## Q143 (8-ج): the hit blink of a creature is warm amber (no white, rule 18) in the levels whose data says "hit_flash": "warm"
## (from level 3 on); the locked levels 1 and 2 keep their old white blink.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/hit_flash_check.gd


func _first_enemy() -> Node:
	for e in get_nodes_in_group("enemy"):
		if e.has_method("hit_flash"):
			return e
	return null


func run() -> void:
	for id in ["ch01_l3_a", "ch01_l3_b", "ch01_l2_a"]:
		await load_level(id)
		await secs(0.5)
		var e := _first_enemy()
		if e == null:
			ok(false, "%s: a creature to strike" % id)
			continue
		e.call("_struck", level.hero)
		await frames(1)
		var m: Color = e.modulate
		var warm: bool = String(level.data.get("hit_flash", "")) == "warm"
		if warm:
			ok(m.b < m.r * 0.6 and m.g < m.r, "%s: the hit blink is warm amber (%.2f, %.2f, %.2f)" % [id, m.r, m.g, m.b])
			var it = e.get("interim")
			ok(it == null or (it.get("flash") as Color).b < 1.0, "%s: and its picture look blinks warm too" % id)
		else:
			ok(absf(m.r - m.b) < 0.3, "%s (locked): the old blink stays (%.2f, %.2f, %.2f)" % [id, m.r, m.g, m.b])
	await unload()
