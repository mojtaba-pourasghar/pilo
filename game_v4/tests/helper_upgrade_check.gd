extends "res://tests/v6_base.gd"
## Q129 (V6_01 §1.8): the three helper upgrades - prices, the story lock, and what each level really changes in the game.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/helper_upgrade_check.gd


func _init() -> void:
	grant_crew = false
	super()


func run() -> void:
	Economy.add_coins(1000)
	var c0 := Economy.coins()
	ok(not Inventory.upgrade_helper("tamrel") and Economy.coins() == c0, "a helper the player has not bought cannot be upgraded")
	Flow.complete("ch01_l1_a", 1, 0)
	Inventory.grant_helper("tamrel")                  # step 129 (Q174): he is bought first
	var host := Node2D.new()
	root.add_child(host)
	var spent: Array = []
	for lv in [0, 1, 2, 3]:
		if lv > 0:
			var before := Economy.coins()
			ok(Inventory.upgrade_helper("tamrel") and Inventory.helper_level("tamrel") == lv, "level %d is bought" % lv)
			spent.append(before - Economy.coins())
		var a := Arena.make("arena_l2_a", host)
		a.manual = true
		host.add_child(a)
		await frames(2)
		var p: Dictionary = a.helper()
		a.boss.stun = 30.0                  # the opening: the chain may start
		a.do_helper()
		var want_cool := 9.0 * (0.85 if lv >= 1 else 1.0)
		var want_hp := 8 if lv >= 2 else 6
		var want_hold := 4.0 * (1.25 if lv >= 3 else 1.0)
		ok(is_equal_approx(float(p.cool), want_cool) and int(p.hp) == want_hp and is_equal_approx(a.chain_t, want_hold),
			"level %d in the arena: ready again in %.2f s, %.0f hearts, %.0f s for the next chain step" % [lv, float(p.cool), int(p.hp) / 2.0, a.chain_t])
		paused = false
		a.queue_free()
		await frames(2)
		var fx := Inventory.helper_fx("tamrel")
		ok(is_equal_approx(float(fx.work_seconds), 3.0 if lv >= 2 else 0.0), "level %d: %.0f s more work in a switch" % [lv, float(fx.work_seconds)])
	ok(spent == [80, 160, 300], "prices 80 / 160 / 300 (%s)" % str(spent))
	c0 = Economy.coins()
	ok(not Inventory.upgrade_helper("tamrel") and Economy.coins() == c0, "no fourth level")
	# the levels still on the posts model (L3 and on) give the extra seconds; a called companion (L2) has no limit at all
	Economy.add_coins(1000)
	await load_level("ch01_l3_a")
	var party: Party = level.v6.party
	var mine: Array = party.posts.filter(func(q): return String(q.d.helper) == "tamrel")
	var base := float(mine[0].d.get("seconds", mine[0].h.get("work_seconds", 12.0)))
	put((mine[0].node as Node2D).global_position.x, (mine[0].node as Node2D).global_position.y - 60.0)
	await secs(1.0)
	ok(party.switch_to_near() and is_equal_approx(party.work_total, base + 3.0), "level 2+: a switch in L3-A lasts %.0f s (was %.0f)" % [party.work_total, base])
	await unload()
