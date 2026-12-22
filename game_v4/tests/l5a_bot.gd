extends "res://tests/v6_bot.gd"
## TASK_48 part A: a robot that plays L5-A «آب تا نهال» from the spring to the watered sapling with the inputs a finger gives
## (walk, jump, hold to climb, the hammer button, ⇄, ✦, the arena's stick and buttons): no teleporting. It reads only what a
## player sees: where the water runs and where it drips, Fenwyl's light trail, a crow opening its wings, the glowing sluice, a
## fish's turn. Only the REQUIRED purchase (the gutter maker) and the elder cub are owned: no optional purchase, no aux, no
## optional helper (V7 Done 2).
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l5a_bot.gd -- [--seed=N] [--nodeed] [--nop4] [--way=fenwyl|trial]
##   [--arena=tamrel|fenwyl] [--down=slide|vine|rocks] [--nokit]
## --nop4: without P4 (from L4-A): A still ends, W5 cannot be made. --way: the gutters and the channels by Fenwyl's reading
## (default) or by trial and error (the drips). --arena: the helper chosen at the arena gate (H8). --down: which of the three
## ways down to the middle floor. --nokit: the gutter maker is not bought: the role gate at the spring must stop him.


func run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	OS.set_environment("NO_AUX", "1")
	Economy.add_coins(1000)
	if not args.has("nokit"):
		Inventory.buy_tool("gutter_kit")
	Inventory.awaken("pilo_elder")
	if not args.has("nop4"):
		Pieces.grant("P4")
	await play_l5a()
	await unload()


func way() -> String:
	return String(args.get("way", "fenwyl"))


func play_l5a() -> void:
	print("=== L5-A (seed %s, P4 %s, deed %s, way %s, arena %s, down %s)" % [OS.get_environment("KEY_SEED"), Pieces.has("P4"), not args.has("nodeed"), way(), args.get("arena", "tamrel"), args.get("down", "slide")])
	await start("ch01_l5_a")
	var coins0 := Economy.coins()
	await secs(0.5)
	check(int(level.companion.stage) == 2 and int(level.companion.call("form_count")) == 2, "the entry card's gift: the elder cub is at evolution 2 (two forms)")
	await walk(380.0, 30.0, "to the gutter maker")
	if args.has("nokit"):
		var kit := task("kit_out")
		await until(func(): return kit.why == "tool", 3.0, "role gate: without the gutter maker the job says what it needs (why=tool)")
		var tt := 0.0
		while tt < 3.0:                                   # he tries to go on: the gate holds him
			level.control.run = 1.0
			await tick()
			tt += 1.0 / 60.0
		level.control.run = 0.0
		check(level.v6.actor().global_position.x < 470.0, "the gate before the gutters stays shut without the gutter maker")
		ok(not level.v6.has("w1"), "L5-A without the gutter maker stops at the role gate (and its job offers the shop)")
		return
	await until(func(): return task("kit_out").done, 4.0, "done: kit_out (the gutter maker is out)")
	# ---------------------------------------------------------------- S1 the lesson
	var g1 := net("g1")
	await solve(g1, "trial", 40.0)
	await walk(1300.0, 40.0, "down to the upper floor")
	# ---------------------------------------------------------------- S2 the upper floor
	await helper_job("t1", "s2_posts")
	var g2 := net("g2")
	if way() == "fenwyl":
		await helper_job("f1", "g2_read")
		check(g2.trail_t > 0.0 and not g2.trail.is_empty(), "Fenwyl's light trail shows the turn of each gutter (%d glowing)" % g2.trail.size())
		_seen_trail = g2.trail.duplicate()
	await solve(g2, way(), 150.0)
	print("  · the hill: layout %d, %d set, %d turns, %d knocked by crows, %d crows scared, %d spills" % [g2.layout, g2.sets, g2.turns, g2.knocked, _scared(), g2.spills])
	await down_to_mid()
	# ---------------------------------------------------------------- S3 the middle floor
	await wheel()
	await channels()
	if Pieces.has("P4"):
		await flower()
	await walk(3940.0, 30.0, "to the root flap over the cave")
	await until(func(): return level.v6.has("w3"), 1.0, "the root flap is open (the right channel's water)")
	await cave()
	# ---------------------------------------------------------------- S6 the yard
	await arena_gate()
	await guardian()
	check(Inventory.material("iron") >= 1, "the yard's guardian gave iron")
	# ---------------------------------------------------------------- S7 the sapling
	await walk(7300.0, 40.0, "to the sapling")
	await until(func(): return level.v6.has("sap_wet"), 3.0, "the water reaches the sapling (the right channel and the open hatch)")
	if int(level.v6.carry.get("pollen", 0)) > 0:
		await job("pollen_in")
	if not args.has("nodeed"):
		await helper_job("t2", "deed_fence")
	await finish_line(8250.0)
	ok(level._finished, "L5-A played to the end in %.0f s: deed %s, W5 %s, P4 %s, P5 %s, hearts lost %d, coins +%d, way %s, arena %s" % [t, Deeds.has("root_fence"), Pieces.has("W5"), Pieces.has("P4"), Pieces.has("P5"), level.lives_lost, Economy.coins() - coins0, way(), String(args.get("arena", "tamrel"))])
	print("  hits by: ", level.hits_by)
	if args.has("nop4"):
		ok(level._finished and not Pieces.has("W5"), "without P4 A ends and W5 is left undone")
	else:
		ok(Pieces.has("W5"), "W5: the old flower's pollen poured at the sapling")
	ok(Pieces.has("P5"), "P5 (the mushroom seed) found in the root cave")
	ok(Deeds.has("root_fence") != args.has("nodeed"), "the deed (Tamrel's root fence) is %s" % ("left" if args.has("nodeed") else "done"))
	ok(not Inventory.owns_helper("zago") and Inventory.aux() == "", "no optional purchase was used (no Zago, no aux)")


