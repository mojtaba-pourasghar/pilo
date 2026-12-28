extends "res://tests/v6_base.gd"
## TASK_45 row 7: a robot that plays level 2 from start to exit with the inputs a finger gives (walk, jump, dive, ⇄, stay /
## come, the arena's stick and buttons) - no teleporting. It prints every stop and fails when a step times out.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/v6_bot.gd -- [--seed=N] [--fox=1|2|3] [--only=a|b] [--nodeed] [--now2]
## Without --only it plays A and then B with what A left (the deed, W2). --nodeed: B without the wedges' deed (W2 kept).
## --nop: without the L1 pieces; --party=alone|with_helper|with_companion: whose buttons are pressed in the arenas.
## --now2: B without W2 (it must stop at the closed middle span with the «trace of time» window).

var args := {}
var t := 0.0
var dead := false              ## a step failed: the rest of this level is skipped
var hits_taken := 0


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	if args.has("nop"):                                            # without the L1 pieces (P1 / Q1): the lock, then "take it"
		OS.set_environment("NO_AUTO", "1")
	if args.has("fox"):
		OS.set_environment("FOX_STAGE", String(args.fox))
	Economy.add_coins(1000)
	Inventory.buy_tool("wedge_rope_kit")
	Inventory.awaken("pilo_elder")
	var env_level := OS.get_environment("LEVEL")                   # (tools/baseline_check.py names one level)
	var only := String(args.get("only", env_level.right(1) if env_level.begins_with("ch01_l2") else ""))
	if only != "b":
		await play_a()
	if only != "a":
		if args.has("nodeed"):
			DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
		if args.has("now2"):
			Pieces.clear()
		elif only == "b":
			Pieces.grant("W2")
			if not args.has("nodeed"):
				Deeds.set_done("bridge_wedges")
		await play_b()
	await unload()


# ------------------------------------------------------------------------------------------------ level A
func play_a() -> void:
	print("=== L2-A (seed %s)" % OS.get_environment("KEY_SEED"))
	await start("ch01_l2_a")
	await call_job("a1", ["s1_beam"])
	await gather(1960.0)
	await call_job("a2", ["s2_platform"])
	await gather(3900.0)
	await call_job("a3", ["w2_stones"])
	await job("w2_done")
	await gather(4900.0)
	await call_job("a5", ["s5_pan"])
	await gather(5590.0)
	await call_job("ap", ["a_crack"])
	for spec in [["sun", 5130.0], ["moon", 5420.0]]:
		var basket := prop("v6_basket", func(d): return String(d.mark) == String(spec[0]))
		for i in 6:
			if dead or basket.count >= int(basket.d.need):
				break
			await walk(float(spec[1]) - 130.0, 30.0, "step back from the basket")
			await walk(float(spec[1]), 30.0, "basket " + String(spec[0]))
			await until(func(): return basket.count >= int(basket.d.need), 1.6, "", true)
		check(level.v6.has(String(spec[0]) + "_ok"), "the %s basket holds its %d stones" % [spec[0], int(basket.d.need)])
	await guardian()
	await gather(6900.0)
	await job("wedge_a")
	await job("wedge_b")
	await finish_line(8000.0)
	ok(level._finished and Deeds.has("bridge_wedges") and Pieces.has("W2") and Pieces.has("P2"),
		"L2-A played to the end in %.0f s: deed %s, W2 %s, P2 %s, hearts lost %d" % [t, Deeds.has("bridge_wedges"), Pieces.has("W2"), Pieces.has("P2"), level.lives_lost])
	print("  hits by: ", level.hits_by)


