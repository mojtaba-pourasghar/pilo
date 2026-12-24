extends "res://tests/v6_base.gd"
## TASK_51 shared infra (V7 H9): an arena with four members (hero, Pilo, Verdlin, one helper) where the other helper may be
## called between the phases. L8-B's own arena data comes with part B; here the four are put on L6-B's arena to try the parts.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/h9_check.gd


func run() -> void:
	await load_level("ch01_l8_a")
	var a: Arena = Arena.make("arena_l6_b", level)
	a.manual = true
	a.d.erase("companions")
	a.d["companion"] = "pilo"
	a.d["helper2"] = "verdlin"
	a.d["helpers"] = ["quorin", "dravo"]
	a.d["helper"] = "quorin"
	for n in a.d.phase_chains:
		for role in a.d.phase_chains[n]:
			a.d.phase_chains[n][role] = a.d.phase_chains[n][role]["pilo"]
	level.add_child(a)
	await process_frame
	ok(a.members.size() == 4 and a.members.map(func(m): return m.who) == ["arsam", "pilo", "quorin", "verdlin"],
		"four members: %s" % str(a.members.map(func(m): return m.who)))
	ok(not a.do_swap(), "no swap in the middle of a phase")
	var first: Array = a.d.chain.duplicate(true)
	a.boss.hp = float(a.d.phases[1].at) + 1.0                # one blow carries it over into the next phase
	a._strike_boss(2.0, false)
	a.step(1.0 / 60.0)
	ok(a.phase == 2 and a.swap_t > 0.0, "the next phase offers the other helper (phase %d, %.1f s)" % [a.phase, a.swap_t])
	ok(a.do_swap() and String(a.d.helper) == "dravo" and String(a.helper().who) == "dravo" and a.members.size() == 4 and String(a.helper2().who) == "verdlin",
		"Dravo comes in for Quorin, the other three stay: %s" % str(a.members.map(func(m): return m.who)))
	ok(str(a.d.chain) != str(first) and not a.d.chain.is_empty(), "the chain is now that of his role")
	ok(not a.do_swap(), "once per phase change")
	paused = false
	a.queue_free()
	await process_frame
	await unload()
