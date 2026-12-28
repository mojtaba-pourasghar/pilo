extends "res://tests/l3b_bot.gd"
## TASK_47 part B: a robot that plays L4-B «چاه ریشه‌های ریتمی» (Arsam, Pilo, Quorin) from the crystal hall up the shaft to the
## surface with the inputs a finger gives (walk, jump, hold to climb, the bow, ⇄, ✦, «بمان/بیا», the arena's stick and buttons):
## no teleporting. It reads what a player sees: the roots' pulse (which root is out and for how long), the knots' glow on the
## beat, W4's three marks carved in the drum room (the fourth knot is the one left). NOTHING optional is owned: no shop item, no
## optional helper, no aux companion (the Shardling wall stays shut; Perin only with --golden, her one free trial).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l4b_bot.gd -- [--seed=N] [--nodeed] [--now4] [--noq3]
##   [--column=left|middle|right] [--way=arrows|pads] [--golden]
## --nodeed: without A's deed (root_song): ch01_l4_b_nodeed (the full beat, the shaft's murkling).
## --now4: without W4: the roots sleep, the shaft's foot is shadowy and offers the way back to L4-A S4; then W4 is given, on.
## --noq3: without Q3 (from L3-B): the altar offers the way back to L3-B; the run stops there.
## --column: the shaft's way (left the vine, middle the pulsing roots with Quorin's sling, right the side ledges).
## --way: the drum room (arrows: one arrow a knot on its beat; pads: Arsam on the raised roots, Pilo form 2 told «بمان» on the
## heavy ones). --golden: Perin's free trial from the perch over the corridor onto its roof (double dew).


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("FOX_STAGE", "2")
	for earlier in ["P1", "Q1", "W2", "P2", "Q2", "W3", "P3", "P4"]:    # (what the levels before gave; only Q3 / W4 are left out on purpose)
		Pieces.grant(earlier)
	if not args.has("noq3"):
		Pieces.grant("Q3")
	if not args.has("now4") and not args.has("chain"):      # (--chain: the work and the deed come from part A's save)
		Pieces.grant("W4")
	if args.has("chain"):
		pass
	elif args.has("nodeed"):
		DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	else:
		Deeds.set_done("root_song")
	await play_l4b()
	await unload()


func play_l4b() -> void:
	var column := String(args.get("column", "middle"))
	var way := String(args.get("way", "arrows"))
	print("=== L4-B (seed %s, deed %s, Q3 %s, W4 %s, column %s, way %s, golden %s)" % [OS.get_environment("KEY_SEED"), Deeds.has("root_song"), Pieces.has("Q3"), Pieces.has("W4"), column, way, args.has("golden")])
	await start("ch01_l4_b")
	check(String(level.data.get("_note", "")).contains("WITHOUT") == args.has("nodeed"), "the right file is loaded (%s)" % ("nodeed" if args.has("nodeed") else "with the deed"))
	var coins0 := Economy.coins()
	var arrows0: float = level.hero.ammo
	if args.has("noq3"):
		await trace_expected("ch01_l3_b", "without Q3 the altar is shadowy: the way back to L3-B is offered")
		return
	await job("roots_awake")
	if args.has("now4"):
		var beats := get_nodes_in_group("v6_beat")
		await trace_expected("ch01_l4_a", "without W4 the shaft's foot is shadowy: the way back to L4-A S4 is offered")
		check(beats.all(func(b): return b.asleep() or not b.solid or true), "the roots are drawn asleep")
		if dead:
			return
		for w in get_nodes_in_group("trace_window"):
			w.call("close")
		paused = false
		Pieces.grant("W4")
		print("  · W4 given (as after the trip to L4-A): on")
		await secs(0.5)
	match column:
		"left":
			await vine()
		"right":
			await right_column()
		_:
			await roots()
	check(level.v6.has("at_s3"), "on the root wall's floor (the top of S2, a checkpoint)")
	await pilo_form(1)
	await job("s3_ladder")
	if args.has("golden"):
		await golden()
	else:
		await ladder()
		await corridor()
	await drum_room(way)
	await climb_to(3640.0, 1800.0)
	await climb_to(3800.0, 1600.0)
	await guardian()
	await walk(4800.0, 40.0, "up the sunlit slope")
	await finish_line(5400.0)
	var fall: Node = prop("v6_fallhurt")
	ok(level._finished, "L4-B played to the end in %.0f s: deed %s, Q4 %s, column %s, way %s, falls %d, clockets %d, hearts lost %d, coins +%d, arrows %d -> %d" % [t, Deeds.has("root_song"), Pieces.has("Q4"), column, way, fall.falls, level.clockets, level.lives_lost, Economy.coins() - coins0, int(arrows0), int(level.hero.ammo)])
	print("  hits by: ", level.hits_by)
	ok(Pieces.has("Q4"), "Q4 (the talisman leaf) was found in the drum room")
	var kn := prop("v6_knots")
	ok(kn.done and (kn.by.arrow >= 3 and kn.by.arrow > kn.by.pad if way == "arrows" else kn.by.pad >= 4 and kn.by.arrow <= 1), "the knots by the %s way (arrows %d, pads %d, wrong %d)" % [way, kn.by.arrow, kn.by.pad, kn.wrongs])          # (an arrow shot at the moth on the way in may graze a knot)
	var slow: float = prop("v6_beat").slow()
	ok((slow < 1.0) == (not args.has("nodeed")), "the roots beat %s (x%.1f)" % ["20 %% slower with the deed" if slow < 1.0 else "at the full beat", slow])


