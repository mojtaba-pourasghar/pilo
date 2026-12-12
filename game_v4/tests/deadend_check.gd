extends SceneTree
## TASK_33 row 4: dead-end test. The hero is put on every walkable surface every STEP px (default 200) of the level and, with the
## same inputs a finger gives (run + a jump when a wall blocks), tries to go RIGHT (and, if that fails, LEFT) for 3 s.
## A point is a DEAD END when neither direction moves him >= 120 px and he is not at a level end that has a visible cliff.
##   LEVEL=ch01_l1_a [STEP=200] godot --headless --fixed-fps 60 -s res://tests/deadend_check.gd
var level: Node2D
var hero: HeroBody
var ctl: TouchControl


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_deadend_deeds.json")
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
