extends "res://tests/l4b_bot.gd"
## TASK_48 part B: a robot that plays L5-B «تاج درخت» (Arsam, Pilo, Quorin, Dravo) from the foot of the tree to the crown with
## the inputs a finger gives (walk, jump, hold to climb, the bow, ⇄, ✦, «بمان/بیا», the arena's stick and buttons): no
## teleporting. NOTHING optional is owned: no shop item, no optional helper, no aux (Perin only with --golden, her free trial).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l5b_bot.gd -- [--seed=N] [--nodeed] [--now5] [--noq4]
##   [--column=left|middle|right] [--way=forge|axle] [--arena=quorin|dravo] [--golden]
## --nodeed: without A's deed (root_fence): the handholds stop at the resting bough. --now5: without W5 the bridge branch is a
## shadow and offers the way back to L5-A; then W5 is given, on. --noq4: without Q4 the chamber offers the way back to L4-B.


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("FOX_STAGE", "2")
	for earlier in ["P1", "Q1", "W2", "P2", "Q2", "W3", "P3", "Q3", "W4", "P4", "P5"]:    # (Q4 / W5 are left out only on purpose)
		Pieces.grant(earlier)
	if not args.has("noq4"):
		Pieces.grant("Q4")
	if not args.has("now5"):
		Pieces.grant("W5")
	if args.has("nodeed"):
		DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	else:
		Deeds.set_done("root_fence")
	await play_l5b()
	await unload()


func play_l5b() -> void:
	var column := String(args.get("column", "middle"))
	var way := String(args.get("way", "forge"))
	var who := String(args.get("arena", "dravo"))
	print("=== L5-B (seed %s, deed %s, W5 %s, Q4 %s, column %s, way %s, arena %s, golden %s)" % [OS.get_environment("KEY_SEED"), Deeds.has("root_fence"), Pieces.has("W5"), Pieces.has("Q4"), column, way, who, args.has("golden")])
	await start("ch01_l5_b")
	check(String(level.data.get("_note", "")).contains("WITHOUT") == args.has("nodeed"), "the right file is loaded (%s)" % ("nodeed" if args.has("nodeed") else "with the deed"))
	var coins0 := Economy.coins()
	var arrows0: float = level.hero.ammo
	match column:
		"left":
			await l5_vine()
		"right":
			await l5_right()
		_:
			await bark()
	check(level.v6.has("at_s2"), "on the bridge branches (S2, a checkpoint)")
	if await bridge():
		return
	if await chamber(way):
		return
	if args.has("golden"):
		await golden_l5()
	else:
		await hollow()
	await broad_branch(who)
	await crown()
	var fall: Node = prop("v6_fallhurt")
	ok(level._finished, "L5-B played to the end in %.0f s: deed %s, W5 %s, way %s, arena %s, falls %d, clockets %d, hearts lost %d, coins +%d, arrows %d -> %d" % [t, Deeds.has("root_fence"), Pieces.has("W5"), way, who, fall.falls, level.clockets, level.lives_lost, Economy.coins() - coins0, int(arrows0), int(level.hero.ammo)])
	print("  hits by: ", level.hits_by)
	ok(Pieces.has("Q5"), "Q5 (the Verdlin egg) was taken in the crown")
	var g := prop("v6_gears")
	ok(g.done and (g.by.stand == 3 if way == "forge" else g.by.arrow == 3), "the gears by the %s way (stands %d, arrows %d, wrong %d)" % [way, g.by.stand, g.by.arrow, g.wrongs])
	ok(Inventory.aux() == "" and not Inventory.owns_helper("perin"), "no optional purchase was used")


## S1 middle: the bark handholds; without the deed they end at the resting bough and the wall-jump shaft goes on
func bark() -> void:
	if args.has("nodeed"):
		await walk(1260.0, 20.0, "under the handholds")
		for p in [[1260.0, 4400.0], [1240.0, 4200.0], [1280.0, 4000.0], [1330.0, 3800.0]]:
			await climb_to(p[0], p[1])
		check(_on(3800.0), "up the bark to the resting bough (no deed)")
		await walk(1440.0, 20.0, "to the shaft's foot")
		await _shaft()
	else:
		await walk(1360.0, 20.0, "under the handholds")
		for p in [[1360.0, 4500.0], [1340.0, 4300.0], [1360.0, 4100.0], [1360.0, 3900.0], [1260.0, 3660.0], [1240.0, 3530.0], [1300.0, 3400.0]]:
			await climb_to(p[0], p[1])
		check(_on(3400.0), "up the bark on the deed's handholds")


