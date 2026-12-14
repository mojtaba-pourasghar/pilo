extends Node
## TASK_37 row 2 (rule 20) headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/ammo_check.tscn
## Arsam's arrows are spent: a shot takes one (kept in Economy), none left -> the line and a guide toward the nearest pack, a pack adds its
## arrows, the shop sells packs for coins, a save point of level 1 fills the quiver, the grandfather has no quiver.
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


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## level 2: B (Arsam) spends arrows; A (the grandfather) has no quiver
func _v6(id: String) -> void:
	load("res://tests/safe_save.gd").use("ammo")
	OS.set_environment("NO_INTRO", "1")
	Economy._ensure()
	Economy.state = {"coins": 100, "diamonds": 0, "hearts": 5, "regen_at": 0.0, "stars": {}, "dew_total": 0, "clockets_total": 0, "finished": {}, "arrows": 20}
	var l: Node = _level(id)
	await _frames(30)
	var h: HeroBody = l.hero
	if id.ends_with("_a"):
		ok(not h.ranged, "%s: the grandfather has no bow and no quiver" % id)
	else:
		for c in l.get_children():
			if c is Enemy:
				c.queue_free()
		ok(h.ranged and int(h.ammo) == 20, "%s: Arsam starts with the arrows he has (%d)" % [id, int(h.ammo)])
		h._strike(h.global_position + Vector2(600, -80))
		ok(int(h.ammo) == 19, "a shot takes one arrow (%d)" % int(h.ammo))
		await _frames(110)
		await get_tree().process_frame
		ok(Economy.arrows() == int(h.ammo), "the count is kept (%d)" % Economy.arrows())
		var before := int(h.ammo)
		await _frames(180)
		ok(int(h.ammo) == before, "arrows do not come back by themselves")
		h.ammo = 0.0
		h.bow_busy = false
		h._strike(h.global_position + Vector2(600, -80))
		await get_tree().process_frame
		var ptr := false
		for c in l.get_children():
			if c.get_script() != null and c is Node2D and c.get("target") != null and c.get("hero") == h:
				ptr = true
		ok(int(h.ammo) == 0 and l._ammo_t > 0.0 and ptr, "with none left nothing is shot: the line and a guide arrow to the nearest pack")
		var pack: Node = null
		for p in get_tree().get_nodes_in_group("pickup"):
			if String(p.d.get("kind", "")) == "arrows":
				pack = p
				break
		ok(pack != null, "%s has a pack of arrows" % id)
		if pack != null:
			pack.take()
			ok(int(h.ammo) == int(pack.d.get("n", 4)), "a pack adds its arrows (%d)" % int(h.ammo))
		var c0 := Economy.coins()
		var a0 := Economy.arrows()
		ok(Economy.buy_arrows(0) and Economy.arrows() == a0 + 10 and Economy.coins() < c0, "a pack of 10 is bought for coins")
		h.ammo = 1.0
		var cp: Array = l.CHECKPOINTS[1]
		h.global_position = Vector2(float(cp[0]) + 60.0, float(cp[1]) - 40.0)
		h.velocity = Vector2.ZERO
		await _frames(60)
		ok(int(h.ammo) == 3, "a save point leaves a thin quiver of 3 (%d)" % int(h.ammo))
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _ready() -> void:
	var only := OS.get_environment("LEVEL")
	if only.begins_with("ch01_l2"):
		OS.unset_environment("FREE_MODE")
		OS.set_environment("ECON_TEST", "1")
		OS.set_environment("NO_CARD", "1")
		_v6(only)
		return
	OS.unset_environment("FREE_MODE")
	OS.set_environment("ECON_TEST", "1")
	OS.set_environment("EC_PATH", OS.get_user_data_dir() + "/ammo_check_econ.json")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	Economy._ensure()
	Economy.state = {"coins": 100, "diamonds": 0, "hearts": 5, "regen_at": 0.0, "stars": {}, "dew_total": 0, "clockets_total": 0, "finished": {}, "arrows": 20}
	var l: Node = _level("ch01_l1_b")
	await _frames(30)
	var h: HeroBody = l.hero
	ok(h.ranged and int(h.ammo) == 20, "Arsam starts with the arrows he has (%d)" % int(h.ammo))
	h._strike(h.global_position + Vector2(600, -80))
	ok(int(h.ammo) == 19, "a shot takes one arrow (%d)" % int(h.ammo))
	await _frames(70)
	await get_tree().process_frame
	ok(Economy.arrows() == int(h.ammo), "the count is kept (%d)" % Economy.arrows())
	await _frames(40)
	var before := int(h.ammo)
	for i in 3:                                       # no recharge any more
		await _frames(60)
	ok(int(h.ammo) == before, "arrows do not come back by themselves")
	h.ammo = 0.0
	h.bow_busy = false
	var lines0: int = l._text_q.size()
	h._strike(h.global_position + Vector2(600, -80))
	await get_tree().process_frame
	ok(int(h.ammo) == 0, "with none left nothing is shot")
	var ptr := false
	for c in l.get_children():
		if c.get_script() != null and c is Node2D and c.get("target") != null and c.get("hero") == h:
			ptr = true
	ok(l._ammo_t > 0.0 and ptr, "the line «%s» and a guide arrow to the nearest pack" % Strings.t("ammo_out"))
	var pack: Node = null
	for p in get_tree().get_nodes_in_group("pickup"):
		if String(p.d.get("kind", "")) == "arrows":
			pack = p
			break
	ok(pack != null, "level 1 B has packs of arrows")
	if pack != null:
		pack.take()
		ok(int(h.ammo) == int(pack.d.get("n", 4)), "a pack adds its arrows (%d)" % int(h.ammo))
	# the shop
	var c0 := Economy.coins()
	var a0 := Economy.arrows()
	ok(Economy.buy_arrows(0) and Economy.arrows() == a0 + 10 and Economy.coins() == c0 - int(Economy.cfg.arrow_packs[0][1]), "a pack of 10 is bought for coins")
	Economy.state.coins = 0
	ok(not Economy.buy_arrows(2), "without the coins nothing is bought")
	# TASK_38 row 8: a save point of level 1 tops the quiver up to 3 only
	h.ammo = 2.0
	var cp: Array = l.CHECKPOINTS[1]
	h.global_position = Vector2(float(cp[0]) + 60.0, float(cp[1]) - 40.0)
	await _frames(40)
	ok(int(h.ammo) == 3, "a save point of level 1 leaves only a thin quiver of 3 (%d), the rest is found in the level" % int(h.ammo))
	l.queue_free()
	await _frames(3)
	var la: Node = _level("ch01_l1_a")
	await _frames(30)
	ok(not la.hero.ranged, "the grandfather has no bow and no quiver")
	la.queue_free()
	await _frames(3)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
