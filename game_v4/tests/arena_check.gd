extends "res://tests/v6_base.gd"
## TASK_44 row 2 (V6_02): both arenas of level 2, stepped frame by frame with a simple player: it can be won with the chain;
## without the chain at most 30 % falls; every warning lasts >= 0.7 s; standing still costs real hearts and loses; dodging works;
## the second phase comes; A's secret (the hollow log) sticks the guardian; B's raised shield sends arrows back.

const DT := 1.0 / 60.0
var ARENAS: Array = ["arena_l2_a", "arena_l2_b", "arena_l3_a", "arena_l3_b", "arena_l3_b_nodeed", "arena_l4_a", "arena_l4_b",
		# TASK_48 (H8): from L5 one helper fights, picked at the gate; every allowed helper's chain is checked on its own
		"arena_l5_a@tamrel", "arena_l5_a@fenwyl", "arena_l5_a@kimar", "arena_l5_a@zago",
		"arena_l5_b@dravo", "arena_l5_b@quorin", "arena_l5_b@perin", "arena_l6_a@tamrel", "arena_l6_a@fenwyl",
		# TASK_49 (L6-B): the helper at the gate x the companion at the door (the other may be called between the phases)
		"arena_l6_b@dravo+verdlin", "arena_l6_b@dravo+pilo", "arena_l6_b@quorin+verdlin", "arena_l6_b@quorin+pilo",
		"arena_l6_a@kimar", "arena_l6_a@zago", "arena_l6_b@perin+pilo", "arena_l6_b@tasho+pilo", "arena_l6_b@tasho+verdlin",
		"arena_l5_b@tasho", "arena_l8_b@perin", "arena_l8_b@tasho",        # Q171: the optional helpers too
		"arena_l8_b@dravo", "arena_l8_b@quorin"]                 # TASK_51 (H9): four fight; either helper at the gate


