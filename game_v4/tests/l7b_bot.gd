extends "res://tests/l7a_bot.gd"
## TASK_50 part B: a robot that plays L7-B «لالایی» with the inputs a finger gives (walk, jump, hold to climb, swim, the bow,
## ⇄, ✦, «بمان»): no teleporting. NOTHING optional is owned: no shop item, no optional helper, no aux.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l7b_bot.gd -- [--seed=N] [--order=wue|uew|ewu]
##   [--way=hero|companion|helper] [--nodeed] [--now7] [--nolights]
## --way: the three ways to play the lullaby. --nolights: neither Quorin nor Dravo is asked for a light.
## --chain: the save A left (tests/chain_bot_l7.sh): neither the deed nor W7 is given or taken here.


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("FOX_STAGE", "2")
	Inventory.awaken("verdlin")
	Pieces.grant("Q6")
	if args.has("chain"):
		pass
	elif not args.has("now7"):
		Pieces.grant("W7")
	if args.has("chain"):
		pass
	elif args.has("nodeed"):
		DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	else:
		Deeds.set_done("memory_bell")
	await play_b7()
	await unload()


func play_b7() -> void:
	var order := String(args.get("order", "wue"))
	print("=== L7-B (seed %s, order %s, way %s, W7 %s, deed %s, lights %s)" % [OS.get_environment("KEY_SEED"), order, way(), Pieces.has("W7"), Deeds.has("memory_bell"), not args.has("nolights")])
	await start("ch01_l7_b")
	check(String(level.data.get("_note", "")).contains("WITHOUT") == args.has("nodeed"), "the right file is loaded (%s)" % ("nodeed" if args.has("nodeed") else "with the deed"))
	var coins0 := Economy.coins()
	await secs(0.5)
	await silent_garden()
	await memory_room()
	for c in order:
		match c:
			"w": await crystal_cave()
			"u": await upper_garden()
			"e": await bell_tower()
	await song_and_waves()
	await silver()
	var night: Node2D = prop("v6_night")
	var w: Node2D = prop("v6_waves")
	var lull: Node2D = prop("v6_lullaby")
	ok(level._finished, "L7-B played to the end in %.0f s: way %s, W7 %s, deed %s, waves %d, hearts lost %d, dark hits %d, echo hits %d, wrong notes %d, coins +%d, lowest light %.2f" % [
		t, way(), Pieces.has("W7"), Deeds.has("memory_bell"), w.count(), level.lives_lost, night.dark_hits, w.hits, lull.wrong, Economy.coins() - coins0, night.min_oil])
	ok(level.defeats == 0, "no defeat (%d)" % level.defeats)
	ok(Pieces.has("Q7"), "Q7 (the horn note-writer) was taken")
	ok(w.count() == (3 if args.has("nodeed") else 2), "%d waves (%s)" % [w.count(), "three without the deed" if args.has("nodeed") else "two with it"])
	ok(Inventory.aux() == "" and not Inventory.owns_helper("tasho") and not Inventory.owns_helper("perin"), "no optional purchase was used")
	print("  hits by: ", level.hits_by)


func silent_garden() -> void:
	await job("notes_awake")
	await up_vine(2640.0, HY, 1.0)


func memory_room() -> void:
	if dead:
		return
	await walk(2780.0, 40.0, "into the memory room")
	await secs(1.0)
	if args.has("now7"):
		await job("order_read")
	else:
		await until(func(): return level.v6.has("order_read"), 12.0, "the lantern of the past shows the three notes")


func crystal_cave() -> void:
	if dead:
		return
	await as_companion("pilo", 1)
	await job("crystal_lit")
	await walk(1420.0, 30.0, "to the crystal cave")
	await cross_beats()
	await walk(620.0, 30.0, "the time spark")
	await job("crystal_deep")
	await job("note_spark")
	await walk(240.0, 30.0, "to the rope")
	await walk(1700.0, 50.0, "the rope back to the hall")


func upper_garden() -> void:
	if dead:
		return
	await walk(2100.0, 20.0, "to the vine up")
	await up_vine(2100.0, 1200.0, 1.0)
	await as_companion("verdlin")
	var m := soil("arbor")
	await walk(2800.0, 20.0, "the wet mound")
	await wait_still(func(): return m.state == "grown", 20.0, "Verdlin grows the platform")
	await leap(2660.0, 1.0, 2830.0, 1030.0, 0.8)
	await leap(2880.0, 1.0, 3060.0, 860.0, 0.9)
	await job("note_grow")
	await as_companion("pilo", 1)
	await walk(3610.0, 30.0, "to the upper garden's rope")
	await walk(2900.0, 50.0, "the rope down to the hall")


