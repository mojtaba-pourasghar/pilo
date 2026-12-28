extends "res://tests/v6_bot.gd"
## TASK_46: a robot that plays L3-A «چرخاندن آب» from start to the cave gate with the inputs a finger gives (walk, jump, dive,
## ⇄, the arena's stick and buttons): no teleporting. It reads the lever order from the wall (the puzzle's seed) as a player
## who reads the mural would. Only the REQUIRED purchase (the lever hook) and the elder cub are owned: no optional helper,
## no aux companion, nothing else (V7 Done 2).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l3a_bot.gd -- [--seed=N] [--nodeed] [--nop2] [--party=...]
## --nodeed: the channel stone (the optional deed) is left. --nop2: without P2 (from L2-A): A still ends, W3 stays undone.
## --nohook: the hook is not bought: the role gate inside must stop him at the heavy lever and offer the shop.
## --route=lower|upper (Q141): after the levers, into S5 by the lower way (the dry pool, the river stones, the flooded tunnel to the
## bottom of S5) or the upper way (the old root over the cave mouth and the curtain, down through the air hatch). Default: the
## middle way (the bank and the thin curtain).

const ZIG := [[2560.0, 1960.0], [2340.0, 1790.0], [2560.0, 1620.0], [2340.0, 1450.0], [2560.0, 1280.0], [2340.0, 1110.0]]


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	Economy.add_coins(1000)
	if not args.has("nohook"):
		Inventory.buy_tool("lever_hook")
	Inventory.awaken("pilo_elder")
	if not args.has("nop2"):
		Pieces.grant("P2")
	await play_l3a()
	await unload()


func play_l3a() -> void:
	print("=== L3-A (seed %s, P2 %s, deed %s)" % [OS.get_environment("KEY_SEED"), Pieces.has("P2"), not args.has("nodeed")])
	await start("ch01_l3_a")
	var coins0 := Economy.coins()
	await job("s1_gutter")
	await walk(1180.0, 30.0, "over the dried stones")
	await helper_job("t1", "s2_plank")
	await walk(2400.0, 30.0, "over the plank, up the slope to the ledges")
	for z in ZIG:
		await climb_to(float(z[0]), float(z[1]))
	await climb_to(2720.0, 1000.0)
	check(level.v6.has("at_s3"), "up the climb to the lever cave")
	await levers()
	if args.has("nohook"):
		return                                   # the role-gate run stops at the heavy lever
	var bell := prop("v6_piece", func(d): return String(d.id) == "P3")
	if bell != null and not bell.taken:
		await fetch(bell, "P3 (the root bell)")
	var route := String(args.get("route", "main"))
	if route == "lower":
		await lower_way()
	elif route == "upper":
		await upper_way()
	else:
		await walk(4150.0, 30.0, "through the opened cave mouth")
		await curtain()
	if Pieces.has("P2"):
		await hatch()
	await walk(5160.0, 40.0, "across the water behind the curtain", 40.0)
	await job("s5_latch")
	await guardian()
	if not args.has("nodeed"):
		await walk(task("deed_hit").global_position.x, 30.0, "to the channel stone")
		await until(func(): return task("deed_hit").done, 14.0, "done: deed_hit (a 10 s push)")
	await finish_line(7400.0)
	ok(level._finished, "L3-A played to the end in %.0f s: deed %s, W3 %s, P3 %s, hearts lost %d, coins +%d" % [t, Deeds.has("new_channel"), Pieces.has("W3"), Pieces.has("P3"), level.lives_lost, Economy.coins() - coins0])
	print("  hits by: ", level.hits_by)
	if args.has("nop2"):
		ok(level._finished and not Pieces.has("W3"), "without P2 A ends and W3 is left undone")
	else:
		ok(Pieces.has("W3"), "W3: the side hatch behind the curtain is opened with P2")
	ok(Deeds.has("new_channel") != args.has("nodeed"), "the deed (the new channel) is %s" % ("left" if args.has("nodeed") else "done"))


