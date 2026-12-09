extends SceneTree
## TASK_30 row 6, "nothing floats": every painted piece of level 1 (l1_deco) reaches the ground or goes behind it. Its lowest
## opaque row may not hang above every bit of ground under its foot.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/anchor_check.gd
const SLACK := 10.0                 ## px
const FLYING := ["smoke_col_a", "smoke_col_b", "lily_bud", "berry_branch"]     ## smoke rises, the bud floats, the branch grows from above


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_anchor.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_anchor_deeds.json")
	_run.call_deferred()


func _run() -> void:
	var bad := 0
	var seen := 0
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Flow.play(self, id, false)
		await create_timer(1.5, true, false, true).timeout
		var level: Node = current_scene
		var space: PhysicsDirectSpaceState2D = level.get_world_2d().direct_space_state
		for n in _decos(level):
			var art := String(n.d.art)
			if art in FLYING:
				continue
			var sp: Sprite2D = n._sp
			var half: float = sp.texture.get_width() * absf(sp.scale.x) * 0.2
			var gap := INF
			for dx in [-half, 0.0, half]:
				var q := PhysicsRayQueryParameters2D.create(n.global_position + Vector2(dx, -80.0), n.global_position + Vector2(dx, 900.0))
				q.collision_mask = 3                  # solid ground and the one-way ledges
				q.hit_from_inside = true            # a piece set into a wall is anchored
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					gap = minf(gap, float(hit.position.y) - n.global_position.y if hit.normal != Vector2.ZERO else -80.0)
			seen += 1
			if gap > SLACK:
				bad += 1
				print("FLOATING %s %s x=%d y=%d gap=%s" % [id, art, int(n.global_position.x), int(n.global_position.y), "no ground" if gap == INF else str(int(gap))])
	print("%d pieces, %d floating" % [seen, bad])
	quit(1 if bad > 0 else 0)


func _decos(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is L1.Deco:
			out.append(c)
		out.append_array(_decos(c))
	return out