# ------------------------------------------------------------------------------------------------ level B
func play_b() -> void:
	print("=== L2-B (seed %s, deed %s, W2 %s)" % [OS.get_environment("KEY_SEED"), Deeds.has("bridge_wedges"), Pieces.has("W2")])
	await start("ch01_l2_b")
	var falls_before: int = level.lives_lost
	await call_job("b1", ["b_rope"])
	var reed := prop("l1_reed")
	await walk(reed.position.x, 30.0, "the reed")
	await call_job("p1", ["b_plate1"])
	await walk(2520.0, 40.0, "over the span Pilo locked")
	await call_job("p2", ["b_pipe"])
	if not Pieces.has("W2"):
		var time := 0.0
		while time < 8.0 and get_nodes_in_group("trace_window").is_empty():
			level.control.run = 1.0
			await tick()
			time += 1.0 / 60.0
		level.control.run = 0.0
		await secs(1.0)
		var w := get_nodes_in_group("trace_window")
		ok(w.size() == 1 and level.hero.global_position.x < 2910.0, "without W2 B stops at the middle span and offers the way to the past")
		return
	if not Deeds.has("bridge_wedges"):
		await call_job("p2b", ["b_plate2"])
	await walk(3550.0, 40.0, "over the middle span")
	await call_job("p3", ["b_knot", "b_plate3"])
	await walk(4470.0, 40.0, "over the last span")
	await weight_rope()
	await walk(4640.0, 40.0, "past the fallen weight")
	await gather_b()
	await call_job("b3", ["b_light"])
	await guardian()
	await call_job("b6", ["b_sling"])
	var piece := prop("v6_item", func(d): return String(d.id) == "clockpiece")
	await walk(piece.global_position.x, 30.0, "the clock piece")
	check(level.v6.has("got_piece"), "the clock piece is taken: the bridge starts to fall")
	await walk(7880.0, 30.0, "run over the falling bridge", 14.0)
	await job("b_escaped")
	await finish_line(8600.0)
	ok(level._finished, "L2-B played to the end in %.0f s (deed %s): hearts lost %d, spans fallen %d" % [t, Deeds.has("bridge_wedges"), level.lives_lost - falls_before, fallen()])
	print("  hits by: ", level.hits_by)
	ok(Pieces.has("Q2"), "Q2 (the fish hatch key) was found on the way")


func gather_b() -> void:
	var q := prop("v6_piece", func(d): return String(d.id) == "Q2")
	if q != null and not Pieces.has("Q2"):
		await fetch(q, "Q2")


func fallen() -> int:
	var n := 0
	for s in get_nodes_in_group("v6_span"):
		n += s.falls
	return n


## the ranged role: an arrow cuts the weight's rope
func weight_rope() -> void:
	if dead:
		return
	await walk(4460.0, 20.0, "before the weight rope")
	var time := 0.0
	while time < 8.0 and not level.v6.has("b_weight"):
		if Engine.get_process_frames() % 30 == 0:
			level.control.fire = true
		await tick()
		time += 1.0 / 60.0
	check(level.v6.has("b_weight"), "an arrow cuts the weight rope")


## a span with a plate: stand so that Pilo is on the plate, say "stay", cross, say "come"
func cross(plate: float, far: float) -> void:
	if dead:
		return
	var span := prop("v6_span", func(d): return d.has("plate") and absf(float(d.plate) - plate) < 1.0)
	if span.held():
		await walk(far, 40.0, "over the firm span")
		return
	await walk(plate + 118.0, 14.0, "beside the plate")
	await until(func(): return absf(level.companion.global_position.x - plate) < 80.0, 4.0, "Pilo comes onto the plate")
	level.v6.get_meta("hud").press_order()
	await walk(far, 40.0, "over the span held by Pilo")
	level.v6.get_meta("hud").press_order()
	await secs(0.6)


# ------------------------------------------------------------------------------------------------ the steps
func start(id: String) -> void:
	dead = false
	t = 0.0
	await load_level(id)


func check(cond: bool, what: String) -> void:
	if dead:
		return
	if cond:
		print("  · %s (t=%.0f, x=%.0f)" % [what, t, level.v6.actor().global_position.x])
	else:
		dead = true
		ok(false, what + " (t=%.0f, x=%.0f, y=%.0f)" % [t, level.v6.actor().global_position.x, level.v6.actor().global_position.y])


func tick() -> void:
	await process_frame
	t += 1.0 / 60.0


## walk (or swim) the acting body to x; hops over what blocks it
var no_air_hop := false        ## (L3-A lower way: holding the stick he slides down a wall: no wall kick back up)