func run() -> void:
	for a in OS.get_cmdline_user_args():                     # --only=arena_l3_a
		if a.begins_with("--only="):
			ARENAS = [a.trim_prefix("--only=")]
	var host := Node2D.new()
	root.add_child(host)
	for id in ARENAS:
		print("--- " + id)
		var a := await open(host, id, 11)
		var t := play(a, "win", 360.0 if id.begins_with("arena_l8_b") else 300.0)     # (its long tail: docs/CH01_L8B_TIMING.md, up to 341 s)
		ok(a.won, "%s: the guardian is freed by a player who uses the chain (%.0f s, %d chains, hero hearts %.1f)" % [id, t, a.chains_done, a.hero().hp / 2.0])
		var floor_t := float(a.d.get("tele_floor", 0.7))     # TASK_47: from L4 the arena may allow 0.5 s
		ok(a.stats.attacks >= 3 and float(a.stats.tele_min) >= floor_t - 0.001, "%s: %d attacks, the shortest warning %.2f s (>= %.1f)" % [id, a.stats.attacks, a.stats.tele_min, floor_t])
		ok(a.phase == (a.d.phases as Array).size(), "%s: phase %d reached" % [id, a.phase])
		ok(a.chains_done >= 3, "%s: the chain was needed %d times" % [id, a.chains_done])
		var raw: Array = []                              # (step 113: the L4-B chain showed the raw key chain_flash)
		for c in a.d.chain:
			if Strings.t("chain_" + String(c.icon)) == "chain_" + String(c.icon):
				raw.append(c.icon)
		ok(raw.is_empty(), "%s: every link of the chain has a name in strings_fa %s" % [id, str(raw)])
		await close(a)
		a = await open(host, id, 11)
		play(a, "hit_only", 90.0)
		ok(not a.won and float(a.boss.hp) >= 70.0 - 0.01, "%s: plain hits alone take at most 30 %% (bar left %.0f)" % [id, a.boss.hp])
		await close(a)
		a = await open(host, id, 11)
		play(a, "stand", 90.0)
		ok(a.over and not a.won and int(a.hero().hp) == 0 and a.stats.hero_hits >= 3, "%s: standing still is hit %d times and the arena is lost" % [id, a.stats.hero_hits])
		await close(a)
		a = await open(host, id, 11)
		play(a, "dodge_only", 45.0)
		ok(int(a.hero().hp) >= 4, "%s: a player who only dodges keeps %.1f of 3 hearts after 45 s" % [id, a.hero().hp / 2.0])
		await close(a)
	# Q127: how hard it is. "skilled" = the same player with a human reaction time (0.2 .. 0.55 s); 20 seeded fights per arena
	for id in ARENAS:
		var wins := 0
		var bitten := 0
		var times: Array = []
		for s in 20:
			var a := await open(host, id, 100 + s)
			var t := play(a, "skilled", 300.0)
			wins += int(a.won)
			bitten += int(int(a.stats.hero_hits) >= 1)
			times.append(t)
			await close(a)
		times.sort()
		var need := 19 if id.begins_with("arena_l8_b") else 16        # (Q166: at most one loss in 20 there)
		ok(wins >= need, "%s: a skilled player wins most fights (%d of 20)" % [id, wins])
		ok(bitten >= 14, "%s: and still loses at least half a heart in %d of 20 (>= 14)" % [id, bitten])
		var lo := 180.0 if id.begins_with("arena_l8_b") else 90.0     # (the owner, after Q162: the chapter's last arena is the long one)
		var hi := 250.0 if id.begins_with("arena_l8_b") else 150.0
		ok(times[10] >= lo and times[10] <= hi, "%s: the middle fight takes %.0f s (%.0f .. %.0f)" % [id, times[10], lo, hi])
	if ARENAS.has("arena_l3_a"):
		await l3a_extras(host)
	if ARENAS.has("arena_l3_b"):
		await l3b_extras(host)
	if ARENAS.has("arena_l4_a"):
		await l4a_extras(host)
	if ARENAS.has("arena_l4_b"):
		await l4b_extras(host)
	if ARENAS.has("arena_l5_a@tamrel"):
		await l5a_extras(host)
	if not ARENAS.has("arena_l2_a"):
		return
	print("--- extras")
	var a := await open(host, "arena_l2_a", 3)
	a.boss.pos = Vector2(5.2, 1.6)
	a.hero().pos = Vector2(1.3, 0.7)
	a.boss.t = 30.0
	a.do_attack()
	var stuck := false
	for i in 200:
		a.step(DT)
		stuck = stuck or float(a.boss.stuck) > 0.0
	ok(a.stats.secret == 1 and stuck, "A: the hollow log calls the guardian over the basket and it sticks")
	await close(a)
	a = await open(host, "arena_l2_b", 3)
	a.boss.state = "tele"
	a.boss.t = 30.0
	a.boss.attack = {"shape": "reflect", "tele": 30.0, "halves": 1, "window": 1.0}
	a.hero().pos = Vector2(2.5, 2.0)
	a.do_attack()
	for i in 120:
		a.step(DT)
	ok(a.stats.reflected == 1 and int(a.hero().hp) == 5, "B: an arrow into the raised shield comes back (half a heart)")
	a.boss.state = "tele"
	a.boss.t = 30.0
	a.do_helper()
	ok(String(a.boss.state) != "tele", "B: Quorin's flash breaks the raised shield")
	await close(a)


func open(host: Node, id: String, seed_n: int) -> Arena:
	OS.set_environment("KEY_SEED", str(seed_n))
	OS.set_environment("ARENA_HELPER", id.get_slice("@", 1).get_slice("+", 0) if "@" in id else "")
	OS.set_environment("ARENA_COMPANION", id.get_slice("+", 1) if "+" in id else "")
	var a := Arena.make(id.get_slice("@", 0), host)
	a.manual = true
	host.add_child(a)
	await process_frame
	return a


func close(a: Arena) -> void:
	paused = false
	if is_instance_valid(a):
		a.queue_free()
	await process_frame


func play(a: Arena, mode: String, limit: float) -> float:
	var t := 0.0
	while t < limit and not a.over:
		arena_drive(a, mode)
		a.step(DT)
		t += DT
	return t