## ------------------------------------------------------------------------------------------------ the gutters
var _seen_trail := {}


func net(id: String) -> Node2D:
	return prop("v6_gutters", func(d): return String(d.get("id", "")) == id)


func _scared() -> int:
	var n := 0
	for c in get_nodes_in_group("v6_crow"):
		n += int(c.scared)
	return n


## what the player sees of the water: through to the end (a lot), how far it runs, where it drips
func _seen(g: Node2D) -> int:
	var r: Dictionary = g.result
	var wet := {}
	for c in r.cells:
		wet["%d,%d" % [c[0], c[1]]] = true
	return (1000 if r.reached else 0) + 10 * wet.size() - (r.drips as Array).size()


func _slots(g: Node2D) -> Array:
	var out: Array = []
	for r in g.cells.size():
		for c in g.cols():
			if g.is_slot(c, r):
				out.append(Vector2i(c, r))
	return out


## the gutter to work on next: one that lies off its place first; then (Fenwyl) one not yet turned as the trail showed, or
## (trial) one the water reaches or drips at, in the order the water meets them
func _next(g: Node2D, mode: String, tried: Dictionary) -> Vector2i:
	for s in _slots(g):
		if not bool(g.placed[s.y][s.x]):
			return s
	if mode == "fenwyl" and not _seen_trail.is_empty():
		for s in _slots(g):
			var key := "%d,%d" % [s.x, s.y]
			if _seen_trail.has(key) and V6Gutter.sides_of(String(g.cells[s.y][s.x]), int(g.rots[s.y][s.x])) != V6Gutter.sides_of(String(g.cells[s.y][s.x]), int(_seen_trail[key])):
				return s
		return Vector2i(-1, -1)
	var near: Array = []
	for c in g.result.cells:
		near.append(Vector2i(int(c[0]), int(c[1])))
	for dr in g.result.drips:
		near.append(Vector2i(int(dr[0]), int(dr[1])))
	for s in near:
		if s.x >= 0 and s.y >= 0 and s.y < g.cells.size() and s.x < g.cols() and g.is_slot(s.x, s.y) and not tried.has(s):
			return s
	return Vector2i(-1, -1)


