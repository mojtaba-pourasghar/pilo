extends "res://tests/v6_bot.gd"
## TASK_49: a robot that plays L6-A «بذر و قارچ» with the inputs a finger gives (walk, jump, hold to climb, the hammer, ⇄, ✦,
## the arena's stick and buttons): no teleporting. Only the REQUIRED purchases (the seed pouch, waking elder Verdlin) and the
## elder cub are owned: no optional purchase, no aux, no optional helper.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l6a_bot.gd -- [--seed=N] [--nodeed] [--nop5] [--now6]
##   [--way=hero|companion|helper] [--arena=tamrel|fenwyl] [--nopouch] [--noverdlin]
## --nop5: no mushroom seed from L5-A: the part still ends, W6 cannot be planted. --way: the three ways over the bridge.


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	Economy.add_coins(1000)
	if not args.has("nopouch"):
		Inventory.buy_tool("seed_pouch")
	Inventory.awaken("pilo_elder")
	if not args.has("noverdlin"):
		Inventory.awaken("verdlin_elder")
	if not args.has("nop5"):
		Pieces.grant("P5")
	await play_l6a()
	await unload()


func way() -> String:
	return String(args.get("way", "hero"))


func play_l6a() -> void:
	print("=== L6-A (seed %s, P5 %s, W6 %s, deed %s, way %s, arena %s)" % [OS.get_environment("KEY_SEED"), Pieces.has("P5"), not args.has("now6"), not args.has("nodeed"), way(), args.get("arena", "tamrel")])
	await start("ch01_l6_a")
	var coins0 := Economy.coins()
	await secs(0.5)
	await walk(330.0, 30.0, "to the seed pouch")
	if args.has("nopouch"):
		var kit := task("pouch_out")
		await until(func(): return kit.why == "tool", 3.0, "role gate: without the seed pouch the job says what it needs (why=tool)")
		var tt := 0.0
		while tt < 3.0:
			level.control.run = 1.0
			await tick()
			tt += 1.0 / 60.0
		level.control.run = 0.0
		check(level.v6.actor().global_position.x < 600.0, "the gate before the valley stays shut without the seed pouch")
		ok(not level.v6.has("s1_grown"), "L6-A without the seed pouch stops at the role gate")
		return
	await until(func(): return task("pouch_out").done, 4.0, "done: pouch_out")
	await first_cap()
	await bridge()
	await cave()
	await crowns()
	await arena_gate()
	await guardian()
	check(Inventory.material("silver") >= 1, "the meadow's guardian gave silver")
	await walk(7700.0, 40.0, "into the calm valley")
	if not args.has("nodeed"):
		await deed()
	await finish_line(8650.0)
	ok(level._finished, "L6-A played to the end in %.0f s: deed %s, W6 %s, P5 %s, P6 %s, hearts lost %d, coins +%d, way %s, arena %s" % [t, Deeds.has("mushroom_water"), Pieces.has("W6"), Pieces.has("P5"), Pieces.has("P6"), level.lives_lost, Economy.coins() - coins0, way(), String(args.get("arena", "tamrel"))])
	print("  hits by: ", level.hits_by)
	ok(Pieces.has("P6"), "P6 (the stone rubbing) taken in the cave")
	ok(Pieces.has("W6") == (not args.has("nop5") and not args.has("now6")), "W6 is %s" % ("planted" if Pieces.has("W6") else "left undone"))
	ok(Deeds.has("mushroom_water") != args.has("nodeed"), "the deed (watering) is %s" % ("left" if args.has("nodeed") else "done"))
	ok(Inventory.aux() == "" and not Inventory.owns_helper("zago"), "no optional purchase was used")


## ------------------------------------------------------------------------------------------------ helpers of this level
func soil(id: String) -> Node2D:
	for n in get_nodes_in_group("v6_soil"):
		if String(n.d.id) == id:
			return n
	return null


## the sporks are no Enemy nodes: the hammer for one that comes close
func _strike(a: HeroBody, dir: float) -> void:
	super(a, dir)
	if a.swimming or Engine.get_process_frames() % 8 != 0:
		return
	for n in get_nodes_in_group("v6_spork"):
		var d: Vector2 = (n as Node2D).global_position - a.global_position
		if d.x * dir > -40.0 and d.x * dir < 200.0 and absf(d.y) < 130.0:
			level.control.fire = true


## stand still beside a mound until the seed is in
func plant(m: Node2D, what: String, need_walk := true) -> void:
	if dead:
		return
	if m.state != "bare":
		return
	if need_walk:
		await walk(m.global_position.x, 14.0, what)
	var time := 0.0
	while m.state == "bare" and time < 6.0 and not dead:
		var h: HeroBody = level.v6.actor()
		if absf(m.global_position.x - h.global_position.x) > 40.0:      # (a spork pushed him off it)
			await walk(m.global_position.x, 14.0, what)
		_strike(h, h.facing)
		level.control.run = 0.0
		await tick()
		time += 1.0 / 60.0
	check(m.state != "bare", "planted: " + what)


