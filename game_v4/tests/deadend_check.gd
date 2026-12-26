extends SceneTree
## TASK_33 row 4: dead-end test. The hero is put on every walkable surface every STEP px (default 200) of the level and, with the
## same inputs a finger gives (run + a jump when a wall blocks), tries to go RIGHT (and, if that fails, LEFT) for 3 s.
## A point is a DEAD END when neither direction moves him >= 120 px and he is not at a level end that has a visible cliff.
##   LEVEL=ch01_l1_a [STEP=200] godot --headless --fixed-fps 60 -s res://tests/deadend_check.gd
## Q141 (rule 16): V6 levels ("v6": true) have their own mode (_run_v6); the L1 mode below is unchanged. In V6 a point is a DEAD END
## when, from it, neither running/jumping (5 s each way, root boards included) moves the actor >= 120 px AND what holds him is not a
## closed way whose job can be done from his side (a gate with a readable reason whose flags a job / place / arena on this side sets).
## Besides, the data chain: every goal's flag and every flag a gate or a job needs must be made by something in the level whose own
## needs are made too (a puzzle that can never be finished is a dead end even where the hero can still walk).
var level: Node2D
var hero: HeroBody
var ctl: TouchControl


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_deadend_deeds.json")
	if OS.get_environment("LEVEL").begins_with("ch01_l1_") == false:        # (V6: no intro window, own temporary saves)
		var dir := OS.get_user_data_dir() + "/deadend_v6_" + OS.get_environment("V6_TAG")
		for pair in [["EC_PATH", "eco"], ["PIECES_PATH", "pieces"], ["CARDS_PATH", "cards"], ["PROGRESS_PATH", "progress"]]:
			OS.set_environment(String(pair[0]), dir + String(pair[1]) + ".json")
			DirAccess.remove_absolute(dir + String(pair[1]) + ".json")
		OS.set_environment("NO_INTRO", "1")
		OS.set_environment("SKIP_LOADING", "1")
		OS.set_environment("NO_ARENA", "1")         # (the guardian's fight is a job of its own: arena_check tests it)
	Flow.level = OS.get_environment("LEVEL")
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	_run.call_deferred()


func surfaces(runs: Array, x: float) -> Array:
	var out: Array = []
	var tops: Array = []
	for r in runs:
		if r is Dictionary and bool(r.get("float", false)):
			continue
		var pts0: Array = r["pts"] if r is Dictionary else r
		for i in pts0.size() - 1:
			var a0: Array = pts0[i]
			var b0: Array = pts0[i + 1]
			if float(a0[0]) <= x and x <= float(b0[0]):
				tops.append(float(a0[1]) + (float(b0[1]) - float(a0[1])) * (x - float(a0[0])) / maxf(float(b0[0]) - float(a0[0]), 0.001))
	for r in runs:
		var pts: Array = r["pts"] if r is Dictionary else r
		for i in pts.size() - 1:
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			if float(a[0]) <= x and x <= float(b[0]):
				var y := float(a[1]) + (float(b[1]) - float(a[1])) * (x - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001)
				var dup := false
				var buried := false
				for ty in tops:
					if ty < y - 60.0 and not (r is Dictionary and bool(r.get("float", false))):
						buried = true       # a hill/mound above it: this surface is inside the earth (nobody can stand there)
				if buried:
					continue
				for o in out:
					if absf(o - y) < 40.0:
						dup = true
				if not dup:
					out.append(y)
	return out


func reset_hero(x: float, y: float) -> void:
	var guard := 0
	while bool(level.get("_rescuing")) and guard < 900:
		await physics_frame
		guard += 1
	hero.global_position = Vector2(x, y - 6.0)
	hero.velocity = Vector2.ZERO
	hero.frozen = false
	hero.pose = ""
	hero.climbing = false
	hero.vine = null
	hero.hurt_t = 0.0
	hero.invuln = 0.0
	hero.breath = HeroBody.BREATH_MAX
	hero.cloak = false
	hero.egg = false
	hero.state = "idle"
	ctl.run = 0.0
	ctl.holding = false
	ctl.jump_power = 0.0
	level.set("_rescuing", false)
	for i in 20:
		await physics_frame
	for g in get_nodes_in_group("l1_guard"):
		g._blind = 99999.0


func _try(dir: float, seconds: float) -> float:
	var x0 := hero.global_position.x
	var t := 0.0
	while t < seconds:
		ctl.run = dir
		ctl.holding = hero.swimming and hero.global_position.y - 70.0 > hero.surface_y + 60.0
		if hero.is_on_floor() and hero.is_on_wall():
			ctl.jump_power = 1.0
			ctl.jump_dir = dir
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if bool(level.get("_rescuing")):
			break
	ctl.run = 0.0
	return (hero.global_position.x - x0) * dir


