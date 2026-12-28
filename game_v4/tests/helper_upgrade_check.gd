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
		ok(is_equal_approx(float(fx.work_k), 0.6 if lv >= 2 else 1.0), "level %d: his jobs take x%.1f of their time" % [lv, float(fx.work_k)])
	ok(spent == [80, 160, 300], "prices 80 / 160 / 300 (%s)" % str(spent))
	c0 = Economy.coins()
	ok(not Inventory.upgrade_helper("tamrel") and Economy.coins() == c0, "no fourth level")
	# a called companion has no time limit (step 129-130): level 2 makes his jobs quicker
	Economy.add_coins(1000)
	await load_level("ch01_l3_a")
	var job := task("s2_plank")
	var p: PartyCall = level.v6.party
	put(1560.0, 2380.0)
	await secs(0.7)
	p.switch_to_near()
	for i in 240:
		if p.phase == "work":
			break
		await process_frame
	put(job.global_position.x, 2380.0)
	await secs(0.6)
	level.control.fire = true
	var took := 0.0
	while not job.done and took < 4.0:
		await process_frame
		took += 1.0 / 60.0
	ok(job.done and absf(took - float(job.d.hold) * 0.6) < 0.25, "level 2+: Tamrel's plank takes %.2f s (was %.1f)" % [took, float(job.d.hold)])
	await unload()
