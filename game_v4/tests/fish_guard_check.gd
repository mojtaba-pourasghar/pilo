extends Node
## TASK_40 row 2 (rule 21/24/26): the grandfather's pearl of light. Headless: godot --headless --path game_v4 res://tests/fish_guard_check.tscn
## Two guard fish with view cones watch the shell on the bed of the lake; the weed hides a slow hero from them; seen = a bite (half a heart);
## the shell is shut ~4.5 s and open 1.5 s; reaching for it while a fish sees him snaps it shut; unseen, the pearl is his and glows in his hand;
## in the socket on the island it shows an order; a wrong lamp puts them out; the right order lures the egg's keeper to the light;
## until then the egg cannot be taken (rule 24).
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _s(sec: float) -> int:
	return int(sec * float(Engine.physics_ticks_per_second))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _hold(h: HeroBody, at: Vector2, frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
		h.global_position = at
		h.velocity = Vector2.ZERO


func _ready() -> void:
	OS.set_environment("FREE_MODE", "1")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("KEY_SEED", "2")
	OS.set_environment("DEEDS_PATH", "/tmp/fish_guard_deeds.json")
	OS.set_environment("LEVEL", "ch01_l1_a")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	await _frames(40)
	var h: HeroBody = l.hero
	h.reed = true
	ok(String(l.get("_goal_key")) == "a_goal_pearl", "the first goal is the pearl (%s)" % String(l.get("_goal_key")))
	var fish: Array = get_tree().get_nodes_in_group("l1_fishguard")
	ok(fish.size() == 2, "two guard fish (%d)" % fish.size())
	var sh: Node2D = get_tree().get_first_node_in_group("l1_shell")
	ok(sh != null, "the shell lies on the bed of the lake")
	var water: Node = get_tree().get_nodes_in_group("l1_water")[0]
	var depth: float = sh.global_position.y - 70.0 - float(water.d.y)
	ok(depth > HeroBody.REED_LEN, "it lies deeper than the reed reaches (%d > %d)" % [int(depth), int(HeroBody.REED_LEN)])
	var f0: Node2D = fish[0]
	ok(f0.get("_cone") != null and (f0.get("_cone") as Sprite2D).visible, "the guard fish shows its view cone")
	# in the cone, not hidden: seen and bitten
	l.health = 6
	var hp: int = l.health
	var saw := false
	for i in _s(12.0):
		await get_tree().physics_frame
		if String(f0.state) == "patrol":
			h.global_position = f0.global_position + Vector2(f0.facing * 240.0, 60.0)
			h.velocity = Vector2.ZERO
		if f0.call("sees_hero"):
			saw = true
		if l.health < hp:
			break
	ok(saw, "a hero in front of it, out of the weed, is seen")
	ok(l.health == hp - 1, "and bitten: half a heart (%d -> %d)" % [hp, l.health])
	ok(int(l.hits_by.get("fish", 0)) >= 1, "counted as a fish bite")
	# hidden in the weed: not seen, even in the cone
	await _frames(_s(2.5))
	var weed: Node2D = null
	for w in get_tree().get_nodes_in_group("l1_weed"):
		if weed == null or float(w.get("_h")) > float(weed.get("_h")):
			weed = w
	var in_weed: Vector2 = weed.global_position + Vector2(0, -120.0)
	await _hold(h, in_weed, _s(0.4))
	ok(L1P.hidden_in_weed(get_tree(), h), "still inside the weed he is hidden")
	var seen_any := false
	for i in _s(8.0):
		await get_tree().physics_frame
		h.global_position = in_weed
		h.velocity = Vector2.ZERO
		for f in fish:
			if f.call("sees_hero") and String(f.state) == "patrol":
				seen_any = true
	ok(not seen_any, "8 s in the weed: no guard fish sees him, even when it swims past")
	# the shell's rhythm
	var t_open := -1.0
	var t_shut := -1.0
	var t := 0.0
	var was: String = String(sh.state)
	for i in _s(12.0):
		await get_tree().physics_frame
		h.global_position = in_weed
		t += 1.0 / float(Engine.physics_ticks_per_second)
		var now: String = String(sh.state)
		if now == "open" and was == "shut" and t_open < 0.0:
			t_open = t
		elif now == "shut" and was == "open" and t_open >= 0.0 and t_shut < 0.0:
			t_shut = t
		was = now
	ok(t_open >= 0.0 and t_shut > t_open and absf(t_shut - t_open - 1.5) < 0.2, "the shell opens and shuts again 1.5 s later (%.2f s)" % (t_shut - t_open))
	# reaching for it while seen: it snaps shut
	sh.state = "open"
	sh.st = 0.0
	f0.state = "tele"
	f0.st = 0.0
	f0.global_position = sh.global_position + Vector2(-300.0, -150.0)
	await _hold(h, sh.global_position + Vector2(0, -10.0), 12)
	ok(String(sh.state) == "shut" and not h.pearl, "reaching for it while a fish sees him: the shell snaps shut, no pearl")
	for f in fish:
		f.state = "recover"
		f.st = 3.0
		f.set("_cool", 99.0)
		f.global_position.x = 12000.0 if f == f0 else 15000.0
	await _frames(3)
	sh.state = "open"
	sh.st = 0.0
	await _hold(h, sh.global_position + Vector2(0, -10.0), 4)
	ok(h.pearl and bool(l.l1.get("pearl", false)), "unseen at the open shell: the pearl is his")
	await _frames(5)
	ok(String(l.get("_goal_key")) == "a_goal_lamps", "the goal turns to the socket and the lamps (%s)" % String(l.get("_goal_key")))
	var pv: Sprite2D = l.rig.get("_pearl_sp")
	ok(pv != null and pv.visible, "the pearl glows in his hand")
	# the egg is the keeper's until the lamps burn
	var egg: Node2D = get_tree().get_first_node_in_group("l1_egg")
	h.global_position = egg.global_position + Vector2(-60, -20)
	h.velocity = Vector2.ZERO
	await _frames(_s(1.5))
	ok(not h.egg, "before the lamps the egg cannot be taken (the keeper's)")
	# the socket
	var so: Node2D = get_tree().get_first_node_in_group("l1_socket")
	h.global_position = so.global_position + Vector2(-30, -20)
	h.velocity = Vector2.ZERO
	await _frames(_s(1.2))
	ok(bool(so.get("placed")) and not h.pearl, "beside the socket the pearl goes into it")
	var lured := false
	for g in get_tree().get_nodes_in_group("l1_guard"):
		if float(g.get("_lure")) < INF:
			lured = true
	ok(lured, "the pearl's light draws the keeper of the egg (he walks to it)")
	ok(not bool(l.l1.get("keeper_lured", false)), "he is not at the light yet: the egg is still his")
	# the hero hides in the bush between the socket and the egg while the keeper passes
	var bush: Node2D = null
	for b in get_tree().get_nodes_in_group("l1_bush"):
		if bush == null or absf(b.global_position.x - so.global_position.x) < absf(bush.global_position.x - so.global_position.x):
			bush = b
	h.global_position = bush.global_position + Vector2(0, -10)
	h.velocity = Vector2.ZERO
	await _frames(_s(10.0))
	ok(bool(l.l1.get("keeper_lured", false)), "hidden in the bush he is not caught: the keeper reaches the light and stays")
	ok(not bool(l.get("_rescuing")), "the hero was not caught")
	await _frames(5)
	ok(String(l.get("_goal_key")) == "a_goal_approach", "the goal turns to the egg (%s)" % String(l.get("_goal_key")))
	h.global_position = egg.global_position + Vector2(-60, -20)
	h.velocity = Vector2.ZERO
	await _frames(_s(2.0))
	ok(h.egg, "now the egg is his")
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
