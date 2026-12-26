extends "res://tests/v6_base.gd"
## Q134: Pilo (the cub of level 2, old and new) is at least 80 px tall on the screen, and not taller than the hero's hips
## (in the level: the hips bone; in the arena of part B: the same perspective for both, compared at the companion's start).
##   godot --headless --path . --fixed-fps 60 -s res://tests/pilo_size_check.gd

const MIN_PX := 80.0


func run() -> void:
	root.size = Vector2i(1280, 720)
	for id in ["ch01_l2_a", "ch01_l2_b", "ch01_l3_a", "ch01_l4_a", "ch01_l4_b", "ch01_l5_a", "ch01_l5_b", "ch01_l6_a", "ch01_l6_b", "ch01_l7_a", "ch01_l8_a", "ch01_l8_b"]:
		await load_level(id)
		var at: Array = {"ch01_l7_a": [2000.0, 2800.0], "ch01_l8_a": [150.0, 1400.0], "ch01_l8_b": [900.0, 1500.0]}.get(id, [900.0, 200.0])
		put(at[0], at[1])
		await secs(3.0)
		var k: float = level.cam.zoom.y
		var feet: float = level.hero.global_position.y
		var hips: float = (feet - (level.rig.rig.bones["hips"] as Node2D).global_position.y) * k
		var c: Companion = level.companion
		c.set_physics_process(false)
		for st in ["idle", "walk", "run", "sit"]:
			var lo := 1e9
			var hi := 0.0
			for i in 24:
				c._rig.anim(st, float(i) / 8.0, 0.016)
				var t: float = (c.global_position.y - top(c._rig)) * k
				lo = minf(lo, t)
				hi = maxf(hi, t)
			ok(lo >= MIN_PX and hi <= hips, "%s %s: Pilo %.1f..%.1f px, hero hips %.1f px" % [id, st, lo, hi, hips])
	# TASK_46 part B: L3-B's Pilo is stage 2 with two forms (✦): form 1 small (the pipe), form 2 heavy (the plate). Form 1 keeps
	# Q134's limits; form 2 is the bigger one
	OS.set_environment("FOX_STAGE", "2")
	await load_level("ch01_l3_b")
	put(300.0)
	await secs(2.0)
	var k2: float = level.cam.zoom.y
	var feet2: float = level.hero.global_position.y
	var hips2: float = (feet2 - (level.rig.rig.bones["hips"] as Node2D).global_position.y) * k2
	var c2: Companion = level.companion
	var tall_of := {}
	for f in [1, 2]:
		c2.set_form(f)
		await secs(0.6)
		c2.set_physics_process(false)
		var hi2 := 0.0
		var lo2 := 1e9
		for i in 24:
			c2._rig.anim("idle", float(i) / 8.0, 0.016)
			var t2: float = (c2.global_position.y - top(c2._rig)) * k2
			hi2 = maxf(hi2, t2)
			lo2 = minf(lo2, t2)
		tall_of[f] = hi2
		c2.set_physics_process(true)
		if f == 1:
			ok(lo2 >= MIN_PX and hi2 <= hips2, "ch01_l3_b form 1 (small): Pilo %.1f..%.1f px, hero hips %.1f px" % [lo2, hi2, hips2])
		else:
			# Q143 (8-ب): the grown fox is about 75 % of the hero's height in the same view (±12 %), never under 80 px
			var tall_h: float = (feet2 - (level.rig.rig.bones["head"] as Node2D).global_position.y) * k2
			ok(hi2 > float(tall_of[1]), "ch01_l3_b form 2 (heavy) is the bigger form: Pilo %.1f px (form 1 %.1f)" % [hi2, tall_of[1]])
			ok(lo2 >= MIN_PX and absf(hi2 / tall_h - 0.75) <= 0.12, "ch01_l3_b form 2: %.1f..%.1f px = %d %% of the hero's height %.1f px (Q143: about 75 %%, >= 80 px)" % [lo2, hi2, int(round(hi2 / tall_h * 100.0)), tall_h])
	OS.set_environment("FOX_STAGE", "")
	# the arena of part B draws its own fox
	await load_level("ch01_l2_b")
	var a := Arena.make("arena_l2_b", level)
	level.add_child(a)
	await frames(4)
	var m: Dictionary = a.companion()
	var tall: float = (m.rig.global_position.y - top(m.rig))
	ok(tall >= MIN_PX and tall <= 95.0, "arena_l2_b: Pilo %.1f px" % tall)
	a.queue_free()
	paused = false


## the highest painted point (global y) of a cut-out rig
func top(n: Node) -> float:
	var best := INF
	if n is CanvasItem and not n.visible:
		return best
	if n is Sprite2D and n.texture != null:
		var u := Rect2(n.texture.get_image().get_used_rect())
		var o: Vector2 = n.offset - (n.texture.get_size() * 0.5 if n.centered else Vector2.ZERO)
		best = (n.get_global_transform() * Rect2(u.position + o, u.size)).position.y
	elif n is Polygon2D:
		for p in n.polygon:
			best = minf(best, (n.get_global_transform() * p).y)
	for c in n.get_children():
		best = minf(best, top(c))
	return best
