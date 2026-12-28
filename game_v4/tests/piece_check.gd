extends "res://tests/v6_base.gd"
## TASK_44 row 3 (V6_03 §3.4-3.5): B without the old world's work W2 is closed at the middle span (ghost + window), the window
## takes you to the past near the unfinished work, doing it offers the way back, and B then goes on from where you were.
## With W2 the way is open; the automatic pieces P1 / Q1 are given on entry; a piece left unfound stays missing for chapter 2.


func run() -> void:
	OS.set_environment("KEY_SEED", "3")          # (a fixed seed: otherwise P2 may lie on the path this test walks)
	Economy.add_coins(1000)
	Inventory.buy_tool("wedge_rope_kit")
	ok(not Pieces.has("P1") and not Pieces.has("Q1"), "a new save has no pieces")
	# (step 113: the trace window and the found banner showed raw keys for the L4 pieces) every piece and its level have a Persian name
	var raw: Array = []
	for id in Pieces.table():
		if String(Pieces.table()[id].made_in) >= "ch01_l5_b":
			continue                                      # (levels not built yet)
		for k in ["piece_" + String(id), "level_" + String(Pieces.table()[id].made_in)]:
			if Strings.t(k) == k:
				raw.append(k)
	ok(raw.is_empty(), "every piece of the built levels (L1-L5A) and the level it is made in have a name in strings_fa %s" % str(raw))
	# (step 114: L5-A's sapling showed the raw key v6_need_pollen) every carried thing a job wants has its «bring it» line
	var need_raw: Array = []
	for f in DirAccess.get_files_at("res://data/levels"):
		if not f.ends_with(".json"):
			continue
		var ld: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f))
		if not (ld is Dictionary) or not ld.has("party"):
			continue
		for d in ld.get("props", []):
			if String(d.get("type", "")) == "v6_task" and d.has("carry"):
				var k := "v6_need_" + String(d.carry).split("_")[0]
				if Strings.t(k) == k and not need_raw.has(k):
					need_raw.append(k)
	ok(need_raw.is_empty(), "every carried thing of the V6 levels has its line in strings_fa %s" % str(need_raw))
	# (Q147) the card line of every helper: the 8 of chapter 1 written, and every helper in companions.json points at its own
	var cards: Array = []
	for h in ["nimbeak", "shardling", "brinelet", "rootstomp", "burrling", "capling", "dustwing", "antlet"]:
		if Strings.t("aux_card_" + h) == "aux_card_" + h:
			cards.append(h)
	for h in Inventory.aux_ids():
		if String(Inventory.aux_def(h).get("card", "")) != "aux_card_" + h:
			cards.append(h + " (no card key)")
	ok(cards.is_empty(), "every helper has its card line in strings_fa (Q147) %s" % str(cards))
	await load_level("ch01_l2_b")
	ok(Pieces.has("Q1") and Pieces.missing("ch01_l2_b") == ["W2"], "entering L2-B gives Q1; only W2 is missing %s" % str(Pieces.missing("ch01_l2_b")))
	var trace := prop("v6_trace", func(d): return "W2" in d.need)
	ok(trace.body != null and not trace.open, "without W2 the middle span is closed")
	level.v6.set_flag("b_pipe")
	put(2830.0)
	await secs(0.6)
	var w := get_nodes_in_group("trace_window")
	ok(w.size() == 1 and paused, "the «trace of time» window opens there")
	ok(w.size() == 1 and w[0].target_level() == "ch01_l2_a", "it names the old part of level 2")
	if w.size() == 1:
		w[0].go_button.pressed.emit()
	level.queue_free()
	level = null
	await secs(0.8)
	ok(String(Pieces.back().get("level", "")) == "ch01_l2_b" and current_scene != null and String(current_scene.get("level_id")) == "ch01_l2_a",
		"the button loads L2-A and remembers where to come back")
	level = current_scene
	current_scene = null
	await secs(0.5)
	level.control.set_process(false)
	for c in get_nodes_in_group("prep_window"):
		c._close(true)
	ok(absf(level.hero.global_position.x - 3880.0) < 60.0 and level.v6.has("s1_beam") and level.v6.has("s2_platform"),
		"L2-A starts beside the unfinished pier, the jobs before it done (x=%.0f)" % level.hero.global_position.x)
	ok(get_nodes_in_group("return_button").is_empty(), "no way back offered before the work is done")
	var stone := prop("v6_item", func(d): return String(d.id) == "pierstone")
	put(stone.global_position.x, stone.global_position.y - 120.0)
	await secs(0.5)
	var p: Party = level.v6.party
	put(3960.0, 900.0)
	await secs(0.5)
	p.switch_to_near()                       # (step 129: Tamrel is called, walks in, works with his own power button)
	for i in 200:
		if String(p.get("phase")) == "work":
			break
		await process_frame
	put(4080.0, 900.0)
	await secs(0.6)
	level.control.fire = true
	await secs(3.0)
	p.switch_back("button")
	put(4200.0, 900.0)
	await secs(3.0)
	ok(level.v6.has("w2_done") and Pieces.has("W2"), "the pier is built (W2)")
	ok(get_nodes_in_group("return_button").size() == 1, "«back to Arsam» is offered")
	level.return_to_future()
	level.queue_free()
	level = null
	await secs(0.8)
	level = current_scene
	current_scene = null
	level.control.set_process(false)
	await secs(0.5)
	ok(String(level.level_id) == "ch01_l2_b" and absf(level.hero.global_position.x - 2650.0) < 80.0, "L2-B goes on from where he was (x=%.0f)" % level.hero.global_position.x)
	ok(prop("v6_trace", func(d): return "W2" in d.need).open and Pieces.missing("ch01_l2_b").is_empty(), "the way is open now")
	ok(level.v6.has("b_rope") and not level.v6.has("b_pipe"), "the job behind him stays done; the pipe, ahead of him, is still to do")
	ok(Pieces.missing("ch01_l3_a") == ["P2"], "P2 (the lever handle) not found yet: chapter level 3 will ask for it")
	await load_level("ch01_l2_a")
	var p2 := prop("v6_piece")
	put(p2.global_position.x, p2.global_position.y - 60.0)
	await secs(0.6)
	ok(Pieces.has("P2") and Pieces.missing("ch01_l3_a").is_empty(), "found in its seeded spot (x=%.0f): no longer missing" % p2.global_position.x)
	await unload()
	# two hops and more (V6_03): the work behind the work is listed first
	Pieces.clear()
	ok(Pieces.chain(["W3"]) == ["P2", "W3"], "a missing W3 needs P2 first: %s" % str(Pieces.chain(["W3"])))
	ok(Pieces.chain(["W2"]) == ["W2"], "W2 has nothing before it (P1 is given by L2-A itself)")
	var tw := TraceWindow.new()
	level = null
	await load_level("ch01_l2_b")
	tw.level = level
	tw.need = ["W3"]
	level.add_child(tw)
	await secs(0.2)
	ok(tw.target_level() == "ch01_l2_a", "the window sends him to the deepest work first (%s)" % tw.target_level())
	tw.close()
	await unload()
	# a piece the closed level 1 should have given is missing: the lock stands, and it is taken on the spot (rule 28)
	Pieces.clear()
	OS.set_environment("NO_AUTO", "1")
	await load_level("ch01_l2_a")
	var lock := prop("v6_trace")
	ok(lock.body != null and Pieces.missing("ch01_l2_a").is_empty() and not Pieces.has("P1"), "without P1 the L2-A lock is closed")
	put(lock.global_position.x - 110.0)
	await secs(0.6)
	var win := get_nodes_in_group("trace_window")
	ok(win.size() == 1 and win[0].call("_only_given"), "its window offers to take the piece from the nest")
	if win.size() == 1:
		win[0].go_button.pressed.emit()
	await secs(0.4)
	ok(Pieces.has("P1") and not paused and lock.open, "taken: the lock opens and the game goes on")
	OS.set_environment("NO_AUTO", "")
	# TASK_46 part B: L3-B needs Q2 (L2-B) at the fish hatch and W3 (L3-A S5) at the inner door; Q3 is found in L3-B
	Pieces.clear()
	ok(Pieces.missing("ch01_l3_b") == ["Q2", "W3"], "L3-B asks for Q2 and W3: %s" % str(Pieces.missing("ch01_l3_b")))
	Pieces.grant("P2")                                   # (the window sends him to the deepest work first: what Q2 / W3 need is done)
	Pieces.grant("W2")
	await load_level("ch01_l3_b")
	var q2lock := prop("v6_trace", func(d): return "Q2" in d.need)
	var w3door := prop("v6_trace", func(d): return "W3" in d.need)
	ok(q2lock != null and q2lock.body != null and w3door != null and w3door.body != null, "without them the fish hatch and the inner door are shut")
	put(q2lock.global_position.x - 110.0, 1200.0)
	await secs(0.6)
	var wq := get_nodes_in_group("trace_window")
	ok(wq.size() == 1 and String(wq[0].call("target_level")) == "ch01_l2_b", "the fish hatch sends him back to L2-B for Q2 (%d windows, %s, hero x %.0f)" % [wq.size(), str(wq.map(func(w): return w.call("target_level"))), level.hero.global_position.x])
	if wq.size() == 1:
		wq[0].call("close")
	paused = false
	Pieces.grant("Q2")
	await secs(0.3)
	ok(q2lock.open, "with Q2 the fish hatch lock opens")
	put(w3door.global_position.x - 110.0, 1200.0)
	await secs(0.6)
	var ww := get_nodes_in_group("trace_window")
	ok(ww.size() == 1 and String(ww[0].call("target_level")) == "ch01_l3_a", "the inner door sends him back to L3-A for W3")
	if ww.size() == 1:
		ww[0].go_button.pressed.emit()
	level.queue_free()
	level = null
	await secs(0.8)
	level = current_scene
	current_scene = null
	level.control.set_process(false)
	for c in get_nodes_in_group("prep_window"):
		c._close(true)
	await secs(0.5)
	ok(String(level.level_id) == "ch01_l3_a" and absf(level.hero.global_position.x - 4150.0) < 120.0 and level.v6.has("levers_ok"),
		"L3-A opens at S5 (x=%.0f, level %s, levers_ok %s)" % [level.hero.global_position.x, level.level_id, level.v6.has("levers_ok")])
	var q3 := 0
	for f in ["ch01_l3_b", "ch01_l3_b_nodeed"]:
		var dd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % f))
		q3 += dd.props.filter(func(d): return String(d.type) == "v6_piece" and String(d.id) == "Q3" and (d.spots as Array).size() == 3).size()
	ok(q3 == 2, "Q3 (the rhythm stone) lies in L3-B in one of 3 seeded spots (both files)")
	await unload()
