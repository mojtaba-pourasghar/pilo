extends "res://tests/v6_bot.gd"
## TASK_50: a robot that plays L7-A «سه نقش مخفی» with the inputs a finger gives (walk, jump, hold to climb, swim, the hammer,
## ⇄, ✦): no teleporting. Only the REQUIRED purchase (the lantern and bell) and the two elder cubs of the story are owned.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l7a_bot.gd -- [--seed=N] [--order=wue|uew|ewu]
##   [--way=hero|verdlin|fenwyl] [--nodeed] [--nop6] [--now7] [--minoil]
## --order: the wings (w rhythm garden, u arbor, e spring). --way: the three ways to read the ceiling painting.
## --minoil: the lantern is drained to nothing as the waves begin and no brazier is built: only the old ember and the bell.

const HY := 2000.0
const GY := 2900.0


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	Economy.add_coins(1000)
	Inventory.buy_tool("lantern_bell")
	Inventory.awaken("pilo_elder")
	Inventory.awaken("verdlin_elder")
	if not args.has("nop6"):
		Pieces.grant("P6")
	await play()
	await unload()


func way() -> String:
	return String(args.get("way", "hero"))


func play() -> void:
	var order := String(args.get("order", "wue"))
	print("=== L7-A (seed %s, order %s, way %s, P6 %s, W7 %s, deed %s, minoil %s)" % [OS.get_environment("KEY_SEED"), order, way(), Pieces.has("P6"), not args.has("now7"), not args.has("nodeed"), args.has("minoil")])
	await start("ch01_l7_a")
	var coins0 := Economy.coins()
	await secs(0.5)
	await garden()
	await hall()
	for c in order:
		match c:
			"w": await west()
			"u": await up()
			"e": await east()
	await sockets()
	await waves()
	await lit_garden()
	var night: Node2D = prop("v6_night")
	ok(level._finished, "L7-A played to the end in %.0f s: P7 %s, W7 %s, deed %s, hearts lost %d, dark hits %d, echo hits %d, coins +%d, lowest oil %.2f" % [
		t, Pieces.has("P7"), Pieces.has("W7"), Deeds.has("memory_bell"), level.lives_lost, night.dark_hits, prop("v6_waves").hits, Economy.coins() - coins0, night.min_oil])
	ok(level.defeats == 0, "no defeat (%d)" % level.defeats)
	ok(Pieces.has("P7"), "the song-stone piece P7 was found")
	ok(Pieces.has("W7") == (not args.has("nop6") and not args.has("now7")), "W7 is %s" % ("lit" if Pieces.has("W7") else "left unlit"))
	ok(Deeds.has("memory_bell") != args.has("nodeed"), "the deed (the memory bell) is %s" % ("left" if args.has("nodeed") else "done"))
	ok(Inventory.aux() == "" and not Inventory.owns_helper("zago"), "no optional purchase was used")
	print("  hits by: ", level.hits_by)


## several jobs can set one flag (the three ways to read, the two ways through the gate): the one of whoever acts now
func task(flag: String) -> Node2D:
	var who := String(level.v6.actor_id())
	var mine: Node2D = prop("v6_task", func(d): return String(d.flag) == flag and String(d.get("who", "hero")) == who)
	return mine if mine != null else super(flag)


# ------------------------------------------------------------------------------------------------ S1
func garden() -> void:
	await job("lantern_on")
	await walk(2040.0, 30.0, "the first flask of oil")
	if args.has("nop6"):
		await knock("garden_open", 2260.0, 2300.0)
	else:
		await job("garden_open")
	await up_vine(2640.0, HY, 1.0)


# ------------------------------------------------------------------------------------------------ S2
func hall() -> void:
	await walk(2780.0, 40.0, "into the memory room")
	await secs(1.0)
	match way():
		"verdlin":
			await call_flag("order_read", "v")
			await until(func(): return level.v6.has("order_read"), 8.0, "Verdlin's light flower shows the painting")
			await as_companion("pilo_elder")
		"fenwyl":
			await helper_job("f1", "order_read")
		_:
			await job("order_read")
	if not args.has("now7") and not args.has("nop6"):
		await job("w7_lit")


