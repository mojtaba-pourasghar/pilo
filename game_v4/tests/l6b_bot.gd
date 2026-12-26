extends "res://tests/l6a_bot.gd"
## TASK_49 part B: a robot that plays L6-B «قارچ‌های بزرگ» with the inputs a finger gives (walk, jump, hold to climb, the bow,
## ⇄, ✦, the arena's stick and buttons): no teleporting. NOTHING optional is owned: no shop item, no optional helper, no aux.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l6b_bot.gd -- [--seed=N] [--nodeed] [--now6]
##   [--way=hero|companion|helper] [--arena=quorin|dravo] [--noswap] [--with=verdlin|pilo]
## --now6: without W6 the third spring is a shadow: the trace window, then the floor way and the vine. --way: the cap door.
## --with: the companion who walks into the arena; --noswap: the other one is not called between the phases.


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("FOX_STAGE", "2")
	Pieces.grant("Q5")
	if not args.has("now6") and not args.has("chain"):      # (--chain: the work and the deed come from part A's save)
		Pieces.grant("W6")
	if args.has("chain"):
		pass
	elif args.has("nodeed"):
		DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	else:
		Deeds.set_done("mushroom_water")
	await play_l6b()
	await unload()


func arena_who() -> String:
	return String(args.get("arena", "dravo"))


func play_l6b() -> void:
	print("=== L6-B (seed %s, W6 %s, deed %s, way %s, arena %s, with %s, swap %s)" % [OS.get_environment("KEY_SEED"), Pieces.has("W6"), Deeds.has("mushroom_water"), way(), arena_who(), args.get("with", "verdlin"), not args.has("noswap")])
	await start("ch01_l6_b")
	check(String(level.data.get("_note", "")).contains("WITHOUT") == args.has("nodeed"), "the right file is loaded (%s)" % ("nodeed" if args.has("nodeed") else "with the deed"))
	var coins0 := Economy.coins()
	await secs(0.5)
	await valley()
	await springs()
	await under_caps()
	await crowns_b()
	await cap_door()
	await king()
	await note()
	ok(level._finished, "L6-B played to the end in %.0f s: deed %s, W6 %s, way %s, arena %s, clockets %d, hearts lost %d, coins +%d" % [t, Deeds.has("mushroom_water"), Pieces.has("W6"), way(), arena_who(), level.clockets, level.lives_lost, Economy.coins() - coins0])
	print("  hits by: ", level.hits_by)
	ok(Pieces.has("Q6"), "Q6 (the first note) was taken")
	ok(Inventory.aux() == "" and not Inventory.owns_helper("tasho"), "no optional purchase was used")


func valley() -> void:
	if dead:
		return
	var egg := task("verdlin_out")
	await walk(460.0, 30.0, "to the egg")
	await until(func(): return egg.done, 6.0, "done: verdlin_out")
	await secs(0.4)
	check(Inventory.has_companion("verdlin"), "Verdlin hatched, free")
	await as_companion("verdlin")
	await walk(900.0, 20.0, "to the wet soil")
	await until(func(): return level.v6.has("g1_grown"), 25.0, "Verdlin's mushroom stands (the gate opens)")
	await walk(1440.0, 30.0, "over the root wall")


