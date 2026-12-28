extends "res://tests/v6_base.gd"
## TASK_45 row 5: a job is done only by the one it asks for (hero / helper / Pilo), only with its tool and its carried thing;
## the way past it stays closed (a solid body) until then.


func run() -> void:
	await load_level("ch01_l2_a")
	var p: Party = level.v6.party
	var beam := task("s1_beam")
	put(1060.0)
	await secs(3.0)
	ok(not beam.done, "the hero cannot do Tamrel's job")
	var gate := prop("v6_gate", func(d): return d.needs.has("s1_beam"))
	ok(gate.body != null and not gate.open, "the gate is closed until it is done")
	put(880.0)
	await secs(0.4)
	p.switch_to_near()                       # step 129: he is called, comes in, and works with his own power button
	await _at_work(p)
	put(1060.0)
	await secs(1.6)
	ok(not beam.done, "Tamrel beside his job, his power not pressed: nothing is done yet")
	level.control.fire = true
	await secs(2.6)
	ok(beam.done and gate.open, "Tamrel does it with his power and the gate opens")
	p.switch_back("button")
	# the hero's own job: needs the tool from the shop and the wedge in his bag
	var wedge := task("wedge_a")
	put(7050.0)
	await secs(2.0)
	ok(not wedge.done and wedge.why == "tool", "no wedge without the bought kit (why=%s)" % wedge.why)
	Economy.add_coins(500)
	Inventory.buy_tool("wedge_rope_kit")
	await secs(2.0)
	ok(not wedge.done and wedge.why == "carry", "no wedge without the wedge in his bag (why=%s)" % wedge.why)
	level.v6.give("wedge_sun")
	await secs(2.0)
	ok(wedge.done and level.v6.has("wedge_a"), "with tool and wedge the hero drives it in")
	Pieces.grant("W2")                       # (without it the «trace of time» window opens beside the pipe)
	await load_level("ch01_l2_b")
	var pipe := task("b_pipe")
	for f in ["b_rope", "b_plate1"]:
		level.v6.set_flag(f)
	put(pipe.global_position.x - 40.0, pipe.global_position.y - 120.0)
	await secs(3.0)
	ok(not pipe.done, "the pipe waits for Pilo: it does nothing for Arsam alone")
	var pb: Party = level.v6.party
	ok(pb.switch_to_near() and pb.actor_id() == "pilo", "Pilo is called to the pipe")
	await _at_work(pb)
	put(pipe.global_position.x - 40.0, pipe.global_position.y - 120.0)
	await secs(0.7)
	level.control.fire = true
	await secs(2.6)
	ok(pipe.done, "Pilo's power: he goes through the pipe")
	pb.switch_back("button")
	level.v6.flags.erase("b_rope")
	var rope := task("b_rope")
	put(1420.0)
	await secs(2.0)
	ok(not rope.done, "Arsam cannot do Quorin's job")
	# TASK_46 (L3-A): the heavy lever L2 is Tamrel's and needs the grandfather's hook (a tool from the shop) first; the elder
	# cub's latch at the end of S5 is Pilo's ("small")
	OS.set_environment("NO_AUX", "1")
	await load_level("ch01_l3_a")
	var p3: Party = level.v6.party
	var hook := task("lv2_hook")
	var lv2 := task("lv2")
	put(lv2.global_position.x, 900.0)
	await secs(2.4)
	ok(not lv2.done, "L3-A: the grandfather cannot pull Tamrel's heavy lever")
	put(hook.global_position.x, 900.0)
	await secs(2.0)
	ok(not hook.done and hook.why == "tool", "L3-A: no hook on the lever without the bought hook (why=%s)" % hook.why)
	Economy.add_coins(200)
	ok(Inventory.buy_tool("lever_hook") != false, "L3-A: the hook is bought in the shop")
	await secs(2.0)
	ok(hook.done, "L3-A: with the hook bought the grandfather sets it")
	var post: Node2D = p3.posts.filter(func(q): return String(q.d.id) == "t2")[0].node
	put(post.global_position.x, 900.0)
	await secs(0.5)
	ok(p3.switch_to_near(), "L3-A: the switch to Tamrel at t2")
	put(lv2.global_position.x, 900.0)
	await secs(2.6)
	ok(lv2.done, "L3-A: Tamrel pulls the hooked lever")
	p3.switch_back("button")
	# TASK_46 part B (L3-B): the log over the chasm is Quorin's; the pipe wants Pilo SMALL (form 1), the plate Pilo HEAVY (form 2):
	# the wrong form says so (why = "form") and ✦ fixes it
	OS.set_environment("FOX_STAGE", "2")
	Pieces.grant("Q2")
	Pieces.grant("W3")
	await load_level("ch01_l3_b")
	var blog := task("b_log")
	put(blog.global_position.x, 1100.0)
	await secs(2.4)
	ok(not blog.done, "L3-B: Arsam cannot drop the hanging log (Quorin's sling)")
	var pipe2 := task("s3_inside")
	put(pipe2.global_position.x, 1250.0)
	level.companion.global_position = level.hero.global_position + Vector2(-80, 0)
	await secs(2.4)
	ok(not pipe2.done and pipe2.why == "form", "L3-B: big Pilo does not fit the pipe (why=%s)" % pipe2.why)
	level.v6.get_meta("hud").press_form()
	await secs(2.6)
	ok(int(level.companion.call("current_form")) == 1 and pipe2.done, "L3-B: ✦ form 1 (small): Pilo goes through the pipe")
	level.v6.set_flag("gates_ok")
	var plate := task("s4_plate")
	put(plate.global_position.x, 1200.0)
	level.companion.global_position = level.hero.global_position + Vector2(-80, 0)
	await secs(2.4)
	ok(not plate.done and plate.why == "form", "L3-B: small Pilo is too light for the plate (why=%s)" % plate.why)
	level.v6.get_meta("hud").press_form()
	await secs(2.6)
	ok(int(level.companion.call("current_form")) == 2 and plate.done, "L3-B: ✦ form 2 (heavy): Pilo pushes the stone onto the plate")
	OS.set_environment("FOX_STAGE", "")
	# TASK_47 (L4-A): the rhythm hammer is the required purchase: without it the hall's job says so and the trunks take no
	# blow; bought, both work. Fenwyl's reading is hers, the plank on the beatless root Tamrel's, the root hole the elder cub's
	OS.set_environment("NO_AUX", "1")
	await load_level("ch01_l4_a")
	for f in ["rh1", "rh2", "rh3"]:
		level.v6.set_flag(f)
	var hm := task("hammer_out")
	put(hm.global_position.x, 1500.0)
	await secs(1.6)
	ok(not hm.done and hm.why == "tool", "L4-A: no rhythm hammer: the hall's job waits (why=%s) and its tag sends to the shop" % hm.why)
	var dr: Node2D = prop("v6_drums")
	put(dr.trunk_x(dr.expected()), 1500.0)
	await secs(0.4)
	level.control.fire = true
	await secs(0.6)
	ok(dr.good == 0 and dr.wrongs == 0 and not dr.armed(), "L4-A: without the hammer the trunks do not count a blow")
	Economy.add_coins(300)
	ok(Inventory.buy_tool("rhythm_hammer") != false, "L4-A: the rhythm hammer is bought in the shop")
	put(hm.global_position.x, 1500.0)
	await secs(1.6)
	ok(hm.done, "L4-A: with the hammer the job is done")
	put(dr.trunk_x(dr.expected()), 1500.0)
	await secs(0.6)
	level.control.fire = true
	await secs(0.6)
	ok(dr.good == 1, "L4-A: with the hammer the right trunk counts")
	var rd := task("drums_read")
	put(rd.global_position.x, 1500.0)
	await secs(2.4)
	ok(not rd.done, "L4-A: the grandfather cannot read the carvings for Fenwyl")
	var pl := task("s3_plank")
	put(pl.global_position.x, 1500.0)
	await secs(2.4)
	ok(not pl.done, "L4-A: the plank on the beatless root is Tamrel's job")
	# TASK_47 (L4-B): Quorin's sling is his; the vine ladder wants Pilo SMALL (✦ form 1); the corridor's light is Pilo's spark;
	# a heavy pressure root counts only Pilo form 2 told «بمان»
	OS.set_environment("FOX_STAGE", "2")
	Pieces.grant("Q3")
	Pieces.grant("W4")
	await load_level("ch01_l4_b")
	level.v6.set_flag("roots_awake")
	var hold := task("s2_hold")
	put(hold.global_position.x, 3100.0)
	await secs(2.0)
	ok(not hold.done, "L4-B: Arsam cannot hold the root's knot for Quorin")
	var lit := task("s4_lit")
	put(lit.global_position.x, 1800.0)
	level.companion.global_position = level.hero.global_position + Vector2(-90, 0)
	await secs(0.3)
	ok(String(lit.d.who) == "pilo" and String(lit.d.power) == "spark", "L4-B: the corridor's light is Pilo's spark (who %s, power %s)" % [lit.d.who, lit.d.power])
	var lad := task("s3_ladder")
	put(lad.global_position.x, 2700.0)
	level.companion.global_position = level.hero.global_position + Vector2(-80, 0)
	while int(level.companion.call("current_form")) != 2:
		level.companion.call("next_form")
	await secs(2.6)
	ok(not lad.done, "L4-B: Pilo in form 2 does not pass the root hole (the ladder waits for ✦ form 1)")
	while int(level.companion.call("current_form")) != 1:
		level.companion.call("next_form")
	await secs(2.6)
	ok(lad.done, "L4-B: Pilo SMALL (✦ form 1) frees the vine ladder")
	var kn: Node2D = prop("v6_knots")
	var heavy: Array = []
	for q in kn.d.pads:
		if String(q[2]) == "heavy":
			heavy = q
	put(float(heavy[0]) + 300.0, 1900.0)
	level.companion.global_position = Vector2(float(heavy[0]), float(heavy[1]))
	level.companion.order_stay = true
	await secs(0.2)
	ok(kn._pilo_pad == -1, "L4-B: Pilo SMALL told «بمان» on a heavy root does not press it")
	level.companion.order_stay = false
	OS.set_environment("FOX_STAGE", "")
	# TASK_48 (L5-A): the spring's job wants the gutter maker (the required purchase: the job says so and offers the shop);
	# the posts under the gutters are Tamrel's; the water wheel wants old Pilo in form 2 (heavy)
	await load_level("ch01_l5_a")
	var kit := task("kit_out")
	if Inventory.tool_level("gutter_kit") <= 0:
		put(kit.global_position.x, 600.0)
		await secs(1.0)
		ok(not kit.done and String(kit.why) == "tool", "L5-A: without the gutter maker the spring's job waits (why=%s)" % kit.why)
	level.v6.set_flag("w1")
	var posts := task("s2_posts")
	put(posts.global_position.x, 900.0)
	await secs(2.4)
	ok(not posts.done, "L5-A: the grandfather cannot set the gutter posts for Tamrel")
	level.v6.set_flag("w2")
	var wh := task("wheel_on")
	put(wh.global_position.x + 40.0, 1600.0)
	level.companion.global_position = Vector2(wh.global_position.x, wh.global_position.y - 10.0)
	while int(level.companion.call("current_form")) != 1:
		level.companion.call("next_form")
	await secs(2.6)
	ok(not wh.done, "L5-A: old Pilo in form 1 cannot push the water wheel")
	while int(level.companion.call("current_form")) != 2:
		level.companion.call("next_form")
	await secs(3.0)
	ok(wh.done, "L5-A: old Pilo in form 2 (heavy) turns it")
	await unload()
	# TASK_48 (L5-B): the fruit is Quorin's, the gear is Dravo's to forge; the knot and the gears' axle want Pilo in form 2
	OS.set_environment("FOX_STAGE", "2")
	for piece in ["W5", "Q4"]:                              # (a missing piece's window would stop the game under this test)
		Pieces.grant(piece)
	await load_level("ch01_l5_b")
	var fr := task("fruit_down")
	put(fr.global_position.x, 3300.0)
	await secs(2.4)
	ok(not fr.done, "L5-B: the hero cannot bring Quorin's fruit down")
	level.v6.set_flag("leaf_awake")
	ok(not paused, "L5-B: no window stops the game while these are tried")
	var gf := task("gear_forged")
	put(gf.global_position.x, 2700.0)
	await secs(2.4)
	ok(not gf.done, "L5-B: the hero cannot forge Dravo's gear")
	var c: Companion = level.companion
	var g: Node2D = prop("v6_gears")
	var knot_root: Node2D = prop("v6_hold")
	var knot := Vector2(float(knot_root.d.knot[0]), float(knot_root.d.knot[1]))
	for f in [1, 2]:
		while int(c.call("current_form")) != f:
			c.call("next_form")
		put(float(g.d.axle) - 120.0, 2700.0)
		c.global_position = Vector2(float(g.d.axle), 2790.0)
		c.order_stay = true
		await secs(0.4)
		ok(g.axle_held() == (f == 2), "L5-B: Pilo form %d %s the gears' axle" % [f, "holds" if f == 2 else "cannot hold"])
		put(knot.x - 150.0, knot.y - 60.0)
		c.global_position = knot + Vector2(0, -10)
		c.order_stay = true
		await secs(0.6)
		ok((knot_root.held_t > 0.0) == (f == 2), "L5-B: Pilo form %d %s the root knot" % [f, "holds" if f == 2 else "cannot hold"])
		c.order_stay = false
		await secs(3.6)
	OS.set_environment("FOX_STAGE", "")
	await unload()
	await l6b_gates()