func walk(x: float, tol := 30.0, what := "", limit := 25.0) -> void:
	if dead:
		return
	var time := 0.0
	var stuck := 0.0
	var hop := 0.0
	while time < limit:
		var lock := get_nodes_in_group("trace_window")
		if args.has("nop") and lock.size() > 0 and lock[0].call("_only_given"):
			print("  · the L1 piece is missing: taken from the nest at the lock")
			lock[0].call("_go")
		var a: HeroBody = level.v6.actor()
		var dx := x - a.global_position.x
		if absf(dx) <= tol and (a.is_on_floor() or a.swimming):
			level.control.run = 0.0
			await tick()
			return
		var dir := signf(dx)
		level.control.run = dir * clampf(absf(dx) / 140.0, 0.25, 1.0)
		stuck = stuck + 1.0 / 60.0 if absf(a.velocity.x) < 25.0 else 0.0
		hop = maxf(0.0, hop - 1.0 / 60.0)
		var drop: float = level.floor_below(a.global_position.x + dir * 70.0, a.global_position.y - 120.0) - a.global_position.y
		if hop <= 0.0 and (stuck > 0.2 or (a.swimming and stuck > 0.05)) and not (no_air_hop and not a.is_on_floor() and not a.swimming):
			level.control.jump_power = 1.0
			level.control.jump_dir = dir
			hop = 0.45
		elif hop <= 0.0 and a.is_on_floor() and drop > 170.0 and drop < 1e7 and a.velocity.x * dir > 300.0 and level.level_id == "ch01_l2_a" and a.global_position.x < 1900.0:
			level.control.jump_power = 1.0
			hop = 0.6
		_strike(a, dir)
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(false, "walking to %.0f (%s)" % [x, what])


## a small one in the way: the fire button, as a player would (the hammer is short, the bow long)
func _strike(a: HeroBody, dir: float) -> void:
	if a.swimming or Engine.get_process_frames() % 12 != 0:
		return
	for c in level.get_children():
		if c is Enemy and not (c is Enemy.Shot):
			var dx: float = (c.global_position.x - a.global_position.x) * dir
			if dx > 0.0 and dx < (420.0 if a.ranged else 170.0) and absf(c.global_position.y - a.global_position.y) < 120.0:
				level.control.fire = true


func until(cond: Callable, limit: float, what: String, quiet := false) -> void:
	if dead:
		return
	var time := 0.0
	level.control.run = 0.0
	while time < limit and not cond.call():
		await tick()
		time += 1.0 / 60.0
	if not quiet:
		check(cond.call(), what)


## a thing lying somewhere: walk to it; a deep one is dived to
func fetch(n: Node2D, what: String) -> void:
	if dead:
		return
	var at: Vector2 = n.global_position
	await walk(at.x, 40.0, what)
	var time := 0.0
	while time < 8.0 and not bool(n.get("taken")) and not dead:
		var a: HeroBody = level.v6.actor()
		level.control.run = signf(at.x - a.global_position.x) * (0.4 if absf(at.x - a.global_position.x) > 20.0 else 0.0)
		if a.swimming and at.y > a.global_position.y + 30.0 and Engine.get_process_frames() % 12 == 0:
			level.control.drop = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(bool(n.get("taken")), "picked up " + what)


## everything to carry that lies before x_max, nearest first
func gather(x_max: float) -> void:
	while not dead:
		var best: Node2D = null
		var a: HeroBody = level.v6.actor()
		for c in level.get_children():
			var d: Variant = c.get("d")
			if d is Dictionary and String(d.get("type", "")) in ["v6_item", "v6_piece"] and not bool(c.get("taken")) and c.global_position.x < x_max \
					and level.v6.all_of(d.get("needs", [])):
				if best == null or absf(c.global_position.x - a.global_position.x) < absf(best.global_position.x - a.global_position.x):
					best = c
		if best == null:
			return
		await fetch(best, String(best.d.id))


