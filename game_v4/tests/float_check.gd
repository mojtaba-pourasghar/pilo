extends SceneTree
## TASK_24 owner fix 6: nothing in level 1 floats or lies fallen. Every standing prop must have the ground (or a platform / the bed of the
## water) under its feet within a few pixels.
##   godot --headless --path game_v4 -s res://tests/float_check.gd
const STANDING := ["l1_deco", "l1_bush", "l1_item", "l1_spring", "l1_nest", "l1_house", "l1_mush", "l1_lamp", "l1_train", "l1_log",
	"l1_rope", "l1_guard", "l1_egg", "l1_berry", "l1_gate", "l1_bridge", "l1_ledge", "chest"]
const FLOATING_OK := ["lily_bud", "berry_branch", "smoke_col_a", "smoke_col_b", "cliff_b", "cliff_a", "slide_fork"]
var bad := 0
var checked := 0


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_float_deeds.json")
	await process_frame
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		Flow.play(self, id)
		await create_timer(1.5, true, false, true).timeout
		var lv: Node2D = current_scene
		var nodes := []
		for n in lv.get_children():
			if n.get("d") is Dictionary and (n.d as Dictionary).has("type") and (n.d as Dictionary).has("x"):
				nodes.append(n)
		for n in nodes:
			var p: Dictionary = n.d
			var t := String(p.type)
			if not (t in STANDING):
				continue
			if t == "l1_deco" and (String(p.get("art", "")) in FLOATING_OK):
				continue
			if bool(p.get("wall", false)):
				continue                                       # stones set into a cliff face
			if t == "l1_berry" and bool(p.get("hang", false)):
				continue
			if t == "l1_gate":
				continue                                       # the smoke gate hangs in front of the cage
			if t == "l1_egg":
				continue                                       # its island is a painted picture standing on the bed
			var x: float = n.global_position.x
			var y: float = n.global_position.y
			var g: float = lv.snap_y(x, y)
			var fb: float = lv.floor_below(x, y - 40.0)
			var d: float = minf(absf(g - y), absf(fb - y) if fb < INF else INF)
			# a platform (l1_branch / stone) under it?
			for q in lv.data.props:
				if String(q.type) == "l1_branch" and q.has("x") and absf(float(q.x) - x) < float(q.get("w", 200)) * 0.5 and absf(float(q.y) - y) < 24.0:
					d = 0.0
			checked += 1
			if d > 14.0:
				bad += 1
				print("FLOATING %s %s at (%d, %d): the ground is %s" % [id, t + ":" + String(p.get("art", p.get("kind", ""))), x, y, ("%d px away" % int(d)) if d < INF else "missing"])
	print("%d props checked, %d floating" % [checked, bad])
	quit(1 if bad > 0 else 0)