## TASK_49 (L6-B): only Verdlin grows the S1 mushroom; only Pilo (spark) lights S3; only Pilo's small form opens the key's
## lock; the hero cannot do Verdlin's cap roots or Dravo's lever.
func l6b_gates() -> void:
	OS.set_environment("FOX_STAGE", "2")
	Pieces.grant("Q5")
	await load_level("ch01_l6_b")
	var soil: Node2D = prop("v6_soil")
	level.v6.set_flag("verdlin_out")
	await secs(0.3)
	put(soil.global_position.x - 40.0, soil.global_position.y - 100.0)
	await secs(2.0)
	ok(soil.state == "bare", "L6-B: without Verdlin walking with him nothing grows")
	while String(level.companion.kind_id) != "verdlin":
		level.companion.next_form()
		await secs(0.3)
	await secs(1.0)
	ok(soil.state != "bare", "L6-B: Verdlin by the wet soil grows the mushroom")
	var lamp := task("s3_lit")
	put(lamp.global_position.x, lamp.global_position.y - 100.0)
	await secs(2.4)
	ok(not lamp.done, "L6-B: Verdlin cannot make Pilo's spark")
	level.v6.carry["cap_key"] = 1
	var lock := task("key_ok")
	while not (String(level.companion.kind_id) == "pilo" and level.companion.current_form() == 2):
		level.companion.next_form()
		await secs(0.3)
	put(lock.global_position.x, lock.global_position.y - 100.0)
	await secs(2.4)
	ok(not lock.done, "L6-B: big Pilo does not fit through the stem's hole")
	while not (String(level.companion.kind_id) == "pilo" and level.companion.current_form() == 1):
		level.companion.next_form()
		await secs(0.3)
	await secs(2.4)
	ok(lock.done, "L6-B: small Pilo opens the key's lock from inside")
	for flag in ["two_held", "lever3"]:
		var n := task(flag)
		put(n.global_position.x, n.global_position.y - 100.0)
		await secs(2.4)
		ok(not n.done, "L6-B: the hero alone cannot do %s" % flag)
	OS.set_environment("FOX_STAGE", "")
	# TASK_50 (L7-A): the lantern needs the bought lantern and bell; the SMALL role needs Pilo in form 1; the GROW role needs elder
	# Verdlin; a socket takes its role only when the role was brought
	Inventory.awaken("pilo_elder")
	Inventory.awaken("verdlin_elder")
	await load_level("ch01_l7_a")
	var lantern := task("lantern_on")
	put(lantern.global_position.x, 2800.0)
	await secs(2.0)
	ok(not lantern.done and lantern.why == "tool", "L7-A: no lantern without the bought lantern and bell (why=%s)" % lantern.why)
	var g := prop("v6_gate", func(d): return d.needs.has("lantern_on"))
	ok(g.body != null and not g.open, "L7-A: the way is shut until the lantern is lit")
	Economy.add_coins(300)
	Inventory.buy_tool("lantern_bell")
	await secs(2.0)
	ok(lantern.done and g.open, "L7-A: with it bought the lantern is lit and the way opens")
	for i in 4:
		if String(level.companion.kind_id) == "verdlin_elder":
			break
		level.v6.get_meta("hud").press_form()
		await secs(0.4)
	var small := task("has_small")
	put(small.global_position.x, 2200.0)
	await secs(1.5)
	ok(not small.done and small.why == "companion", "L7-A: the crack under water wants Pilo, not Verdlin (why=%s)" % small.why)
	for i in 4:
		if String(level.companion.kind_id) == "pilo_elder":
			break
		level.v6.get_meta("hud").press_form()
		await secs(0.4)
	var grow := task("has_grow")
	put(grow.global_position.x, 700.0)
	await secs(2.0)
	ok(not grow.done and grow.why == "companion", "L7-A: the seed wants elder Verdlin (why=%s)" % grow.why)
	var em := prop("v6_emblems")
	ok(not em.ready_for("strike") and not em.ready_for("grow"), "L7-A: an empty socket takes nothing before the role is brought")
	# TASK_51 (L8-A): each job of the lair's mouth wants its own one; the song stone wants P7 and the bought song badge; the
	# ritual's ground stays shut until the stone is whole
	# TASK_51 (L8-B): the broken bridge is Verdlin's, the shaking horn Pilo's second form; the lair stays shut without W8
	await load_level("ch01_l8_b")
	var bridge := task("bridge_grown")
	put(bridge.global_position.x, 1500.0)
	await secs(2.0)
	ok(not bridge.done, "L8-B: the grandson cannot bridge the gap himself (Verdlin's job)")
	var horn2 := task("horn_held")
	put(horn2.global_position.x, 1500.0)
	await secs(2.0)
	ok(not horn2.done, "L8-B: nor hold the shaking horn (Pilo's second form)")
	put(3840.0, 1500.0)
	await secs(1.0)
	ok(paused and root.find_children("*", "CanvasLayer", true, false).any(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("trace_window.gd")) and get_nodes_in_group("arena").is_empty(),
		"L8-B: without W8 the trace (back to L8-A) opens before the gate; no fight begins")
	paused = false
	await load_level("ch01_l8_a")
	var horn := task("horn_propped")
	put(horn.global_position.x, 2200.0)
	await secs(2.0)
	ok(not horn.done, "L8-A: the grandfather cannot lift the fallen horn (Tamrel's job)")
	var g1 := prop("v6_gate", func(d): return d.needs.has("horn_propped"))
	ok(g1.body != null and not g1.open, "L8-A: the way is shut until the horn is up")
	var note := task("note_heard")
	put(note.global_position.x, 2200.0)
	await secs(1.5)
	ok(not note.done, "L8-A: the hollow note is Fenwyl's")
	ok(paused and root.find_children("*", "CanvasLayer", true, false).any(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("trace_window.gd")),
		"L8-A: without P7 the time trace (the way back to L7-A) opens before the song stone")
	Pieces.grant("P7")
	await load_level("ch01_l8_a")
	level.v6.set_flag("note_heard")
	var whole := task("stone_whole")
	put(whole.global_position.x, 2200.0)
	await secs(2.0)
	ok(not whole.done and whole.why == "tool", "L8-A: no song stone without the bought song badge (why=%s)" % whole.why)
	var g2 := prop("v6_gate", func(d): return d.needs.has("stone_whole"))
	ok(g2.body != null and not g2.open and get_nodes_in_group("arena").is_empty(), "L8-A: the ritual does not begin without it")
	Economy.add_coins(300)
	Inventory.buy_tool("song_mark")
	await secs(2.0)
	ok(whole.done and g2.open, "L8-A: with it bought the stone is whole and the way opens")
	await unload()


## the called companion has walked in and the player holds him
func _at_work(p: Party) -> void:
	for i in 200:
		if String(p.get("phase")) == "work":
			return
		await process_frame
