extends "res://tests/v6_base.gd"
## TASK_47: the OPTIONAL helpers' staged acts (V7 catalog) with ONE free trial each (per save). Kimar: 12 s more air under water
## in his zone and his paddle breaks the zone's current (without him the current pushes the swimmer back); Perin: in the air over
## her zone the glider holds him up for 4 s and carries him forward. Never needed to go on (H11).
##   godot --headless --path . --fixed-fps 60 -s res://tests/helper_zone_check.gd


func run() -> void:
	OS.set_environment("NO_AUX", "")
	Flow.complete("ch01_l3_a", 3, 0)
	Flow.complete("ch01_l3_b", 3, 0)
	await load_level("ch01_l3_a")
	var hud = level.v6.get_meta("hud")
	var k = V6.make({"type": "v6_helper_zone", "helper": "kimar", "x": 4500.0, "y": 1006.0, "x0": 4500.0, "x1": 5050.0, "dive": 12.0, "current": 220.0}, level)
	level.add_child(k)
	await frames(2)
	ok(not Inventory.owns_helper("kimar") and not k.present(), "Kimar is not owned: not present")
	# 1) without him: the current pushes the swimmer west
	var a: HeroBody = level.v6.actor()
	a.global_position = Vector2(4800.0, 1150.0)
	a.velocity = Vector2.ZERO
	await secs(1.0)
	ok(a.swimming, "the hero swims in the tunnel water")
	var x0 := a.global_position.x
	await secs(1.0)
	ok(a.global_position.x < x0 - 60.0, "no Kimar: the current pushes him back (%d px in 1 s)" % (a.global_position.x - x0))
	ok(is_equal_approx(a.air_k, 1.0), "no Kimar: the air is the normal 8 s")
	# 2) the free trial at the zone's mouth
	a.global_position = Vector2(4420.0, 1150.0)
	await secs(0.5)
	ok(k.offers_trial() and hud.trial_door() == k, "at the mouth the aux button offers Kimar's free trial")
	ok(hud.press_aux() and k.present() and Inventory.helper_trial_used("kimar"), "the trial lends Kimar (spent)")
	# 3) with him: 20 s of air and no current
	a.global_position = Vector2(4800.0, 1150.0)
	a.velocity = Vector2.ZERO
	await secs(0.6)
	ok(absf(a.air_k - 20.0 / 8.0) < 0.01 and k.dives >= 1, "the dive: air x%.2f (8 s -> 20 s)" % a.air_k)
	x0 = a.global_position.x
	await secs(1.0)
	ok(a.global_position.x >= x0 - 10.0, "his paddle breaks the current (%d px)" % (a.global_position.x - x0))
	ok(k.rig.visible, "Kimar swims beside him (placeholder rig)")
	a.global_position = Vector2(4300.0, 1150.0)
	await secs(0.4)
	ok(is_equal_approx(a.air_k, 1.0), "out of the zone the air is normal again")
	# 4) once per save: a second Kimar zone offers no trial
	var k2 = V6.make({"type": "v6_helper_zone", "helper": "kimar", "x": 3000.0, "y": 900.0, "x0": 3000.0, "x1": 3300.0}, level)
	level.add_child(k2)
	a.global_position = Vector2(2950.0, 900.0)
	await secs(0.5)
	ok(not k2.offers_trial(), "the trial is once: another Kimar zone offers none")

	# 5) Perin: the glider over her zone (4 s, slow fall, forward)
	var p = V6.make({"type": "v6_helper_zone", "helper": "perin", "x": 1200.0, "y": 400.0, "x0": 1200.0, "x1": 3600.0, "glide": 4.0, "fall": 90.0, "speed": 460.0, "dir": 1.0}, level)
	level.add_child(p)
	a.global_position = Vector2(1120.0, 300.0)
	a.velocity = Vector2.ZERO
	await frames(2)
	ok(p.offers_trial(), "Perin's zone offers her free trial")
	ok(p.try_free() and p.present(), "the trial lends Perin")
	a.global_position = Vector2(1300.0, -400.0)
	a.velocity = Vector2.ZERO
	await secs(0.5)
	var y0 := a.global_position.y
	var gx := a.global_position.x
	await secs(2.0)
	ok(a.global_position.y - y0 < 2.0 * 100.0 and a.global_position.x - gx > 700.0, "the glide: %d px down and %d px forward in 2 s" % [a.global_position.y - y0, a.global_position.x - gx])
	var top := 0.0
	var fell_after := false
	for f in 150:
		await frames(1)
		top = maxf(top, p.glide_t)
		if top >= 3.9 and not a.is_on_floor() and a.velocity.y > 300.0:
			fell_after = true
	ok(top >= 3.9 and top < 4.1 and p.glides == 1, "it holds him for 4 s (%.2f s, %d glide)" % [top, p.glides])
	ok(fell_after, "after 4 s he falls again")
	ok(not Inventory.owns_helper("perin"), "a trial never makes the helper owned")
