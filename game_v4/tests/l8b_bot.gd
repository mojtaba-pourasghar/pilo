extends "res://tests/l7a_bot.gd"
## TASK_51 part B: a robot that plays L8-B «شاخ‌ریشه» with the inputs a finger gives (walk, jump, climb, ✦, the bow, the arena's
## stick and buttons): no teleporting. Pilo's second form is the story's gift (L2), Verdlin is required (awoken); NOTHING
## optional is owned: no shop item, no optional helper, no aux (--aux=antlet gives the antlet, for the perk's check).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l8b_bot.gd -- [--seed=N] [--helper=quorin|dravo] [--nodeed]
##   [--now8] [--noq7] [--fall] [--chain] [--aux=antlet]
## --now8 / --noq7: without that piece the way stops at its trace of time (never inside the fight). --fall: into both pits
## first (the vine brings him back). --chain: the save L8-A left (tests/chain_bot_l8.sh): neither deed nor W8 given or taken.

const LY := 1500.0


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("FOX_STAGE", "2")
	OS.set_environment("ARENA_HELPER", String(args.get("helper", "quorin")))
	Inventory.awaken("verdlin")
	if args.has("aux"):
		Flow.complete("ch01_l8_b", 1, 0)
		Economy.add_coins(1000)
		Inventory.buy_aux(String(args.aux))
	else:
		OS.set_environment("NO_AUX", "1")
	if not args.has("noq7"):
		Pieces.grant("Q7")
	if args.has("chain"):
		pass
	else:
		if not args.has("now8"):
			Pieces.grant("W8")
		if args.has("nodeed"):
			DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
		else:
			Deeds.set_done("song_stone")
	await play_b8()
	await unload()


func play_b8() -> void:
	print("=== L8-B (seed %s, helper %s, Q7 %s, W8 %s, deed %s)" % [OS.get_environment("KEY_SEED"), args.get("helper", "quorin"), Pieces.has("Q7"), Pieces.has("W8"), Deeds.has("song_stone")])
	await start("ch01_l8_b")
	check(String(level.data.get("_note", "")).contains("WITHOUT") != Deeds.has("song_stone"), "the right file is loaded (%s)" % ("with the deed" if Deeds.has("song_stone") else "nodeed"))
	var coins0 := Economy.coins()
	await secs(0.5)
	if args.has("noq7"):
		await stops_at_trace(1520.0, "Q7")
		return
	if args.has("aux"):                                        # the antlet's horn calms the dudak: no fight
		await secs(0.2)
		var did: bool = AuxMate.of(level).use()
		var calm := 0
		for e in get_nodes_in_group("enemy"):
			calm += 1 if String(e.id) == "murkling" and e.released else 0
		ok(did and calm == 1, "horn_calm calms the dudak without a fight (%d)" % calm)
	await walk(1650.0, 40.0, "down the smoky slope")
	await until(func(): return level.v6.has("notes_seen"), 6.0, "the note-writer shows the three notes")
	var t1 := t
	await bridges()
	var t2 := t
	if args.has("now8"):
		await walk(3600.0, 40.0, "to the lair's mouth")
		await stops_at_trace(3840.0, "W8")
		return
	await walk(3760.0, 30.0, "the heart and the arrows")
	await walk(4200.0, 40.0, "past the gate")
	await guardian()
	var t3 := t
	await walk(5250.0, 40.0, "through the cleansed lair")
	await finish_line(5500.0)
	ok(level._finished, "L8-B played to the end in %.0f s (slope %.0f, bridges %.0f, arena %.0f, out %.0f): deed %s, helper %s, hearts lost %d, coins +%d" % [
		t, t1, t2 - t1, t3 - t2, t - t3, Deeds.has("song_stone"), args.get("helper", "quorin"), level.lives_lost, Economy.coins() - coins0])
	ok(level.defeats == 0, "no defeat (%d)" % level.defeats)
	if not args.has("aux"):
		ok(Inventory.aux() == "" and not Inventory.owns_helper("tasho") and not Inventory.owns_helper("perin"), "no optional purchase was used")
	print("  hits by: ", level.hits_by)


func bridges() -> void:
	if dead:
		return
	await walk(1900.0, 30.0, "to the broken bridges")
	if args.has("fall"):
		await drop_and_climb(2300.0, 2030.0)
	await job("bridge_grown")
	await walk(2890.0, 30.0, "over Verdlin's bridge")
	await as_form(2)
	await job("horn_held")
	await walk(3620.0, 30.0, "over the horn Pilo holds")


## fall into a pit on purpose and climb back by its vine
func drop_and_climb(into: float, vine: float) -> void:
	var time := 0.0
	while time < 4.0 and level.v6.actor().global_position.y < 1700.0:
		level.control.run = 1.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.actor().global_position.y > 1700.0, "fallen into the pit at %.0f" % into)
	time = 0.0                                                 # to the vine, up it (hold), and off onto the left bank
	while time < 14.0:
		var h: HeroBody = level.v6.actor()
		if h.is_on_floor() and h.global_position.y < LY + 40.0 and time > 0.4:
			break
		level.control.holding = true
		if h.global_position.y < LY + 60.0:
			level.control.run = -0.6
		else:
			level.control.run = clampf((vine - h.global_position.x) / 60.0, -1.0, 1.0)
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < LY + 60.0, "up by the pit's vine (%.0f)" % vine)


func as_form(form: int) -> void:
	if level.v6.party is PartyCall:                   # step 130: nobody walks with him
		return
	if dead:
		return
	var c: Companion = level.companion
	for i in 8:
		if String(c.kind_id) == "companion_fox" or String(c.kind_id) == "pilo":
			if c.current_form() == form:
				break
		level.v6.get_meta("hud").press_form()
		await secs(0.35)
	check(c.current_form() == form, "✦: Pilo in form %d (%s)" % [form, c.kind_id])


func stops_at_trace(x: float, piece: String) -> void:
	var time := 0.0
	while time < 20.0 and get_nodes_in_group("trace_window").is_empty():
		var a: HeroBody = level.v6.actor()
		level.control.run = 1.0 if a.global_position.x < x else 0.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	await secs(1.0)
	ok(get_nodes_in_group("trace_window").size() == 1 and level.v6.actor().global_position.x < x and get_nodes_in_group("arena").is_empty(),
		"without %s the way stops before it (x=%.0f) and offers the past; no fight was begun" % [piece, level.v6.actor().global_position.x])
