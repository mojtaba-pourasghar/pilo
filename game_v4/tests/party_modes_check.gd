extends "res://tests/v6_base.gd"
## Q127 e: instead of «three party mixes» (a part has only ONE helper): the hero alone / with the helper / with the companion.
## For the part named in LEVEL (both without it) it measures what the data really gives:
##   - its jobs by who must do them (hero, companion, helper), and that the part has exactly one helper;
##   - its arena played three times by the same player, pressing no ally button / only the helper's / only the companion's.
## Asserted: alone is never enough (Q127: without the chain at most 30 %); a mix wins exactly when the chain needs nobody
## outside it. It does NOT assert that the level can be walked in all three ways: today every job has one doer (Q128).
##   LEVEL=ch01_l2_a godot --headless --path game_v4 --fixed-fps 60 -s res://tests/party_modes_check.gd

const DT := 1.0 / 60.0
const MODES := {"alone": [], "with_helper": ["helper"], "with_companion": ["companion"]}


func run() -> void:
	var only := OS.get_environment("LEVEL")
	var host := Node2D.new()
	root.add_child(host)
	for level_id in ([only] if only != "" else ["ch01_l2_a", "ch01_l2_b"]):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % level_id))
		var helper := String(d.party.helper)
		var helpers := [helper]                  # TASK_47 (L4-A): a second helper at a post (Fenwyl) - the contract's exception before H8
		for q in d.party.get("posts", []):
			if not helpers.has(String(q.get("helper", helper))):
				helpers.append(String(q.helper))
		var companion := "pilo"
		var jobs := {"hero": 0, "companion": 0, "helper": 0}
		var others: Array = []
		var arena_id := ""
		for p in d.props:
			if String(p.type) == "v6_arena":
				arena_id = String(p.arena)
			if String(p.type) == "v6_task":
				var who := String(p.who)
				if who == "hero":
					jobs.hero += 1
				elif who.begins_with(companion):
					jobs.companion += 1
				elif who in helpers:
					jobs.helper += 1
				else:
					others.append(who)
		print("--- %s: helper %s, jobs: hero %d, companion %d, helper %d" % [level_id, helper, jobs.hero, jobs.companion, jobs.helper])
		ok(others.is_empty(), "%s: every job belongs to the hero, the companion or the helper(s) %s %s" % [level_id, str(helpers), str(others)])
		if arena_id == "":                      # (TASK_50: a level without a guardian, L7-A: the jobs are the whole check)
			continue
		if String(Arena.load_data(arena_id).get("mode", "")) == "ritual":
			# TASK_51 (L8-A): not a chain fight: the contract gives three ways to one rite (hero alone included): tests/ritual_check.gd
			print("    %s is a ritual (no chain): its three ways are tried by ritual_check" % arena_id)
			continue
		var needs := {}
		for step in Arena.load_data(arena_id).chain:
			if String(step.by) != "hero":
				needs["helper" if String(step.by) == "helper2" else String(step.by)] = true      # (Fenwyl sings by herself: the helpers' side)
		OS.set_environment("KEY_SEED", "11")
		for mode in MODES:
			var a := Arena.make(arena_id, host)
			a.manual = true
			host.add_child(a)
			await frames(2)
			var t := 0.0
			while not a.over and t < 300.0:
				arena_drive(a, mode)
				a.step(DT)
				t += DT
			var expected := true
			for n in needs:
				expected = expected and n in MODES[mode]
			print("    %s: won=%s after %.0f s, bar left %.0f, hero hearts %.1f, chains %d" % [mode, a.won, t, a.boss.hp, a.hero().hp / 2.0, a.chains_done])
			if mode == "alone":
				ok(not a.won and float(a.boss.hp) >= 70.0 - 0.01, "%s %s: the hero alone cannot free the guardian (bar left %.0f)" % [level_id, mode, a.boss.hp])
			else:
				ok(a.won == expected, "%s %s: the arena can%s be won (its chain needs %s)" % [level_id, mode, "" if expected else "not", ", ".join(PackedStringArray(needs.keys()))])
			paused = false
			a.queue_free()
			await frames(2)