## TASK_46 (L3-A, Brinelet): the glare blinds only who no column hides; the drain lever sits it on the mud (double window);
## the hook is the first link of the chain from a few steps; the elder cub's distraction turns its back to the hero.
func l3a_extras(host: Node) -> void:
	print("--- extras L3-A")
	var a := await open(host, "arena_l3_a", 5)
	a.boss.pos = Vector2(6.0, 1.0)
	a.hero().pos = Vector2(4.0, 1.0)                          # the column at (5, 1) stands between
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "glow", "shape": "glow", "tele": 0.7, "halves": 0, "blind": 1.5, "window": 1.2}
	a.step(DT)
	ok(a.blind <= 0.0 and int(a.hero().hp) == 6, "L3-A: behind a lily column the glare does not blind")
	a.hero().pos = Vector2(4.0, 2.0)
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "glow", "shape": "glow", "tele": 0.7, "halves": 0, "blind": 1.5, "window": 1.2}
	a.step(DT)
	ok(a.blind > 1.0 and int(a.hero().hp) == 6, "L3-A: in the open it blinds for 1.5 s and takes no heart")
	await close(a)
	a = await open(host, "arena_l3_a", 5)
	a.hero().pos = Vector2(0.6, 0.6)
	a.boss.t = 30.0
	a.do_attack()
	ok(a.stats.secret == 1 and float(a.boss.stuck) > 2.5, "L3-A: the drain lever lowers the water and it sits on the mud")
	a.boss.stuck = 0.0
	a.boss.state = "recover"
	a.boss.t = 1.0
	a.boss.pos = Vector2(4.0, 2.0)
	a.hero().pos = Vector2(2.0, 2.0)
	a.attack_cool = 0.0
	a.do_attack()
	ok(a.chain_i == 1, "L3-A: the hook catches the lantern from two steps (chain 1 of 3)")
	a.companion().cool = 0.0
	a.boss.face = -1.0
	a.companion().pos = Vector2(6.0, 2.0)
	a.do_companion()
	ok(float(a.boss.face) > 0.0, "L3-A: the elder cub turns its back to the hero")
	await close(a)


## TASK_46 part B (L3-B, the Murk fish-catcher): the purple lantern blinds only who no mud hill hides; an arrow into the east
## hill's pipe covers the lantern 3 s (the double window); phase 2 swallows the light 3 s (no harm) and then sits dazed 2 s;
## with the deed the wave ring is smaller than without; the chain is arrow -> spark -> Quorin.
func l3b_extras(host: Node) -> void:
	print("--- extras L3-B")
	var a := await open(host, "arena_l3_b", 5)
	ok(String(a.d.glow_color) == "7e4fb0" and a.d.get("hills", false), "L3-B: a purple lantern (#7E4FB0) and four mud hills")
	a.boss.pos = Vector2(6.0, 1.0)
	a.hero().pos = Vector2(4.0, 1.0)
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "glow", "shape": "glow", "tele": 0.7, "halves": 0, "blind": 1.5, "window": 1.0}
	a.step(DT)
	ok(a.blind <= 0.0, "L3-B: behind a mud hill the lantern does not blind")
	await close(a)
	a = await open(host, "arena_l3_b", 5)
	a.hero().pos = Vector2(5.7, 0.6)
	a.boss.t = 30.0
	a.do_attack()
	ok(a.stats.secret == 1 and float(a.boss.stuck) > 2.5, "L3-B: an arrow into the east hill's pipe: the mud spout covers the lantern 3 s")
	await close(a)
	a = await open(host, "arena_l3_b", 5)
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "bubbles", "shape": "dark", "tele": 0.8, "halves": 0, "dark": 3.0, "daze": 2.0, "window": 1.0}
	var hp0 := int(a.hero().hp)
	a.step(DT)
	ok(a.dark_t > 2.9 and String(a.boss.state) == "dark", "L3-B phase 2: the light is swallowed for 3 s")
	for i in int(3.1 / DT):
		a.step(DT)
	ok(float(a.boss.stun) > 1.5 and a.is_open() and int(a.hero().hp) == hp0, "L3-B: then it sits dazed 2 s (the opening), no heart lost in the dark")
	await close(a)
	var ring := func(id: String) -> float:
		for ph in Arena.load_data(id).phases:
			for at in ph.attacks:
				if String(at.shape) == "radius":
					return float(at.r)
		return 0.0
	ok(float(ring.call("arena_l3_b")) < float(ring.call("arena_l3_b_nodeed")), "L3-B: with the deed the wave ring is smaller (%.1f < %.1f)" % [ring.call("arena_l3_b"), ring.call("arena_l3_b_nodeed")])
	var by: Array = Arena.load_data("arena_l3_b").chain.map(func(c): return "%s:%s" % [c.by, c.act])
	ok(by == ["hero:arrow", "companion:spark", "helper:active"], "L3-B: the chain is the arrow, Pilo's spark, Quorin's flash %s" % str(by))