## steer in the air from cap to cap; each cap throws him again by itself
func springs() -> void:
	if dead:
		return
	var w6 := Pieces.has("W6")
	var caps: Array = []
	for n in get_nodes_in_group("v6_fling"):
		if n.global_position.x > 1500.0 and n.global_position.x < 3000.0:
			caps.append(n)
	caps.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	check(caps.size() == 4 and (caps[2].body != null) == w6, "four places, the third cap %s" % ("stands" if w6 else "is a shadow"))
	if not w6:
		# the trace: standing on the second cap it throws him at the shadow: the window; closed, he takes the floor way
		await walk(2100.0, 40.0, "along the floor")
		await walk(2420.0, 30.0, "under the shadow")
		await spring_shadow(caps[1])
		await walk(2930.0, 40.0, "the floor way")
		await up_vine(3020.0, 1660.0, 1.0)
		check(absf(level.v6.actor().global_position.y - 1660.0) < 30.0, "up the vine onto the last bough")
	else:
		await walk(1500.0, 20.0, "before the first cap")
		level.control.jump_power = 0.8
		level.control.jump_dir = 1.0
		var goal := 0
		var time := 0.0
		var seen: Array = [0, 0, 0, 0]
		while time < 20.0 and not dead:
			var a: HeroBody = level.v6.actor()
			if goal < 4 and caps[goal].bounces > seen[goal]:
				seen[goal] = caps[goal].bounces
				goal += 1
			var tx: float = 3110.0 if goal >= 4 else caps[goal].global_position.x
			level.control.run = clampf((tx - a.global_position.x) / 90.0, -1.0, 1.0)
			if goal >= 4 and a.is_on_floor() and a.global_position.y < 1700.0:
				break
			if OS.get_environment("HOPDBG") != "" and int(time * 60) % 10 == 0:
				print("    %.2f %.0f,%.0f goal %d v=%.0f,%.0f" % [time, a.global_position.x, a.global_position.y, goal, a.velocity.x, a.velocity.y])
			await tick()
			time += 1.0 / 60.0
		level.control.run = 0.0
		var e: HeroBody = level.v6.actor()
		check(e.is_on_floor() and absf(e.global_position.y - 1660.0) < 30.0, "over the spring chain (%d, %d, %d, %d bounces), at %.0f,%.0f" % [caps[0].bounces, caps[1].bounces, caps[2].bounces, caps[3].bounces, e.global_position.x, e.global_position.y])
	await walk(3140.0, 20.0, "the end of the bough")
	check(level.v6.has("at_s3"), "at S3 (a checkpoint)")


## jump onto the second cap and let it throw him toward the shadow: the "trace of time" window opens in the air
func spring_shadow(cap: Node2D) -> void:
	await walk(cap.global_position.x - 130.0, 20.0, "beside the second cap")
	level.control.jump_power = 0.8
	level.control.jump_dir = 1.0
	var time := 0.0
	while time < 8.0 and get_nodes_in_group("trace_window").is_empty() and not dead:
		var a: HeroBody = level.v6.actor()
		var tx: float = cap.global_position.x if cap.bounces == 0 else 2420.0
		level.control.run = clampf((tx - a.global_position.x) / 90.0, -1.0, 1.0)
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var list := get_nodes_in_group("trace_window")
	check(list.size() == 1, "without W6 the shadow cap offers the way back to L6-A (the trace window)")
	if list.size() == 1:
		list[0].call("close")
	await secs(1.0)


func under_caps() -> void:
	if dead:
		return
	await walk(3300.0 - 70.0, 30.0, "down under the caps")
	await as_companion("pilo", 1)
	var lamp := task("s3_lit")
	await walk(3240.0, 20.0, "to the dark")
	await until(func(): return lamp.done, 10.0, "done: s3_lit")
	await walk(3700.0, 40.0, "through the dark")
	await as_companion("verdlin")
	var br := task("root_bridge")
	await walk(3790.0, 20.0, "to the dark pit")
	await until(func(): return br.done, 10.0, "done: root_bridge")
	await secs(0.8)
	await walk(4520.0, 30.0, "over the root bridge")
	await walk(4660.0, 20.0, "to the vine up to the crowns")
	await up_vine(4670.0, 1000.0, 1.0)