func east() -> void:
	if dead:
		return
	await as_companion("pilo_elder", 1)
	await knock("spring_calm", 3560.0, 3620.0)
	await walk(3760.0, 40.0, "down to the spring")
	await secs(0.6)
	await swim_to(Vector2(3960, 2150), 8.0)
	await swim_to(Vector2(4200, 2130), 10.0)
	var n := task("has_small")
	await swim_to(Vector2(4390, 2300), 10.0)
	await until(func():
		var a: HeroBody = level.v6.actor()
		level.control.run = clampf((4390.0 - a.global_position.x) / 80.0, -0.4, 0.4) if absf(4390.0 - a.global_position.x) > 30.0 else 0.0
		if a.swimming and a.global_position.y < 2270.0 and Engine.get_process_frames() % 14 == 0:
			level.control.drop = true
		return (level.v6.party as PartyCall).can_switch() and a.breath < HeroBody.BREATH_MAX, 14.0, "under water beside the crack Pilo can be called")
	var p: PartyCall = level.v6.party
	var air: float = level.hero.breath
	level.v6.get_meta("hud").press_switch()
	await until(func(): return p.phase == "work", 4.0, "Pilo came in under water")
	await secs(0.2)
	level.control.fire = true
	await until(func(): return n.done, 6.0, "done: has_small (Pilo through the crack under water)")
	check(level.hero.breath >= air - 0.05, "the grandfather's breath did not run while he waited (%.1f -> %.1f)" % [air, level.hero.breath])
	level.v6.get_meta("hud").press_switch()
	await climb_out()
	await take_piece(3700.0, 5300.0)
	await walk(4900.0, 30.0, "to the spring's rope")
	await walk(3150.0, 40.0, "the rope back to the hall")


## out of the spring onto the east bank: up to the surface, then a jump from the water
func climb_out() -> void:
	if dead:
		return
	var time := 0.0
	while time < 12.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and not a.swimming and a.global_position.y < HY + 30.0 and a.global_position.x > 4480.0:
			break
		level.control.run = 1.0
		if a.swimming and Engine.get_process_frames() % 20 == 0:
			level.control.jump_power = 1.0
			level.control.jump_dir = 1.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < HY + 40.0, "out of the spring")


func west() -> void:
	if dead:
		return
	await walk(1420.0, 30.0, "to the rhythm garden")
	await cross_beats()
	await walk(620.0, 30.0, "the flask by the drum stone")
	await take_piece(100.0, 1000.0)
	await knock("has_strike", 440.0, 360.0)
	await walk(240.0, 30.0, "to the rope")
	await walk(1700.0, 50.0, "the rope back to the hall")


## over the platforms that are there only in light, on their beat; a fall only drops him into the hollow (the vine brings him back)
func cross_beats() -> void:
	if dead:
		return
	var steps := [[1405.0, 1270.0], [1215.0, 1060.0], [995.0, 840.0], [770.0, 640.0]]
	var beats: Array = get_nodes_in_group("v6_beat")
	for attempt in 6:
		var fell := false
		for i in steps.size():
			var from: float = steps[i][0]
			var to: float = steps[i][1]
			await walk(from, 10.0, "the edge %.0f" % from)
			if i < 3:
				var b: Node2D = null
				for q in beats:
					if absf(float(q.d.x0) - (to - 70.0)) < 50.0:
						b = q
				await until(func():
					var n: Vector2 = b.now()
					level.control.run = 0.0
					return b.out_at(n.x) and b.out_at(n.x + 1.0) and n.y < 0.4, 12.0, "", true)
			await hop(from, -1.0, to)
			var a: HeroBody = level.v6.actor()
			if a.global_position.y > HY + 100.0:
				fell = true
				await up_vine(1372.0, HY, 1.0)
				break
		if not fell:
			break
	check(level.v6.actor().global_position.x < 700.0 and level.v6.actor().global_position.y < HY + 40.0, "over the rhythm garden")