## the hero's (or Pilo's) own job: walk to it and rest until it is done
func job(flag: String) -> void:
	if dead:
		return
	var n := task(flag)
	if level.v6.has(flag):
		return
	if level.v6.party is PartyCall:                   # step 130: another's job: he is called for it
		for m in get_nodes_in_group("v6_task"):
			if String(n.d.get("who", "hero")) != "hero" and String(m.d.flag) == flag and String(m.d.get("who", "hero")) == "hero":
				n = m
		if String(n.d.get("who", "hero")) != "hero":
			await call_flag(flag)
			return
	await walk(n.global_position.x, 30.0, "job " + flag)
	await until(func(): return n.done, 8.0, "done: " + flag)


## step 130: the call that has this job ("letter": only a call whose id begins so: two of them may know the same job)
func call_flag(flag: String, letter := "") -> void:
	for q in level.v6.party.posts + level.v6.party.pal.posts:
		if (q.d.get("jobs", []) as Array).has(flag) and (letter == "" or String(q.d.id).begins_with(letter)):
			await call_job(String(q.d.id), q.d.jobs)
			return
	check(false, "a call for " + flag)


## step 130: a call of a thing that takes his power by itself ("ask"): walk there, call, onto it, the power button, back
func call_ask(id: String, at := INF, when := Callable()) -> void:
	if dead:
		return
	var p: PartyCall = level.v6.party
	var c: Dictionary = {}
	for q in p.posts + p.pal.posts:
		if String(q.d.id) == id:
			c = q
	if p.pal.posts.has(c):
		await pal_job(c, when)
		return
	if absf(level.v6.actor().global_position.x - p.place(c).x) > float(c.d.zone) - 20.0:
		await walk(p.place(c).x, 40.0, "the work place " + id)
	await until(func(): return p.can_switch() and String(p.near_post().d.id) == id, 8.0, "%s can be called (%s)" % [String(c.d.who), id])
	if dead:
		return
	level.v6.get_meta("hud").press_switch()
	await until(func(): return p.phase == "work", 4.0, "%s came in and has the game" % String(c.d.who))
	await walk(at if at < INF else p.place(c).x, 24.0, "%s to its place" % String(c.d.who), 14.0)
	await secs(0.3)
	if when.is_valid():
		await until(when, 4.0, "", true)
	level.control.fire = true
	await secs(0.4)
	level.v6.get_meta("hud").press_switch()
	await until(func(): return level.v6.actor() == level.hero and p.leaving.is_empty(), 4.0, "%s left the scene" % String(c.d.who))


## step 129 (Q174): walk to the work place, call the companion of that work, play him (walk, his power button), switch back
func call_job(id: String, flags: Array) -> void:
	if dead:
		return
	var p: PartyCall = level.v6.party
	var c: Dictionary = {}
	for q in p.posts + p.pal.posts:
		if String(q.d.id) == id:
			c = q
	if p.pal.posts.has(c):
		await pal_job(c)
		return
	await walk(p.place(c).x, 40.0, "the work place " + id)
	await until(func(): return p.can_switch() and String(p.near_post().d.id) == id, 8.0, "%s is asked for (%s)" % [String(c.d.who), id])
	if dead:
		return
	var stood: Vector2 = level.hero.global_position
	level.v6.get_meta("hud").press_switch()
	await until(func(): return p.phase == "work", 4.0, "%s came in and has the game" % String(c.d.who))
	await secs(0.4)                       # (he comes to a stand first: where he stands is measured after his last step)
	for flag in flags:
		var n := task(String(flag))
		var r := float(n.d.get("r", 95.0))
		if absf(n.global_position.x - level.v6.actor().global_position.x) > r - 25.0:
			await walk(n.global_position.x + signf(level.v6.actor().global_position.x - n.global_position.x) * minf(r - 40.0, 60.0), 24.0, "%s to %s" % [String(c.d.who), flag], 14.0)
		await secs(0.3)
		level.control.fire = true
		await until(func(): return n.done, 6.0, "done: " + String(flag))
	check(p.finished(c) and p.prompt() == Strings.t("call_back") % p.hero_name(), "the message says: switch to the hero")
	check(level.hero.global_position.distance_to(stood) < 12.0, "the hero stood safe where he was")
	level.v6.get_meta("hud").press_switch()
	await until(func(): return level.v6.actor() == level.hero and p.leaving.is_empty(), 4.0, "%s left the scene" % String(c.d.who))


