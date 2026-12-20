extends "res://tests/v6_bot.gd"
## TASK_47 part A: a robot that plays L4-A «تونل ریشه‌ها» from the green tunnel to the exit grove with the inputs a finger gives
## (walk, jump, hold to climb, the hammer button, ⇄, the arena's stick and buttons): no teleporting. It reads what a player sees -
## the root platforms' pulse, the pods' shaking, the stump guard's eye, the glowing / echoing trunk - and acts on it. Only the
## REQUIRED purchase (the rhythm hammer) and the elder cub are owned: no optional helper, no aux, no wedge or rope (V7 Done 2).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l4a_bot.gd -- [--seed=N] [--nodeed] [--nop3] [--now4] [--echo]
##   [--nohammer] [--order=wdu]
## --nodeed: the fifth trunk (the optional deed) is left. --nop3: without P3 (from L3-A): A still ends, W4 cannot be carved.
## --now4: P3 owned but W4 left. --echo: the drums by the harder way (no Fenwyl: the grandfather listens to the echo).
## --nohammer: the hammer is not bought: the role gate in the hall must stop him and offer the shop. --order: the tunnels' order
## (w west, d deep, u up), e.g. --order=udw.


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	Economy.add_coins(1000)
	if not args.has("nohammer"):
		Inventory.buy_tool("rhythm_hammer")
	Inventory.awaken("pilo_elder")
	if not args.has("nop3"):
		Pieces.grant("P3")
	await play_l4a()
	await unload()


func play_l4a() -> void:
	print("=== L4-A (seed %s, P3 %s, W4 %s, deed %s, way %s)" % [OS.get_environment("KEY_SEED"), Pieces.has("P3"), not args.has("now4"), not args.has("nodeed"), "echo" if args.has("echo") else "fenwyl"])
	await start("ch01_l4_a")
	var coins0 := Economy.coins()
	await walk(900.0, 40.0, "along the green tunnel, over the rhythm roots, down into the west tunnel's mouth")
	await walk(1400.0, 30.0, "into the hall")
	check(level.v6.has("at_hall"), "in the central hall")
	await walk(1660.0, 30.0, "to the hammer")
	if args.has("nohammer"):
		var hm := task("hammer_out")
		await until(func(): return hm.why == "tool", 3.0, "role gate: without the rhythm hammer the job says what it needs (why=tool)")
		var dr := prop("v6_drums")
		await walk(dr.trunk_x(0), 20.0, "to a trunk")
		level.control.fire = true
		await secs(0.5)
		check(dr.good == 0 and not dr.armed(), "role gate: the trunks do not take a blow without the hammer")
		ok(not dead, "L4-A without the rhythm hammer stops at the role gate in the hall")
		return
	await until(func(): return task("hammer_out").done, 4.0, "done: hammer_out (the rhythm hammer is out)")
	for c in String(args.get("order", "wdu")):
		match c:
			"w": await west()
			"d": await deep()
			"u": await upper()
	await drums()
	await walk(3000.0, 40.0, "through the opened heart-root door")
	await guardian()
	if not args.has("nodeed"):
		await strike_job("deed_rhythm", 25.0)
	await finish_line(5300.0)
	ok(level._finished, "L4-A played to the end in %.0f s: deed %s, W4 %s, P3 %s, P4 %s, hearts lost %d, coins +%d, way %s, wrong blows %d" % [t, Deeds.has("root_song"), Pieces.has("W4"), Pieces.has("P3"), Pieces.has("P4"), level.lives_lost, Economy.coins() - coins0, "echo" if args.has("echo") else "fenwyl", prop("v6_drums").wrongs])
	print("  hits by: ", level.hits_by)
	if args.has("nop3") or args.has("now4"):
		ok(level._finished and not Pieces.has("W4"), "without %s A ends and W4 is left undone" % ("P3" if args.has("nop3") else "carving it"))
	else:
		ok(Pieces.has("W4"), "W4: three marks carved on the main root with P3")
	ok(Pieces.has("P4"), "P4 (the gutter piece) found in the upper tunnel")
	ok(Deeds.has("root_song") != args.has("nodeed"), "the deed (all three rhythms on the fifth trunk) is %s" % ("left" if args.has("nodeed") else "done"))


