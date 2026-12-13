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
		var t := play(a, "win", 240.0)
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
		drive(a, mode)
		a.step(DT)
		t += DT
	return t


func drive(a: Arena, mode: String) -> void:
	var h: Dictionary = a.hero()
	a.move = Vector2.ZERO
	if mode == "stand":
		# right in front of it, never moving
		h.pos = (a.boss.pos as Vector2) + Vector2(float(a.boss.face) * 1.2, 0.0)
		return
	if a.in_danger(h.pos) and mode != "hit_only":
		var away := Vector2(0.0, 1.0 if h.pos.y < 2.0 else -1.0)
		if String(a.boss.attack.shape) == "radius":
			away = (h.pos - (a.boss.pos as Vector2)).normalized()
		elif String(a.boss.attack.shape) == "circles":
			away = Vector2(-1.0 if h.pos.x > 3.5 else 1.0, away.y)
		a.move = away
		if float(a.boss.t) < 0.3:
			a.do_dodge()
		return
	if mode == "dodge_only":
		return
	var back := Vector2(float(a.boss.pos.x) - float(a.boss.face) * (1.2 if String(a.d.hero) != "arsam" else 2.0), a.boss.pos.y)
	if back.x < 0.4 or back.x > 6.6:
		back = Vector2(clampf(back.x, 0.4, 6.6), a.boss.pos.y)
	var chain: Array = a.d.chain
	var step: Dictionary = chain[a.chain_i] if a.window_t <= 0.0 else {}
	if mode == "win" and not step.is_empty():
		if String(step.by) == "helper":
			a.do_helper()
		elif String(step.by) == "companion":
			a.do_companion()
	var to: Vector2 = back - h.pos
	a.move = to.limit_length(1.0) if to.length() > 0.2 else Vector2.ZERO
	var close_enough: bool = (h.pos - (a.boss.pos as Vector2)).length() < (1.65 if String(a.d.hero) != "arsam" else 4.0)
	var hero_step: bool = not step.is_empty() and String(step.by) == "hero"
	if close_enough and (a.window_t > 0.0 or (hero_step and a._behind(h.pos)) or mode == "hit_only"):
		a.do_attack()
		a.do_special()