## step 132 (Q180 row 2): the work of an animal: the hero walks to the place, the companion button glows, one press; it goes there itself,
## does the job and comes back, and the player keeps the hero all the time
func pal_job(c: Dictionary, when := Callable()) -> void:
	var p: PartyCall = level.v6.party
	var id := String(c.d.id)
	if absf(level.v6.actor().global_position.x - p.place(c).x) > 60.0 or absf(level.v6.actor().global_position.y - p.place(c).y) > 150.0:
		await walk(p.place(c).x, 50.0, "the work place " + id)
	await until(func(): return String(p.pal.near().get("d", {}).get("id", "")) == id and p.pal.glows(), 8.0, "the button of %s glows (%s)" % [String(c.d.who), id])
	if when.is_valid():
		await until(when, 4.0, "", true)
	if dead:
		return
	level.v6.get_meta("hud").press_companion()
	check(level.v6.actor() == level.hero and not p.is_switched(), "the player keeps the hero")
	await until(func(): return p.pal.at_work.is_empty(), 12.0, "%s did its work by itself (%s)" % [String(c.d.who), id])
	if not c.d.has("ask"):
		check(p.finished(c), "the work of %s is done (%s)" % [String(c.d.who), id])


func helper_job(post_id: String, flag: String) -> void:
	if dead:
		return
	if level.v6.party is PartyCall:
		await call_flag(flag, post_id.left(1))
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
	if String(n.d.who) != p.actor_id():
		check(false, "the wrong helper at " + post_id)
		return
	if absf(n.global_position.x - post.node.global_position.x) > float(n.d.get("r", 95.0)):
		await walk(n.global_position.x, 40.0, "helper to " + flag, 8.0)
	await until(func(): return n.done, 8.0, "done: " + flag)
	if p.is_switched():
		level.v6.get_meta("hud").press_switch()
	await secs(0.2)


## walk up to the guardian and fight the arena with its stick and buttons
func guardian() -> void:
	if dead:
		return
	var door := prop("v6_arena")
	var time := 0.0
	while time < 30.0 and get_nodes_in_group("arena").is_empty():
		var a: HeroBody = level.v6.actor()
		var dx := door.global_position.x - 180.0 - a.global_position.x
		level.control.run = signf(dx) if absf(dx) > 30.0 else 0.0
		if absf(a.velocity.x) < 20.0 and absf(dx) > 30.0 and Engine.get_process_frames() % 30 == 0:
			level.control.jump_power = 1.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	var arenas := get_nodes_in_group("arena")
	check(arenas.size() == 1, "the arena begins")
	if dead:
		return
	var arena: Arena = arenas[0]
	arena.manual = true
	time = 0.0
	var hearts := 6
	var spent: Array = [0.0, 0.0, 0.0, 0.0]                    # (Q168: seconds in each phase, for the report)
	var seen: Dictionary = {}
	while is_instance_valid(arena) and not arena.is_queued_for_deletion() and time < 400.0:
		spent[clampi(int(arena.phase) - 1, 0, 3)] += 1.0 / 60.0
		seen = arena.stats
		arena_drive(arena, String(args.get("party", "win")))
		arena.step(1.0 / 60.0)
		hearts = int(arena.hero().hp)
		await tick()
		time += 1.0 / 60.0
	await secs(0.3)
	print("  arena phases (s): %.0f / %.0f / %.0f, chains %d, patterns %d, hits %d" % [spent[0], spent[1], spent[2],
		(seen.get("chain_log", []) as Array).size(), int(seen.get("attacks", 0)), int(seen.get("hero_hits", 0))])
	check(door.freed, "the guardian is freed in the arena (%.0f s, hearts left %.1f)" % [time, hearts / 2.0])


func finish_line(x: float) -> void:
	if dead:
		return
	var time := 0.0
	while time < 25.0 and not level._finished:
		level.control.run = 1.0
		var a: HeroBody = level.v6.actor()
		if absf(a.velocity.x) < 20.0 and Engine.get_process_frames() % 30 == 0:
			level.control.jump_power = 1.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level._finished, "through the way out at %.0f" % x)