func _run() -> void:
	await process_frame
	if bool(level.data.get("v6", false)):
		await _run_v6()
		return
	hero = level.hero
	ctl = level.control
	ctl.set_process(false)
	ctl.set_process_unhandled_input(false)
	for g in get_nodes_in_group("l1_guard"):
		g._blind = 99999.0
	var step := float(OS.get_environment("STEP")) if OS.get_environment("STEP") != "" else 200.0
	var runs: Array = level.data["ground"]
	var b: Array = level.data["bounds"]
	var x := float(b[0]) + 100.0
	if OS.get_environment("XMIN") != "":
		x = float(OS.get_environment("XMIN"))
	var xmax := float(OS.get_environment("XMAX")) if OS.get_environment("XMAX") != "" else float(b[1]) - 60.0
	var dead: Array = []
	# the finale pocket (smoke gate -> cage) is solid until the lamp clears it: the test ends at the gate (the bot tests the rest)
	for pd in level.data["props"]:
		if String(pd.type) == "l1_gate" and x < float(pd.x):
			xmax = minf(xmax, float(pd.x) - 100.0)
	var n := 0
	while x < xmax:
		for y in surfaces(runs, x):
			await reset_hero(x, y)
			n += 1
			var r := await _try(1.0, 3.0)
			var res := "R%d" % int(r)
			if OS.get_environment("VERBOSE") != "":
				print("  after R: pos=", hero.global_position, " state=", hero.state, " floor=", hero.is_on_floor(), " wall=", hero.is_on_wall(), " swim=", hero.swimming, " vel=", hero.velocity, " cols=", hero.get_slide_collision_count(), " run=", ctl.run, " jp=", ctl.jump_power)
			if r < 120.0 and hero.global_position.x < float(b[1]) - 120.0:
				await reset_hero(x, y)
				var l := await _try(-1.0, 3.0)
				res += " L%d" % int(l)
				if l < 120.0 and hero.global_position.x > float(b[0]) + 120.0 and hero.grip_drain <= 0.0:       # (held by the octopus of the lair: freed by cuts or arrows, tested by octopus_check)
					dead.append("x=%d y=%d  %s  [state=%s floor=%s wall=%s rescuing=%s frozen=%s pos=%s vel=%s]" % [x, y, res, hero.state, hero.is_on_floor(), hero.is_on_wall(), level.get("_rescuing"), hero.frozen, hero.global_position, hero.velocity])
		x += step
	print("DEADEND positions=%d dead=%d" % [n, dead.size()])
	for d in dead:
		print("  DEAD ", d)
	quit(1 if dead.size() > 0 else 0)