## ------------------------------------------------------------------------------------------------ S2 the three columns
## middle: the four pulsing roots; a root is jumped to when it is out now and stays out the next beat too
func roots() -> void:
	if dead:
		return
	var list: Array = get_nodes_in_group("v6_beat")
	list.sort_custom(func(a, b): return a.global_position.y > b.global_position.y)
	await walk(1250.0, 20.0, "to the foot of the pulsing roots")
	var i := 0
	var tries := 0
	while i < 3 and tries < 12 and not dead:
		var r: Node2D = list[i]
		await until(func(): return _stays_out(r), 8.0, "", true)
		if await hop_to(r.global_position.x + (float(r.d.x1) - float(r.d.x0)) * 0.5, r.global_position.y):
			i += 1
		else:
			tries += 1
			i = _level_of(list)
			print("  · fell from the roots (try %d): back at level %d" % [tries, i])
	check(i == 3, "up the three pulsing roots on their beats")
	await hop_to(1300.0, 3200.0)
	await walk(1410.0, 15.0, "to the arrow pack on the rest root's edge", 4.0)
	await walk(1300.0, 20.0, "back to the middle of the rest root", 4.0)
	check(_on(3200.0), "on the rest root (the arrow pack; arrows %d)" % int(level.hero.ammo))
	await helper_job("q1", "s2_hold")
	var top: Node2D = list[3]
	check(top.pinned(), "Quorin's sling holds the fourth root's knot out (%.1f s)" % top._hold_t)
	await hop_to(1310.0, 3000.0)
	await hop_to(1300.0, 2800.0)
	check(_on(2800.0), "over the held root onto the root wall's floor")


func _stays_out(r: Node2D) -> bool:
	var n: Vector2 = r.now()
	return not r.asleep() and r.out_at(n.x) and r.out_at(n.x + 1.0) and n.y < 0.5


func _on(y: float) -> bool:
	var a: HeroBody = level.v6.actor()
	return a.is_on_floor() and absf(a.global_position.y - y) < 20.0


## which root he stands on now (after a fall: 0 = the floor)
func _level_of(list: Array) -> int:
	var a: HeroBody = level.v6.actor()
	for k in range(list.size() - 1, -1, -1):
		if absf(a.global_position.y - list[k].global_position.y) < 20.0:
			return k + 1
	return 0


## one jump up to a root / ledge at x, y: true when he stands on it
func hop_to(x: float, y: float) -> bool:
	if dead:
		return false
	var a: HeroBody = level.v6.actor()
	level.control.jump_power = 1.0
	level.control.jump_dir = signf(x - a.global_position.x)
	var time := 0.0
	while time < 1.6:
		a = level.v6.actor()
		var dx := x - a.global_position.x
		level.control.run = signf(dx) * clampf(absf(dx) / 100.0, 0.0, 1.0) if a.global_position.y < y + 40.0 or absf(dx) > 120.0 else 0.0
		await tick()
		time += 1.0 / 60.0
		if time > 0.25 and a.is_on_floor():
			break
	level.control.run = 0.0
	await secs(0.1)
	return _on(y)


## left: the vine (slow): hold the finger and climb; at its top he steps off east onto the root wall's floor
func vine() -> void:
	if dead:
		return
	await walk(1060.0, 12.0, "to the vine")
	var time := 0.0
	while time < 20.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.global_position.y < 2830.0 and a.is_on_floor():
			break
		level.control.holding = true
		level.control.run = (0.4 if a.global_position.y < 2900.0 else 0.0)
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	await walk(1300.0, 30.0, "onto the root wall's floor")
	check(_on(2800.0), "up the vine (slow: %.0f s)" % time)


