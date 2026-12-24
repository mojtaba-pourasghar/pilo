extends "res://tests/v6_base.gd"
## TASK_51 part A: the ritual of light (L8-A) stepped frame by frame: a steady hand wins it in 60 .. 90 s; standing still loses
## it (each wave half a heart and that round again, then the arena); beating anyhow does not win; the companion and the helpers
## are real help; a round already cleared stays cleared.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/ritual_check.gd


func open(seed_n: int) -> Ritual:
	OS.set_environment("KEY_SEED", str(seed_n))
	var a: Ritual = Arena.make("arena_l8_a", level)
	a.manual = true
	level.add_child(a)
	await process_frame
	return a


func close(a: Ritual) -> void:
	paused = false
	a.queue_free()
	level.v6.flags.erase("ritual_r1")
	level.v6.flags.erase("ritual_r2")
	await process_frame
	await process_frame


## play: "skilled" (±0.14 s, one beat in ten missed), "weak" (only two beats in three), "stand", "spam"
func play(a: Ritual, mode: String, way := "hero", seed_n := 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var aim := {}
	var time := 0.0
	var last := -1
	var miss := 0.1 if mode == "skilled" else 0.34
	while not a.over and time < 400.0:
		if a.state == "play":
			if a.round_i != last:
				last = a.round_i
				if way == "companion":
					a.do_companion()
					a.do_swap()
					a.do_companion()
					a.do_swap()
				elif way == "helper":
					a.do_song()
					a.do_helper()
			if mode == "spam":
				a.strike("stone")
				a.strike("bell")
			elif mode != "stand":
				var nb: Dictionary = a.next_beat()
				if not nb.is_empty() and not nb.hit:
					var id := "%d-%d-%d" % [a.round_i, nb.n, a.ritual.retries]
					if not aim.has(id):
						aim[id] = 99.0 if rng.randf() < miss else rng.randf_range(-0.14, 0.14)
					if float(aim[id]) < 9.0 and a.clock >= float(nb.t) + float(aim[id]):
						a.strike(String(nb.inst))
						aim[id] = 99.0
		a.step(1.0 / 60.0)
		time += 1.0 / 60.0
	var out: Dictionary = a.ritual.duplicate()
	out["won"] = a.won
	out["hp"] = int(a.hero().hp)
	out["time"] = time
	return out


func run() -> void:
	await load_level("ch01_l8_a")
	for n in [1, 2, 3]:
		var a := await open(n)
		var r := play(a, "skilled", "hero", n)
		ok(r.won and r.time >= 60.0 and r.time <= 90.0, "seed %d: a steady hand wins the three rounds in %.0f s (hearts %.1f, missed %d, reached %d)" % [n, r.time, r.hp / 2.0, r.misses, r.reaches])
		await close(a)
	var s := await open(1)
	var still := play(s, "stand")
	ok(not still.won and still.hp == 0 and still.reaches >= 6 and still.rounds == 0, "standing still: the wave reaches him %d times, the round begins again each time, then the ritual is lost" % still.reaches)
	await close(s)
	var p := await open(1)
	var spam := play(p, "spam")
	ok(not spam.won, "beating anyhow does not win (%d true, %d wild)" % [spam.hits, spam["false"]])
	await close(p)
	# the three ways: the same weak hand (two beats in three) alone, with the companions, with the helpers
	var lost := {}
	for way in ["hero", "companion", "helper"]:
		var sum := 0
		var wins := 0
		for n in 10:
			var a := await open(n + 1)
			var r := play(a, "weak", way, n + 1)
			sum += r.reaches
			wins += 1 if r.won else 0
			await close(a)
		lost[way] = sum
		print("    weak hand, %s: %d of 10 won, reached %d times" % [way, wins, sum])
	ok(lost.companion < lost.hero and lost.helper < lost.hero, "both helps are real: fewer waves get through (alone %d, companions %d, helpers %d)" % [lost.hero, lost.companion, lost.helper])
	var c := await open(1)
	level.v6.set_flag("ritual_r1")
	await close_keep(c)
	var again := await open(1)
	ok(again.round_i == 1, "a round already cleared stays cleared: it goes on from round %d" % (again.round_i + 1))
	await close(again)
	await unload()


func close_keep(a: Ritual) -> void:
	paused = false
	a.queue_free()
	await process_frame
	await process_frame
