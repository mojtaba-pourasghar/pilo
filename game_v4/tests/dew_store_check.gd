extends "res://tests/v6_base.gd"
## Q151: the hidden dew stores (Rootstomp's perk): 2-3 in L5-A and in L5-B; unseen and untouchable without Rootstomp; with it
## they glow within 300 px, give 5 dew each once, and that dew never counts for the stars.
##   godot --headless --path . --fixed-fps 60 -s res://tests/dew_store_check.gd


func run() -> void:
	OS.set_environment("NO_AUX", "")
	for lid in ["ch01_l5_a", "ch01_l5_b"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % lid))
		var spots: Array = data.props.filter(func(p): return String(p.type) == "v6_dew_store")
		ok(spots.size() >= 2 and spots.size() <= 3 and spots.all(func(p): return int(p.n) == 5), "%s: %d hidden stores of 5 dew" % [lid, spots.size()])
		for with in [false, true]:
			var inv: Dictionary = Inventory._st()
			inv["aux"] = {"rootstomp": true} if with else {}
			inv["aux_slot"] = "rootstomp" if with else ""
			await load_level(lid)
			ok((Inventory.aux() == "rootstomp") == with, "%s: %s Rootstomp in the slot" % [lid, "with" if with else "without"])
			var i := 0
			var stores: Array = level.get_tree().get_nodes_in_group("v6_dew_store")
			ok(stores.size() == spots.size(), "%s: every store is in the level" % lid)
			for s in stores:
				i += 1
				var at: Vector2 = s.global_position
				stand(at + Vector2(-250.0, 0))
				await secs(0.9)
				var saw: bool = s.seen
				var got0: int = level.dew
				var hidden0: int = level.dew_hidden
				stand(at)
				await secs(0.6)
				if with:
					ok(saw and s.taken and level.dew_hidden - hidden0 == 5 and level.dew - got0 >= 5,
							"%s store %d (%.0f, %.0f): glows at 250 px, walking into it gives 5 dew" % [lid, i, at.x, at.y])
					stand(at + Vector2(120, 0))
					await secs(0.3)
					stand(at)
					await secs(0.3)
					ok(level.dew_hidden - hidden0 == 5, "%s store %d: only once" % [lid, i])
				else:
					ok(not saw and not s.taken and level.dew_hidden == hidden0, "%s store %d: not seen, not taken without it" % [lid, i])
	ok(Economy.stars_for({"dew": 0, "dew_total": 100, "clockets": 3, "deaths": 0}) == 1, "hidden dew is not in the star count (the level passes dew - hidden)")


## on a one-way bough put() would look through to the ground below: set the feet straight on the store's floor
func stand(at: Vector2) -> void:                 # (a teleport over a trace opens its window: close it)
	if paused:
		for c in level.get_children():
			if c is CanvasLayer and c.process_mode == Node.PROCESS_MODE_ALWAYS:
				c.queue_free()
		paused = false
	var a: HeroBody = level.v6.actor()
	a.global_position = at + Vector2(0, -2)
	a.velocity = Vector2.ZERO
	level.control.run = 0.0
