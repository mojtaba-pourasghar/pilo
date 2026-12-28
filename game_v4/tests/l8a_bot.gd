extends "res://tests/v6_bot.gd"
## TASK_51 part A: a robot that plays L8-A «رقص نور» with the inputs a finger gives (walk, jump, hold to climb, the cloak,
## ⇄, ✦, the ritual's buttons): no teleporting. Only the REQUIRED purchase (the song badge) and the two elder cubs are owned.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l8a_bot.gd -- [--seed=N] [--way=hero|companion|helper]
##   [--nodeed] [--now8] [--noside] [--run]
## --way: the three ways of the ritual. --now8: the side stones are left dark. --run: runs past the sleepers once first.

const SY := 1600.0
const FY := 2640.0
const LY := 2300.0


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	Economy.add_coins(1000)
	Inventory.buy_tool("song_mark")
	Inventory.awaken("pilo_elder")
	Inventory.awaken("verdlin_elder")
	Pieces.grant("P7")
	await play()
	await unload()


func way() -> String:
	return String(args.get("way", "hero"))


func play() -> void:
	print("=== L8-A (seed %s, way %s, W8 %s, deed %s)" % [OS.get_environment("KEY_SEED"), way(), not args.has("now8"), not args.has("nodeed")])
	await start("ch01_l8_a")
	var coins0 := Economy.coins()
	await secs(0.5)
	await slope()
	var t1 := t
	await cave()
	var t2 := t
	await lair()
	var t3 := t
	await ritual()
	var t4 := t
	await show_and_out()
	var woke := 0
	for n in get_nodes_in_group("v6_antlet"):
		woke += int(n.wakes)
	ok(level._finished, "L8-A played to the end in %.0f s (slope %.0f, cave %.0f, lair %.0f, ritual %.0f, show %.0f): W8 %s, deed %s, hearts lost %d, woke %d, coins +%d" % [
		t, t1, t2 - t1, t3 - t2, t4 - t3, t - t4, Pieces.has("W8"), Deeds.has("song_stone"), level.lives_lost, woke, Economy.coins() - coins0])
	ok(level.defeats == 0, "no defeat (%d)" % level.defeats)
	ok(Pieces.has("W8") == (not args.has("now8")), "W8 is %s" % ("lit" if Pieces.has("W8") else "left dark"))
	ok(Deeds.has("song_stone") != args.has("nodeed"), "the deed (the song stone kept lit) is %s" % ("left" if args.has("nodeed") else "done"))
	ok(Inventory.aux() == "", "no optional purchase was used")
	print("  hits by: ", level.hits_by)


func slope() -> void:
	if dead:
		return
	if args.has("run"):                                        # running past wakes the first one: back to the start
		var first: Node2D = get_nodes_in_group("v6_antlet")[0]
		var time := 0.0
		while time < 6.0 and first.wakes == 0:
			level.control.run = 1.0
			await tick()
			time += 1.0 / 60.0
		level.control.run = 0.0
		check(first.wakes == 1 and level.v6.actor().global_position.x < 300.0, "a runner wakes it and starts again")
		await secs(2.0)
	await sneak(1640.0)


## walk softly; when the nearest sleeper stirs, stand still under the spread cloak until it sinks back
func sneak(to: float) -> void:
	var time := 0.0
	var hiding := false
	while time < 90.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if absf(a.global_position.x - to) < 30.0:
			break
		var alert := 0.0
		for n in get_nodes_in_group("v6_antlet"):
			alert = maxf(alert, float(n.alert))
		if not hiding and alert > 0.75:
			hiding = true
		elif hiding and alert < 0.15:
			hiding = false
		if hiding:
			level.control.run = 0.0
			if not a.cloak and absf(a.velocity.x) < 20.0 and a.is_on_floor():
				a.cloak = true                                   # (the skill button)
		else:
			a.cloak = false
			var near := false
			for n in get_nodes_in_group("v6_antlet"):
				near = near or a.global_position.distance_to(n.global_position) < float(n.radius()) + 60.0
			level.control.run = 0.36 if near else 1.0
			if near and absf(a.velocity.x) < 15.0 and a.is_on_floor() and Engine.get_process_frames() % 40 == 0:
				level.control.jump_power = 0.5
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(absf(level.v6.actor().global_position.x - to) < 60.0, "past the sleepers")


