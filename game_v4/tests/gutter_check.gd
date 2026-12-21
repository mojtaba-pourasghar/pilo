extends "res://tests/v6_base.gd"
## TASK_48 (L5 shared parts), on the real L5-A level: the gutter puzzle (every seeded layout has >= 2 right ways and starts
## unsolved; the water really runs and drips where it is cut; the hammer turns a gutter 90 degrees; a gutter is set only with
## the gutter kit and on Tamrel's posts; Fenwyl's 5 s light trail is a right way), the smoke crows (0.6 s wing warning, knock a
## gutter off, scared by the hammer), the water wheel (only with water and old Pilo's push), the three channels (a wrong one
## shuts, a murkling climbs out of the smoke pit; the right one sets the flag), the petal wind (a warning before every gust, the
## gust pushes), the arena helper gate (H8: standing by a helper picks it) and Zago's beehive (stings without him, his honey
## smoke calms the bees, the treasure with one free trial).
##   godot --headless --path . --fixed-fps 60 -s res://tests/gutter_check.gd


func run() -> void:
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("NO_INTRO", "1")
	await load_level("ch01_l5_a")
	var st = level.v6
	var g1: Node2D = prop("v6_gutters", func(d): return String(d.get("id", "")) == "g1")
	var g2: Node2D = prop("v6_gutters", func(d): return String(d.get("id", "")) == "g2")
	ok(g1 != null and g2 != null, "L5-A has its two gutter hills")

	# 1) the layouts: >= 2 right ways each, unsolved at the start (the water does not reach with the given turns)
	for i in (g2.d.layouts as Array).size():
		var lay: Dictionary = g2.d.layouts[i]
		var src: Array = g2.d.src
		var dst: Array = g2.d.dst
		var sols := V6Gutter.solutions(lay.rows, [src[0], src[1]], g2.side_bit(String(src[2])), [dst[0], dst[1]], g2.side_bit(String(dst[2])))
		var all: Array = []
		for r in (lay.rows as Array).size():
			all.append([])
			for c in (lay.rows[r] as Array).size():
				all[r].append(true)
		var f := V6Gutter.flow(lay.rows, lay.rots, all, [src[0], src[1]], g2.side_bit(String(src[2])), [dst[0], dst[1]], g2.side_bit(String(dst[2])))
		ok(sols.size() >= 2, "layout %d: %d right ways (>= 2)" % [i + 1, sols.size()])
		ok(not f.reached and not (f.drips as Array).is_empty(), "layout %d: starts unsolved, the water drips at %s" % [i + 1, str(f.drips)])

	# 2) no water before the spring runs (g1 needs the kit job): nothing flows, nothing drips
	ok(not g1.running() and not g1.result.reached and (g1.result.drips as Array).is_empty(), "before the kit job the first hill is dry")
	st.set_flag("kit_out")
	g1.refresh()
	ok(g1.running() and not g1.result.reached and not (g1.result.drips as Array).is_empty(), "the spring runs: the water drips where the gutter is missing")

	# 3) setting a gutter: only with the gutter kit
	var s := Vector2i(-1, -1)
	for c in g1.cols():
		if g1.is_slot(c, 0):
			s = Vector2i(c, 0)
	var p: Vector2 = g1.at_cell(s.x, s.y)
	var had := Inventory.tool_level("gutter_kit")
	if had <= 0:
		var a := put(p.x, p.y - 20.0)
		await secs(1.2)
		ok(not bool(g1.placed[s.y][s.x]) and g1.sets == 0, "without the gutter kit no gutter is set (standing still 1.2 s)")
		Economy.add_coins(400)
		Inventory.buy_tool("gutter_kit")
	ok(Inventory.tool_level("gutter_kit") > 0, "the gutter kit is bought (the required purchase, 160)")
	put(p.x, p.y - 20.0)
	await secs(1.2)
	ok(bool(g1.placed[s.y][s.x]) and g1.sets == 1, "with it, standing still under the place sets the gutter")
	# 4) the hammer turns it 90 degrees; the drips move; the right turn makes the water reach
	var tries := 0
	while not g1.result.reached and tries < 4:
		var r0 := int(g1.rots[s.y][s.x])
		level.hero.struck.emit(p + Vector2(0, 10))
		await frames(2)
		ok(int(g1.rots[s.y][s.x]) == (r0 + 1) % 4, "a blow turns the gutter: %d -> %d" % [r0, int(g1.rots[s.y][s.x])])
		tries += 1
	ok(g1.result.reached and st.has("w1"), "the water reaches the pour trough: flag w1 (%d turns)" % tries)

	# 5) the second hill: placing needs Tamrel's posts
	var s2 := Vector2i(-1, -1)
	for c in g2.cols():
		if g2.is_slot(c, 0) and s2.x < 0:
			s2 = Vector2i(c, 0)
	var p2: Vector2 = g2.at_cell(s2.x, s2.y)
	put(p2.x, p2.y + 20.0)
	await secs(1.2)
	ok(g2.running() and not g2.supported() and not bool(g2.placed[s2.y][s2.x]), "no posts yet: the gutter cannot be set (it would fall)")
	st.set_flag(String(g2.d.support))
	await secs(1.2)
	ok(bool(g2.placed[s2.y][s2.x]), "on Tamrel's posts it is set")
	put(400.0, 700.0)                                       # away from the crows (the cub would scare them at once)
	for r in g2.cells.size():
		for c in g2.cols():
			g2.placed[r][c] = true
	g2.refresh()
	ok(not g2.result.reached and (g2.result.drips as Array).size() > 0, "all set, the seeded turns spill (%d drips)" % (g2.result.drips as Array).size())

	# 6) the crow: 0.6 s wing warning, it dives and knocks a gutter off; a blow near it scares it away
	var crow: Node2D = prop("v6_crow")
	crow.t = 0.05
	var wings := 0.0
	var dived := false
	for f in 240:
		await frames(1)
		if crow.state == "wings":
			wings += 1.0 / 60.0
		if crow.state == "back":
			dived = true
			break
	ok(wings >= 0.58, "the crow spreads its wings %.2f s before it dives (>= 0.6)" % wings)
	ok(dived and g2.knocked == 1 and crow.pushes == 1, "it knocks a gutter off (knocked %d)" % g2.knocked)
	for r in g2.cells.size():
		for c in g2.cols():
			g2.placed[r][c] = true
	g2.refresh()
	level.hero.struck.emit(crow.rig.global_position)
	await frames(2)
	ok(crow.state == "away" and crow.scared == 1, "a hammer blow near it scares it away")

	# 7) Fenwyl's reading: one right way glows 5 s; turning the gutters that way makes the water reach
	st.set_flag(String(g2.d.read))
	await frames(3)
	ok(g2.trail_t > 4.5 and not g2.trail.is_empty(), "Fenwyl's light trail glows (%.1f s, %d gutters)" % [g2.trail_t, g2.trail.size()])
	for k in g2.trail:
		var cr: PackedStringArray = String(k).split(",")
		g2.rots[int(cr[1])][int(cr[0])] = int(g2.trail[k])
	g2.refresh()
	ok(g2.result.reached and st.has(String(g2.d.flag)), "the trail's turns are a right way: flag %s" % g2.d.flag)
	ok(not g2.knock(s2), "a finished hill is locked: no crow knocks it off")

	# 8) the water wheel: water alone rocks it; old Pilo's push turns it
	var wh: Node2D = prop("v6_wheel")
	ok(not wh.turning(), "the wheel waits for old Pilo's push")
	st.set_flag(String(wh.d.flag))
	var a0: float = wh.angle
	await secs(1.0)
	ok(wh.turning() and wh.angle - a0 > 0.5, "pushed, it turns (%.2f rad in 1 s)" % (wh.angle - a0))

	# 9) the channels: a wrong one shuts and a murkling climbs out of the smoke pit; the right one sets the flag
	var ch: Node2D = prop("v6_channels")
	for n in ch.d.get("needs", []):
		st.set_flag(String(n))
	ok(ch.running(), "water reaches the three channels")
	put(ch.global_position.x - 200.0, ch.global_position.y - 100.0)
	var w: int = (int(ch.right) + 1) % 3
	level.hero.struck.emit(ch.sluice(w) + Vector2(0, -60))
	await frames(2)
	ok(ch.open_i == w and ch.wrong == 1 and ch.murklings == 1 and not st.has(String(ch.d.flag)), "a wrong channel: water to the smoke pit, a murkling climbs out")
	await secs(float(ch.d.get("shut", 3.0)) + 0.3)
	ok(ch.open_i == -1, "it shuts again (another try)")
	level.hero.struck.emit(ch.sluice(ch.right) + Vector2(0, -60))
	await frames(2)
	ok(st.has(String(ch.d.flag)), "the right channel: flag %s" % ch.d.flag)

	# 10) the petal wind (L5-B part, tested here): a warning before every gust; the gust pushes a standing hero
	var pw = V6.make({"type": "v6_petals", "x": 7000.0, "y": 2000.0, "x0": 6700.0, "x1": 7300.0, "calm": 1.0, "warn": 1.2, "gust": 2.0, "push": 380.0, "dir": 1.0}, level)
	level.add_child(pw)
	var ah := put(6900.0, 1900.0)
	var warn := 0.0
	var x_at_gust := 0.0
	var gusted := false
	for f in 300:
		await frames(1)
		if pw.phase == "warn":
			warn += 1.0 / 60.0
		if pw.phase == "gust" and not gusted:
			gusted = true
			x_at_gust = ah.global_position.x
		if gusted and pw.phase == "calm":
			break
	ok(warn >= 1.1, "the petals turn %.2f s before the gust (warning)" % warn)
	ok(gusted and ah.global_position.x - x_at_gust > 120.0, "the gust pushes him %d px" % (ah.global_position.x - x_at_gust))
	pw.queue_free()

	# 11) the arena helper gate (H8): the allowed helpers stand there; standing by one picks it
	var gate: Node2D = prop("v6_arena_gate")
	ok(gate.allowed.has("tamrel") and gate.allowed.has("fenwyl") and not gate.allowed.has("kimar"), "gate: %s (Kimar not owned: not there)" % str(gate.allowed))
	ok(gate.chosen == String(gate.allowed[0]), "the first is picked at first (nobody stuck at the door)")
	var other := String(gate.allowed[1])
	put((gate.rigs[other] as Node2D).global_position.x, gate.global_position.y - 100.0)
	await secs(1.2)
	ok(gate.chosen == other and gate.picks == 1, "standing by %s picks it" % other)

	# 12) Zago's beehive: stings without him; the free trial's honey smoke calms the bees; the treasure once
	var hz: Node2D = prop("v6_helper_zone", func(d): return String(d.get("helper", "")) == "zago")
	ok(hz != null and not hz.present() and not Inventory.owns_helper("zago"), "the beehive hollow; Zago not owned")
	var ch_at: Vector2 = hz.chest_at()
	var hb := put(ch_at.x, ch_at.y - 100.0)
	level.health = 6
	await secs(3.0)
	ok(hz.stings >= 1 and int(level.health) < 6 and not hz.taken, "without his smoke the bees sting (%d stings, hearts %.1f)" % [hz.stings, level.health / 2.0])
	level.health = 6
	put(float(hz.d.x0) - 250.0, ch_at.y - 100.0)
	await secs(0.3)
	var coins := Economy.coins()
	ok(hz.offers_trial() and hz.try_free() and hz.present(), "Zago's free trial lends him")
	put(ch_at.x, ch_at.y - 100.0)
	await secs(1.0)
	ok(hz.smokes >= 1 and hz.taken and Inventory.treasure_taken(hz.key()), "his honey smoke calms the bees: the treasure is taken")
	ok(Economy.coins() - coins >= 100, "reward: %d coins" % (Economy.coins() - coins))
	ok(not Inventory.owns_helper("zago") and Inventory.helper_trial_used("zago"), "the trial is spent and never makes him owned")
	await unload()

	# 13) Burrling's card (TASK_48, L5-A's reward): it opens after L5-A; its roll carries him fast along the ground; its perk:
	# the marked thorn root (OB53) does not hurt
	ok(not Inventory.aux_card_open("burrling"), "Burrling's card is shut before L5-A is finished")
	Flow.complete("ch01_l5_a", 3, 0)
	Economy.add_coins(550)
	ok(Inventory.aux_card_open("burrling") and Inventory.buy_aux("burrling") and Inventory.equip_aux("burrling"), "after L5-A: Burrling bought (550) and in the slot")
	OS.set_environment("NO_AUX", "")
	await load_level("ch01_l5_a")
	var mate := AuxMate.of(level)
	ok(mate != null and String(mate.id) == "burrling", "Burrling follows the grandfather")
	var rh := put(600.0, 700.0)
	await secs(0.4)
	rh.facing = 1.0
	var rx := rh.global_position.x
	ok(mate.use(), "its roll (on the ground)")
	await secs(0.8)
	ok(rh.global_position.x - rx > 250.0, "the roll carries him %d px in 0.8 s (no run)" % (rh.global_position.x - rx))
	var th: Node2D = prop("pit_hurt", func(d): return bool(d.get("warn", false)))
	level.health = 6
	var h0 := int(level.hits_by.get("pit", 0))
	put((float(th.d.x0) + float(th.d.x1)) * 0.5, float(th.d.y) - 80.0)
	await secs(1.5)
	ok(int(level.hits_by.get("pit", 0)) == h0 and int(level.health) == 6, "its perk: the thorn root does not hurt (hearts %.1f)" % (level.health / 2.0))
	OS.set_environment("NO_AUX", "1")
	await unload()
