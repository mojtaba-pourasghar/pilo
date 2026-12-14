extends Node
## TASK_38 row 5 (rule 21): water that really costs something. Headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/drown_check.tscn
## Both heroes (A the grandfather, B Arsam): without the reed the breath runs out after 8 s, then half a heart goes every 2.5 s, no hearts = carried back
## to the save point with full hearts; with the reed nothing is lost under water; the reed lies on the shore before the pond and is picked up by walking
## to it; the fierce fish bites (half a heart) a hero who is under water and leaves one at the surface alone.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _level(id: String) -> Node:
	OS.set_environment("LEVEL", id)
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	return l


func _s(sec: float) -> int:
	return int(sec * float(Engine.physics_ticks_per_second))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## frames that hold him under the water at (x, y) like a hand on the screen would (no sinking away, no fish unless asked)
func _hold(h: HeroBody, at: Vector2, frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
		h.global_position = at
		h.velocity = Vector2.ZERO


func _kill_fish(l: Node) -> void:  # fish and every other enemy (only the water is under test here)
	for c in l.get_children():
		if c is L1W.Fish or c is Enemy or c.is_in_group("l1_octo"):         # (the octopus of the lair has his own test: octopus_check)
			c.queue_free()


func _ready() -> void:
	OS.unset_environment("FREE_MODE")
	OS.set_environment("ECON_TEST", "1")
	OS.set_environment("EC_PATH", "/tmp/drown_check_econ.json")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	Economy._ensure()
	var pond := {"ch01_l1_a": Vector2(13000.0, 1560.0), "ch01_l1_b": Vector2(6100.0, 1180.0),
		"ch01_l2_a": Vector2(3600.0, 1260.0), "ch01_l2_b": Vector2(4950.0, 1260.0)}
	var deep_x := {"ch01_l1_a": 13000.0, "ch01_l1_b": 6400.0, "ch01_l2_a": 3560.0, "ch01_l2_b": 4950.0}
	var only := OS.get_environment("LEVEL")
	var ids: Array = ["ch01_l1_a", "ch01_l1_b"]
	if only.begins_with("ch01_l2"):
		ids = [only]
		load("res://tests/safe_save.gd").use("drown")
		Economy._ensure()
		Economy.state.hearts = 5
	for id in ids:
		var l: Node = _level(id)
		await _frames(30)
		var h: HeroBody = l.hero
		_kill_fish(l)
		var reeds := get_tree().get_nodes_in_group("l1_reed")
		ok(reeds.size() == 1, "%s: a reed lies on the shore before the pond" % id)
		var water: Node = get_tree().get_nodes_in_group("l1_water")[0]
		water._air.clear()                                          # (the air bubbles of the pond would refill him: not under test here)
		ok(reeds.size() == 1 and reeds[0].global_position.x < float(water.d.x0), "%s: it lies BEFORE the first water (x %d < %d)" % [id, int(reeds[0].global_position.x), int(water.d.x0)])
		ok(not h.reed and h.breath == HeroBody.BREATH_MAX, "%s: he starts without the reed and with a full breath" % id)
		# without the reed
		var at: Vector2 = pond[id]
		l.health = 6
		await _hold(h, at, _s(0.6))
		ok(h.swimming, "%s: he is in the water" % id)
		await _hold(h, at, _s(4.0))
		ok(h.breath < HeroBody.BREATH_MAX - 2.5 and l.health == 6, "%s: the breath goes down (%.1f s left) and nothing else yet" % [id, h.breath])
		await _hold(h, at, _s(4.4))
		ok(h.breath <= 0.01 and l.health == 6, "%s: after about 8 s the air is gone (health still %d)" % [id, l.health])
		await _hold(h, at, _s(1.4))
		ok(l.health == 5, "%s: then half a heart goes (%d halves)" % [id, l.health])
		await _hold(h, at, _s(2.5))
		ok(l.health == 4, "%s: and another 2.5 s later again (%d halves)" % [id, l.health])
		ok(int(l.hits_by.get("drown", 0)) == 2, "%s: counted as drowning (%d)" % [id, int(l.hits_by.get("drown", 0))])
		ok(l.hud._air_a > 0.5, "%s: the brass gauge of the HUD shows" % id)
		for i in _s(14.0):                       # (held under only until he is defeated: a paid level carries him back at once)
			if l._defeated or l.defeats >= 1:
				break
			await _hold(h, at, 1)
		ok(l._defeated or l.defeats >= 1, "%s: with no half heart left he is defeated" % id)
		await _frames(_s(10.0))
		ok(l.health == 6 and not l._defeated and not h.swimming, "%s: carried back to the save point with full hearts (%d)" % [id, l.health])
		# at the surface the air comes back
		h.breath = 2.0
		var surf := Vector2(at.x, float(water.d.y) + 75.0)
		await _hold(h, surf, _s(2.0))
		ok(h.breath > 6.0 and l.health == 6, "%s: at the surface the breath returns at once (%.1f)" % [id, h.breath])
		# with the reed
		h.reed = true
		l.health = 6
		await _hold(h, at, _s(15.0))
		ok(h.breath == HeroBody.BREATH_MAX and l.health == 6, "%s: with the reed 15 s under water cost nothing (breath %.1f, health %d)" % [id, h.breath, l.health])
		ok(h.reed_ok, "%s: at the allowed depth the reed reaches the air" % id)
		# TASK_39 row 3 + TASK_40 row 1 (rule 26, BOTH heroes): deeper than the reed is long it does not reach the surface: he takes it out of his lips
		# (to the belt), holds his breath (cheeks / pressed lips), the brass gauge counts the air down, then the hearts go; the air pocket gives it back
		var deep := Vector2(float(deep_x[id]), float(water.d.y) + 70.0 + HeroBody.REED_LEN + 90.0)
		h.breath = HeroBody.BREATH_MAX
		l.health = 6
		var hits0 := int(l.hits_by.get("drown", 0))
		await _hold(h, deep, _s(3.0))
		ok(not h.reed_ok and h.reed_out and h.breath < HeroBody.BREATH_MAX - 1.5, "%s: deeper than the reed is long: the reed is OUT and the air runs down (%.1f)" % [id, h.breath])
		ok(String(l.rig.rig.get("breath_mode")) == "puff", "%s: he holds his breath (mouth '%s')" % [id, String(l.rig.rig.get("breath_mode"))])
		ok(float(l.rig.get("_reed_belt")) > 0.95, "%s: the reed has gone to his belt" % id)
		ok(l.hud._air_a > 0.9, "%s: the brass air gauge shows in the water" % id)
		await _hold(h, deep, _s(3.0))
		var low_share: float = h.breath / HeroBody.BREATH_MAX
		ok(low_share < 0.5 and low_share > 0.0, "%s: past half (%.2f): the gauge is amber and shakes" % [id, low_share])
		await _hold(h, deep, _s(5.0))
		ok(int(l.hits_by.get("drown", 0)) > hits0 and l.health < 6, "%s: and then the hearts go (drowning %d, health %d)" % [id, int(l.hits_by.get("drown", 0)), l.health])
		# the air pocket under the arch
		var pk: Node = get_tree().get_nodes_in_group("l1_airpocket")[0]
		var pr: Rect2 = pk.call("_air_rect")
		l.health = 6
		h.breath = 1.0
		var head_in := pr.get_center() + Vector2(0, 70.0)
		await _hold(h, head_in, _s(1.6))
		ok(h.in_pocket != null and h.breath > HeroBody.BREATH_MAX - 0.5, "%s: his head in the air pocket under the arch: the air comes back (%.1f)" % [id, h.breath])
		ok(float(pk.get("air")) < pk.STOCK, "%s: the pocket gives up some of its air (%.1f of %.0f s)" % [id, float(pk.get("air")), pk.STOCK])
		await _hold(h, at, _s(1.0))
		ok(h.reed_ok and not h.reed_out and h.breath == HeroBody.BREATH_MAX, "%s: back up to the allowed depth the reed is in his lips again and works" % id)
		ok(String(l.rig.rig.get("breath_mode")) == "reed", "%s: (mouth '%s')" % [id, String(l.rig.rig.get("breath_mode"))])
		h.global_position = Vector2(at.x - 1400.0, 700.0)
		h.velocity = Vector2.ZERO
		await _frames(_s(1.5))
		ok(l.hud._air_a < 0.05, "%s: out of the water the gauge is gone (%.2f)" % [id, l.hud._air_a])
		h.reed = false
		# picking it up: walk to it (a fresh part: in L2 the reed lies by a save point, so being carried back there above already took it)
		l.queue_free()
		await _frames(5)
		l = _level(id)
		await _frames(30)
		h = l.hero
		_kill_fish(l)
		var rd: Node2D = get_tree().get_nodes_in_group("l1_reed")[0]
		h.global_position = Vector2(rd.global_position.x - 40.0, rd.global_position.y - 30.0)
		h.velocity = Vector2.ZERO
		await _frames(_s(1.0))
		ok(h.reed and bool(l.l1.get("reed", false)), "%s: walking to the reed picks it up" % id)
		l.queue_free()
		await _frames(5)
	# the fish (level A; a level-2 part: its own)
	var la: Node = _level("ch01_l1_a" if ids.size() > 1 else String(ids[0]))
	await _frames(40)
	var ha: HeroBody = la.hero
	ha.reed = true                                               # (so only the fish can hurt him)
	for c in la.get_children():
		if c is Enemy:
			c.queue_free()
	var fish: Array = []
	for c in la.get_children():
		if c is L1W.Fish:
			fish.append(c)
	ok(fish.size() == (2 if ids.size() > 1 else 1), "the fierce fish swim in the pond (%d)" % fish.size())
	var f0: L1W.Fish = fish[0]
	var wy := float(la.get_tree().get_nodes_in_group("l1_water")[0].d.y)
	# at the surface: left alone
	la.health = 6
	await _hold(ha, Vector2(f0.position.x, wy + 70.0), _s(7.0))
	ok(la.health == 6 and f0.bites == 0, "a hero at the surface is left alone (health %d, bites %d)" % [la.health, f0.bites])
	# under the water: it winds up, dashes and bites
	var saw_tele := false
	var hp: int = la.health
	for i in _s(15.0):
		await get_tree().physics_frame
		ha.global_position = Vector2(f0.position.x + 260.0 * (1.0 if f0.facing > 0.0 else -1.0), f0.position.y - 10.0) if f0.state == "patrol" else ha.global_position
		ha.velocity = Vector2.ZERO
		if f0.state == "tele":
			saw_tele = true
		if la.health < hp:
			break
	ok(saw_tele, "the fish winds up first (mouth wide, a warning)")
	ok(la.health == hp - 1 and f0.bites >= 1, "its bite takes half a heart (%d -> %d)" % [hp, la.health])
	ok(int(la.hits_by.get("fish", 0)) >= 1, "counted by kind")
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
