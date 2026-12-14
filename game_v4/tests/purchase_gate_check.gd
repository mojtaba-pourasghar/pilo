extends "res://tests/v6_base.gd"
## TASK_45 row 3 / S3: before L2-A the grandfather must buy the wedge-and-rope kit and wake the elder Pilo; "start" is closed until
## then; coins of a plain play of level 1 are enough; a missing tool alone only warns (S3).


func run() -> void:
	Economy._ensure()
	Economy.state.coins = 0
	var need := Inventory.missing("ch01_l2_a")
	var total := 0
	for n in need:
		total += int(n.coins)
	ok(need.size() == 2 and total == 200, "two things are needed, %d coins" % total)
	ok(Inventory.missing("ch01_l2_b").is_empty(), "nothing has to be bought for the new world's part")
	var w := PrepWindow.new()
	w.level_id = "ch01_l2_a"
	root.add_child(w)
	await secs(0.2)
	ok(paused and w.start_button.disabled and w.buy_buttons["wedge_rope_kit"].disabled, "no coins: start closed, buying closed")
	w._close(false)
	await secs(0.2)
	Economy.add_coins(200)
	w = PrepWindow.new()
	w.level_id = "ch01_l2_a"
	root.add_child(w)
	await secs(0.2)
	w.buy_buttons["wedge_rope_kit"].pressed.emit()
	await secs(0.2)
	ok(Inventory.tool_level("wedge_rope_kit") == 1 and w.start_button.disabled, "kit bought; still closed")
	w.buy_buttons["pilo_elder"].pressed.emit()
	await secs(0.2)
	ok(Inventory.has_companion("pilo_elder") and not w.start_button.disabled and Economy.coins() == 0, "elder Pilo woken: start opens (200 coins spent)")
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