## set and turn the gutters of a network until the water runs through it (crows: scared off with the hammer when they open
## their wings near him; a knocked gutter is set again)
func solve(g: Node2D, mode: String, limit: float) -> void:
	if dead:
		return
	var time0 := t
	var tried := {}
	while t - time0 < limit and not dead and not level.v6.has(String(g.d.flag)):
		var s := _next(g, mode, tried)
		if s.x < 0:
			tried.clear()                                # (trial: every gutter tried this round; another round)
			s = _next(g, mode, tried)
			if s.x < 0:
				s = _slots(g)[randi() % _slots(g).size()]
		await _stand_at(g, s)
		if dead:
			return
		if not bool(g.placed[s.y][s.x]):
			await _hold_still(func(): return bool(g.placed[s.y][s.x]), 3.0)
			continue
		if mode == "fenwyl" and not _seen_trail.is_empty():
			var key := "%d,%d" % [s.x, s.y]
			var want := V6Gutter.sides_of(String(g.cells[s.y][s.x]), int(_seen_trail.get(key, 0)))
			for k in 4:
				if V6Gutter.sides_of(String(g.cells[s.y][s.x]), int(g.rots[s.y][s.x])) == want or not bool(g.placed[s.y][s.x]):
					break
				await _blow(g)
			continue
		# trial and error: turn it and watch the water; keep the first turn that takes it further, else all the way round
		var before := _seen(g)
		var better := false
		for k in 4:
			if not bool(g.placed[s.y][s.x]) or level.v6.has(String(g.d.flag)):
				break
			await _blow(g)
			if _seen(g) > before:
				better = true
				break
		tried[s] = true
		if better:
			tried.clear()
			tried[s] = true
	check(level.v6.has(String(g.d.flag)), "the water runs through %s (%d turns, %d set, %d knocked, %d spills, %.0f s)" % [g.d.id, g.turns, g.sets, g.knocked, g.spills, t - time0])


## stand where that gutter place is in reach: the floor under a bottom-row place, the stepping board under a top-row one
func _stand_at(g: Node2D, s: Vector2i) -> void:
	var at: Vector2 = g.at_cell(s.x, s.y)
	var a: HeroBody = level.v6.actor()
	var stand_y: float = level.floor_below(at.x, at.y + 20.0)
	if absf(a.global_position.x - at.x) < 24.0 and absf(a.global_position.y - stand_y) < 20.0 and a.is_on_floor():
		return
	if stand_y < a.global_position.y - 40.0:
		await climb_to(at.x, stand_y)
	else:
		if a.global_position.y < stand_y - 40.0 and absf(a.global_position.x - at.x) < 120.0:
			level.control.drop = true                   # (down through the stepping board)
			await secs(0.4)
		await walk(at.x, 18.0, "to the gutter %d,%d" % [s.x, s.y], 8.0)
	await _settle()


func _settle() -> void:
	var time := 0.0
	while time < 1.0 and not dead:
		var a: HeroBody = level.v6.actor()
		level.control.run = 0.0
		_guard_crows()
		await tick()
		time += 1.0 / 60.0
		if a.is_on_floor() and absf(a.velocity.x) < 10.0 and time > 0.15:
			return


## standing still (the gutter is set while he holds still beside it)
func _hold_still(cond: Callable, limit: float) -> void:
	var time := 0.0
	while time < limit and not cond.call() and not dead:
		level.control.run = 0.0
		_guard_crows()
		await tick()
		time += 1.0 / 60.0


## one hammer blow at the gutter in front of him
func _blow(g: Node2D) -> void:
	var n: int = g.turns
	level.control.fire = true
	var time := 0.0
	while time < 0.5 and g.turns == n:
		await tick()
		time += 1.0 / 60.0
	await secs(0.25)                                     # (he looks where the water goes now)
	_guard_crows()