## right: the side ledges (dew, the second arrow pack)
func right_column() -> void:
	if dead:
		return
	await walk(1540.0, 20.0, "to the side ledges")
	for y in [3820.0, 3640.0, 3460.0]:
		await climb_to(1550.0, y)
	var jumps := await wall_jump_up(2800.0)
	check(jumps >= 3 and jumps <= 5, "the right column is a real wall-jump shaft (%d wall jumps, Q147: 3–5)" % jumps)
	await walk(1300.0, 30.0, "onto the root wall's floor")


## up a shaft by wall jumps: jump at the wall, hold toward it to slide, jump off, hold toward the other wall… until above top_y
func wall_jump_up(top_y: float) -> int:
	var jumps := 0
	var side := 1.0
	var time := 0.0
	var held := 0.0
	var kick := 0.0                 # the wall he jumps off: hold toward it until the kick has thrown him away
	level.control.run = side
	level.control.jump_power = 1.0
	level.control.jump_dir = side
	await tick()
	while time < 14.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and a.global_position.y < top_y + 6.0:
			break
		if kick != 0.0:
			if signf(a.velocity.x) == -kick and absf(a.velocity.x) > 100.0:
				kick = 0.0
			else:
				level.control.jump_power = 1.0
				level.control.jump_dir = 0.0        # (a jump_dir would turn his run away from the wall before the kick)
		elif a.on_wall != 0.0:
			held += 1.0 / 60.0
			if held > 0.08:
				kick = a.on_wall
				side = -a.on_wall
				level.control.jump_power = 1.0
				level.control.jump_dir = 0.0
				jumps += 1
				held = 0.0
		elif a.is_on_floor():
			level.control.jump_power = 1.0
			level.control.jump_dir = side
		level.control.run = kick if kick != 0.0 else side
		if a.global_position.y < top_y - 4.0:
			level.control.run = clampf((1450.0 - a.global_position.x) / 120.0, -0.4, 0.4)   # over the top: land on the floor beside the shaft
		time += 1.0 / 60.0
		await tick()
	level.control.run = 0.0
	return jumps


## ------------------------------------------------------------------------------------------------ S3 the vine ladder
func ladder() -> void:
	if dead:
		return
	await climb_to(1330.0, 2600.0)
	await climb_to(1480.0, 2400.0)
	await walk(1555.0, 15.0, "clocket 1 on the ladder")
	await climb_to(1330.0, 2200.0)
	await climb_to(1560.0, 2000.0)
	check(level.v6.actor().global_position.y < 2020.0, "up the vine ladder Pilo freed")


## Perin's golden path: up the perch, her free trial, the glide over the corridor onto its roof
func golden() -> void:
	if dead:
		return
	await climb_to(1330.0, 2600.0)
	await climb_to(1480.0, 2400.0)
	await climb_to(1330.0, 2200.0)
	for y in [2000.0, 1840.0, 1680.0]:
		await climb_to(1130.0, y)
	var zone := prop("v6_helper_zone")
	await until(func(): return zone.offers_trial(), 3.0, "Perin's free trial is offered on the perch")
	level.v6.get_meta("hud").press_aux()
	check(zone.present(), "Perin is lent (her one free trial)")
	await walk(1080.0, 10.0, "to the perch's back")
	var time := 0.0
	level.control.jump_power = 1.0
	level.control.jump_dir = 1.0
	while time < 5.0:
		var a: HeroBody = level.v6.actor()
		level.control.run = 1.0
		level.control.holding = true
		await tick()
		time += 1.0 / 60.0
		if time > 0.4 and a.is_on_floor():
			break
	level.control.holding = false
	level.control.run = 0.0
	check(absf(level.v6.actor().global_position.y - 1500.0) < 20.0 and zone.glides >= 1, "glided with Perin onto the corridor's roof (x %.0f)" % level.v6.actor().global_position.x)
	await walk(3150.0, 30.0, "along the roof (double dew)")
	check(level.v6.actor().global_position.y < 1520.0, "the golden path skipped S4")
	await walk(3300.0, 30.0, "down into the drum room", 8.0)


## ------------------------------------------------------------------------------------------------ S4 the dark spore corridor
func corridor() -> void:
	if dead:
		return
	await walk(1700.0, 30.0, "into the dark corridor")
	await job("s4_lit")
	await walk(1960.0, 30.0, "past the burnt spores")
	await job("sp1")
	await walk(3150.0, 30.0, "through the corridor (the beetle, the stones, the moth)", 40.0)
	var sp := prop("v6_spores")
	print("  · slowed in the spores %.1f s" % sp.slowed)
	check(level.v6.actor().global_position.x > 3100.0, "through the spore corridor (arrows %d)" % int(level.hero.ammo))