func crowns_b() -> void:
	if dead:
		return
	var key: Node2D = null
	for n in get_nodes_in_group("v6_item"):
		if String(n.d.id) == "cap_key":
			key = n
	var at: float = key.global_position.x
	print("  · the key is in the crown at %.0f" % at)
	# three crowns, a crumbling cap between each two: a pair of jumps takes him on to the next crown
	var pairs := [[[4890.0, 5160.0], [5220.0, 5480.0]], [[5690.0, 5960.0], [6020.0, 6280.0]]]
	var ends := [4900.0, 5700.0]                      # the far edge of the first and the second crown
	var k := 0
	while k < 2 and at > ends[k]:
		for h in pairs[k]:
			await leap(float(h[0]), 1.0, float(h[1]), 1000.0, 0.75)
		k += 1
	await walk(at, 30.0, "to the key")
	await until(func(): return key.taken, 3.0, "the mushroom key taken")
	while k < 2 and not dead:
		for h in pairs[k]:
			await leap(float(h[0]), 1.0, float(h[1]), 1000.0, 0.75)
		k += 1
	await as_companion("pilo", 1)
	var lock := task("key_ok")
	await walk(6460.0, 20.0, "to the stem's hole")
	await until(func(): return lock.done, 10.0, "done: key_ok (Pilo small)")
	await walk(6270.0, 12.0, "to the vine down")
	var time := 0.0
	while time < 9.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.global_position.y > 1970.0 and a.is_on_floor():
			break
		level.control.holding = true
		level.control.run = 0.0
		level.control.drop = Engine.get_process_frames() % 10 == 0
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	check(level.v6.actor().global_position.y > 1950.0, "down to the valley floor")


## loose one arrow at it (the bow has to be free: ask again until it goes)
func shoot(at: Vector2) -> void:
	var had: float = level.hero.ammo
	var time := 0.0
	while level.hero.ammo >= had and time < 1.2 and not dead:
		level.control.strike_at = at
		await secs(0.1)
		time += 0.1


func cap_door() -> void:
	if dead:
		return
	var door: Node2D = prop("v6_capdoor")
	if way() == "companion":
		await as_companion("verdlin")
		var two := task("two_held")
		await walk(6720.0, 20.0, "to the caps")
		await until(func(): return two.done, 8.0, "done: two_held")
		await walk(6780.0, 20.0, "before the door")
		var tries := 0
		while not door.done and tries < 3 and not dead:
			await shoot(door.cap_at(2))
			await secs(0.5)
			tries += 1
	elif way() == "helper":
		await helper_job("d1", "lever3")
	else:
		var spring: Node2D = null
		for n in get_nodes_in_group("v6_fling"):
			if n.global_position.x > 6000.0:
				spring = n
		await walk(6720.0, 20.0, "beside the door's spring")
		var tries := 0
		while not door.done and tries < 3 and not dead:
			level.control.jump_power = 0.6
			level.control.jump_dir = 1.0
			var b0: int = spring.bounces
			var time := 0.0
			while time < 4.0 and not dead:
				var a: HeroBody = level.v6.actor()
				level.control.run = clampf((spring.global_position.x - a.global_position.x) / 60.0, -1.0, 1.0)
				if spring.bounces > b0 and a.global_position.y < 1640.0:
					break
				await tick()
				time += 1.0 / 60.0
			level.control.run = 0.0
			await shoot(door.cap_at(2))
			await shoot(door.cap_at(1))
			await shoot(door.cap_at(0))
			await secs(0.8)
			print("  · try %d: hits %d low %d ammo %d open %s at %.0f,%.0f" % [tries, door.hits, door.low_hits, int(level.hero.ammo), str(door.open_t), level.v6.actor().global_position.x, level.v6.actor().global_position.y])
			tries += 1
	await until(func(): return door.done, 4.0, "the cap door is open")
	check(door.way == way(), "opened by the %s way (%s, hits %d, low %d)" % [way(), door.way, door.hits, door.low_hits])


func king() -> void:
	if dead:
		return
	await as_companion(String(args.get("with", "verdlin")), 1)
	var gate: Node2D = prop("v6_arena_gate")
	await walk((gate.rigs[arena_who()] as Node2D).global_position.x, 30.0, "the helper gate")
	await until(func(): return gate.chosen == arena_who(), 4.0, "%s is picked for the arena" % arena_who())
	await guardian()


func arena_drive(a: Arena, mode: String) -> void:
	if a.swap_t > 0.0 and not args.has("noswap"):
		a.do_swap()
		print("  · the other companion comes in: ", a.d.companion)
	super(a, mode)


func note() -> void:
	if dead:
		return
	await walk(8600.0, 30.0, "to the first note")
	await until(func(): return Pieces.has("Q6"), 3.0, "Q6 taken")
	await finish_line(9100.0)