## a crow near him opens its wings: a blow toward it (the hammer scares it off)
func _guard_crows() -> void:
	var a: HeroBody = level.v6.actor()
	for c in get_nodes_in_group("v6_crow"):
		if String(c.state) in ["wings", "dive"] and (c.rig.global_position as Vector2).distance_to(a.global_position + Vector2(0, -60)) < 260.0:
			a.facing = signf(c.rig.global_position.x - a.global_position.x) if absf(c.rig.global_position.x - a.global_position.x) > 4.0 else a.facing
			level.control.fire = true
			return


## ------------------------------------------------------------------------------------------------ the three ways down
func down_to_mid() -> void:
	if dead:
		return
	var how := String(args.get("down", "slide"))
	match how:
		"slide":
			await _over_thorns()
			await walk(2380.0, 30.0, "to the top of the water chute")
			check(level.v6.has("w2"), "the chute is wet (the gutters carry water)")
			await walk(3000.0, 60.0, "down the water slide", 10.0)
		"vine":
			await _over_thorns()
			await walk(2172.0, 12.0, "to the edge of hole 1 (the vine hangs in it)")
			var time := 0.0
			var caught := false
			while time < 12.0:
				var a: HeroBody = level.v6.actor()
				if a.global_position.y > 1650.0 and a.is_on_floor():
					break
				caught = caught or a.climbing
				level.control.holding = not caught           # a finger toward the vine catches it; let go: he slides down
				level.control.run = 0.4 if not caught else 0.0
				await tick()
				time += 1.0 / 60.0
			level.control.holding = false
			level.control.run = 0.0
			check(caught, "the hero caught the vine in hole 1")
			check(level.v6.actor().global_position.y > 1650.0, "down the vine through hole 1")
		"rocks":
			await _over_thorns()
			for p in [[2300.0, 1000.0], [2360.0, 1320.0], [2485.0, 1500.0], [2620.0, 1700.0]]:
				await _hop_to(p[0], p[1])
			check(level.v6.actor().global_position.y > 1650.0, "down the rock jumps through hole 2")
	await walk(2900.0, 40.0, "along the middle floor")


## OB53: the thorn root at the slab's west end (its red line shows): a jump over it
func _over_thorns() -> void:
	if dead:
		return
	await walk(1990.0, 20.0, "before the thorn root's red line")
	var time := 0.0
	level.control.jump_power = 1.0
	level.control.jump_dir = 1.0
	while time < 1.5:
		level.control.run = 1.0
		await tick()
		time += 1.0 / 60.0
		if time > 0.3 and level.v6.actor().is_on_floor():
			break
	level.control.run = 0.0
	check(level.v6.actor().global_position.x > 2140.0 and int(level.hits_by.get("pit", 0)) == 0, "over the thorn root")


## a jump (or a step) onto the ledge at x, y below or beside him
func _hop_to(x: float, y: float) -> void:
	if dead:
		return
	var time := 0.0
	var jumped := false
	while time < 4.0:
		var a: HeroBody = level.v6.actor()
		if a.is_on_floor() and absf(a.global_position.y - y) < 24.0 and absf(a.global_position.x - x) < 40.0:
			break
		var dx := x - a.global_position.x
		level.control.run = signf(dx) * clampf(absf(dx) / 100.0, 0.2, 0.8) if absf(dx) > 12.0 else 0.0
		if not jumped and a.is_on_floor() and absf(dx) > 60.0 and y < a.global_position.y + 24.0:   # up or across: a jump; down: step off
			level.control.jump_power = 0.55
			level.control.jump_dir = signf(dx)
			jumped = true
		elif a.is_on_floor() and absf(a.global_position.y - y) > 24.0:
			jumped = false
		if OS.get_environment("HOPDBG") != "" and int(time * 60) % 6 == 0:
			print("    %.2f %.0f,%.0f floor=%s climb=%s state=%s vx=%.0f" % [time, a.global_position.x, a.global_position.y, a.is_on_floor(), a.climbing, a.state, a.velocity.x])
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	await secs(0.2)
	var e: HeroBody = level.v6.actor()
	print("  hop to %.0f,%.0f -> at %.0f,%.0f" % [x, y, e.global_position.x, e.global_position.y])