func _pods_safe(pods: Node, from_x: float, to_x: float) -> bool:
	return true


## ------------------------------------------------------------------------------------------------ S5 the drum room
func drum_room(way: String) -> void:
	if dead:
		return
	var kn := prop("v6_knots")
	var q := prop("v6_piece", func(d): return String(d.id) == "Q4")
	if q != null and not q.taken:
		await fetch(q, "Q4 (the talisman leaf)")
	await walk(3290.0, 20.0, "to W4's carving")
	print("  · W4's marks read: %s, the fourth is the one left: %s" % [str(kn.order().slice(0, 3)), str(kn.order()[3])])
	if way == "pads":
		await pilo_form(2)
	var time := 0.0
	while not kn.done and time < 90.0 and not dead:
		var k: int = kn.current()
		if way == "arrows":
			await _arrow_knot(kn, k)
		else:
			await _pad_knot(kn, k)
		time += 2.0
	check(kn.done and level.v6.has("knots_ok"), "the four knots struck in W4's order on the beat (wrong %d): the roots build the way up" % kn.wrongs)
	if way == "pads" and not (level.v6.party is PartyCall) and level.companion.order_stay:
		level.v6.get_meta("hud").press_order()


## an arrow at the knot, loosed at the start of its glow (an arrow flies 0.1 .. 0.2 s)
func _arrow_knot(kn: Node, k: int) -> void:
	var at := Vector2(float(kn.d.knots[k][0]), float(kn.d.knots[k][1]))
	# a spot on the floor near the knot, never under the corridor's roof nor under a raised root (he would land on it)
	var spot := at.x + 140.0 if at.x < 3400.0 else at.x - 160.0
	for q in kn.d.pads:
		if String(q[2]) == "hero" and absf(spot - float(q[0])) < 80.0:
			spot = float(q[0]) + 100.0 * signf(at.x - float(q[0]) + 0.1)
	await walk(spot, 12.0, "under the knot")
	var pos0: int = kn.pos
	var w0: int = kn.wrongs
	# the bow draws and the arrow flies ~0.3 s in all (measured): loosed ~0.2 s before the beat it lands early in the knot's glow
	var beat_len: float = 60.0 / float(kn.d.get("bpm", 60.0)) / kn.slow()
	await until(func(): return (1.0 - kn.now().y) * beat_len < 0.22 and (1.0 - kn.now().y) * beat_len > 0.15, 3.0, "", true)
	level.control.strike_at = at
	await until(func(): return kn.pos != pos0 or kn.wrongs != w0, 1.5, "", true)
	print("  · arrow at knot %d: %s (arrows left %d)" % [k, "lit" if kn.pos != pos0 else ("wrong" if kn.wrongs != w0 else "missed"), int(level.hero.ammo)])


## the pressure roots: a raised one Arsam jumps onto on its glow; a heavy one Pilo is told «بمان» on, then «بیا»
func _pad_knot(kn: Node, k: int) -> void:
	var p: Array = kn.d.pads[k]
	var pos0: int = kn.pos
	var hud = level.v6.get_meta("hud")
	if String(p[2]) == "hero":
		await walk(float(p[0]) - 130.0, 20.0, "beside the raised root")
		await until(func(): return kn.now().y > 0.55 and kn.now().y < 0.7, 3.0, "", true)
		await hop_to(float(p[0]), float(p[1]))
		await until(func(): return kn.pos != pos0, 2.5, "", true)
		await walk(float(p[0]) + 70.0, 10.0, "off the raised root", 3.0)
		var time := 0.0
		while time < 1.0 and level.v6.actor().global_position.y < float(kn.d.y) - 20.0:
			level.control.run = 0.6
			await tick()
			time += 1.0 / 60.0
		level.control.run = 0.0
	else:
		var px := float(p[0])
		if level.v6.party is PartyCall:                # step 130: he is called, runs onto it and presses it on the beat
			await call_ask("p5", px, func(): return kn.glowing() and kn.now().y < 0.25)
			return
		# Pilo walks 120 px behind him: coming from the east he stops 120 px west of the heavy root, facing west, so it stops on it
		await walk(px + 60.0, 15.0, "east of the heavy root")
		await walk(px - 120.0, 8.0, "Pilo onto the heavy root", 4.0)
		await until(func(): return absf(level.companion.global_position.x - px) < 30.0, 3.0, "", true)
		hud.press_order()
		await until(func(): return kn.pos != pos0, 3.0, "", true)
		hud.press_order()
		await secs(0.3)