func up() -> void:
	if dead:
		return
	await walk(2100.0, 20.0, "to the vine up")
	await up_vine(2100.0, 1200.0, 1.0)
	var m := soil("arbor")
	await walk(2800.0, 20.0, "the wet mound on the arbor")
	await plant(m, "the arbor's mushroom", false)
	await wait_still(func(): return m.state == "grown", 20.0, "the mushroom platform grows")
	await leap(2660.0, 1.0, 2830.0, 1030.0, 0.8)
	await leap(2880.0, 1.0, 3060.0, 860.0, 0.9)
	await take_piece(3000.0, 3700.0)
	await as_companion("verdlin_elder")
	await job("has_grow")
	await as_companion("pilo_elder")
	await walk(3610.0, 30.0, "to the arbor's rope")
	await walk(2900.0, 50.0, "the rope down to the hall")


# ------------------------------------------------------------------------------------------------ the sockets, the waves
func sockets() -> void:
	if dead:
		return
	var em: Node2D = prop("v6_emblems")
	for role in em.order:
		match String(role):
			"strike":
				await walk(2330.0, 14.0, "the hammer's socket")
				await knock("placed_%d" % (em.placed.size() + 1), 2320.0, 2250.0)
			"grow":
				await as_companion("verdlin_elder")
				await call_ask("v3")
				await until(func(): return em.placed.has("grow"), 6.0, "the GROW role stands")
			"small":
				await as_companion("pilo_elder", 1)
				await call_ask("p2")
				await until(func(): return em.placed.has("small"), 6.0, "the SMALL role stands")
	check(level.v6.has("roles_placed") and em.wrong == 0, "the three roles stand in the ceiling's order %s" % str(em.order))


func waves() -> void:
	if dead:
		return
	var w: Node2D = prop("v6_waves")
	var night: Node2D = prop("v6_night")
	if not args.has("minoil"):
		await helper_job("t1", "brazier_t")
		await helper_job("f1", "brazier_f")
	await walk(2800.0, 30.0, "to the old ember")
	if args.has("minoil"):
		night.oil = 0.0
	var time := 0.0
	while time < 220.0 and not level.v6.has("waves_done") and not dead:
		var a: HeroBody = level.v6.actor()
		level.control.run = clampf((2800.0 - a.global_position.x) / 80.0, -1.0, 1.0) if absf(2800.0 - a.global_position.x) > 30.0 else 0.0
		if a.is_on_floor():
			for e in w.echoes:                       # the bell when one comes close
				if float(e.gone) <= 0.0 and (e.pos as Vector2).distance_to(a.global_position + Vector2(0, -90)) < 260.0 and w.bell_cool <= 0.0:
					level.control.fire = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.has("waves_done"), "the three waves passed (%.0f s, %d echoes freed, %d rings, oil now %.2f)" % [time, w.freed, w.rings, night.oil])


func lit_garden() -> void:
	if dead:
		return
	await walk(1660.0, 30.0, "to the rope down to the lit garden")
	await walk(2920.0, 60.0, "down to the lit garden")
	await walk(3050.0, 40.0, "the memory")
	ok(not level.hero.swimming, "the lit garden is dry (the spring above does not reach down here)")
	await until(func(): return level.v6.has("memory_seen"), 14.0, "the memory of the first heart")
	if not args.has("nodeed"):
		await knock("deed_bell", 3210.0, 3260.0)
	await finish_line(3620.0)


# ------------------------------------------------------------------------------------------------ helpers of this level
## the grandfather's blows at a thing: stand at x, face it, strike until the flag is set
func knock(flag: String, x: float, at: float) -> void:
	if dead:
		return
	await walk(x, 14.0, "beside " + flag)
	var time := 0.0
	var side := signf(at - x)
	while not level.v6.has(flag) and time < 14.0:
		var a: HeroBody = level.v6.actor()
		if a.facing != side and a.is_on_floor():
			level.control.run = side * 0.25
		else:
			level.control.run = 0.0
			if Engine.get_process_frames() % 30 == 0:
				level.control.fire = true
		if absf(a.global_position.x - x) > 60.0:
			await walk(x, 14.0, "back to " + flag)
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.has(flag), "knocked: " + flag)


func take_piece(x0: float, x1: float) -> void:
	if dead or Pieces.has("P7"):
		return
	var p: Node2D = prop("v6_piece")
	if p.global_position.x < x0 or p.global_position.x > x1:
		return
	await walk(p.global_position.x, 20.0, "the song-stone piece")
	await until(func(): return Pieces.has("P7"), 3.0, "P7 taken")