## ------------------------------------------------------------------------------------------------ S3 the west tunnel
func west() -> void:
	if dead:
		return
	await walk_hall(1320.0)
	await helper_job("t1", "s3_plank")
	await walk(830.0, 20.0, "to the edge of the pulsing roots")
	var a_root := prop("v6_beat", func(d): return int(d.x0) == 630)
	var b_root := prop("v6_beat", func(d): return int(d.x0) == 450)
	for tries in 4:
		# the near root is out for beats 0-1 of 4 and the far one for 1-2: start the run in the second half of beat 0
		await until(func(): return int(a_root.now().x) % 4 == 0 and a_root.now().y > 0.45 and a_root.now().y < 0.7, 4.0, "", true)
		await walk(250.0, 30.0, "across the pulsing roots and Tamrel's plank", 4.0)
		var a: HeroBody = level.v6.actor()
		if a.global_position.x < 300.0 and a.global_position.y < 1720.0:
			break
		print("  · fell onto the lower root: out by the step (try %d)" % (tries + 1))
		dead = false
		await climb_to(730.0, 1800.0)
		await climb_to(830.0, 1700.0)
	check(level.v6.actor().global_position.x < 300.0, "over the pulsing roots")
	await walk(-150.0, 30.0, "to the carving at the tunnel's end")
	await until(func(): return level.v6.has("rh1"), 3.0, "rhythm 1 read from the carving")
	var sec := prop("v6_secret", func(d): return int(d.x) == -40)
	if sec != null and not sec.taken:
		await walk(-40.0, 20.0, "the clocket")
	await walk(-60.0, 15.0, "to the hanging-root slide")
	await walk(1300.0, 40.0, "the slide back east (the one-way shortcut) and into the hall", 25.0)
	check(level.v6.actor().global_position.y < 1720.0 and level.v6.actor().global_position.x > 1200.0, "back in the hall by the shortcut")


## ------------------------------------------------------------------------------------------------ S4 the deep tunnel
func deep() -> void:
	if dead:
		return
	await walk_hall(2250.0)
	await walk(2370.0, 40.0, "down the hole into the deep tunnel")
	await until(func(): return level.v6.actor().global_position.y > 2300.0 and level.v6.actor().is_on_floor(), 3.0, "down in the deep tunnel")
	await walk(2050.0, 40.0, "along the worm trail in the dark")
	await job("s4_hole")
	if Pieces.has("P3") and not args.has("now4"):
		await strike_job("w4_marks", 12.0)
	await walk(1380.0, 30.0, "to the carving by the main root")
	await until(func(): return level.v6.has("rh2"), 3.0, "rhythm 2 read from the carving")
	for y in [2300.0, 2100.0, 1900.0, 1700.0]:
		await climb_to(1505.0, y)
	check(level.v6.actor().global_position.y < 1720.0, "up the root steps into the hall (the shortcut)")


## ------------------------------------------------------------------------------------------------ S5 the upper tunnel
func upper() -> void:
	if dead:
		return
	await walk_hall(2540.0)
	# hold the finger: he climbs the vine; at its top he hops off west onto the shelf
	var time := 0.0
	while time < 12.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.global_position.y < 830.0 and a.is_on_floor():
			break
		level.control.holding = true
		level.control.run = (-0.2 if a.global_position.y < 900.0 else (0.5 if a.global_position.x < 2600.0 and not a.climbing else 0.0))
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < 830.0, "up the vine chimney onto the upper shelf")
	var p4 := prop("v6_piece", func(d): return String(d.id) == "P4")
	if p4 != null and not p4.taken and p4.global_position.x > 2300.0:
		await fetch(p4, "P4 (the gutter piece)")
	await walk(2410.0, 20.0, "under the first thick branch")
	# the dash: when the guard has just turned west (its east side is safe) and no pod on the way will drop on him
	var g := prop("v6_stump")
	var pods := prop("v6_pods")
	await until(func(): return g.facing() < 0.0 and g.phase() < 0.6 and _pods_safe(pods, 2410.0, 1800.0), 30.0, "the guard looks west and the pods are still")
	await walk(1790.0, 12.0, "under the stump guard (its blind spot)", 4.0)
	check(g.catches == 0, "not seen on the way under the guard")
	await until(func(): return g.facing() > 0.0, 4.0, "the guard turned east: its west side is free")
	if p4 != null and not p4.taken:
		await fetch(p4, "P4 (the gutter piece)")
	await walk(1480.0, 30.0, "west past the guard to the carving", 4.0)
	check(g.catches == 0, "the guard never saw him")
	await until(func(): return level.v6.has("rh3"), 3.0, "rhythm 3 read from the carving")
	await walk(1340.0, 40.0, "off the shelf's end and down into the hall (the shortcut)")
	await until(func(): return level.v6.actor().global_position.y > 1600.0 and level.v6.actor().is_on_floor(), 4.0, "back in the hall")


