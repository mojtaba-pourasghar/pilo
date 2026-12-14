extends "res://tests/v6_base.gd"
## TASK_44 row 2 (V6_02): both arenas of level 2, stepped frame by frame with a simple player: it can be won with the chain;
## without the chain at most 30 % falls; every warning lasts >= 0.7 s; standing still costs real hearts and loses; dodging works;
## the second phase comes; A's secret (the hollow log) sticks the guardian; B's raised shield sends arrows back.

const DT := 1.0 / 60.0


func run() -> void:
	var host := Node2D.new()
	root.add_child(host)
	for id in ["arena_l2_a", "arena_l2_b"]:
		print("--- " + id)
		var a := await open(host, id, 11)
		var t := play(a, "win", 300.0)
		ok(a.won, "%s: the guardian is freed by a player who uses the chain (%.0f s, %d chains, hero hearts %.1f)" % [id, t, a.chains_done, a.hero().hp / 2.0])
		ok(a.stats.attacks >= 3 and float(a.stats.tele_min) >= 0.7, "%s: %d attacks, the shortest warning %.2f s (>= 0.7)" % [id, a.stats.attacks, a.stats.tele_min])
		ok(a.phase == (a.d.phases as Array).size(), "%s: phase %d reached" % [id, a.phase])
		ok(a.chains_done >= 3, "%s: the chain was needed %d times" % [id, a.chains_done])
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
	for id in ["arena_l2_a", "arena_l2_b"]:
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
		ok(wins >= 16, "%s: a skilled player wins most fights (%d of 20)" % [id, wins])
		ok(bitten >= 14, "%s: and still loses at least half a heart in %d of 20 (>= 14)" % [id, bitten])
		ok(times[10] >= 90.0 and times[10] <= 150.0, "%s: the middle fight takes %.0f s (90 .. 150)" % [id, times[10]])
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
	var a := Arena.make(id, host)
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