## a short running jump from where he stands
func hop(from_x: float, dir: float, to_x: float) -> void:
	var time := 0.0
	var jumped := false
	while time < 2.5:
		var a: HeroBody = level.v6.actor()
		if jumped and a.is_on_floor() and time > 0.3:
			break
		if not jumped and a.is_on_floor():
			level.control.jump_power = 0.55
			level.control.jump_dir = dir
			level.control.run = dir
			jumped = true
		elif jumped:
			level.control.run = clampf((to_x - a.global_position.x) / 70.0, -1.0, 1.0)
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0


func swim_to(at: Vector2, limit: float) -> void:
	if dead:
		return
	var time := 0.0
	while time < limit:
		var a: HeroBody = level.v6.actor()
		if a.global_position.distance_to(at) < 70.0:
			break
		level.control.run = clampf((at.x - a.global_position.x) / 100.0, -1.0, 1.0)
		if a.swimming:
			if at.y > a.global_position.y + 30.0 and Engine.get_process_frames() % 14 == 0:
				level.control.drop = true
			elif at.y < a.global_position.y - 30.0 and Engine.get_process_frames() % 14 == 0:
				level.control.jump_power = 0.6
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.actor().global_position.distance_to(at) < 120.0, "swam to %.0f,%.0f (at %.0f,%.0f, air %.1f)" % [at.x, at.y, level.v6.actor().global_position.x, level.v6.actor().global_position.y, level.v6.actor().breath])


func soil(id: String) -> Node2D:
	for n in get_nodes_in_group("v6_soil"):
		if String(n.d.id) == id:
			return n
	return null


func plant(m: Node2D, what: String, need_walk := true) -> void:
	if dead or m.state != "bare":
		return
	if need_walk:
		await walk(m.global_position.x, 14.0, what)
	await until(func(): return m.state != "bare", 6.0, "planted: " + what)


func wait_still(cond: Callable, limit: float, what: String) -> void:
	await until(func():
		level.control.run = 0.0
		return cond.call(), limit, what)


func as_companion(kind: String, form := 1) -> void:
	if level.v6.party is PartyCall:                   # step 130: nobody walks with him
		return
	if dead:
		return
	var c: Companion = level.companion
	for i in 4:
		if String(c.kind_id) == kind and (kind != "pilo_elder" or c.current_form() == form):
			break
		level.v6.get_meta("hud").press_form()
		await secs(0.35)
	check(String(c.kind_id) == kind, "✦: %s walks with him" % kind)


func up_vine(x: float, top: float, side: float) -> void:
	if dead:
		return
	await walk(x, 20.0, "to the vine at %.0f" % x)
	var time := 0.0
	while time < 14.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and a.global_position.y < top + 40.0 and not a.climbing and time > 0.4:
			break
		level.control.holding = true
		level.control.run = side * 0.6 if a.global_position.y < top + 60.0 else 0.0
		if OS.get_environment("VDBG") != "" and Engine.get_process_frames() % 30 == 0:
			print("    v %.0f,%.0f climb=%s floor=%s" % [a.global_position.x, a.global_position.y, a.climbing, a.is_on_floor()])
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < top + 60.0, "up by the vine at %.0f" % x)


func leap(from_x: float, dir: float, to_x: float, to_y: float, power := 1.0) -> void:
	if dead:
		return
	await walk(from_x, 14.0, "the edge at %.0f" % from_x)
	var time := 0.0
	var jumped := false
	while time < 3.0:
		var a: HeroBody = level.v6.actor()
		if jumped and a.is_on_floor() and time > 0.3:
			break
		level.control.run = dir
		if not jumped and a.is_on_floor():
			level.control.jump_power = power
			level.control.jump_dir = dir
			jumped = true
		elif jumped:
			level.control.run = clampf((to_x - a.global_position.x) / 90.0, -1.0, 1.0)
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var e: HeroBody = level.v6.actor()
	check(e.is_on_floor() and absf(e.global_position.x - to_x) < 100.0 and e.global_position.y < to_y + 30.0, "over to %.0f,%.0f (at %.0f,%.0f)" % [to_x, to_y, e.global_position.x, e.global_position.y])