## TASK_47 (L4-A, Rootstomp): the root rhythm takes no heart and opens the long moment; the chain is Tamrel's shield -> the hammer
## -> Fenwyl's song (she sings her step by herself; downed, the chain waits for her); a slam that ends on the soft earth sinks its
## roots for 3 s (the secret's double window).
func l4a_extras(host: Node) -> void:
	print("--- extras L4-A")
	var a := await open(host, "arena_l4_a", 5)
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "rhythm", "shape": "rhythm", "tele": 1.6, "halves": 0, "window": 2.6}
	a.step(DT)
	ok(int(a.hero().hp) == 6 and String(a.boss.state) == "recover" and float(a.boss.t) > 2.4 and a.is_open(), "L4-A: the root rhythm takes no heart and opens a 2.6 s moment")
	ok(a.members.size() == 4 and String(a.helper2().who) == "fenwyl", "L4-A: both helpers are in the fight (Tamrel and Fenwyl)")
	a.helper().cool = 0.0
	a.do_helper()
	ok(a.chain_i == 1, "L4-A: Tamrel's shield is link 1 of 3")
	a.boss.pos = Vector2(3.0, 2.0)
	a.hero().pos = Vector2(2.2, 2.0)
	a.attack_cool = 0.0
	a.do_attack()
	ok(a.chain_i == 2, "L4-A: the grandfather's hammer is link 2 of 3")
	a.helper2().downed = true
	for i in 60:
		a._helper2_step(DT)
	ok(a.chain_i == 2 and a.songs == 0, "L4-A: with Fenwyl downed the chain waits for her")
	a.helper2().downed = false
	var done0 := a.chains_done
	for i in 60:
		a._helper2_step(DT)
	ok(a.chains_done == done0 + 1 and a.songs == 1, "L4-A: Fenwyl sings her link by herself: the chain is done (window %.1f s)" % a.window_t)
	await close(a)
	a = await open(host, "arena_l4_a", 5)
	a.boss.pos = Vector2(3.6, 0.8)
	a.boss.face = -1.0
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "slam", "shape": "line", "tele": 0.8, "halves": 1, "window": 1.0, "row": 0.8, "dir": -1.0}
	a.hero().pos = Vector2(1.0, 3.2)
	a.step(DT)
	ok(a.stats.secret == 1 and float(a.boss.stuck) > 2.5, "L4-A: lured onto the soft earth by its slam, its roots sink (stuck %.1f s)" % float(a.boss.stuck))
	await close(a)


## TASK_47 (L4-B, Stiltmurk): the four-link chain (arrow -> Quorin's flash -> Pilo's spark -> arrow); the spore cloud takes no
## heart, slows whoever wades in and Pilo's spark clears it; between the quake's cracks is safe; an arrow at the hanging root
## while it stands under it ties its legs 3 s (the secret's double window); no warning under 0.5 s.
## TASK_48 (L5-A): each helper fights with its own chain (H8); the first link leads the Burrling into the fountain (wet: soft
## thorns, the burst does no harm); the triple roll comes in three rows and a root wall covers; the warnings are >= 0.6 s
func l5a_extras(host: Node) -> void:
	print("--- L5-A extras")
	for who in ["tamrel", "fenwyl", "kimar", "zago"]:
		var a := await open(host, "arena_l5_a@" + who, 7)
		var icons: Array = (a.d.chain as Array).map(func(c): return String(c.icon))
		ok(String(a.d.helper) == who and String(a.helper().who) == who and a.members.size() == 3, "L5-A: %s alone fights beside the grandfather and the cub (H8), chain %s" % [who, str(icons)])
		var t := play(a, "win", 300.0)
		ok(a.won and a.fountains >= 1, "L5-A with %s: won in %.0f s, led into the fountain %d times" % [who, t, a.fountains])
		await close(a)
	var a := await open(host, "arena_l5_a@tamrel", 5)
	a.boss.wet = 5.0
	a.boss.state = "tele"
	a.boss.t = 0.0
	a.boss.attack = {"id": "thorns", "shape": "radius", "r": 2.0, "tele": 0.8, "halves": 1, "window": 1.0, "soft_when_wet": true}
	a.hero().pos = (a.boss.pos as Vector2) + Vector2(0.6, 0)
	var hp0 := int(a.hero().hp)
	a.step(DT)
	ok(int(a.hero().hp) == hp0, "L5-A: wet from the fountain, its thorn burst does no harm (hearts %d -> %d)" % [hp0, int(a.hero().hp)])
	await close(a)
	a = await open(host, "arena_l5_a@tamrel", 5)
	a.phase = 2
	a.boss.pos = Vector2(6.0, 2.0)
	a.hero().pos = Vector2(1.6, 1.1)                     # behind the first root wall (2.2, 1.1), seen from the Burrling
	a.boss.attack = {"id": "triple", "shape": "line", "n": 3, "tele": 0.6, "next_tele": 0.6, "halves": 1, "window": 1.2, "w": 0.55, "cover": true, "row": 1.1, "rows": [1.1, 2.0, 3.0], "dir": -1.0}
	a.boss.state = "tele"
	a.boss.t = 0.0
	a.slam_i = 0
	var hp1 := int(a.hero().hp)
	a.step(DT)
	ok(int(a.hero().hp) == hp1 and a.slam_i == 1 and float(a.boss.t) >= 0.6 - 0.001, "L5-A: the triple roll's first row goes by behind the root wall; the next row warns %.1f s" % float(a.boss.t))
	await close(a)