# ------------------------------------------------------------------------------------------------ Q141: the V6 mode
## the flags something in the level makes, with what that thing needs and where it stands
func _makers() -> Dictionary:
	var out := {}
	for pd in level.data["props"]:
		var t := String(pd.type)
		var made: Array = []
		if pd.has("flag") and t in ["v6_task", "v6_at", "v6_target", "v6_arena", "v6_basket", "v6_noteshow"]:
			made.append(String(pd.flag))
		if t == "v6_gears":                                       # (TASK_48 L5-B: the gears set their flag in the water's order)
			made.append(String(pd.get("set", "gears_ok")))
		if t == "v6_levers" and pd.has("set"):
			made.append(String(pd.set))
		if t == "v6_knots" and pd.has("set"):             # (TASK_47 L4-B: the drum room's four knots struck in W4's order)
			made.append(String(pd.set))
		if t == "v6_carving" and pd.has("flag"):          # (TASK_47 L4-A: a carving read at a tunnel's end)
			made.append(String(pd.flag))
		if t == "v6_drums" and pd.has("set"):             # (the trunks struck in the carvings' order; it needs what they need)
			made.append(String(pd.set))
			pd = pd.duplicate()
			pd["needs"] = (pd.get("needs", []) as Array) + (pd.get("seen", []) as Array)
		if t in ["v6_gutters", "v6_channels"] and pd.has("flag"):     # (TASK_48 L5-A: the water reaches the net's end / the right channel)
			made.append(String(pd.flag))
			if pd.has("support"):
				pd = pd.duplicate()
				pd["needs"] = (pd.get("needs", []) as Array) + [String(pd.support)]
		if t == "v6_emblems":                             # (TASK_50 L7-A: the three roles, each brought first, stand in their sockets)
			made.append(String(pd.set))
			pd = pd.duplicate()
			pd["needs"] = (pd.sockets as Array).map(func(q): return String(q.has))
		if t == "v6_lullaby":                             # (TASK_50 L7-B: the three notes sung in order)
			made.append(String(pd.set))
			if pd.has("encore"):
				made.append(String(pd.encore.set))
		if t in ["v6_waves", "v6_memory"]:                # (TASK_50: the waves pass / the memory is shown)
			made.append(String(pd.flag))
		if t in ["v6_lairshow", "v6_sidestones"]:          # (TASK_51 L8-A: the horns light / the two side stones are lit)
			made.append(String(pd.flag))
		if t == "v6_soil" and pd.has("flag"):              # (TASK_49 L6-A: the mound's mushroom stands)
			made.append(String(pd.flag))
		if t in ["v6_capdoor"] and pd.has("set"):          # (TASK_49 L6-B: the three caps open together)
			made.append(String(pd.set))
		if t == "v6_soil_bed":                             # (all six stand / he is across)
			made.append_array([String(pd.get("up", "bridge_up")), String(pd.get("across", "bridge_across"))])
		if t == "v6_item":
			made.append("got_piece")
			if pd.has("flag"):                            # (TASK_46 part B: the key at the bottom of the shaft)
				made.append(String(pd.flag))
		if t == "v6_piece":
			made.append("piece_" + String(pd.id))
		for f in made:
			if not out.has(f):
				out[f] = []
			out[f].append({"x": float(pd.get("x", pd.get("x0", 0.0))), "needs": pd.get("needs", []), "type": t})
	for r in level.data.get("rules", []):
		if r.has("set"):
			out[String(r.set)] = [{"x": -1e9, "needs": r.get("all", []), "type": "rule"}]
	for f in (level.data.get("party", {}) as Dictionary).get("flags", []):
		out[String(f)] = [{"x": -1e9, "needs": [], "type": "party"}]
	if level.data.has("resume_flags"):
		pass
	return out


## every flag in `list` can be made (its maker's needs too, no loops); "never" is the end marker of a goal list
func _makeable(f: String, makers: Dictionary, seen: Array) -> bool:
	if f == "never" or f.begins_with("piece_"):
		return true
	if seen.has(f) or not makers.has(f):
		return false
	for m in makers[f]:
		var ok := true
		for n in m.needs:
			if not _makeable(String(n), makers, seen + [f]):
				ok = false
		if ok:
			return true
	return false


## standing places: the ground (not buried in a hill) and the root boards / walkways
func _stands(x: float) -> Array:
	var ys := surfaces(level.data["ground"], x)
	for pd in level.data["props"]:
		if String(pd.type) in ["walkway", "bridge", "log"] and float(pd.x0) <= x and x <= float(pd.x1):
			var y1 := float(pd.get("y1", pd.y))
			ys.append(float(pd.y) + (y1 - float(pd.y)) * (x - float(pd.x0)) / maxf(float(pd.x1) - float(pd.x0), 1.0))
	return ys


## TASK_47 (L4-B): a way-back window the last probe opened (the hero stood by a shadowy place) is shut before the next probe
func _no_window() -> void:
	for w in get_nodes_in_group("trace_window"):
		w.call("close")
	await process_frame
	paused = false


## the closed way that holds him (a v6 gate / wall still shut within 200 px of where he stopped), or {}
func _holding_gate(at: Vector2) -> Dictionary:
	for g in get_nodes_in_group("v6_gate"):
		if not bool(g.open) and absf(g.global_position.x - at.x) < 200.0 and at.y <= g.global_position.y + 40.0 and at.y >= g.global_position.y - float(g.d.get("h", 1300.0)) - 40.0:
			return g.d
	return {}


## Q143 (ط): documented exceptions, each with the level, the probe x and why it is not a real dead end. The data of the locked
## levels is not changed for a test.
const KNOWN := [
	{"level": "CH01_L2_A", "x": 6800, "why": "east of the closed guardian's body: a player only gets there after freeing him (his body is " +
		"taken away then); a probe put there before that is wedged mid-air against the body"},
]


func _known(x: float) -> String:
	for k in KNOWN:
		if String(k.level) == String(level.data.get("id", "")) and absf(float(k.x) - x) < 60.0:
			return String(k.why)
	return ""