func _pods_safe(pods: Node, from_x: float, to_x: float) -> bool:
	var list: Array = pods.d.pods
	for i in list.size():
		var x := float(list[i])
		if x > from_x or x < to_x or pods.sheltered(x):
			continue
		var reach := (from_x - x) / 540.0
		var c := fmod(pods.cycle(i) + reach, float(pods.d.get("every", 4.0)))
		if c < 0.3 or c > float(pods.d.get("every", 4.0)) - 0.25:
			return false
	return true


## ------------------------------------------------------------------------------------------------ the drums
func drums() -> void:
	if dead:
		return
	var dr := prop("v6_drums")
	await walk_hall(1980.0)
	if args.has("echo"):
		await job("drums_echo")
	else:
		await helper_job("f2", "drums_read")
	var time := 0.0
	var last := -1
	while not dr.done() and time < 120.0 and not dead:
		var j: int = dr.hint_now()
		if j < 0:
			level.control.run = 0.0
			await tick()
			time += 1.0 / 60.0
			continue
		await walk(dr.trunk_x(j), 18.0, "to the trunk that shows", 6.0)
		var good0: int = dr.good
		var wrong0: int = dr.wrongs
		level.control.fire = true
		await until(func(): return dr.good != good0 or dr.wrongs != wrong0, 1.5, "", true)
		_free_beetles()
		time += 0.5
		last = j
	check(dr.done() and level.v6.has("rhythms_ok"), "the three rhythms struck on the trunks (%d blows, %d wrong): the heart-root door opens" % [dr.good, dr.wrongs])


## ------------------------------------------------------------------------------------------------ helpers
## along the hall floor to x; it jumps the drop hole of the deep tunnel (2310..2430) instead of falling in
func walk_hall(x: float) -> void:
	if dead:
		return
	var a: HeroBody = level.v6.actor()
	var hole := [2310.0, 2430.0]
	if (a.global_position.x < hole[0] and x > hole[1]) or (a.global_position.x > hole[1] and x < hole[0]):
		var dir := signf(x - a.global_position.x)
		var edge: float = hole[0] - 60.0 if dir > 0.0 else hole[1] + 60.0
		await walk(edge, 20.0, "to the drop hole's edge")
		var time := 0.0
		level.control.jump_power = 1.0
		level.control.jump_dir = dir
		while time < 1.5:
			level.control.run = dir
			await tick()
			time += 1.0 / 60.0
			if time > 0.3 and level.v6.actor().is_on_floor():
				break
		check(level.v6.actor().global_position.y < 1720.0, "over the drop hole")
	await walk(x, 30.0, "along the hall")


## the hero's blows job: walk to it and strike until it is done
func strike_job(flag: String, limit: float) -> void:
	if dead:
		return
	var n := task(flag)
	await walk(n.global_position.x, 20.0, "job " + flag)
	var time := 0.0
	while time < limit and not n.done and not dead:
		if Engine.get_process_frames() % 20 == 0:
			level.control.fire = true
		await tick()
		time += 1.0 / 60.0
	check(n.done, "done: %s (%d blows)" % [flag, n.hits])


## a root beetle near him: the hammer frees it (as a player would)
func _free_beetles() -> void:
	var a: HeroBody = level.v6.actor()
	if _by_w4(a):
		return
	for b in get_nodes_in_group("v6_beetle"):
		if not b.freed and absf(b.global_position.x - a.global_position.x) < 160.0 and absf(b.global_position.y - a.global_position.y) < 140.0:
			level.control.fire = true


## (--now4 / --nop3) near any of the three marks on the main root: no blow
func _by_w4(a: HeroBody) -> bool:
	if not (args.has("now4") or args.has("nop3")):
		return false
	var w4 := task("w4_marks")
	if w4 == null:
		return false
	for sp in w4.d.get("spots", [[w4.global_position.x, w4.global_position.y]]):
		if absf(float(sp[0]) - a.global_position.x) < 150.0 and absf(float(sp[1]) - a.global_position.y) < 200.0:
			return true
	return false


func _strike(a: HeroBody, dir: float) -> void:
	if _by_w4(a):
		return                                       # (--now4: no blow at all by the main root, so W4 stays uncarved)
	super._strike(a, dir)
	if Engine.get_process_frames() % 12 == 0:
		_free_beetles()


## (as in l3a_bot) up to a ledge: run toward it and jump when below it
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
