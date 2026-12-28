extends "res://tests/v6_base.gd"
## Q171 (H8, H10): the preparation window before every part lets the player choose the helper who fights and the aux companion, and the
## level that follows really has them. Played as a player does it: the real level with its window. OUT=<dir> also saves pictures.


func run() -> void:
	OS.unset_environment("NO_INTRO")
	OS.set_environment("PROFILE_PATH", OS.get_user_data_dir() + "/prep_group_none.json")
	for k in ["NO_AUX", "ARENA_HELPER"]:
		OS.unset_environment(k)
	# a new player of L2-A: nothing sold yet, the choice opens and gives nothing away
	var w := await enter("ch01_l2_a", 0)
	w._open_choice()
	ok(w.picking and w.cards.has("nimbeak") and w.cards.has("tamrel"), "L2-A: «more», «change» opens the choice")
	for id in ["nimbeak", "kimar", "tamrel"]:
		w.cards[id].pressed.emit()
	ok(Inventory.aux() == "" and not Inventory.owns_helper("kimar") and Inventory.fight_helper("old") == "", "L2-A: what is locked stays locked")
	await leave(w)
	# L4-A: both story helpers are fixed; an aux companion is bought and chosen here
	w = await enter("ch01_l4_a", 2000)
	w._open_choice()
	ok(w.fighter() == "", "L4-A: its arena takes both story helpers (no choice)")
	w.cards["shardling"].pressed.emit()
	ok(Inventory.has_aux("shardling") and Inventory.aux() == "shardling" and Economy.coins() == 1600, "L4-A: Shardling bought in the window (400 coins) and in the slot")
	w.cards["nimbeak"].pressed.emit()
	w.cards["brinelet"].pressed.emit()
	ok(Inventory.aux() == "brinelet", "L4-A: a tap changes who sits in the slot")
	w.cards["kimar"].pressed.emit()
	ok(Inventory.owns_helper("kimar"), "L4-A: the optional Kimar bought (450)")
	w.cards["brinelet"].pressed.emit()
	await shot("prep_l4_a_choice")
	w.cards["done"].pressed.emit()
	await shot("prep_l4_a")
	ok(AuxMate.of(level) == null, "L4-A: nobody follows before the window closes")
	await go(w)
	var mate := AuxMate.of(level)
	ok(mate != null and mate.id == "brinelet" and is_equal_approx(level.hero.air_k, 1.15), "L4-A: Brinelet follows him, his air perk works (%.2f)" % level.hero.air_k)
	ok(level.v6.get_meta("hud").has_aux_button(), "L4-A: its power has its button")
	var zone: Node = get_nodes_in_group("v6_helper_zone")[0]
	ok(zone.hid() == "kimar" and zone.present(), "L4-A: Kimar is at his own water")
	# the choice stays for the next part, and "nobody" is a choice
	w = await enter("ch01_l4_b", 0)
	ok(Inventory.aux() == "brinelet", "L4-B has the window too; the slot is kept")
	w._open_choice()
	w.cards[""].pressed.emit()
	await go(w)
	ok(AuxMate.of(level) == null and is_equal_approx(level.hero.air_k, 1.0), "L4-B: «nobody»: no one follows, no perk")
	# a companion woken in the window is with him at once
	w = await enter("ch01_l6_a", 2000)
	ok(level.second == null, "L6-A: the elder Verdlin is not awake yet")
	w.buy_buttons["verdlin_elder"].pressed.emit()
	await go(w)
	ok(level.second != null and String(level.second.kind_id) == "verdlin_elder", "L6-A: woken in the window, she is with him in the level")
	# the fighter, in every arena with a gate
	for c in [["ch01_l5_a", "fenwyl"], ["ch01_l5_b", "perin"], ["ch01_l6_a", "zago"], ["ch01_l6_b", "tasho"], ["ch01_l8_b", "dravo"], ["ch01_l8_b", "tasho"]]:
		var id := String(c[0])
		var who := String(c[1])
		w = await enter(id, 3000)
		var first: String = w.fighter()
		w._open_choice()
		w.cards[who].pressed.emit()
		w.cards["antlet" if Inventory.aux_card_open("antlet") else "shardling"].pressed.emit()
		if id == "ch01_l8_b" and who == "dravo":
			w.cards["dustwing"].pressed.emit()
			await shot("prep_l8_b_choice")
		w.cards["done"].pressed.emit()
		if id == "ch01_l8_b" and who == "dravo":
			await shot("prep_l8_b")
		await go(w)
		var g: Node = get_nodes_in_group("v6_arena_gate")[0]
		var guard: Node = get_nodes_in_group("v6_arena")[0]
		guard.start()
		await frames(3)
		var a: Arena = guard.arena
		ok(first != "" and String(g.chosen) == who and String(a.helper().who) == who and AuxMate.of(level) != null,
				"%s: %s picked in the window (first %s): at the gate %s, in the arena %s; %s follows" % [id, who, first, g.chosen, a.helper().who, Inventory.aux()])
		ok(not a.members.any(func(m): return String(m.who) == Inventory.aux()), "%s: the aux companion is no arena member (H10)" % id)
		a.queue_free()
		paused = false
	# row 3 before a B part: a work of the past still missing: its way back; staying keeps the window open
	Pieces.clear()
	w = await enter("ch01_l5_b", 0)
	Pieces.clear()
	w._build()
	w._to_past(["W5"])
	await frames(2)
	var trace: TraceWindow = get_nodes_in_group("trace_window")[0]
	ok(trace.target_level() != "" and trace.layer > w.layer, "L5-B: «go to the past» shows what is missing (first %s)" % trace.target_level())
	trace.close()
	await frames(3)
	ok(paused and is_instance_valid(w), "L5-B: he stays: the preparation window is still open")
	await leave(w)
	# back from a trip to the past: no window in the way; every word on the windows is in strings_fa
	Pieces.set_resume("ch01_l8_b", 900.0)
	await enter("ch01_l8_b", 0, false)
	ok(get_nodes_in_group("prep_window").is_empty(), "L8-B: back from the past, the window does not come again")
	var raw: Array = []
	for n in range(2, 9):
		for p in ["a", "b"]:
			var x := PrepWindow.new()
			x.level_id = "ch01_l%d_%s" % [n, p]
			root.add_child(x)
			for turn in 3:
				for l in x.find_children("*", "Label", true, false) + x.find_children("*", "Button", true, false):
					for ch in String(l.text):
						if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or ch == "{":
							raw.append("%s: %s" % [x.level_id, l.text])
							break
				if turn == 0:
					x.more = true
					x._build()
				else:
					x._open_choice()
			x.free()
	paused = false
	ok(raw.is_empty(), "all 14 windows and choices: no raw key or Latin word %s" % [raw])


