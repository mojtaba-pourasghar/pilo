extends "res://tests/l3a_bot.gd"
## TASK_46 part B: a robot that plays L3-B «بستر خشک» (Arsam, Pilo forms 1/2, Quorin) from start to the top of the water elevator
## with the inputs a finger gives (walk, jump, ⇄, ✦, the arena's stick and buttons): no teleporting. It reads the current gates'
## order from the faint mural Pilo's spark shows (the seed shared with A) as a player who reads it would. NOTHING optional is
## owned: no shop item, no optional helper, no aux companion (the Nimbeak nest stays shut).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l3b_bot.gd -- [--seed=N] [--nodeed] [--now3] [--noq2] [--route=lower|upper]
## --nodeed: without A's deed (new_channel): ch01_l3_b_nodeed (the deep pool, the shadow eel, the wide wave ring).
## --now3: without W3: the inner door must stay shut and offer the way back to L3-A S5; then W3 is given and he goes on.
## --noq2: without Q2 (from L2-B): the fish hatch must offer the way back to L2-B; the run stops there.
## --route=lower: down through the crack, along the gorge floor (soft mud, murklings), up the stone step to the landing.
## --route=upper: past the bridge up the rock ledges (the side arrows, clocket 1), down to the cave mouth.


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("FOX_STAGE", "2")          # (stage 2 is the gift at the end of L2-B)
	for earlier in ["P1", "Q1", "W2", "P2"]:        # (what the levels before gave; only Q2 / W3 are left out on purpose)
		Pieces.grant(earlier)
	if not args.has("noq2"):
		Pieces.grant("Q2")
	if not args.has("now3") and not args.has("chain"):      # (--chain: the work and the deed come from part A's save)
		Pieces.grant("W3")
	if args.has("chain"):
		pass
	elif args.has("nodeed"):
		DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	else:
		Deeds.set_done("new_channel")
	await play_l3b()
	await unload()


func play_l3b() -> void:
	print("=== L3-B (seed %s, deed %s, Q2 %s, W3 %s, route %s)" % [OS.get_environment("KEY_SEED"), Deeds.has("new_channel"), Pieces.has("Q2"), Pieces.has("W3"), String(args.get("route", "main"))])
	await start("ch01_l3_b")
	check(String(level.data.get("_note", "")).contains("WITHOUT") == args.has("nodeed"), "the right file is loaded (%s)" % ("nodeed" if args.has("nodeed") else "with the deed"))
	var coins0 := Economy.coins()
	await dip()
	var route := String(args.get("route", "main"))
	if route == "lower":
		await gorge_way()
	else:
		await slides()
	await helper_job("q1", "b_log")
	await walk(3150.0, 30.0, "over Quorin's log bridge")
	if route == "upper":
		await climb_to(3200.0, 1080.0)
		await climb_to(3430.0, 940.0)
		await walk(3520.0, 20.0, "along the upper ledge (clocket 1)")
		check(level.clockets >= 1, "the upper way: the side arrows and clocket 1 on the ledge")
	if args.has("noq2"):
		await trace_expected("ch01_l2_b", "without Q2 the fish hatch stays locked and offers the way back to L2-B")
		return
	await walk(3520.0, 30.0, "down to the cave mouth")
	await pilo_form(1)
	await job("s3_inside")
	if not args.has("now3"):
		await walk(3930.0, 30.0, "through the opened fish hatch")
	else:
		await trace_expected("ch01_l3_a", "without W3 the inner door is shadowy and shut: the way back to L3-A S5 is offered")
		if dead:
			return
		for w in get_nodes_in_group("trace_window"):
			w.call("close")
		paused = false
		Pieces.grant("W3")
		print("  · W3 given (as after the trip to L3-A): on")
		await secs(0.5)
	await walk(4100.0, 30.0, "past the inner door into the dark cave")
	await job("s4_lit")
	await gates()
	var q := prop("v6_piece", func(d): return String(d.id) == "Q3")
	if q != null and not q.taken and q.global_position.x < 4880.0:
		await fetch(q, "Q3 (the rhythm stone)")
	await canal()
	if q != null and not q.taken:
		await fetch(q, "Q3 (the rhythm stone)")
	await pilo_form(2)
	await job("s4_plate")
	await walk(5720.0, 30.0, "past the plate gate (the heart)")
	await walk(6700.0, 40.0, "across the pool" + (" (wading)" if Deeds.has("new_channel") else " (deep: at the surface, past the eel)"), 40.0)
	await guardian()
	await elevator()
	await finish_line(8450.0)
	ok(level._finished, "L3-B played to the end in %.0f s: deed %s, Q3 %s, clockets %d, hearts lost %d, coins +%d" % [t, Deeds.has("new_channel"), Pieces.has("Q3"), level.clockets, level.lives_lost, Economy.coins() - coins0])
	print("  hits by: ", level.hits_by)
	ok(Pieces.has("Q3"), "Q3 (the rhythm stone) was found in S4")
	var eel: int = level.get_children().filter(func(c): return c.get("d") is Dictionary and c.d.get("eel", false)).size()
	ok((eel > 0) == args.has("nodeed"), "the shadow eel is in the pool only without the deed (%d)" % eel)


