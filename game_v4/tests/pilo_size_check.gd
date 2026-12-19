extends "res://tests/v6_base.gd"
## Q134: Pilo (the cub of level 2, old and new) is at least 80 px tall on the screen, and not taller than the hero's hips
## (in the level: the hips bone; in the arena of part B: the same perspective for both, compared at the companion's start).
##   godot --headless --path . --fixed-fps 60 -s res://tests/pilo_size_check.gd

const MIN_PX := 80.0


func run() -> void:
	root.size = Vector2i(1280, 720)
	for id in ["ch01_l2_a", "ch01_l2_b", "ch01_l3_a"]:
		await load_level(id)
		put(900.0)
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
