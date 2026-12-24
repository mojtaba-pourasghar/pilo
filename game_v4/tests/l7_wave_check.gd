extends "res://tests/v6_base.gd"
## Q157 (c): the three echo waves of L7-A measured on their own, over many seeds.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l7_wave_check.gd -- [--runs=20]
## skilled: at the old ember, both helpers' lights built, rings the bell at a close echo after a human delay (0.15..0.45 s).
## nobell: the same but never rings. nobrazier: rings, but Tamrel was never asked to build (no ⇄).

const HY := 2000.0
var rng := RandomNumberGenerator.new()


func run() -> void:
	var runs := 20
	var modes := ["skilled", "nobell", "nobrazier"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.substr(7))
		if a.begins_with("--mode="):
			modes = [a.substr(7)]
	OS.set_environment("NO_AUX", "1")
	Economy.add_coins(1000)
	Inventory.buy_tool("lantern_bell")
	Inventory.awaken("pilo_elder")
	Inventory.awaken("verdlin_elder")
	var rows := {}
	for mode in modes:
		var r := {"hit3": 0, "lost": 0, "dry": 0, "bad": 0, "early": 0, "halves3": 0, "halves12": 0, "min": 1.0}
		for seed in range(1, runs + 1):
			var one: Dictionary = await one_run(mode, seed)
			r.hit3 += int(int(one.w3) > 0)
			r.lost += int(one.lost)
			r.dry += int(float(one.min) <= V6Memory.DARK_OIL)
			r.bad += int(one.lost or float(one.min) <= V6Memory.DARK_OIL)
			r.halves3 += int(one.w3)
			r.halves12 += int(one.w12)
			r.min = minf(float(r.min), float(one.min))
			print("    %s seed %d: waves1-2 %d, wave3 %d, defeated %s, lowest oil %.2f, flankers %d, cues %d" % [mode, seed, one.w12, one.w3, one.lost, one.min, one.flanked, one.cues])
		rows[mode] = r
		print("TABLE %s: runs %d | hurt in wave 3: %d | half hearts lost in waves 1-2 / 3: %d / %d | defeats %d | oil to the bottom %d | defeat or dry %d" % [
			mode, runs, r.hit3, r.halves12, r.halves3, r.lost, r.dry, r.bad])
	if rows.has("skilled"):
		ok(rows.skilled.hit3 >= runs / 2.0, "skilled: hurt in wave 3 in %d of %d runs (needs half or more)" % [rows.skilled.hit3, runs])
		ok(rows.skilled.lost == 0, "skilled: never defeated (%d)" % rows.skilled.lost)
	if rows.has("nobell"):
		ok(rows.nobell.bad >= runs * 0.7, "no bell: defeated or out of oil in %d of %d (needs 70 %%)" % [rows.nobell.bad, runs])
	if rows.has("nobrazier"):
		ok(rows.nobrazier.bad >= runs * 0.7, "no brazier (no ⇄ Tamrel): defeated or out of oil in %d of %d (needs 70 %%)" % [rows.nobrazier.bad, runs])


func one_run(mode: String, seed: int) -> Dictionary:
	OS.set_environment("KEY_SEED", str(seed))
	rng.seed = seed * 977 + 13
	await load_level("ch01_l7_a")
	for f in ["lantern_on", "garden_open", "at_hall", "order_read", "roles_placed", "brazier_f"]:
		level.v6.set_flag(f)
	if mode != "nobrazier":
		level.v6.set_flag("brazier_t")
	var a: HeroBody = level.v6.actor()
	a.global_position = Vector2(2800, HY)
	var w: Node = get_first_node_in_group("v6_waves")
	var night: Node = get_first_node_in_group("v6_night")
	night.set("oil", 0.8)
	var out := {"w12": 0, "w3": 0, "lost": false, "min": 1.0, "flanked": 0, "cues": 0}
	var hits := 0
	var due := -1.0
	var time := 0.0
	while time < 170.0 and not level.v6.has("waves_done"):
		a = level.v6.actor()
		level.control.run = clampf((2800.0 - a.global_position.x) / 80.0, -1.0, 1.0) if absf(2800.0 - a.global_position.x) > 30.0 else 0.0
		var close := false
		for e in w.echoes:
			if float(e.gone) <= 0.0 and float(e.stun) <= 0.0 and (e.pos as Vector2).distance_to(a.global_position + Vector2(0, -90)) < 190.0:
				close = true
		if mode != "nobell" and close and w.bell_cool <= 0.0:
			if due < 0.0:
				due = time + rng.randf_range(0.15, 0.45)
			elif time >= due and a.is_on_floor():
				level.control.fire = true
				due = -1.0
		elif not close:
			due = -1.0
		await process_frame
		time += 1.0 / 60.0
		if w.hits > hits:
			if w.k >= 2:
				out.w3 += w.hits - hits
			else:
				out.w12 += w.hits - hits
			hits = w.hits
		if level.defeats > 0:
			out.lost = true
			break
	out.min = night.min_oil
	out.flanked = w.flanked
	out.cues = w.cues
	if OS.get_environment("WDBG") != "":
		print("      ", w.hit_log, " rings ", w.rings)
	await unload()
	return out