func wait_still(cond: Callable, limit: float, what: String) -> void:
	await until(func():
		level.control.run = 0.0
		return cond.call(), limit, what)


## walk as a companion: ✦ until it is the one with him
func as_companion(kind: String, form := 1) -> void:
	if level.v6.party is PartyCall:                   # step 130: nobody walks with him
		return
	var c: Companion = level.companion
	for i in 4:
		if String(c.kind_id) == kind and (kind != "pilo_elder" or c.current_form() == form):
			break
		level.v6.get_meta("hud").press_form()
		await secs(0.35)
	check(String(c.kind_id) == kind, "✦: %s walks with him" % kind)


## up the vine at x out of a dip
func up_vine(x: float, top: float, side: float) -> void:
	if dead:
		return
	await walk(x, 20.0, "to the vine out of the dip")
	var time := 0.0
	while time < 9.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and a.global_position.y < level.floor_below(x + side * 90.0, top - 200.0) + 10.0 and not a.climbing:
			break
		level.control.holding = true
		level.control.run = side * 0.6 if a.global_position.y < top + 40.0 else 0.0
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < top + 60.0, "out of the dip by the vine at %.0f" % x)


## a running jump from the edge
func leap(from_x: float, dir: float, to_x: float, to_y: float, power := 1.0) -> void:
	if dead:
		return
	var time := 0.0
	var jumped := false
	while time < 3.0:
		var a: HeroBody = level.v6.actor()
		if jumped and a.is_on_floor() and time > 0.3:
			break
		level.control.run = dir
		if not jumped and a.is_on_floor() and (a.global_position.x - from_x) * dir >= 0.0:
			level.control.jump_power = power
			level.control.jump_dir = dir
			jumped = true
		elif jumped:
			var dx := to_x - a.global_position.x
			level.control.run = clampf(dx / 90.0, -1.0, 1.0)
		if OS.get_environment("HOPDBG") != "" and int(time * 60) % 6 == 0:
			var h: HeroBody = level.v6.actor()
			print("    %.2f %.0f,%.0f floor=%s state=%s v=%.0f,%.0f mud=%.1f" % [time, h.global_position.x, h.global_position.y, h.is_on_floor(), h.state, h.velocity.x, h.velocity.y, h.mud])
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var e: HeroBody = level.v6.actor()
	# (the painted ground rolls a little: the far side counts on its real floor; a cap is at exactly to_y)
	check(e.is_on_floor() and absf(e.global_position.x - to_x) < 80.0 and e.global_position.y < to_y + 30.0, "over to %.0f,%.0f (at %.0f,%.0f)" % [to_x, to_y, e.global_position.x, e.global_position.y])


## ------------------------------------------------------------------------------------------------ S1
func first_cap() -> void:
	if dead:
		return
	# down into the dip, plant, back up, over the cap
	await walk(760.0, 30.0, "down into the dip")
	var m := soil("s1")
	await plant(m, "the first mound (wet)")
	await up_vine(700.0, 1000.0, -1.0)
	await wait_still(func(): return m.state == "grown", 20.0, "the first platform grows")
	await leap(645.0, 1.0, 910.0, 1000.0, 0.9)
	await leap(1020.0, 1.0, 1280.0, 1000.0, 0.9)
	check(level.v6.has("s1_grown"), "the first platform stood and he crossed it")


## ------------------------------------------------------------------------------------------------ S2
func bridge() -> void:
	if dead:
		return
	var bed: Node2D = prop("v6_soil_bed")
	await walk(1300.0, 30.0, "to the garden")
	await as_companion("verdlin_elder" if way() == "companion" else "pilo_elder")
	if way() == "helper":
		await helper_job("f1", "soil_read")
		check(bed.wet_mound(0).d.good, "Fenwyl's light marks the wet mounds")
	if way() == "companion":
		await call_ask("v1")
		check(V6Mush.verdlin_here(level, bed.wet_mound(5).global_position), "Verdlin woke the wet meadow")
	# down the left vine to the meadow and plant the six wet mounds
	await walk(1760.0, 30.0, "down to the meadow")
	for c in 6:
		await plant(bed.wet_mound(c), "bridge column %d (%s)" % [c, bed.layout[c]])
	await up_vine(1650.0, 1000.0, -1.0)
	if way() == "helper":
		await wait_still(func(): return level.v6.has("bridge_up"), 20.0, "all six platforms stand")
		await helper_job("t1", "bridge_beams")
		check(bed.way == "helper", "Tamrel's beams hold the bridge for good")
	await wait_still(func(): return bed.wet_mound(5).state == "grown", 20.0, "the last platform grows")
	# over the six caps
	var from := 1590.0
	for c in 6:
		var x: float = bed.wet_mound(c).global_position.x
		await leap(from, 1.0, x, 1000.0, 0.62)
		from = x + 35.0
		if dead:
			return
	await leap(from, 1.0, 3300.0, 1000.0, 0.62)
	await secs(0.3)
	check(level.v6.has("at_far") or level.v6.has("bridge_across"), "over the mushroom bridge (%s, %d stood at once)" % [bed.way, bed.max_up])