## into a part as a player who finished everything before it, with `coins`
func enter(id: String, coins: int, window := true) -> PrepWindow:
	await unload()
	for pair in Flow.LEVELS:
		for part in pair:
			if part == id:
				break
			Flow.complete(part, 1, 0)
			for p in Pieces.table():
				if String(Pieces.table()[p].made_in) == part:
					Pieces.grant(p)
			if part == "ch01_l6_b":
				Inventory._st().companions["verdlin"] = 1
		if id in pair:
			break
	for t in Inventory.shop().required.get(id, {}).get("tools", []):
		Inventory._st().tools[t] = 1
	Inventory._st().companions["pilo_elder"] = maxi(1, int(Inventory._st().companions.get("pilo_elder", 0)))
	Economy.state.coins = coins
	Flow.level = id
	OS.set_environment("LEVEL", id)
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await frames(6)
	level.control.set_process(false)
	var all := get_nodes_in_group("prep_window")
	if window and all.is_empty():
		ok(false, id + ": the preparation window did not open")
	return all[0] if not all.is_empty() else null


func go(w: PrepWindow) -> void:
	w._close(true)
	await frames(4)
	for c in level.get_children():                # (the story cards come after it)
		if c is Cards:
			c.queue_free()
	paused = false
	await frames(4)


func leave(w: PrepWindow) -> void:
	w.queue_free()
	paused = false
	await frames(2)


func shot(name: String) -> void:
	if OS.get_environment("OUT") == "":
		return
	await frames(20)
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), name])