func cave() -> void:
	if dead:
		return
	if not args.has("noside") and not args.has("now8"):
		var side: Node2D = prop("v6_sidestones")
		for i in side.active:
			await to_stone(int(i), side)
	if not args.has("nodeed"):
		await down_to_floor()
		await job("has_oil_pot")
		await walk(3440.0, 20.0, "to the vine up into the lair")
		await up_vine(3440.0, LY, 1.0)
	else:
		await bridges()


## over the horn bridges to the lair's mouth; a fall only drops him to the cave floor (the vine brings him up)
func bridges() -> void:
	if dead:
		return
	if level.v6.actor().global_position.y > LY + 200.0:
		await walk(3440.0, 20.0, "to the vine up into the lair")
		await up_vine(3440.0, LY, 1.0)
		return
	await across(3520.0)


## run right, hopping from bridge to bridge (jumps at each far end)
func across(to: float) -> void:
	var time := 0.0
	while time < 20.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.global_position.x >= to and a.is_on_floor():
			break
		if a.global_position.y > FY - 40.0:
			break
		level.control.run = 1.0
		var ahead: float = level.floor_below(a.global_position.x + 60.0, a.global_position.y - 60.0) - a.global_position.y
		if a.is_on_floor() and ahead > 60.0:
			level.control.jump_power = 0.7
			level.control.jump_dir = 1.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	if level.v6.actor().global_position.y > FY - 60.0:
		await walk(3440.0, 20.0, "to the vine up into the lair")
		await up_vine(3440.0, LY, 1.0)


## off the ledge and down: standing on a swaying bridge it gives way under him (nothing is lost)
func down_to_floor() -> void:
	if dead or level.v6.actor().global_position.y > FY - 60.0:
		return
	var time := 0.0
	var still := 0.0
	while time < 25.0 and level.v6.actor().global_position.y < FY - 60.0:
		var a: HeroBody = level.v6.actor()
		var x := a.global_position.x
		level.control.run = 0.0
		var on_ledge := false                        # (the stone's ledge is solid: step off its side)
		for q in [[2190.0, 1430.0], [2590.0, 1650.0], [3280.0, 1870.0]]:
			on_ledge = on_ledge or (absf(x - float(q[0])) < 130.0 and absf(a.global_position.y - float(q[1])) < 20.0)
		if on_ledge:
			level.control.run = -1.0 if x > 2300.0 else 1.0
		elif a.is_on_floor() and x < 1700.0:
			level.control.run = 0.6
		still = still + 1.0 / 60.0 if a.is_on_floor() and level.control.run == 0.0 else 0.0
		if still > 1.6:                                  # (on a bridge's very end it does not give: a step aside)
			level.control.run = 0.5
			if still > 1.9:
				still = 0.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.actor().global_position.y > FY - 60.0, "down to the cave floor")


## a side stone on its ledge: from the slope's end down the bridges to the bridge under it, then up
func to_stone(i: int, side: Node2D) -> void:
	if dead:
		return
	var at: Vector2 = side.spot(i)
	# (the ways up: from the bridge under each ledge)
	var ways := [[[1900.0, 1700.0], [2030.0, 1560.0], [2180.0, 1430.0]], [[2300.0, 1830.0], [2390.0, 1740.0], [2590.0, 1650.0]], [[3000.0, 2100.0], [3110.0, 1990.0], [3280.0, 1870.0]]]
	if level.v6.actor().global_position.y > FY - 100.0:
		await up_vine(1700.0, SY, -1.0)
	var start_x: float = ways[i][0][0]
	await along(start_x, ways[i][0][1])
	await step_to(ways[i][1][0], ways[i][1][1])
	await step_to(ways[i][2][0], ways[i][2][1])
	await until(func():
		level.control.run = 0.0
		return side.lit.has(i), 4.0, "side stone %d lit" % i)


## along the main bridges until standing near x (at height y)
func along(x: float, y: float) -> void:
	var time := 0.0
	while time < 25.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and absf(a.global_position.x - x) < 45.0 and absf(a.global_position.y - y) < 40.0:
			break
		if a.global_position.y > FY - 40.0:
			await up_vine(1700.0, SY, -1.0)
			continue
		var dir := signf(x - a.global_position.x)
		level.control.run = dir * clampf(absf(x - a.global_position.x) / 120.0, 0.3, 1.0)
		var ahead: float = level.floor_below(a.global_position.x + dir * 60.0, a.global_position.y - 60.0) - a.global_position.y
		if a.is_on_floor() and ahead > 60.0 and absf(x - a.global_position.x) > 90.0:
			level.control.jump_power = 0.7
			level.control.jump_dir = dir
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(absf(level.v6.actor().global_position.x - x) < 90.0, "on the bridge under the ledge (%.0f)" % x)


