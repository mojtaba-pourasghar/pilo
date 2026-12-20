extends "res://tests/v6_base.gd"
## Q141: OB33 the flood of the lever room (L3-A S3, CH01_L3 §موانع): a wrong lever -> a roar and 3 s of warning while the water
## rises; then half a heart for whoever is still on the cave floor (the ledges are safe); after 4 s every lever springs back; and
## the puzzle can still be solved afterwards (no dead end). For every seed order.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/flood_check.gd


func _levers() -> Node2D:
	return prop("v6_levers")


func _pull(lv: Node2D, i: int) -> void:
	var t: Node2D = lv.lever_task(i)
	t.call("_finish")


func run() -> void:
	for seed in ["1", "2", "3"]:
		OS.set_environment("KEY_SEED", "flood" + seed)
		await load_level("ch01_l3_a")
		var lv := _levers()
		ok(lv != null, "seed %s: the lever room is there (order %s)" % [seed, str(lv.order)])
		var wrong := -1
		for i in 3:
			if i != int(lv.order[0]):
				wrong = i
				break
		# 1) on the floor: the warning, then half a heart
		var h := put(2800.0, 900.0)
		await secs(0.5)
		level.set("health", level.HEALTH_MAX)
		_pull(lv, wrong)
		await frames(2)
		ok(lv.flood > 2.8 and lv.reset_t > 3.8, "seed %s: a wrong lever starts the 3 s warning (flood %.2f, reset %.2f)" % [seed, lv.flood, lv.reset_t])
		await secs(2.6)
		ok(int(level.get("health")) == level.HEALTH_MAX, "seed %s: no harm during the warning (%.1f s in)" % [seed, 2.6])
		await secs(0.7)
		ok(int(level.get("health")) == level.HEALTH_MAX - 1, "seed %s: still on the cave floor when it comes: half a heart (health %d)" % [seed, int(level.get("health"))])
		await secs(1.0)
		var t: Node2D = lv.lever_task(wrong)
		ok(not t.done and lv.pulled.is_empty() and not level.v6.has(String(t.d.flag)), "seed %s: after 4 s the levers spring back" % seed)
		# 2) on the refuge ledge: safe
		h.invuln = 0.0
		h.global_position = Vector2(2700.0, 829.0)
		h.velocity = Vector2.ZERO
		await secs(0.4)
		level.set("health", level.HEALTH_MAX)
		_pull(lv, wrong)
		await secs(3.4)
		ok(h.global_position.y < 900.0 and int(level.get("health")) == level.HEALTH_MAX, "seed %s: on the ledge the flood does no harm (y %d)" % [seed, int(h.global_position.y)])
		await secs(1.0)
		ok(lv.pulled.is_empty(), "seed %s: and the levers spring back again" % seed)
		# 3) no dead end: the right order still solves it
		for i in lv.order:
			_pull(lv, int(i))
			await frames(3)
		ok(lv.solved and level.v6.has("levers_ok"), "seed %s: after floods the right order still opens the way (floods %d)" % [seed, lv.floods])
	await unload()
