extends "res://tests/v6_base.gd"
## Q143 (8-الف): the grandfather's consumable wedge and rope. Shop: 20 coins each (the supplies tab). L3-A: the wedge jammed in the
## flood hatch holds back the water of ONE wrong pull (then the flood comes as before); the rope tied at the marked peg on the old
## root makes a rope slide to the air hatch of S5. Both optional: without them the jobs only say what they need.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/supplies_check.gd


func run() -> void:
	# 1) the shop
	Economy.add_coins(100)
	var c0 := Economy.coins()
	var w0 := Inventory.supply("wedge")
	ok(Inventory.buy_supply("wedge") and Inventory.supply("wedge") == w0 + 1 and Economy.coins() == c0 - 20, "the shop sells a wedge for 20 coins")
	ok(Inventory.buy_supply("rope") and Economy.coins() == c0 - 40, "and a rope for 20 coins")
	ok(Inventory.use_supply("wedge") and Inventory.supply("wedge") == w0, "a wedge is used up")
	while Inventory.supply("wedge") > 0:
		Inventory.use_supply("wedge")
	while Inventory.supply("rope") > 0:
		Inventory.use_supply("rope")
	ok(not Inventory.use_supply("rope"), "none left: nothing to use")

	# 2) without any: the jobs wait and say so; the levers flood as before
	OS.set_environment("KEY_SEED", "1")
	await load_level("ch01_l3_a")
	var wt := task("hatch_wedged")
	put(2985.0, 900.0)
	await secs(1.5)
	ok(wt.why == "supply" and not wt.done, "without a wedge the hatch job waits (why %s)" % wt.why)
	var lv := prop("v6_levers")
	var wrong := 0 if int(lv.order[0]) != 0 else 1
	lv.lever_task(wrong).call("_finish")
	await frames(2)
	ok(lv.flood > 2.5, "without the wedge a wrong lever floods")
	await secs(4.5)

	# 3) with a wedge: one wrong pull is held back, the next floods again
	Inventory.add_supply("wedge", 1)
	put(2985.0, 900.0)
	await secs(2.0)
	ok(wt.done and level.v6.has("hatch_wedged") and Inventory.supply("wedge") == 0, "with a wedge the grandfather jams the hatch (the wedge is used up)")
	level.set("health", level.HEALTH_MAX)
	lv.lever_task(wrong).call("_finish")
	await frames(2)
	ok(lv.flood <= 0.0 and lv.reset_t > 2.5 and lv.wedge_used, "the wedge holds the water of one wrong pull (flood %.1f)" % lv.flood)
	await secs(3.3)
	ok(lv.pulled.is_empty() and int(level.get("health")) == level.HEALTH_MAX, "the levers spring back, no harm")
	lv.lever_task(wrong).call("_finish")
	await frames(2)
	ok(lv.flood > 2.5, "the next wrong pull floods again")
	await secs(4.5)
	for i in lv.order:
		lv.lever_task(int(i)).call("_finish")
		await frames(3)
	ok(level.v6.has("levers_ok"), "and the right order solves it")

	# 4) the rope peg: without a rope it waits; with one the rope slide carries him to the air hatch
	var rt := task("rope_tied")
	var zip := prop("v6_zip")
	put(3240.0, 470.0)
	await secs(1.8)
	ok(rt.why == "supply" and not zip.tied(), "without a rope the peg waits (why %s)" % rt.why)
	Inventory.add_supply("rope", 1)
	await secs(1.8)
	ok(rt.done and zip.tied() and Inventory.supply("rope") == 0, "with a rope he ties it to the peg (used up)")
	var h := put(3290.0, 470.0)
	await secs(0.6)
	var t := 0.0
	while t < 8.0 and zip.rides == 0:
		level.control.run = 1.0
		await frames(1)
		t += 1.0 / 60.0
	ok(zip.rides == 1, "running at the peg he takes the rope slide")
	t = 0.0
	while t < 8.0 and zip.riding:
		level.control.run = 0.0
		await frames(1)
		t += 1.0 / 60.0
	await secs(0.8)
	ok(absf(h.global_position.x - 4790.0) < 90.0 and absf(h.global_position.y - 780.0) < 40.0 and h.is_on_floor() and not h.frozen,
		"and lands at the air hatch of S5 (%d, %d)" % [int(h.global_position.x), int(h.global_position.y)])
	await unload()