func _shaft() -> void:
	var jumps := await wall_jump_up(3400.0)
	await walk(1300.0, 30.0, "onto the bridge branches")
	check(_on(3400.0), "up the wall-jump shaft (%d wall jumps)" % jumps)


## left: inside the trunk, the vine
func l5_vine() -> void:
	await walk(1060.0, 12.0, "to the vine inside the trunk")
	var time := 0.0
	while time < 20.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.global_position.y < 3430.0 and a.is_on_floor():
			break
		level.control.holding = true
		level.control.run = (0.4 if a.global_position.y < 3500.0 else 0.0)
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	await walk(1300.0, 30.0, "onto the bridge branches")
	check(_on(3400.0), "up the vine (slow: %.0f s)" % time)


func l5_right() -> void:
	await walk(1540.0, 20.0, "to the side ledges")
	for y in [4420.0, 4240.0, 4060.0]:
		await climb_to(1550.0, y)
	await _shaft()


## waiting out a gust as a player does: leaning into it, so he stays where he is (the wind pushes even a standing hero)
func wait_calm(pt: Node, left: float) -> void:
	var at: float = level.v6.actor().global_position.x
	var time := 0.0
	while time < 9.0 and not dead and not (pt.phase == "calm" and pt.t > left):
		var a: HeroBody = level.v6.actor()
		level.control.run = clampf((at - a.global_position.x) / 60.0, -0.4, 0.4)
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0


## jump from here over to x (same height), waiting for the wind's calm when the gap is in it
func leap(edge: float, land: float, y: float) -> void:
	if dead:
		return
	var pt := prop("v6_petals")
	var tries := 0
	while tries < 5 and not dead:
		var at: Vector2 = level.v6.actor().global_position
		if absf(at.y - y) < 20.0 and at.x >= land - 60.0:
			return                                          # (already across)
		if args.has("trace"):
			print("      from ", level.v6.actor().global_position)
		if edge > 1750.0 and edge < 2780.0:                  # (in the gusts: walk up to the edge in the calm)
			await wait_calm(pt, 1.2)
		await walk(edge, 14.0, "to the edge at %.0f" % edge)
		if not get_nodes_in_group("trace_window").is_empty():
			return
		if edge > 1750.0:
			await wait_calm(pt, 1.5)
		if args.has("trace"):
			for c in level.get_children():
				if c is Enemy:
					print("      enemy ", c.id, " ", c.global_position, " released ", c.released, " state ", c.state, " cls ", c.get_script().resource_path)
				if c is Enemy.Shot:
					print("      shot ", c.global_position)
			print("      edge ", edge, " hero ", level.v6.actor().global_position, " hits ", level.hits_by, " arrows ", level.hero.ammo)
		level.control.run = 1.0
		level.control.jump_power = 1.0
		level.control.jump_dir = 1.0
		var time := 0.0
		while time < 1.4:
			await tick()
			time += 1.0 / 60.0
			var a: HeroBody = level.v6.actor()
			level.control.run = 1.0 if a.global_position.x < land - 20.0 else 0.0
			if args.has("trace") and edge == 2640.0 and Engine.get_process_frames() % 4 == 0:
				print("      j ", a.global_position, a.velocity, a.is_on_floor(), level.hits_by)
			if args.has("trace") and edge > 2000.0 and Engine.get_process_frames() % 6 == 0:
				print("      ", a.global_position, " v ", a.velocity, " floor ", a.is_on_floor(), " hits ", level.hits_by)
			if time > 0.25 and a.is_on_floor():
				break
		level.control.run = 0.0
		for i in 20:
			await tick()
		if not get_nodes_in_group("trace_window").is_empty():
			return                                          # (the closed place: the caller reads its window)
		if args.has("trace"):
			print("      landed ", level.v6.actor().global_position, " hits ", level.hits_by)
		if absf(level.v6.actor().global_position.y - y) < 20.0 and level.v6.actor().global_position.x > edge + 60.0:
			return
		tries += 1
		print("  · missed the jump at %.0f (try %d): back from the lower bough" % [edge, tries])
		if level.v6.actor().global_position.y < 3450.0:
			continue                                    # (knocked back onto the branch: just again)
		for p in [[1940.0 if level.v6.actor().global_position.x < 2400.0 else 2900.0, 3540.0], [2000.0 if level.v6.actor().global_position.x < 2400.0 else 2960.0, 3400.0]]:
			await climb_to(p[0], p[1])
	check(false, "over the gap at %.0f" % edge)


