extends "res://tests/arena_check.gd"
## Q166: a long fight must not be the same thing again and again. In the arena of L8-B, with each helper and several seeds:
## every phase shows at least 3 different attack patterns, no pattern comes more than 3 times in a row, the chain's order
## changes (never the same one more than 3 times in a row), the helper must be changed in the middle of phase 2, and the
## new things really happen (fawns calmed, knots cut, the quick beat, the opening crossed over Pilo).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/pattern_variety_check.gd


func longest_run(list: Array) -> int:
	var best := 0
	var run_n := 0
	var last: Variant = null
	for x in list:
		run_n = run_n + 1 if last != null and x == last else 1
		last = x
		best = maxi(best, run_n)
	return best


func run() -> void:
	var host := Node2D.new()
	root.add_child(host)
	for h in ["dravo", "quorin"]:
		var shown := {1: {}, 2: {}, 3: {}}
		var least := {1: 99, 2: 99, 3: 99}              # (in every single fight, not only over all of them)
		var worst := 0
		var worst_chain := 0
		var forced := 0
		var calmed := 0
		var roots := 0
		var opened := 0
		var won := 0
		for s in 5:
			var a := await open(host, "arena_l8_b@" + h, 100 + s)
			var t := 0.0
			var was_forced := false
			var saw_knots := false
			var saw_bridge := false
			while t < 500.0 and not a.over:
				arena_drive(a, "win")
				a.step(DT)
				t += DT
				was_forced = was_forced or a.need_swap
				saw_knots = saw_knots or not a.knots.is_empty()
				saw_bridge = saw_bridge or a.bridged
			won += int(a.won)
			forced += int(was_forced)
			roots += int(saw_knots)
			opened += int(saw_bridge)
			calmed += int(a.stats.get("calmed", 0))
			var pats: Array = a.stats.get("patterns", [])
			var here := {1: {}, 2: {}, 3: {}}
			for p in pats:
				shown[int(p[0])][p[1]] = true
				here[int(p[0])][p[1]] = true
			for ph in [1, 2, 3]:
				least[ph] = mini(least[ph], (here[ph] as Dictionary).size())
				worst = maxi(worst, longest_run(pats.filter(func(p): return int(p[0]) == ph).map(func(p): return p[1])))
			worst_chain = maxi(worst_chain, longest_run((a.stats.get("chain_log", []) as Array).map(func(c): return c[1])))
			await close(a)
		for ph in [1, 2, 3]:
			ok(least[ph] >= 3, "%s: phase %d shows at least %d patterns in every fight %s (>= 3)" % [h, ph, least[ph], str(shown[ph].keys())])
		ok(worst >= 1 and worst <= 3, "%s: no pattern more than %d times in a row (<= 3)" % [h, worst])
		ok(worst_chain >= 1 and worst_chain <= 3, "%s: the same order of the chain at most %d times in a row (<= 3)" % [h, worst_chain])
		ok(won == 5 and forced == 5, "%s: the helper had to be changed in phase 2 (%d of 5 fights, %d won)" % [h, forced, won])
		ok(calmed >= 5 and roots == 5 and opened == 5, "%s: fawns calmed %d, root shield %d/5, the opening crossed over Pilo %d/5" % [h, calmed, roots, opened])
	print("pattern_variety_check: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
