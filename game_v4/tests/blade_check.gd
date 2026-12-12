extends Node
## TASK_40 row 3 (rule 24/26) headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/blade_check.tscn
## Level B: the hollow log with the light blade; the keeper (a small fog creature) in front of the mouth blocks it (the blade cannot be taken);
## the bell mushroom's ring scares him from far (hand or arrow) and he is freed, not killed; three light arrows do it too (a costly way);
## taken, the blade gives Arsam the cut button; a swing cuts what lies in the group l1_bladeable and returns whether it did.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _level() -> Node:
	OS.set_environment("LEVEL", "ch01_l1_b")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/blade_check.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/blade_check_deeds.json")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	return l


class Dummy extends Node2D:
	var cut := 0
	func _ready() -> void:
		add_to_group("l1_bladeable")
	func blade_hit(_h: Node) -> bool:
		cut += 1
		return true


func _ready() -> void:
	for round in 2:
		var l: Node = _level()
		await _frames(40)
		var h: HeroBody = l.hero
		var log_n: Node2D = get_tree().get_first_node_in_group("l1_hollowlog")
		var kp: Node2D = L1Bl.keeper_here(get_tree())
		var bell: Node2D = get_tree().get_first_node_in_group("l1_bell")
		ok(log_n != null and kp != null and bell != null, "round %d: the log, its keeper and the bell mushroom are in level B" % round)
		ok(not h.blade, "no blade yet; no cut button")
		ok(bell.global_position.distance_to(kp.global_position) > 400.0 and bell.global_position.x < log_n.global_position.x, "the bell lies down the slope, away from the log (%.0f px)" % bell.global_position.distance_to(kp.global_position))
		# the keeper's body is in the way: standing at the mouth, the blade stays
		h.global_position = log_n.call("mouth") + Vector2(-20, -10)
		await _frames(60)
		ok(not h.blade and not bool(l.l1.get("blade", false)), "the keeper still there: the blade cannot be taken")
		if round == 0:
			# a ring from the bell (by hand): the keeper flees
			h.global_position = bell.global_position + Vector2(-60, -5)
			await _frames(20)
			bell.call("hit", h)
			await _frames(10)
			ok(bool(kp.get("gone")) and bool(l.l1.get("blade_keeper_gone", false)), "the bell scares the keeper away (freed, not killed)")
		else:
			# the costly way: three arrows
			kp.call("hit")
			ok(not bool(kp.get("gone")), "one arrow: not yet")
			kp.call("hit")
			ok(not bool(kp.get("gone")), "two arrows: not yet")
			kp.call("hit")
			ok(bool(kp.get("gone")), "the third arrow frees him")
		await _frames(30)
		h.global_position = log_n.call("mouth") + Vector2(-20, -10)
		h.velocity = Vector2.ZERO
		await _frames(80)
		ok(h.blade and bool(l.l1.get("blade", false)), "the keeper gone: the blade is his")
		ok(l.hud._has_blade(), "the cut button shows in the HUD")
		# the swing
		await _frames(120)
		ok(not h.slash() and h.slash_t > 0.0, "a swing with nothing to cut returns false and still swings")
		await _frames(60)
		var dm := Dummy.new()
		add_child(dm)
		dm.global_position = h.global_position + Vector2(h.facing * 70.0, -60.0)
		ok(h.slash() and dm.cut == 1, "a swing cuts what is in front of him")
		dm.queue_free()
		l.queue_free()
		await _frames(5)
	# the grandfather has no blade at all (level A has no log)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
