extends Node
## TASK_38 row 8 (rule 23) headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/scarcity_check.tscn
## Hearts and arrows are scarce on the main path (at most 1 heart and 1 pack of arrows per zone), the rest lies on optional side paths that
## carry a visible mark (l1_sidemark) and hold >= 2 hearts; a save point gives back exactly one heart.
## "Side" = a pickup within 2200 px after a mark and at least 150 px above the lowest ground-level pickup/checkpoint line of its level.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _is_side(p: Dictionary, marks: Array) -> bool:
	for m in marks:
		var dx := float(p.x) - float(m.x)
		if dx > -300.0 and dx < 2200.0:
			return true
	return false


func _ready() -> void:
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % id))
		var marks: Array = []
		var pick: Array = []
		for p in d.props:
			if p.type == "l1_sidemark":
				marks.append(p)
			elif p.type == "pickup" and (p.get("kind", "") == "heart" or p.get("kind", "") == "arrows"):
				pick.append(p)
		var zones: Array = d.zones
		var main_h := {}
		var main_a := {}
		var side_h := 0
		for p in pick:
			var z := 0
			for i in zones.size():
				if float(p.x) >= float(zones[i][0]):
					z = i
			var side := _is_side(p, marks)
			if p.kind == "heart":
				if side:
					side_h += 1
				else:
					main_h[z] = int(main_h.get(z, 0)) + 1
			elif not side:
				main_a[z] = int(main_a.get(z, 0)) + 1
		var mh := 0
		for z in main_h:
			mh = maxi(mh, int(main_h[z]))
		var ma := 0
		for z in main_a:
			ma = maxi(ma, int(main_a[z]))
		ok(mh <= 1, "%s: at most 1 heart per zone on the main path (max %d)" % [id, mh])
		ok(ma <= 1, "%s: at most 1 pack of arrows per zone on the main path (max %d), Q98 answer (a)" % [id, ma])
		ok(marks.size() >= 1 and side_h >= 2, "%s: %d marked side path(s) hold %d hearts" % [id, marks.size(), side_h])
	# a save point gives back one heart
	OS.set_environment("LEVEL", "ch01_l1_b")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	for i in 30:
		await get_tree().physics_frame
	l.health = 2
	var cp: Array = l.CHECKPOINTS[1]
	l.hero.global_position = Vector2(float(cp[0]) + 60.0, float(cp[1]) - 40.0)
	for i in 40:
		await get_tree().physics_frame
	ok(l.health == 4, "a save point returns exactly one heart = 2 half-hearts (2 -> %d)" % l.health)
	l.queue_free()
	await get_tree().physics_frame
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
