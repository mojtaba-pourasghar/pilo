extends "res://tests/v6_base.gd"
## TASK_45 row 3 / S3, step 129 (Q174 row 2): before every part the window says what is needed; whatever is not owned is bought there
## with coins, then picked; until then «start» is closed. Every forced purchase of the chapter is within what a plain play surely earned
## (finish reward + one star + the guardian, minus the entry): not one drop of dew, no replay, no treasure, no money.


func _init() -> void:
	grant_crew = false
	super()


func run() -> void:
	Economy._ensure()
	var c: Dictionary = Economy.cfg
	var need := Inventory.missing("ch01_l2_a")
	ok(need.size() == 2 and need[0].id == "wedge_rope_kit" and need[1].id == "tamrel", "L2-A: the kit and Tamrel have to be bought %s" % [need.map(func(n): return n.id)])
	ok(Inventory.has_companion("pilo") and Inventory.has_companion("pilo_elder"), "Pilo is the player's from level 1 on, in both worlds: nothing to pay")
	# the way of a new player through the window of L2-A
	Flow.complete("ch01_l1_a", 1, 0)
	Economy.state.coins = 0
	var w := await window("ch01_l2_a")
	ok(paused and w.start_button.disabled and w.buy_buttons.tamrel.disabled and w.buy_buttons.wedge_rope_kit.disabled, "no coins: start closed, buying closed")
	ok(w.buy_buttons.size() + w.pick_buttons.size() == w.needs().size() and w.big_button.disabled, "step 132: one row «you need» and one big button (closed without coins): " + w.need_line.text)
	w.more = true
	w._build()
	ok(w.need_line.text.contains(Strings.t("helper_tamrel")) and w.need_line.text.contains(Strings.t("companion_pilo_elder_short")), "«more» says who is needed: " + w.need_line.text)
	w.more = false
	w._build()
	Economy.state.coins = 150
	w._build()
	w.buy_buttons.wedge_rope_kit.pressed.emit()
	w.buy_buttons.tamrel.pressed.emit()
	ok(Inventory.owns_helper("tamrel") and Economy.coins() == 0 and w.start_button.disabled, "kit and Tamrel bought (150 coins); start is still closed: nobody is picked")
	for id in ["wedge_rope_kit", "tamrel"]:
		w.pick_buttons[id].pressed.emit()
	ok(w.start_button.disabled, "Pilo is not picked: closed")
	w.pick_buttons.pilo_elder.pressed.emit()
	ok(not w.start_button.disabled, "everybody picked: start opens")
	w.pick_buttons.pilo_elder.pressed.emit()
	ok(w.start_button.disabled, "left at home again: closed")
	w.pick_buttons.pilo_elder.pressed.emit()
	w._close(true)
	await secs(0.1)
	w = await window("ch01_l2_a")
	ok(not w.start_button.disabled, "a replay remembers who was picked")
	w._close(true)
	await secs(0.1)
	ok(not paused, "the window closes and the game goes on")
	Economy.state.inv = {}
	Economy.state.stars = {}
	await _chapter()


func window(id: String) -> PrepWindow:
	var w := PrepWindow.new()
	w.level_id = id
	root.add_child(w)
	await frames(3)
	return w


func _chapter() -> void:
	var c: Dictionary = Economy.cfg
	var surely := int(c.start_coins)
	var entry := int(c.entry_coins_alternative)
	var total := 0
	print("   part  surely  things                                cost  left")
	for n in range(1, 9):
		for part in ["a", "b"]:
			var id := "ch01_l%d_%s" % [n, part]
			if n >= 2:
				var need := Inventory.missing(id)
				var cost := 0
				var names := need.map(func(x): return "%s %d" % [x.id, x.coins])
				for x in need:
					cost += int(x.coins)
				total += cost
				print("   L%d-%s  %4d   %-40s %4d  %4d" % [n, part.to_upper(), surely, ", ".join(names), cost, surely - cost])
				ok(surely - cost >= (0 if id == "ch01_l2_a" else 10), "before %s the player surely has %d coins, the things cost %d" % [id, surely, cost])
				# the window: closed; with exactly those coins everything is bought and picked, and it opens
				Economy.state.coins = cost
				var w := await window(id)
				var closed0: bool = w.start_button.disabled
				for x in need:
					if w.buy_buttons.has(x.id):
						w.buy_buttons[x.id].pressed.emit()
				for x in w.needs():
					if not Inventory.picked(id).has(x.id):
						w.pick_buttons[x.id].pressed.emit()
				ok(closed0 and not w.start_button.disabled and Economy.coins() == 0, "%s: closed at first; bought and picked, it opens (%s)" % [id, w.need_line.text])
				w._close(true)
				await frames(2)
				surely -= cost
			surely += Economy.finish_reward(id, part) + int(c.star_rewards["1"]) + Economy.guardian_reward(id)
			if not Economy.is_free(id):
				surely -= entry
			Flow.complete(id, 1, 0)
			if id == "ch01_l5_b":
				Inventory._st().companions["verdlin"] = 1      # (the egg of L5-B hatches: free)
	print("   all forced purchases: %d coins; left at the end %d" % [total, surely])