## Q141 the lower way: the pool runs dry after the levers; down the river stones, through the opened grate, along the tunnel
func lower_way() -> void:
	if dead:
		return
	var pool := prop("v6_pool")
	await until(func(): return pool.level_y >= float(pool.d.low) - 2.0, 8.0, "the levers turned the water: the pool runs dry")
	var a: HeroBody = level.v6.actor()
	if a.global_position.y > 900.0:              # (from the high lever one run takes him off it, over the river stone and down past the
		await walk(3800.0, 30.0, "across the dry pool bed to the river stones")
	no_air_hop = true                            # bank: stopping on the stone, or a wall kick off the bank's face, lands him on the bank)
	await walk(4000.0, 30.0, "down the river stones and through the opened grate", 20.0)
	no_air_hop = false
	var b: HeroBody = level.v6.actor()
	check(b.global_position.y > 1300.0 and prop("v6_curtain").pushes == 0, "in the flooded tunnel under the bank (y %.0f), not over it" % b.global_position.y)
	await walk(4380.0, 40.0, "along the tunnel into S5", 40.0)
	check(level.v6.actor().swimming and prop("v6_curtain").pushes == 0, "came up into S5 from below (the underwater way in), past the curtain without touching it")


## Q141 the upper way: up to the root (S4), along the lip of the falls, over the cave mouth and the curtain, the air hatch
func upper_way() -> void:
	if dead:
		return
	var a: HeroBody = level.v6.actor()
	if a.global_position.y < 900.0:
		await walk(3700.0, 30.0, "down from the high lever")
	await walk(2780.0, 30.0, "back to the refuge ledge")
	await climb_to(2700.0, 830.0)
	await climb_to(2875.0, 690.0)
	await climb_to(3040.0, 560.0)
	await climb_to(3110.0, 400.0)
	await climb_to(3300.0, 260.0)
	await climb_to(3700.0, 300.0)
	await climb_to(4100.0, 340.0)
	check(prop("v6_curtain").pushes == 0, "over the cave mouth and over the curtain")
	check(Inventory.supply("wedge") >= 1 and Inventory.supply("rope") >= 1, "picked up the spare wedge and rope on the root (wedge %d, rope %d)" % [Inventory.supply("wedge"), Inventory.supply("rope")])
	await walk(4520.0, 30.0, "down to the next root")
	await walk(4790.0, 30.0, "to the air hatch")
	check(absf(level.v6.actor().global_position.y - 780.0) < 30.0, "stands at the air hatch")
	await walk(4960.0, 40.0, "down through the hatch into the water by the air pocket", 40.0)
	check(level.v6.actor().swimming, "in the water of S5 from above")


## a jump up to a ledge at (x, y): run toward it, jump when below and near, until he stands on it
func climb_to(x: float, y: float) -> void:
	if dead:
		return
	var time := 0.0
	var cool := 0.0
	var last_x := INF
	var still := 0.0
	while time < 12.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and absf(a.global_position.y - y) < 24.0 and absf(a.global_position.x - x) < 90.0:
			level.control.run = 0.0
			await tick()
			return
		var dx := x - a.global_position.x
		level.control.run = signf(dx) * clampf(absf(dx) / 120.0, 0.3, 1.0)
		cool = maxf(0.0, cool - 1.0 / 60.0)
		still = still + 1.0 / 60.0 if absf(a.global_position.x - last_x) < 1.5 else 0.0
		last_x = a.global_position.x
		var stuck := still > 0.3 and a.global_position.y > y + 8.0
		if cool <= 0.0 and a.is_on_floor() and (stuck or (a.global_position.y > y + 40.0 and absf(dx) < 260.0)):
			level.control.jump_power = 1.0
			level.control.jump_dir = signf(dx)
			cool = 0.5
		_strike(a, signf(dx))
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(false, "up to the ledge at %.0f, %.0f" % [x, y])


## a running jump from the edge at `from_x` onto a platform at (x, y)
func leap_to(from_x: float, x: float, y: float, what: String) -> void:
	if dead:
		return
	var time := 0.0
	var jumped := false
	while time < 6.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and absf(a.global_position.y - y) < 24.0 and absf(a.global_position.x - x) < 80.0:
			level.control.run = 0.0
			ok(true, what)
			await tick()
			return
		level.control.run = signf(x - a.global_position.x) if not jumped or absf(x - a.global_position.x) > 30.0 else 0.0
		if not jumped and a.is_on_floor() and a.global_position.x >= from_x:
			level.control.jump_power = 1.0
			level.control.jump_dir = signf(x - from_x)
			jumped = true
		if jumped and a.is_on_floor() and a.global_position.y > y + 30.0:
			break                                    # fell short
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(false, what)


