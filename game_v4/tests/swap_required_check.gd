extends "res://tests/v6_base.gd"
## TASK_45 row 5: each part forces at least 3 role changes: jobs only a helper can do whose result the way needs (a gate, a
## bridge or the puzzle that lowers it). Without them the hero is stopped: checked by walking into the first closed gate.


func run() -> void:
	for id in ["ch01_l2_a", "ch01_l2_b", "ch01_l3_a", "ch01_l3_b", "ch01_l4_a", "ch01_l4_b", "ch01_l5_a", "ch01_l5_b", "ch01_l6_a", "ch01_l6_b", "ch01_l7_a", "ch01_l8_a", "ch01_l8_b"]:
		await load_level(id)
		var need := {}
		for d in level.data.props:
			if String(d.type) in ["v6_gate", "v6_solid", "v6_basket", "v6_arena", "v6_capdoor", "v6_waves", "v6_memory"]:
				for f in d.get("needs", []):
					need[String(f)] = true
			if String(d.type) == "v6_fountain" and d.has("block"):
				need[String(d.block)] = true          # TASK_46 (L3): the fountain over the way is stopped only by that job
		# L3 on: what a needed flag depends on is needed too (the lever puzzle's levers, a job's own needs, the pool that
		# lifts the log to a needed lever)
		for _pass in 4:
			for d in level.data.props:
				if String(d.type) == "v6_emblems" and need.has(String(d.set)):       # TASK_50: each role has to be brought first
					for s in d.sockets:
						need[String(s.has)] = true
				if String(d.type) == "v6_levers" and need.has(String(d.set)):
					for f in d.flags:
						need[String(f)] = true
				# TASK_48 (L5-B): the thin branch that flings him up is the only way to the chamber: its fruit is needed
				if String(d.type) == "v6_bend":
					for f in d.get("needs", []):
						need[String(f)] = true
				if String(d.type) == "v6_task" and need.has(String(d.flag)):
					for f in d.get("needs", []):
						need[String(f)] = true
				# TASK_48 (L5): a needed gutter hill needs its water and its posts; the channels need their water
				if String(d.type) in ["v6_gutters", "v6_channels"] and need.has(String(d.flag)):
					for f in d.get("needs", []):
						need[String(f)] = true
					if d.has("support"):
						need[String(d.support)] = true
				if String(d.type) == "v6_pool":
					for t in level.data.props:
						if String(t.type) == "v6_task" and need.has(String(t.flag)) and float(t.x) > float(d.x0) and float(t.x) < float(d.x1) and float(t.y) < float(d.high):
							need[String(d.flag)] = true
		# TASK_49 (L6-B): a needed Verdlin mushroom / root (soil "by" verdlin, the root bridge over the pit) is a change too
		var verdlin_jobs: Array = level.data.props.filter(func(d): return String(d.type) == "v6_soil" and String(d.get("by", "")) == "verdlin" and need.has(String(d.flag))).map(func(d): return String(d.flag))
		verdlin_jobs += level.data.props.filter(func(d): return String(d.type) == "v6_task" and String(d.get("companion", "")) == "verdlin" and level.data.props.any(func(r): return String(r.type) == "v6_root" and String(r.flag) == String(d.flag))).map(func(d): return "%s(verdlin)" % d.flag)
		var roles: Array = []                  # TASK_50 (L7): the roles that only a ✦ companion can bring or place
		for d in level.data.props:
			if String(d.type) == "v6_emblems":
				roles = ["emblem_grow(✦verdlin)", "emblem_small(✦1)"]
				for t in level.data.props:
					if String(t.type) == "v6_task" and need.has(String(t.flag)) and String(t.get("companion", "")) == "verdlin_elder" and String(t.flag) != "order_read":
						roles.append("%s(✦verdlin)" % t.flag)
		var forced: Array = []
		for d in level.data.props:
			if String(d.type) == "v6_task" and String(d.who) != "hero" and String(d.who) != "pilo" and need.has(String(d.flag)):
				forced.append(String(d.flag))
		var pilo_jobs: Array = level.data.props.filter(func(d): return String(d.type) == "v6_task" and String(d.who) == "pilo" and need.has(String(d.flag)))
		# TASK_46 part B: a needed Pilo job that wants a form (✦) is a forced change too, and so is the arena's chain that needs
		# the helper and the companion (V7: «تعویض‌های اجباری: کورین، پیلو فرم ۱، پیلو فرم ۲، زنجیرهٔ آرنا»)
		var form_jobs: Array = pilo_jobs.filter(func(d): return d.has("form")).map(func(d): return "%s(✦%d)" % [d.flag, int(d.form)])
		var arena_chain: Array = []
		for d in level.data.props:
			if String(d.type) == "v6_arena":
				var ad: Dictionary = Arena.load_data(String(d.arena))
				var by: Array = ad.chain.map(func(c): return String(c.by))
				if by.has("helper") and (by.has("companion") or by.has("helper2")):
					arena_chain.append("arena_chain")
				elif ad.has("chains") and (ad.chains as Dictionary).values().all(func(ch): return ch.any(func(c): return String(c.by) == "helper")):
					arena_chain.append("arena_chain(H8)")     # TASK_48: from L5 the helper picked at the gate is in every chain
		# TASK_47 (L4-A): a needed job of the elder cub with its power (SMALL through the root hole) is a forced change too
		# (V7 L4: «تعویض‌ها: تامرل، تولهٔ بزرگ، شنل، فنویل، زنجیرهٔ آرنا»)
		var power_jobs: Array = pilo_jobs.filter(func(d): return d.has("power") and not d.has("form")).map(func(d): return "%s(%s)" % [d.flag, d.power])
		if int(level.data.get("level_id", 0)) >= 4:
			form_jobs = form_jobs + power_jobs
		# TASK_48 (L5-B): the gears are a change either way (Dravo's forge or Pilo form 2 on the axle), the held root is Pilo form 2
		for d in level.data.props:
			if String(d.type) == "v6_gears" and need.has(String(d.get("set", ""))):
				form_jobs.append("gears(dravo|✦2)")
			if String(d.type) == "v6_hold":
				form_jobs.append("hold(✦2)")
		if form_jobs.is_empty() and roles.is_empty():
			ok(forced.size() >= 3, "%s: %d forced helper switches %s (+%d Pilo jobs)" % [id, forced.size(), str(forced), pilo_jobs.size()])
		else:
			var all: Array = forced + form_jobs + arena_chain + verdlin_jobs + roles
			ok(all.size() >= 3, "%s: %d forced changes %s" % [id, all.size(), str(all)])
		var gate := prop("v6_gate")
		var gx: float = gate.global_position.x
		put(gx - 200.0, gate.global_position.y - 100.0)
		level.control.run = 1.0
		for i in 180:
			await process_frame
			level.control.run = 1.0
			if i % 40 == 0:
				level.control.jump_power = 1.0
		level.control.run = 0.0
		ok(level.hero.global_position.x < gx - 20.0, "%s: running and jumping does not pass the first closed gate (x=%.0f < %.0f)" % [id, level.hero.global_position.x, gx])
	await unload()
