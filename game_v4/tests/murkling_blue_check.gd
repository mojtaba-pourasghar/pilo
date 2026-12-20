extends "res://tests/v6_base.gd"
## Q141: the BLUE murkling of L3-A (CH01_L3 §دشمن‌ها: floats on the water, drops a Murk drop, a 0.7 s warning, one hit frees it)
## tested on its own: it keeps its height (no fall), it warns 0.7 s before it spits, the drop flies and costs half a heart if it
## lands, a jump or a hammer blow frees it with one hit, and its glow has no white core (rule 18).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/murkling_blue_check.gd


func _blue() -> Murkling:
	for e in get_nodes_in_group("enemy"):
		if e is Murkling and e.blue:
			return e
	return null


func run() -> void:
	await load_level("ch01_l3_a")
	var m := _blue()
	ok(m != null, "a blue murkling is in L3-A")
	if m == null:
		return
	var h := put(800.0, 2500.0)                     # far away: it only patrols
	var y0 := m.global_position.y
	await secs(3.0)
	ok(absf(m.global_position.y - y0) < 20.0, "it floats: keeps its height without falling (moved %.1f px)" % absf(m.global_position.y - y0))
	ok(absf(m.tele_time - 0.7) < 0.01, "its warning lasts 0.7 s (%.2f)" % m.tele_time)
	# it sees him: the warning, then the drop
	h.global_position = m.global_position + Vector2(-300.0, 40.0)
	var fy: float = level.floor_below(h.global_position.x, h.global_position.y - 200.0)
	if fy < 1e8:
		h.global_position.y = fy - 1.0
	h.velocity = Vector2.ZERO
	m.facing = -1.0
	m.cooldown = 0.0
	level.set("health", level.HEALTH_MAX)
	var tele_start := -1.0
	var spit_at := -1.0
	var t := 0.0
	var white := false
	while t < 4.0 and spit_at < 0.0:
		await frames(1)
		t += 1.0 / 60.0
		if m.state == "telegraph" and tele_start < 0.0:
			tele_start = t
		if m.state == "telegraph" and m._orb != null and m._orb.visible:
			var c: Color = m._orb.modulate
			white = white or (c.r > 0.9 and c.g > 0.9 and c.b > 0.9)
		if m.state == "recover" and spit_at < 0.0:
			spit_at = t
	ok(tele_start >= 0.0, "it sees the hero and winds up")
	ok(spit_at > 0.0 and spit_at - tele_start >= 0.68, "the drop comes only after the warning (%.2f s)" % (spit_at - tele_start))
	ok(not white, "its glow is teal, never a white core")
	await secs(1.6)
	ok(int(level.get("health")) < level.HEALTH_MAX, "a drop that lands costs hearts (health %d)" % int(level.get("health")))
	# one hit frees it
	var freed_before: bool = m.released
	m.call("hit", h)
	await frames(2)
	ok(not freed_before and m.released, "one hit frees it")
	await unload()