## ------------------------------------------------------------------------------------------------ S3
func wheel() -> void:
	if dead:
		return
	var w := task("wheel_on")
	await walk(w.global_position.x, 30.0, "to the water wheel")
	var hud = level.v6.get_meta("hud")
	var n := 0
	while int(level.companion.call("current_form")) != 2 and n < 4:
		hud.press_form()
		await secs(0.4)
		n += 1
	check(int(level.companion.call("current_form")) == 2, "✦ the elder cub in form 2 (heavy)")
	await until(func(): return w.done, 10.0, "done: wheel_on (the elder cub turns the wheel; its axle lifts the rock)")
	hud.press_form()
	await secs(0.3)


func channels() -> void:
	if dead:
		return
	var ch := prop("v6_channels")
	var order: Array = [0, 1, 2]
	if way() == "fenwyl":
		await helper_job("f2", "ch_read")
		check(ch.trail_t > 0.0, "Fenwyl's reading: one sluice glows")
		order = [ch.right]                              # (the glowing one)
	for i in order:
		if level.v6.has("w3") or dead:
			break
		await until(func(): return ch.open_i < 0, 5.0, "the sluices are shut")
		await walk(ch.sluice(i).x, 20.0, "to sluice %d" % i, 8.0)
		await _free_murklings(5.0)                          # (a murkling beside him: free it first, a blow is for it)
		await walk(ch.sluice(i).x, 20.0, "back to sluice %d" % i, 8.0)
		await until(func(): return ch.open_i < 0, 5.0, "", true)
		await _settle()
		level.control.fire = true
		await secs(0.6)
		if not level.v6.has("w3"):
			print("  · sluice %d was wrong: the water pours into the smoke pit and a murkling climbs out" % i)
			await _free_murklings(5.0)
	check(level.v6.has("w3"), "the right channel is open (%d wrong, %d murklings)" % [ch.wrong, ch.murklings])


## a murkling from the smoke pit: the hammer frees it (as a player would)
func _free_murklings(limit: float) -> void:
	var time := 0.0
	while time < limit and not dead:
		var target: Enemy = null
		for c in level.get_children():
			if c is Enemy and not (c is Enemy.Shot) and not c.released and String(c.kind) == "murkling" and absf(c.global_position.y - 1700.0) < 200.0:
				target = c
		if target == null:
			return
		var a: HeroBody = level.v6.actor()
		var dx := target.global_position.x - a.global_position.x
		level.control.run = signf(dx) * 0.6 if absf(dx) > 110.0 else 0.0
		if absf(dx) < 160.0 and Engine.get_process_frames() % 12 == 0:
			a.facing = signf(dx)
			level.control.fire = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0


## S5: up the vine by the bee trail to the old flower, the P4 branch, the pollen; back down off the ledge's west end
func flower() -> void:
	if dead:
		return
	await walk(3810.0, 20.0, "to the bee trail and the vine")
	var time := 0.0
	while time < 12.0 and not dead:
		var a: HeroBody = level.v6.actor()
		if a.global_position.y < 1320.0 and a.is_on_floor():
			break
		level.control.holding = true
		level.control.run = (-0.3 if a.global_position.y < 1380.0 else (0.5 if a.global_position.x < 3835.0 and not a.climbing else 0.0))
		await tick()
		time += 1.0 / 60.0
	level.control.holding = false
	level.control.run = 0.0
	check(level.v6.actor().global_position.y < 1320.0, "up the vine onto the old flower's ledge")
	await walk(3650.0, 30.0, "the ledge's heart")
	await job("flower_wet")
	var pollen := prop("v6_item", func(d): return String(d.kind) == "pollen")
	await fetch(pollen, "the old flower's pollen")
	var sec := prop("v6_secret", func(d): return int(d.x) == 3330)
	if sec != null and not sec.taken:
		await walk(3330.0, 20.0, "clocket 3")
	await walk(3200.0, 40.0, "off the ledge's west end, down to the middle floor")
	await until(func(): return level.v6.actor().global_position.y > 1650.0 and level.v6.actor().is_on_floor(), 3.0, "back on the middle floor")


