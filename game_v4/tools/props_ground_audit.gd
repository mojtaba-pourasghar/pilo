extends SceneTree
## TASK_16 item A: does every thing that stands on the ground really touch it? Run under xvfb (it needs drawn frames):
##   LEVEL=ch01_l1_b [LEGACY=1] xvfb-run godot --path game_v4 --rendering-driver opengl3 -s res://tools/props_ground_audit.gd
## For every picture put on the ground (Props.draw_at / Kit.draw_at) the lowest OPAQUE pixel is compared with the top edge
## of the DRAWN ground (the painted lip) at the same x. Rule: it sinks 2..8 px into it (no gap, not deeper). Things that
## fly (dew, the clock bird, spirits: more than 60 px above the ground) are not listed. LEGACY=1 draws like the old code
## (picture bottom edge, lip 28-42 px under the surface) = the 'before'.
func _init() -> void:
	var legacy := OS.get_environment("LEGACY") == "1"
	Props.audit_on = true
	Props.legacy_no_pad = legacy
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 6:
		await process_frame
	level.control.set_process(false)
	level.hero.set_physics_process(false)
	level.hero.global_position = Vector2(level.EXIT.x, level.EXIT.y - 50)
	var ids := {}
	var xs := range(0, int(level.EXIT.x) + 1500, 1100)
	for x in xs:                                            # walk the camera along the level so everything is drawn
		level.hero.global_position = Vector2(float(x), level.hero.global_position.y)
		level.hero.velocity = Vector2.ZERO
		for k in 2:
			await process_frame
	var space := level.get_world_2d().direct_space_state
	var bad := []
	var n_ok := 0
	var n_air := 0
	var seen := {}
	for r in Props.audit.values():
		if not is_instance_valid(r.ci):
			continue
		var ci: CanvasItem = r.ci
		if ci.is_in_group("dew") or ci.is_in_group("hero") or ci.get_parent() is CanvasLayer:
			continue                                   # dew drops fly; the HUD icons are not in the world
		var key := "%d:%s" % [ci.get_instance_id(), r.art]
		if seen.has(key):
			continue
		seen[key] = true
		var low: Vector2 = ci.to_global(r.at)
		# the picture's lowest opaque pixel in the world (the old code leaves `pad` rows of nothing under it)
		var low_y: float = low.y - (float(r.pad) - float(r.drawn_pad)) * float(r.s)
		var q := PhysicsRayQueryParameters2D.create(Vector2(low.x, low.y - 60.0), Vector2(low.x, low.y + 700.0))
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var surf: float = hit.position.y
		var lip_top := surf + (4.0 if not legacy else 35.0)
		var embed := low_y - lip_top
		var name := String(r.art).get_file().get_basename()
		if name == "p09":
			continue                                       # the time key hovers by design
		if low_y < surf - 100.0:
			n_air += 1
			continue
		if embed >= 2.0 and embed <= 8.0:
			n_ok += 1
		else:
			bad.append("%-14s x=%6d  embed %+6.1f px  (%s)" % [name, low.x, embed, "floats" if embed < 2.0 else "too deep"])
	print("LEVEL %s %s: %d ok, %d in the air (not audited), %d BAD" % [level.level_id, "LEGACY (before)" if legacy else "now", n_ok, n_air, bad.size()])
	for b in bad:
		print("  ", b)
	quit()
