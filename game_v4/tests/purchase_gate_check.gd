extends "res://tests/v6_base.gd"
## TASK_45 row 3 / S3: before L2-A the grandfather must buy the wedge-and-rope kit and wake the elder Pilo; "start" is closed until
## then; coins of a plain play of level 1 are enough; a missing tool alone only warns (S3).


func run() -> void:
	Economy._ensure()
	# the coins of a plain play of level 1 (one star, a quarter of the dew) pay for both things
	var dew := 0
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		await load_level(id)
		dew += get_nodes_in_group("dew").size()
	await unload()
	var c: Dictionary = Economy.cfg
	var plain := int(c.start_coins) + int(c.finish_reward.a) + int(c.finish_reward.b) + 2 * int(c.star_rewards["1"])      # (not one drop of dew)
	var cost := 0
	for n in Inventory.missing("ch01_l2_a"):
		cost += int(n.coins)
	ok(plain >= cost, "finishing level 1 gives at least %d coins (and %d dew lie there), the two things cost %d" % [plain, dew, cost])
	Economy.state.coins = 0
	var need := Inventory.missing("ch01_l2_a")
	var total := 0
	for n in need:
		total += int(n.coins)
	ok(need.size() == 2 and total == 150, "two things are needed, %d coins" % total)
	ok(Inventory.missing("ch01_l2_b").is_empty(), "nothing has to be bought for the new world's part")
	var w := PrepWindow.new()
	w.level_id = "ch01_l2_a"
	root.add_child(w)
	await secs(0.2)
	ok(paused and w.start_button.disabled and w.buy_buttons["wedge_rope_kit"].disabled, "no coins: start closed, buying closed")
	w._close(false)
	await secs(0.2)
	Economy.add_coins(150)
	w = PrepWindow.new()
	w.level_id = "ch01_l2_a"
	root.add_child(w)
	await secs(0.2)
	w.buy_buttons["wedge_rope_kit"].pressed.emit()
	await secs(0.2)
	ok(Inventory.tool_level("wedge_rope_kit") == 1 and w.start_button.disabled, "kit bought; still closed")
	w.buy_buttons["pilo_elder"].pressed.emit()
	await secs(0.2)
	ok(Inventory.has_companion("pilo_elder") and not w.start_button.disabled and Economy.coins() == 0, "elder Pilo woken: start opens (150 coins spent)")
	w._close(true)
	await secs(0.2)
	ok(not paused, "the window closes and the game goes on")
	Economy.state.inv.tools.erase("wedge_rope_kit")
	w = PrepWindow.new()
	w.level_id = "ch01_l2_a"
	root.add_child(w)
	await secs(0.2)
	ok(not w.start_button.disabled and w.warning != null, "S3: a missing tool only warns, the way stays open")
	w._close(true)
	await secs(0.2)
	await _later_levels()


## Q138: every forced purchase of L3..L8 with the new prices. The least coins a player surely has before level N: the start coins, the
## finish rewards and one star of every part before it (not one drop of dew, no freed enemy), minus every forced purchase before it.
func _later_levels() -> void:
	var c: Dictionary = Economy.cfg
	var per_level := int(c.finish_reward.a) + int(c.finish_reward.b) + 2 * int(c.star_rewards["1"])
	var spent := 0
	for n in range(2, 9):
		var id := "ch01_l%d_a" % n
		var cost := 0
		var names := []
		for t in (Inventory.shop().required.get(id, {}) as Dictionary).get("tools", []):
			cost += int(Inventory.shop().tools[t].coins)
			names.append(t)
		for k in (Inventory.shop().required.get(id, {}) as Dictionary).get("companions", []):
			cost += int(Inventory._def(k).awaken_coins)
			names.append(k)
		var surely := int(c.start_coins) + per_level * (n - 1) - spent
		if n >= 3:
			ok(surely >= cost, "before %s the player surely has %d coins; %s cost %d" % [id, surely, ",".join(names), cost])
		spent += cost
	# the window of each later level: closed without coins, open once its things are bought
	for n in range(3, 9):
		var id := "ch01_l%d_a" % n
		Economy.state.coins = 0
		var need := Inventory.missing(id)
		var w := PrepWindow.new()
		w.level_id = id
		root.add_child(w)
		await secs(0.2)
		var closed0: bool = w.warning != null           # S3 (TASK_45): a missing TOOL warns, it does not close «start» (see Q138)
		w._close(false)
		await secs(0.2)
		var total := 0
		for it in need:
			total += int(it.coins)
		Economy.add_coins(total)
		w = PrepWindow.new()
		w.level_id = id
		root.add_child(w)
		await secs(0.2)
		for it in need:
			if w.buy_buttons.has(it.id):
				w.buy_buttons[it.id].pressed.emit()
				await secs(0.2)
		print("   %s need=%s closed0=%s start_disabled_after=%s coins_left=%d" % [id, str(need), str(closed0), str(w.start_button.disabled), Economy.coins()])
		ok(need.size() > 0 and closed0 and w.warning == null and not w.start_button.disabled and Economy.coins() == 0, "%s: without its tool the window warns; buying it (%d coins) clears the warning" % [id, total])
		w._close(true)
		await secs(0.2)