func l4b_extras(host: Node) -> void:
	print("--- extras L4-B")
	var a := await open(host, "arena_l4_b", 5)
	ok((a.d.chain as Array).size() == 4 and String(a.d.chain[0].by) == "hero" and String(a.d.chain[1].by) == "helper" and String(a.d.chain[2].by) == "companion" and String(a.d.chain[3].by) == "hero", "L4-B: the chain is arrow -> Quorin's flash -> Pilo's spark -> arrow")
	a.boss.pos = Vector2(5.0, 2.0)
	a.boss.face = 1.0
	a.hero().pos = Vector2(2.0, 2.0)
	a.attack_cool = 0.0
	a.do_attack()
	for i in 40:
		a._shots(DT)
	ok(a.chain_i == 1, "L4-B: the hero's arrow at the knee is link 1 of 4")
	a.helper().cool = 0.0
	a.do_helper()
	ok(a.chain_i == 2, "L4-B: Quorin's flash is link 2")
	a.companion().cool = 0.0
	a.do_companion()
	ok(a.chain_i == 3, "L4-B: Pilo's spark is link 3")
	var done0 := a.chains_done
	a.attack_cool = 0.0
	a.do_attack()
	for i in 40:
		a._shots(DT)
	ok(a.chains_done == done0 + 1, "L4-B: the last arrow ends the chain (window %.1f s)" % a.window_t)
	await close(a)
	a = await open(host, "arena_l4_b", 5)
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "spore", "shape": "spore", "r": 1.1, "stay": 4.0, "slow_k": 0.6, "tele": 0.6, "halves": 0, "window": 1.2, "spots": [a.hero().pos]}
	a.step(DT)
	ok(int(a.hero().hp) == 6 and a.in_spore(a.hero().pos), "L4-B: the spore cloud settles on the hero and takes no heart")
	var x0: float = a.hero().pos.x
	a.move = Vector2(1, 0)
	a._move_hero(0.25)
	var slow_dx: float = a.hero().pos.x - x0
	a.companion().cool = 0.0
	a.do_companion()
	ok(not a.in_spore(a.hero().pos) and int(a.stats.get("spore_cleared", 0)) == 1, "L4-B: Pilo's spark clears the cloud")
	x0 = a.hero().pos.x
	a._move_hero(0.25)
	var free_dx: float = a.hero().pos.x - x0
	ok(slow_dx < free_dx * 0.7, "L4-B: inside the spores it wades (%.2f vs %.2f squares in 0.25 s)" % [slow_dx, free_dx])
	await close(a)
	a = await open(host, "arena_l4_b", 5)
	a.boss.pos = Vector2(3.5, 2.0)
	a.boss.state = "tele"
	a.boss.t = 0.01
	a.boss.attack = {"id": "quake", "shape": "cracks", "n": 6, "w": 0.35, "len": 4.5, "tele": 0.6, "halves": 1, "window": 1.0, "angles": [0.0, PI / 3, 2 * PI / 3, PI, 4 * PI / 3, 5 * PI / 3], "from": Vector2(3.5, 2.0)}
	a.hero().pos = Vector2(3.5, 2.0) + Vector2.from_angle(PI / 6) * 1.4
	a.companion().pos = Vector2(5.0, 2.0)
	ok(not a.in_danger(a.hero().pos) and a.in_danger(a.companion().pos), "L4-B: between two cracks is safe, on a crack is not")
	a.step(DT)
	ok(int(a.hero().hp) == 6, "L4-B: the hero between the cracks keeps all hearts")
	await close(a)
	a = await open(host, "arena_l4_b", 5)
	a.boss.pos = Vector2(3.6, 2.1)
	a.hero().pos = Vector2(1.0, 2.0)
	a.attack_cool = 0.0
	a.do_attack()
	ok(a.stats.secret == 1 and float(a.boss.stuck) > 2.5, "L4-B: an arrow at the hanging root while it stands under it ties its legs (%.1f s)" % float(a.boss.stuck))
	await close(a)