## ------------------------------------------------------------------------------------------------ S4 the root cave
func cave() -> void:
	if dead:
		return
	var time := 0.0
	while time < 10.0 and not level.v6.actor().swimming:      # (east off the floor's end: down the cave wall's roots into the water)
		level.control.run = 1.0 if level.v6.actor().global_position.x < 4040.0 else 0.0
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(level.v6.actor().swimming, "swimming in the root cave")
	var p5 := prop("v6_piece", func(d): return String(d.id) == "P5")
	if p5 != null and not p5.taken:
		await _dive_to(p5.global_position, func(): return bool(p5.taken), 20.0, "P5 (the mushroom seed)")
	var hatch := task("hatch_open")
	await _dive_to(hatch.global_position + Vector2(-30, 0), func(): return hatch.done, 25.0, "the root hatch (three blows from under the water)", true)
	await _dive_to(Vector2(5520.0, 2400.0), func(): return level.v6.actor().global_position.x > 5480.0, 12.0, "through the open hatch under the rock")
	await walk(5720.0, 40.0, "up out of the water into the yard", 10.0)
	check(level.v6.actor().global_position.y < 2020.0, "in the yard")


## swim (on the surface, then down) to a point under water; blows if asked; up for air when it runs short
func _dive_to(at: Vector2, done: Callable, limit: float, what: String, blows := false) -> void:
	if dead:
		return
	var time := 0.0
	var up := false
	var stuck := 0.0
	var last := Vector2.INF
	while time < limit and not done.call() and not dead:
		var a: HeroBody = level.v6.actor()
		var dx := at.x - a.global_position.x
		var air: float = a.breath / maxf(0.01, HeroBody.BREATH_MAX * a.air_k)
		if up and (air > 0.95 or not a.swimming):
			up = false
		if a.swimming and air < 0.35:
			up = true
		level.control.run = signf(dx) * clampf(absf(dx) / 100.0, 0.25, 1.0) if absf(dx) > 14.0 else 0.0
		if not a.swimming and a.is_on_floor():
			level.control.run = signf(dx)
		if a.swimming and not up and absf(dx) < 240.0 and at.y > a.global_position.y + 20.0 and Engine.get_process_frames() % 8 == 0:
			level.control.drop = true                    # (down, as a player diving to it)
		if a.swimming and up and Engine.get_process_frames() % 8 == 0:
			level.control.jump_power = 1.0              # (a stroke up for air)
		stuck = stuck + 1.0 / 60.0 if last.distance_to(a.global_position) < 1.0 else 0.0
		last = a.global_position
		if stuck > 0.5 and a.swimming and Engine.get_process_frames() % 20 == 0:
			level.control.jump_power = 1.0
		if blows and a.swimming and not up and a.global_position.distance_to(at) < 150.0 and Engine.get_process_frames() % 15 == 0:
			a.facing = signf(at.x - a.global_position.x) if absf(at.x - a.global_position.x) > 4.0 else a.facing
			level.control.fire = true
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(done.call(), what)


## ------------------------------------------------------------------------------------------------ S6 the arena gate (H8)
func arena_gate() -> void:
	if dead:
		return
	var gate := prop("v6_arena_gate")
	var want := String(args.get("arena", "tamrel"))
	check(gate.allowed.has(want), "the arena gate offers %s (allowed: %s)" % [want, ",".join(gate.allowed)])
	if gate.chosen != want:
		await walk((gate.rigs[want] as Node2D).global_position.x, 16.0, "beside %s at the gate" % want, 10.0)
		await until(func(): return gate.chosen == want, 3.0, "standing beside %s picks them for the yard" % want)
	check(gate.chosen == want, "%s goes into the yard with him" % want)


## ------------------------------------------------------------------------------------------------ helpers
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
		_guard_crows()
		await tick()
		time += 1.0 / 60.0
	level.control.run = 0.0
	check(false, "up to the ledge at %.0f, %.0f" % [x, y])