## the bow, as a player would: tap the creature that is near (rule 4: it is freed, not killed)
func clear_air(x0: float, x1: float, y: float) -> void:
	var time := 0.0
	while time < 10.0 and not dead:
		var near: Node2D = null
		for c in level.get_children():
			if c is Enemy and not (c is Enemy.Shot) and c.global_position.x > x0 and c.global_position.x < x1 and absf(c.global_position.y - y) < 320.0 and not c.released and c.visible:
				near = c
		if args.has("trace"):
			print("      clear: ", near.global_position if near != null else "none", " ammo ", level.hero.ammo)
		if near == null or level.hero.ammo < 1.0:
			return
		level.control.strike_at = near.global_position
		for i in 36:
			await tick()
		time += 0.6


## S2: true = the run stops here
func bridge() -> bool:
	if dead:
		return true
	await leap(1680.0, 1900.0, 3400.0)
	if args.has("now5"):
		await trace_expected("ch01_l5_a", "without W5 the bridge branch is a shadow: the way back to L5-A is offered")
		for w in get_nodes_in_group("trace_window"):
			w.call("close")
		paused = false
		Pieces.grant("W5")
		print("  · W5 given (as after the trip to L5-A): on")
		await secs(0.5)
	await walk(1980.0, 20.0, "the arrow pack")
	await clear_air(2150.0, 2750.0, 3300.0)
	await leap(2130.0, 2360.0, 3400.0)
	await leap(2640.0, 2850.0, 3400.0)
	await helper_job("q1", "fruit_down")
	var bend := prop("v6_bend")
	await until(func(): return bend._k >= 1.0, 3.0, "the fruit bends the thin branch within reach")
	await walk(3100.0, 12.0, "under the bent branch")
	await climb_to(3215.0, 3200.0)
	# stand on it until it flings him, then steer onto the chamber's floor
	var time := 0.0
	while time < 4.0 and bend.flings == 0 and not dead:
		await tick()
		time += 1.0 / 60.0
	check(bend.flings == 1, "after two seconds the branch flings him up (OB55)")
	time = 0.0
	while time < 3.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and time > 0.3:
			break
		level.control.run = 1.0 if a.global_position.y < 2780.0 and a.global_position.x < 3420.0 else 0.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	# (without Q4 the chamber's window can open while he is still in the air: it is the way back, not a fall)
	check(_on(2800.0) or (args.has("noq4") and not get_nodes_in_group("trace_window").is_empty()), "onto the leaf man's chamber")
	return false


## S3: true = the run stops here
func chamber(way: String) -> bool:
	if dead:
		return true
	if args.has("noq4"):
		await trace_expected("ch01_l4_b", "without Q4 the chamber is shadowy: the way back to L4-B is offered")
		return true
	await job("leaf_awake")
	var g := prop("v6_gears")
	print("  · the gears stand (place -> gear): %d %d %d" % [g.gear_at(0), g.gear_at(1), g.gear_at(2)])
	if way == "forge":
		await helper_job("d1", "gear_forged")
		for k in 3:
			var i: int = g.place_of(k)
			var sx: float = g.stand_at(i).x
			await walk(sx - 90.0, 20.0, "beside the stand")
			await walk(sx, 14.0, "onto the stand of gear %d" % k)
			await until(func(): return g.placed > k or g.done, 4.0, "gear %d is set" % k)
	else:
		await pilo_form(2)
		var ax := float(g.d.axle)
		await walk(ax + 60.0, 15.0, "east of the axle plate")
		await walk(ax - 120.0, 8.0, "Pilo onto the axle plate")
		await until(func(): return absf(level.companion.global_position.x - ax) < 40.0, 4.0, "Pilo is on the axle plate")
		level.v6.get_meta("hud").press_order()
		await secs(0.4)
		check(g.axle_held(), "Pilo form 2 holds the axle")
		var k := 0
		var tries := 0
		while not g.done and tries < 9 and not dead:
			var i: int = g.place_of(g.placed)
			var at: Vector2 = g.tab_at(i)
			await walk(at.x - 150.0, 20.0, "under the gear's tab")
			if g.lock_t > 0.0:
				await until(func(): return g.lock_t <= 0.0, 5.0, "", true)
			var before: int = g.placed
			level.control.strike_at = at
			await until(func(): return g.placed != before or g.done, 1.6, "", true)
			tries += 1
		level.v6.get_meta("hud").press_order()
	check(g.done and level.v6.has("gears_ok"), "the gears in the water's order: the way on opens")
	return false


