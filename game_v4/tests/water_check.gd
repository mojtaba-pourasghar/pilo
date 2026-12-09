extends SceneTree
## TASK_30 row 4, the column test: for every pond of level 1, at every x between its two banks the water reaches from the
## surface all the way to the bed (no hole, no empty strip), the bed is solid ground, and the basin is at least 200 px deep.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/water_check.gd
var fails := 0


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_water.json")
	_run.call_deferred()


func _run() -> void:
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Flow.play(self, id, false)
		await create_timer(1.5, true, false, true).timeout
		var space: PhysicsDirectSpaceState2D = current_scene.get_world_2d().direct_space_state
		for w in get_nodes_in_group("l1_water"):
			var wy := float(w.d.y)
			var poly: PackedVector2Array = w.surf.polygon
			var columns := 0
			var holes := 0
			var soft := 0
			var deepest := 0.0
			var x: float = w.left + 4.0
			while x < w.right - 4.0:
				var f: float = w.floor_at(x)
				if f < INF:
					columns += 1
					deepest = maxf(deepest, f - wy)
					var y := wy + 4.0
					while y < f - 2.0:
						if not Geometry2D.is_point_in_polygon(Vector2(x, y) - w.position, poly):
							holes += 1
							break
						y += 12.0
					var q := PhysicsPointQueryParameters2D.new()
					q.position = Vector2(x, f + 26.0)
					q.collision_mask = 1
					if space.intersect_point(q, 1).is_empty():
						soft += 1
				x += 8.0
			var ok := columns > 20 and holes == 0 and soft == 0 and deepest >= 200.0
			if not ok:
				fails += 1
			print("%s %s pond x=%d..%d: %d columns, %d with a hole, %d without ground below, %d px deep" % [
					"ok  " if ok else "FAIL", id, int(w.left), int(w.right), columns, holes, soft, int(deepest)])
	print("%d failed" % fails)
	quit(1 if fails else 0)