## S1: the slick slope (OB37): a jump before the dip brakes; then up and on to the crack
func dip() -> void:
	await walk(640.0, 30.0, "onto the shining mud")
	var mud := prop("v6_mud", func(d): return String(d.get("kind", "")) == "slick")
	var time := 0.0
	var jumped := false
	while time < 6.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.global_position.x > 1080.0 and a.is_on_floor():
			break
		level.control.run = 1.0
		if not jumped and a.is_on_floor() and a.global_position.x > 700.0:
			level.control.jump_power = 1.0
			level.control.jump_dir = 1.0
			jumped = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(mud.slides == 0, "over the dip without sliding in (brakes %d)" % mud.brakes)
	await walk(1180.0, 30.0, "up to the crack")


## S2 the middle way: run over the crack onto the chute, jump at the cracked lip, slide 2 to the landing
func slides() -> void:
	if dead:
		return
	var slide := prop("v6_slide")
	var time := 0.0
	var jumped := false
	while time < 10.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and a.global_position.x > 2310.0 and absf(a.global_position.y - 1230.0) < 24.0:
			break
		level.control.run = 1.0 if a.global_position.x < 2300.0 else -0.6
		if not jumped and a.is_on_floor() and a.global_position.x > 1690.0 and a.global_position.x < 1760.0:
			level.control.jump_power = 1.0
			level.control.jump_dir = 1.0
			jumped = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	await secs(0.4)
	var b: HeroBody = level.v6.actor()
	check(slide.falls == 0 and absf(b.global_position.y - 1230.0) < 24.0 and b.global_position.x < 2500.0, "down both slides, over the gap, onto the landing (x %.0f)" % b.global_position.x)


## S2 the lower way: slowly into the crack, along the gorge floor (never standing in the soft mud), up the step to the landing
func gorge_way() -> void:
	if dead:
		return
	await walk(1300.0, 10.0, "slowly into the crack", 8.0)
	await secs(1.0)
	check(level.v6.actor().global_position.y > 1450.0, "down the crack on the gorge floor")
	await walk(2200.0, 30.0, "along the gorge floor through the soft mud (the den)", 40.0)
	check(level.clockets >= 1, "the secret den under slide 2: a clocket")
	await walk(2440.0, 30.0, "to the stone step", 20.0)
	await climb_to(2635.0, 1420.0)
	await climb_to(2420.0, 1230.0)
	check(prop("v6_mud", func(d): return String(d.get("kind", "")) == "soft").sinks == 0, "the lower way: up on the landing, never sunk in the mud")


func trace_expected(to: String, what: String) -> void:
	if dead:
		return
	var time := 0.0
	while time < 10.0 and get_nodes_in_group("trace_window").is_empty():
		level.control.run = 1.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var w := get_nodes_in_group("trace_window")
	ok(w.size() == 1 and String(w[0].call("target_level")) == to, what + " (%s)" % (String(w[0].call("target_level")) if w.size() > 0 else "no window"))
	if w.size() != 1:
		dead = true


## ✦ until Pilo is in the form the job needs
func pilo_form(n: int) -> void:
	if level.v6.party is PartyCall:                   # step 130: nobody walks with him
		return
	if dead:
		return
	var hud = level.v6.get_meta("hud")
	for i in 4:
		if int(level.companion.call("current_form")) == n:
			break
		hud.press_form()
		await secs(0.4)
	check(int(level.companion.call("current_form")) == n, "✦ Pilo in form %d" % n)


## the three current gates in the order of the fish the spark shows (A's seed)
func gates() -> void:
	if dead:
		return
	var puzzle := prop("v6_levers")
	print("  · the faint mural reads (%s): %s" % ["الف ب ج".split(" ")[puzzle.seed_letter()], str(puzzle.order.map(func(i): return ["cg1", "cg2", "cg3"][i]))])
	for i in puzzle.order:
		await job(String(puzzle.d.flags[int(i)]))
	await until(func(): return level.v6.has("gates_ok"), 2.0, "the three gates in the right order (%d surges)" % puzzle.floods)
	check(puzzle.floods == 0, "no surge on the way")


## the canal: the water comes, the log boat carries him over to the far bank
func canal() -> void:
	if dead:
		return
	var pool := prop("v6_pool")
	await until(func(): return pool.risen, 8.0, "the canal fills and the log boat floats")
	await walk(4860.0, 20.0, "to the canal's edge")
	await walk(5010.0, 30.0, "onto the log boat")
	await until(func(): return absf(pool.log_now - float(pool.d.ferry)) < 4.0, 6.0, "the current carries the boat over")
	await walk(5480.0, 30.0, "off the boat onto the far bank")
	check(level.v6.actor().global_position.y < 1360.0, "on the far bank")


## S7: down the shaft, the key, the water rises and lifts him to the top bank
func elevator() -> void:
	if dead:
		return
	await walk(7900.0, 30.0, "down the shaft", 20.0)
	var key := prop("v6_item", func(d): return String(d.id) == "fishkey")
	await fetch(key, "the key (کلیدک)")
	var time := 0.0
	while time < 12.0 and level.v6.actor().global_position.y > 1180.0:
		var a: HeroBody = level.v6.actor()
		level.control.run = signf(7900.0 - a.global_position.x) * (0.3 if absf(7900.0 - a.global_position.x) > 20.0 else 0.0)
		await tick()
		time += 1.0 / 60.0
	check(level.v6.actor().global_position.y <= 1180.0, "the water came back and lifted him up the shaft (clockets %d)" % level.clockets)
	await walk(8300.0, 30.0, "onto the top bank")
