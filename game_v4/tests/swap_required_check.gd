extends "res://tests/v6_base.gd"
## TASK_45 row 5: each part forces at least 3 role changes: jobs only a helper can do whose result the way needs (a gate, a
## bridge or the puzzle that lowers it). Without them the hero is stopped: checked by walking into the first closed gate.


func run() -> void:
	for id in ["ch01_l2_a", "ch01_l2_b"]:
		await load_level(id)
		var need := {}
		for d in level.data.props:
			if String(d.type) in ["v6_gate", "v6_solid", "v6_basket", "v6_arena"]:
				for f in d.get("needs", []):
					need[String(f)] = true
		var forced: Array = []
		for d in level.data.props:
			if String(d.type) == "v6_task" and String(d.who) != "hero" and String(d.who) != "pilo" and need.has(String(d.flag)):
				forced.append(String(d.flag))
		var pilo_jobs: Array = level.data.props.filter(func(d): return String(d.type) == "v6_task" and String(d.who) == "pilo" and need.has(String(d.flag)))
		ok(forced.size() >= 3, "%s: %d forced helper switches %s (+%d Pilo jobs)" % [id, forced.size(), str(forced), pilo_jobs.size()])
		var gate := prop("v6_gate")
		var gx: float = gate.global_position.x
		put(gx - 200.0)
		level.control.run = 1.0
		for i in 180:
			await process_frame
			level.control.run = 1.0
			if i % 40 == 0:
				level.control.jump_power = 1.0
		level.control.run = 0.0
		ok(level.hero.global_position.x < gx - 20.0, "%s: running and jumping does not pass the first closed gate (x=%.0f < %.0f)" % [id, level.hero.global_position.x, gx])
	await unload()