## ------------------------------------------------------------------------------------------------ S3
func cave() -> void:
	if dead:
		return
	await walk(3420.0, 30.0, "into the cave")
	var g := soil("s3g")
	await plant(g, "the glow mound")
	await wait_still(func(): return g.state == "grown", 20.0, "the mushroom roof lights the cave")
	var piece: Node2D = prop("v6_piece")
	await walk(piece.global_position.x, 20.0, "the stone rubbing")
	await until(func(): return Pieces.has("P6"), 3.0, "P6 taken")
	await as_companion("pilo_elder", 1)
	var crack := task("crack_open")
	await job("crack_open")
	check(crack.done, "the crack is open")
	await walk(4560.0, 40.0, "through the crack's gate")


## ------------------------------------------------------------------------------------------------ S4
func crowns() -> void:
	if dead:
		return
	var a1 := soil("s4a")
	await as_companion("pilo_elder")
	await plant(a1, "the spring at the foot")
	await wait_still(func(): return a1.state == "grown", 20.0, "the spring mushroom grows")
	await spring_up(a1, 4890.0, 640.0)
	# Q155: the net (Pilo SMALL), then the roof over the vine (Verdlin)
	await as_companion("pilo_elder", 1)
	var net := task("vine_down")
	await job("vine_down")
	check(net.done, "the net is open")
	await secs(1.2)
	check(not level.v6.has("vine_roof"), "the spore cloud still shuts the vine before Verdlin's roof")
	await as_companion("verdlin_elder")
	var roof := soil("s4v")
	await call_ask("v2", 5010.0)
	await wait_still(func(): return roof.state == "grown", 20.0, "Verdlin's roof grows over the vine")
	await secs(1.0)
	await walk(5120.0, 16.0, "to the vine")
	await up_vine(5120.0, 300.0, 1.0)
	if not args.has("now6") and not args.has("nop5"):
		var rings: Node2D = prop("v6_rings")
		for i in rings.good:
			await walk(rings.ring_at(i).x, 14.0, "ring %d" % i)
			await wait_still(func(): return rings.done.has(i), 4.0, "planted on ring %d" % i)
		check(Pieces.has("W6"), "W6: three seeds in the stone's pattern")
	await walk(6020.0, 60.0, "down from the crown", 15.0)
	await secs(0.8)
	check(level.v6.has("crown_across"), "over the crown: the roots behind fall away")
	await walk(6100.0, 40.0, "to the meadow")


## hop on the spring from the side and let it throw him to the ledge at (x, y)
func spring_up(m: Node2D, x: float, y: float) -> void:
	if dead:
		return
	var top: Vector2 = m.cap_at()
	await walk(top.x - 130.0, 20.0, "beside the spring")
	var time := 0.0
	var tries := 0
	while time < 14.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and absf(a.global_position.y - y) < 24.0:
			break
		if a.is_on_floor() and a.global_position.y > top.y + 20.0:
			level.control.run = signf(top.x - a.global_position.x) * 0.5
			if absf(a.global_position.x - top.x) < 130.0 and time > float(tries):
				level.control.jump_power = 0.4
				level.control.jump_dir = signf(top.x - a.global_position.x)
				tries += 2
		elif a.global_position.y < y - 30.0 or (not a.is_on_floor() and a.velocity.y < -600.0):
			level.control.run = signf(x - a.global_position.x) * clampf(absf(x - a.global_position.x) / 80.0, 0.0, 1.0)
		else:
			level.control.run = clampf((top.x - a.global_position.x) / 80.0, -0.6, 0.6)
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var e: HeroBody = level.v6.actor()
	check(e.is_on_floor() and absf(e.global_position.y - y) < 24.0, "the spring threw him up to %.0f (at %.0f,%.0f, %d bounces)" % [y, e.global_position.x, e.global_position.y, m.bounces])


## ------------------------------------------------------------------------------------------------ S6 / S7
func arena_gate() -> void:
	if dead:
		return
	var gate: Node2D = prop("v6_arena_gate")
	var want := String(args.get("arena", "tamrel"))
	await walk((gate.rigs[want] as Node2D).global_position.x, 30.0, "the helper gate")
	await until(func(): return gate.chosen == want, 4.0, "%s is picked for the arena" % want)


func deed() -> void:
	if dead:
		return
	await as_companion("verdlin_elder")
	var n := task("deed_water")
	await job("deed_water")
	check(n.done, "the mushrooms are watered")