## S4: the dark hollow, the held platform
func hollow() -> void:
	if dead:
		return
	await walk(4340.0, 30.0, "into the crown hollow")
	await job("s4_lit")
	await clear_air(4500.0, 5000.0, 2350.0)
	await clear_air(4200.0, 5300.0, 2400.0)
	await climb_to(4490.0, 2620.0)
	await clear_air(4200.0, 5300.0, 2400.0)
	await climb_to(4690.0, 2440.0)
	await clear_air(4200.0, 5300.0, 2300.0)
	await climb_to(4900.0, 2260.0)
	await pilo_form(2)
	var hold := prop("v6_hold")
	var kx := float(hold.d.knot[0])
	var tries := 0
	while tries < 4 and not dead:
		await walk(kx + 45.0, 12.0, "east of the knot")
		await walk(kx - 110.0, 8.0, "Pilo onto the knot")
		await until(func(): return absf(level.companion.global_position.x - kx) < 45.0 and absf(level.companion.global_position.y - 2260.0) < 40.0, 4.0, "", true)
		level.v6.get_meta("hud").press_order()
		await until(func(): return hold.held_t > 0.0, 2.0, "", true)
		if args.has("trace"):
			print("      knot: pilo ", level.companion.global_position, " stay ", level.companion.order_stay, " form ", level.companion.current_form(), " held ", hold.held_t, " hero ", level.v6.actor().global_position)
		await walk(5005.0, 12.0, "to the ledge's edge", 2.0)
		if args.has("trace"):
			print("      edge: hero ", level.v6.actor().global_position, " held ", hold.held_t)
		await climb_to(5130.0, 2140.0)
		await climb_to(5340.0, 1980.0)
		level.v6.get_meta("hud").press_order()
		tries += 1
		if level.v6.actor().global_position.y < 2000.0:
			break
		await secs(0.5)
		await climb_to(4900.0, 2260.0)
	check(level.v6.actor().global_position.y < 2000.0 and hold.holds >= 1, "over the root Pilo held (%d tries)" % tries)
	await walk(5262.0, 8.0, "under the next bough")
	check(await hop_to(5200.0, 1790.0), "up to the bough west")
	await walk(5262.0, 8.0, "under the broad branch")
	check(await hop_to(5350.0, 1600.0), "up onto the broad branch")


## Perin's golden way from the chamber's perch over the hollow
func golden_l5() -> void:
	if dead:
		return
	await climb_to(4180.0, 2640.0)
	await climb_to(4180.0, 2480.0)
	var zone := prop("v6_helper_zone")
	await until(func(): return zone.offers_trial(), 3.0, "Perin's free trial is offered on the perch")
	level.v6.get_meta("hud").press_aux()
	check(zone.present(), "Perin is lent (her one free trial)")
	var time := 0.0
	level.control.jump_power = 1.0
	level.control.jump_dir = 1.0
	while time < 6.0:
		var a: HeroBody = level.v6.actor()
		level.control.run = 1.0 if a.global_position.x < 5450.0 else 0.0
		level.control.holding = true
		await tick()
		time += 1.0 / 60.0
		if time > 0.4 and a.is_on_floor():
			break
	level.control.holding = false
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < 1620.0 and zone.glides >= 1, "glided with Perin over the hollow (x %.0f, y %.0f)" % [level.v6.actor().global_position.x, level.v6.actor().global_position.y])
	if level.v6.actor().global_position.y > 1620.0:
		await climb_to(5380.0, 1600.0)


func broad_branch(who: String) -> void:
	if dead:
		return
	await walk(5560.0, 30.0, "onto the broad branch")
	args["arena"] = who
	await arena_pick()
	await guardian()
	check(Inventory.material("iron") >= 1, "the branch's guardian gave iron")


func arena_pick() -> void:
	if dead:
		return
	var gate := prop("v6_arena_gate")
	var want := String(args.get("arena", "dravo"))
	check(gate.allowed.has(want), "the arena gate offers %s (allowed: %s)" % [want, ",".join(gate.allowed)])
	if gate.chosen != want:
		await walk((gate.rigs[want] as Node2D).global_position.x, 16.0, "beside %s at the gate" % want, 10.0)
		await until(func(): return gate.chosen == want, 3.0, "standing beside %s picks them" % want)


func crown() -> void:
	if dead:
		return
	await walk(6600.0, 30.0, "to the foot of the crown")
	await climb_to(6700.0, 1420.0)
	await climb_to(6840.0, 1240.0)
	await climb_to(6700.0, 1100.0)
	await climb_to(6960.0, 1000.0)
	var q := prop("v6_piece", func(d): return String(d.id) == "Q5")
	if not q.taken:
		await fetch(q, "Q5 (the Verdlin egg)")
	await finish_line(7500.0)