## the rusted lever L1: knocked loose with the hammer (a few blows), not held
func hammer_job(flag: String) -> void:
	if dead:
		return
	var n := task(flag)
	await walk(n.global_position.x - 150.0, 20.0, "beside " + flag)
	await walk(n.global_position.x - 70.0, 20.0, "facing " + flag)
	var time := 0.0
	while not n.done and time < 16.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and absf(a.global_position.x - n.global_position.x) > 100.0:     # (knocked away by a murkling: he goes back to his work)
			if a.global_position.y > n.global_position.y + 60.0:
				await climb_to(2780.0, 1000.0)
			await walk(n.global_position.x - 70.0, 20.0, "back at " + flag)
			time += 2.0
		if int(time * 60.0) % 24 == 0:
			level.control.fire = true
		await tick()
		time += 1.0 / 60.0
	check(n.done, "done: %s with %d hammer blows" % [flag, n.hits])


## the three levers in the order the fish on the wall show
func levers() -> void:
	if dead:
		return
	var puzzle := prop("v6_levers")
	var names := ["lv1", "lv2", "lv3"]
	print("  · the mural reads (%s): %s" % ["الف ب ج".split(" ")[puzzle.seed_letter()], str(puzzle.order.map(func(i): return names[i]))])
	if args.has("nohook"):
		await walk(3040.0, 20.0, "to the heavy lever without the hook")
		await until(func(): return task("lv2_hook").why == "tool", 2.0, "without the hook the job says a tool is missing")
		await secs(1.0)
		ok(not task("lv2_hook").done and get_nodes_in_group("prep_window").size() + level.get_children().filter(func(c): return c is PrepWindow).size() > 0 or Flow.level == "",
			"the role gate is closed without the hook (the shop way is offered in a real play)")
		dead = true
		return
	for i in puzzle.order:
		match int(i):
			0:
				await hammer_job("lv1")
			1:
				if not task("lv2_hook").done:
					await job("lv2_hook")
				await helper_job("t2", "lv2")
			2:
				if not level.v6.has("g1_open"):
					await helper_job("t2", "g1_open")
				var pool := prop("v6_pool")
				await until(func(): return pool.risen, 6.0, "the pool fills and the log rises")
				await walk(3020.0, 20.0, "to the pool's edge")
				await leap_to(3140.0, float(pool.d.log_x), float(pool.d.high) - 16.0, "a running jump onto the floating log")
				await climb_to(3620.0, 810.0)
				await until(func(): return task("lv3").done, 6.0, "done: lv3")
	await until(func(): return level.v6.has("levers_ok"), 2.0, "the three levers in the right order turn the water (%d floods)" % puzzle.floods)
	check(puzzle.floods == 0, "no flood on the way")


## OB36: wait for the curtain to thin, then go through
func curtain() -> void:
	if dead:
		return
	var c := prop("v6_curtain")
	await walk(c.global_position.x - 90.0, 20.0, "before the curtain")
	await until(func(): return c.thin() and c.phase() < float(c.d.get("thick", 2.5)) + 0.3, 6.0, "the curtain thins", true)
	await walk(c.global_position.x + 70.0, 20.0, "through the thin curtain", 4.0)
	check(c.pushes == 0, "through the curtain without being thrown back")


## W3: the side hatch (one of three seeded spots: the dry ledge, the left crack under water, beside the air pocket)
func hatch() -> void:
	if dead:
		return
	var h := task("w3_hatch")
	var at: Vector2 = h.global_position
	print("  · the side hatch is at %.0f, %.0f" % [at.x, at.y])
	if level.v6.actor().swimming and at.y < 1100.0:
		# (Q149: seed 1 now hides it on the dry ledge: from the water below, swim up beside the ledge and onto it)
		await walk(4360.0, 40.0, "beside the ledge, under water")
		var up := 0.0
		while up < 10.0 and not dead and (level.v6.actor().global_position.y > at.y + 20.0 or level.v6.actor().swimming):
			var s: HeroBody = level.v6.actor()
			if Engine.get_process_frames() % 15 == 0:
				level.control.jump_power = 1.0
			level.control.run = -0.6 if s.global_position.y < at.y + 80.0 else 0.0
			await tick()
			up += 1.0 / 60.0
		level.control.run = 0.0
	await walk(at.x, 30.0, "to the side hatch")
	var time := 0.0
	while time < 12.0 and not h.done and not dead:
		var a: HeroBody = level.v6.actor()
		var dx := at.x - a.global_position.x
		level.control.run = signf(dx) * (0.35 if absf(dx) > 24.0 else 0.0)
		if a.swimming and at.y - 40.0 > a.global_position.y + 20.0 and Engine.get_process_frames() % 10 == 0:
			level.control.drop = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(h.done and Pieces.has("W3"), "the side hatch is opened with P2: W3")
