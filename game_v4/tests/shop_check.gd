extends Node
## TASK_43 rows 5, 7, 8: the shop's logic (no screen yet) and the fairness rule of the forced purchases.
##   godot --headless --path game_v4 --fixed-fps 60 res://tests/shop_check.tscn
var fails := 0
var checks := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


## what a plain first play of one section gives at least: the finish reward, the first star and about half of its dew
func _income(level_id: String) -> int:
	var cfg: Dictionary = Economy.cfg
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % level_id))
	var drops := 0.0
	for path in d.get("dew_paths", []):
		var pts: Array = path[0]
		for i in range(1, pts.size()):
			drops += Vector2(pts[i][0], pts[i][1]).distance_to(Vector2(pts[i - 1][0], pts[i - 1][1])) / float(path[1])
	return int(cfg.finish_reward["a" if level_id.ends_with("_a") else "b"]) + int(cfg.star_rewards["1"]) + int(drops * 0.5 * float(cfg.dew_to_coin))


func _ready() -> void:
	for k in ["PROGRESS_PATH", "EC_PATH"]:
		var f := OS.get_user_data_dir() + "/sc_%s.json" % k.to_lower()
		DirAccess.remove_absolute(f)
		OS.set_environment(k, f)
	Economy._ready_done = false
	Economy._ensure()
	var sh := Inventory.shop()
	ok(Inventory.tool_level("hammer") == 1 and Inventory.tool_level("wedge_rope_kit") == 0, "story tools are owned, the kit is not")
	var miss := Inventory.missing("ch01_l2_a")
	ok(miss.size() == 2 and miss[1].id == "tamrel", "L2 A asks for the kit and Tamrel (%d)" % miss.size())
	Economy.state.coins = 10
	ok(not Inventory.buy_tool("wedge_rope_kit") and Economy.coins() == 10, "too few coins: nothing bought, nothing taken")
	# the fairness rule: every forced purchase up to a level is covered by plain play of the sections before it
	var wallet := int(Economy.cfg.start_coins) + _income("ch01_l1_a") + _income("ch01_l1_b")
	var cost := 0
	for m in miss:
		cost += int(m.coins)
	ok(cost <= wallet, "L2 A forced purchases %d <= coins from plain play of L1 %d" % [cost, wallet])
	Economy.state.coins = wallet
	ok(Inventory.helper_card_open("tamrel") == false and Inventory.buy_tool("wedge_rope_kit") and _after_l1() and Inventory.buy_helper("tamrel"), "both bought with those coins")
	ok(Inventory.missing("ch01_l2_a").is_empty() and Economy.coins() == wallet - cost, "nothing missing, the price was taken once")
	ok(not Inventory.buy_tool("wedge_rope_kit") and not Inventory.buy_helper("tamrel"), "no double buying")
	Economy.state.coins = 100000
	ok(Inventory.upgrade_tool("hammer") and Inventory.upgrade_tool("hammer") and not Inventory.upgrade_tool("hammer"), "a tool goes to level 3 and stops")
	ok(not Inventory.upgrade_tool("lever_hook"), "a tool not owned cannot be upgraded")
	ok(Inventory.upgrade_self("extra_heart") and not Inventory.upgrade_self("extra_heart"), "one extra heart, no more")
	var c0 := Economy.coins()
	ok(Inventory.upgrade_companion("pilo") and CompanionState.new("pilo", 1).use("spark") == 2.5 and Economy.coins() == c0 - 100, "companion level 1 (100): the spark lasts 25% longer")
	ok(Inventory.upgrade_companion("pilo") and Inventory.upgrade_companion("pilo") and not Inventory.upgrade_companion("pilo") and Economy.coins() == c0 - 650, "levels 100/200/350, then no more")
	ok(CompanionState.new("pilo", 1).use("spark") == 3.5 and CompanionState.new("pilo", 1).use("weight_plate") == 2.0, "level 3: +75% time; the weight as before")
	ok(not Inventory.grow("pilo"), "no growth without experience")
	Inventory.add_xp("pilo", 100)
	ok(Inventory.grow("pilo") and Inventory.stage("pilo") == 2, "experience + coins: stage 2")
	Inventory.add_xp("pilo", 200)
	ok(not Inventory.grow("pilo"), "stage 3 also needs a growth seed")
	Inventory.add_seeds(1)
	ok(Inventory.grow("pilo") and Inventory.seeds() == 0 and not Inventory.grow("pilo"), "stage 3, the seed is spent, no stage 4")
	Economy._ready_done = false
	Economy._ensure()
	ok(Inventory.tool_level("hammer") == 3 and Inventory.stage("pilo") == 3, "everything is still there after a reload")
	for id in sh.required:
		for t in sh.required[id].get("tools", []):
			ok(sh.tools.has(t), "%s: the required tool %s is sold" % [id, t])
	print("shop_check: %d checks, %d failed" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


## Tamrel's card opens when the old part of level 1 is finished (the coins of that finish are not counted here)
func _after_l1() -> bool:
	var c := Economy.coins()
	Flow.complete("ch01_l1_a", 1, 0)
	Economy.state.coins = c
	return true