func _run_v6() -> void:
	Flow.level = ""                     # (no preparation window from a tool job: that window pauses the game)
	hero = level.hero
	ctl = level.control
	ctl.set_process(false)
	ctl.set_process_unhandled_input(false)
	var makers := _makers()
	var bad: Array = []
	# 1) the data chain
	for g in level.data.get("goals", []):
		if not _makeable(String(g.until), makers, []):
			bad.append("goal %s: flag %s is never made" % [g.key, g.until])
	for pd in level.data["props"]:
		for n in pd.get("needs", []):
			if not _makeable(String(n), makers, []):
				bad.append("%s at x=%d needs %s, which nothing makes" % [pd.type, int(pd.get("x", pd.get("x0", 0))), n])
		if String(pd.type) == "v6_gate" and not pd.has("why"):
			bad.append("gate at x=%d has no readable reason (why)" % int(pd.x))
	# 2) the walk test from every standing place
	var step := float(OS.get_environment("STEP")) if OS.get_environment("STEP") != "" else 200.0
	var b: Array = level.data["bounds"]
	var x := float(OS.get_environment("XMIN")) if OS.get_environment("XMIN") != "" else float(b[0]) + 100.0
	var xmax := float(OS.get_environment("XMAX")) if OS.get_environment("XMAX") != "" else float(b[1]) - 60.0
	var n := 0
	var waits := 0
	var ex: Array = level.data.get("exit", [INF, 0])
	while x < xmax:
		var skip := x >= float(ex[0]) - 100.0                # (at the exit the level ends: that is the goal, not a dead end)
		for pd in level.data["props"]:                       # (on falling planks he drops into the pit and is rescued back: a trap, not a dead end)
			if String(pd.type) == "v6_loose" and float(pd.x0) <= x and x <= float(pd.x1):
				skip = true
		for y in ([] if skip else _stands(x)):
			paused = false
			level.set("_finished", false)          # (a probe that walked through the exit gate ended the level: undo that)
			hero.control = ctl
			for w in get_nodes_in_group("prep_window") + get_nodes_in_group("arena") + get_nodes_in_group("rescue_bubble") + get_nodes_in_group("trace_window"):
				w.queue_free()                     # (and an arena, a rescue or a way-back window a probe walked into: each probe starts clean)
			await process_frame                    # (gone before the probe starts: a window freed late paused the next probe)
			paused = false
			if level.get("health") != null:          # (a probe's falls and bites must not add up to a defeat in a later probe)
				level.set("health", level.HEALTH_MAX)
				level.set("_defeated", false)
			await reset_hero(x, y)
			await _no_window()
			n += 1
			var r := await _try(1.0, 5.0)
			var stop_r := hero.global_position
			if r >= 120.0 or hero.global_position.x >= float(b[1]) - 160.0:
				continue
			if level.get("health") != null:
				level.set("health", level.HEALTH_MAX)
			level.set("_finished", false)          # (the run to the right may have reached the way out)
			hero.control = ctl
			paused = false
			await reset_hero(x, y)
			await _no_window()
			var l := await _try(-1.0, 5.0)
			if l >= 120.0 or hero.global_position.x <= float(b[0]) + 160.0:
				continue
			# held both ways: fine only if a closed way holds him and its job can be done from his side
			var held := false
			for at in [stop_r, hero.global_position]:
				var gd := _holding_gate(at)
				if gd.is_empty():
					continue
				var side := -1.0 if at.x < float(gd.x) else 1.0
				var doable := true
				for f in gd.get("needs", []):
					var any := false
					for m in makers.get(String(f), []):
						if (float(m.x) - float(gd.x)) * side > 0.0 or m.type == "rule" or m.type == "party":
							any = true
					doable = doable and any
				held = held or doable
			if held:
				waits += 1
				continue
			if _known(x) != "":
				print("  KNOWN x=%d y=%d (Q143): %s" % [x, y, _known(x)])
				continue
			bad.append("x=%d y=%d  R%d L%d  stopped at %s (swim=%s floor=%s frozen=%s actor=%s state=%s working=%s paused=%s groups=%s)" % [x, y, int(r), int(l), hero.global_position, hero.swimming, hero.is_on_floor(), hero.frozen, level.v6.actor_id(), hero.state, hero.get_meta("working", false), paused, [get_nodes_in_group("arena").size(), get_nodes_in_group("rescue_bubble").size(), get_nodes_in_group("trace_window").size()]])
		x += step
	print("DEADEND v6 %s positions=%d waiting_for_a_job=%d dead=%d" % [level.data.get("id", ""), n, waits, bad.size()])
	for d in bad:
		print("  DEAD ", d)
	quit(1 if bad.size() > 0 else 0)