func bell_tower() -> void:
	if dead:
		return
	await job("channel_open")
	await walk(3760.0, 40.0, "down into the channel")
	await secs(0.6)
	await swim_to(Vector2(3960, 2150), 8.0)
	await swim_to(Vector2(4200, 2130), 10.0)
	await swim_to(Vector2(4360, 2300), 10.0)
	await until(func():
		var a: HeroBody = level.v6.actor()
		level.control.run = clampf((4360.0 - a.global_position.x) / 80.0, -0.4, 0.4) if absf(4360.0 - a.global_position.x) > 30.0 else 0.0
		if a.swimming and a.global_position.y < 2270.0 and Engine.get_process_frames() % 14 == 0:
			level.control.drop = true
		return Pieces.has("Q7"), 14.0, "Q7 from the channel's bed")
	await climb_out()
	await walk(4860.0, 30.0, "under the far bell")
	await shoot(Vector2(5080, HY - 190))
	await until(func(): return level.v6.has("note_ranged"), 4.0, "the far bell rings for an arrow")
	await walk(5200.0, 30.0, "to the tower's rope")
	await walk(3150.0, 40.0, "the rope back to the hall")


func shoot(at: Vector2) -> void:
	var had: float = level.hero.ammo
	var time := 0.0
	while level.hero.ammo >= had and time < 1.2 and not dead:
		level.control.strike_at = at
		await secs(0.1)
		time += 0.1


# ------------------------------------------------------------------------------------------------ S6
func song_and_waves() -> void:
	if dead:
		return
	check(level.v6.has("notes_all"), "the three notes are had")
	var lull: Node2D = prop("v6_lullaby")
	var w: Node2D = prop("v6_waves")
	if not args.has("nolights"):
		await helper_job("q1", "blink")
		await helper_job("d1", "tower")
	if way() == "helper":
		await helper_job("d1", "music_box")
	var started := t
	if way() == "companion":                   # both left on their stones with «بمان»; then only the arrow is his
		for who in [["pilo", "spark"], ["verdlin", "grow"]]:
			await as_companion(String(who[0]))
			await walk(float(lull.d.stones[who[1]]), 20.0, "the %s stone" % who[1])
			await secs(1.2)
			level.v6.get_meta("hud").press_order()
			await until(func(): return lull.seated.has(who[1]), 4.0, "%s stays on its stone" % who[0])
		await as_companion("pilo", 1)
	await sing(lull, "lullaby_done", 12)
	check(level.v6.has("lullaby_done"), "the lullaby is sung in order %s (%.0f s, %d wrong)" % [str(lull.order), t - started, lull.wrong])
	await hold_the_hall(w)
	if lull.d.has("encore") and not dead:
		var from := t
		await as_companion("pilo", 1)
		await job("bell_rung")
		await sing(lull, "encore_done", 30)
		check(level.v6.has("encore_done"), "the further verses are sung after the waves (%.0f s, %d wrong)" % [t - from, lull.wrong])


func sing(lull: Node2D, flag: String, most: int) -> void:
	var tries := 0
	while not level.v6.has(flag) and tries < most and not dead:
		tries += 1
		if lull.verse > 0 and lull.memory_t >= 0.0:       # the bell is still showing the verse
			await until(func(): return lull.memory_t < 0.0, 14.0, "the bell shows the verse")
		if level.v6.has(flag) or lull.at >= lull.order.size():
			await secs(0.3)
			continue
		var note := String(lull.order[lull.at])
		var before: int = lull.at
		if note == "arrow":
			await walk(2900.0, 40.0, "before the bell")
			await shoot(lull.chime.global_position)
			await secs(0.6)
		elif lull.seated.has(note) or (way() == "helper" and note == "spark"):
			await secs(1.0)
		else:
			await as_companion("pilo" if note == "spark" else "verdlin", 1)
			var x := float(lull.d.stones[note])
			var a: HeroBody = level.v6.actor()
			if absf(a.global_position.x - x) < 60.0:       # already there: step off and back so it sounds again
				await walk(x + 220.0, 20.0, "off the stone")
			await walk(x, 20.0, "the %s stone" % note)
			var v: int = lull.verse
			await until(func(): return lull.at > before or lull.verse != v or level.v6.has(flag), 3.0, "", true)


func hold_the_hall(w: Node2D) -> void:
	await walk(2800.0, 30.0, "to the old ember")
	var time := 0.0
	while time < 220.0 and not level.v6.has("waves_done") and not dead:
		var a: HeroBody = level.v6.actor()
		level.control.run = clampf((2800.0 - a.global_position.x) / 80.0, -1.0, 1.0) if absf(2800.0 - a.global_position.x) > 30.0 else 0.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.has("waves_done"), "the waves passed (%d freed, %d hits)" % [w.freed, w.hits])


func silver() -> void:
	if dead:
		return
	await walk(1660.0, 30.0, "to the rope down")
	await walk(2920.0, 60.0, "down to the lit garden")
	await walk(3050.0, 40.0, "the silver memory")
	await until(func(): return level.v6.has("silver_seen"), 14.0, "the silver memory")
	await finish_line(3620.0)