## one jump to a place a little higher
func step_to(x: float, y: float) -> void:
	if dead:
		return
	var time := 0.0
	var jumped := false
	while time < 3.0:
		var a: HeroBody = level.v6.actor()
		if jumped and a.is_on_floor() and time > 0.25:
			break
		level.control.run = clampf((x - a.global_position.x) / 80.0, -1.0, 1.0)
		if not jumped and a.is_on_floor():
			level.control.jump_power = 1.0
			level.control.jump_dir = signf(x - a.global_position.x)
			jumped = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var e: HeroBody = level.v6.actor()
	check(absf(e.global_position.x - x) < 110.0 and e.global_position.y < y + 30.0, "up to %.0f,%.0f (at %.0f,%.0f)" % [x, y, e.global_position.x, e.global_position.y])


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
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < top + 60.0, "up by the vine at %.0f" % x)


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


func lair() -> void:
	if dead:
		return
	await helper_job_near("t1", "horn_propped")
	await walk(3880.0, 20.0, "to the root latch")
	await as_companion("pilo_elder", 1)
	await job("latch_open")
	await helper_job_near("f1", "note_heard")
	await job("stone_whole")


## the helper steps out beside the hero: walk it onto its job
func helper_job_near(post_id: String, flag: String) -> void:
	if dead:
		return
	if level.v6.party is PartyCall:
		await call_flag(flag)
		return
	var p: Party = level.v6.party
	var post: Dictionary = {}
	for q in p.posts:
		if String(q.d.id) == post_id:
			post = q
	await walk(post.node.global_position.x, 40.0, "the post " + post_id)
	await until(func(): return p.can_switch(), 8.0, "⇄ offered at " + post_id)
	level.v6.get_meta("hud").press_switch()
	await secs(0.1)
	check(p.is_switched(), "switched to " + p.actor_id())
	var n := task(flag)
	await walk(n.global_position.x, 30.0, "the helper to " + flag, 8.0)
	await until(func(): return n.done, 8.0, "done: " + flag)
	if p.is_switched():
		level.v6.get_meta("hud").press_switch()
	await secs(0.2)


func ritual() -> void:
	if dead:
		return
	var time := 0.0
	while time < 15.0 and get_nodes_in_group("arena").is_empty():
		level.control.run = 1.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var arenas := get_nodes_in_group("arena")
	check(arenas.size() == 1, "the ritual begins")
	if dead:
		return
	var a: Ritual = arenas[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ritual " + OS.get_environment("KEY_SEED"))
	var aim := {}
	time = 0.0
	var last_round := -1
	while is_instance_valid(a) and not a.is_queued_for_deletion() and time < 240.0:
		if a.state == "play":
			if a.round_i != last_round:
				last_round = a.round_i
				if way() == "companion":
					a.do_companion()                       # Pilo's beats ...
					a.do_swap()
					a.do_companion()                       # ... and Verdlin's wall
				elif way() == "helper":
					a.do_song()
					a.do_helper()
			elif way() == "companion" and a.wall_left == 0 and a.wall_cool <= 0.0:
				a.do_companion()
			var nb: Dictionary = a.next_beat()
			if not nb.is_empty() and not nb.hit:
				var id := "%d-%d-%d" % [a.round_i, nb.n, a.ritual.retries]
				if not aim.has(id):                          # a good but human hand: early or late by up to 0.14 s, one in ten missed
					aim[id] = 99.0 if rng.randf() < 0.1 else rng.randf_range(-0.14, 0.14)
				if a.clock >= float(nb.t) + float(aim[id]) and float(aim[id]) < 9.0:
					a.strike(String(nb.inst))
					aim[id] = 99.0
		await tick()
		time += 1.0 / 60.0
		if is_instance_valid(a):
			last_stats = a.ritual.duplicate()
	await secs(0.5)
	check(level.v6.has("ritual_done"), "the three rounds of light (%.0f s: %s)" % [time, str(last_stats)])


var last_stats := {}


func show_and_out() -> void:
	if dead:
		return
	await walk(4720.0, 60.0, "under the horns")
	await until(func():
		level.control.run = 0.0
		return level.v6.has("horns_lit"), 14.0, "the horns light up")
	ok(int(level.companion.call("current_form")) == 3, "elder Pilo's third evolution (form %d)" % level.companion.call("current_form"))
	if not args.has("nodeed"):
		await job("stone_oil")
	await finish_line(5180.0)
