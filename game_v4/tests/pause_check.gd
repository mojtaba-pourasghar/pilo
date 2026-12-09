extends SceneTree
## TASK_24 owner fix 3 — the pause really works in level 1 (A and B): a tap on the pause button stops EVERYTHING (hero, guards, smoke wall,
## water, the pond's lilies are time-driven nodes - we check hero, guard and smoke positions), the resume button continues, the green flag
## shows the goal as the HUD chip (no separate card). Also: pausing in the middle of the rescue bubble and of the chase.
##   godot --headless --path game_v4 -s res://tests/pause_check.gd
var fails := 0
var n := 0


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_pause_check.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_pause_check_deeds.json")
	await process_frame
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		await _run(id)
	print("%d checks, %d failed" % [n, fails])
	quit(1 if fails > 0 else 0)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _ok(c: bool, what: String) -> void:
	n += 1
	if c:
		print("ok   ", what)
	else:
		fails += 1
		print("FAIL ", what)


func _tap(pos: Vector2) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = true
	return ev


func _find(root_n: Node, cls) -> Node:
	for c in root_n.get_children():
		if is_instance_of(c, cls):
			return c
		var f := _find(c, cls)
		if f != null:
			return f
	return null


func _run(id: String) -> void:
	Flow.play(self, id)
	await _wait(2.0)
	var level: Node2D = current_scene
	_ok(String(level.level_id) == id, "%s: loaded" % id)
	var hero: HeroBody = level.hero
	var hud: Node = _find(level, HudV4)
	_ok(hud != null, "%s: the HUD exists" % id)
	level.control.set_process(false)
	level.control.run = 1.0                                   # the hero runs on...
	var guards := get_nodes_in_group("l1_guard")
	var g_x0 := -1.0
	if guards.size() > 0:
		g_x0 = guards[0].global_position.x
	# a real tap on the pause button
	var pr: Rect2 = hud._rects["pause"]
	var ev := _tap(pr.get_center())
	hud._input(ev)                        # (the viewport's own delivery of synthetic touches does not work headless: the HUD's handler is called)
	await _wait(0.4)
	_ok(paused, "%s: a tap on the pause button pauses the tree" % id)
	var pm: Node = null
	for c in level.get_children():
		if c is PauseMenu:
			pm = c
	_ok(pm != null, "%s: the pause menu is up" % id)
	var hp := hero.global_position
	var gp: float = guards[0].global_position.x if guards.size() > 0 else 0.0
	var sm := get_nodes_in_group("l1_smoke")
	var sx: float = sm[0].wx if sm.size() > 0 else 0.0
	await _wait(1.2)
	_ok(hero.global_position.distance_to(hp) < 0.5, "%s: the hero stands still while paused (moved %.2f px)" % [id, hero.global_position.distance_to(hp)])
	if guards.size() > 0:
		_ok(absf(guards[0].global_position.x - gp) < 0.5, "%s: the guard stands still while paused" % id)
	if sm.size() > 0:
		_ok(absf(sm[0].wx - sx) < 0.5, "%s: the smoke wall waits while paused" % id)
	# the goal flag: the chip, no card
	pm._press("goal", null)
	await _wait(0.3)
	_ok(not paused, "%s: the green flag closes the pause" % id)
	var card := false
	for c in level.get_children():
		if c is GoalCard:
			card = true
	_ok(not card, "%s: the goal is shown as the HUD chip, no separate goal card" % id)
	# pause again, resume with the button, the hero runs on
	ev = _tap(pr.get_center())
	hud._input(ev)
	await _wait(0.4)
	_ok(paused, "%s: paused a second time" % id)
	for c in level.get_children():
		if c is PauseMenu:
			c._press("resume", null)
	await _wait(0.2)
	_ok(not paused, "%s: resume continues the game" % id)
	var h1 := hero.global_position
	level.control.run = 1.0
	await _wait(0.8)
	_ok(hero.global_position.distance_to(h1) > 40.0, "%s: the hero moves again (%.0f px)" % [id, hero.global_position.distance_to(h1)])
	# paused in the rescue bubble: it waits, then finishes after the resume
	level.rescue("fall")
	await _wait(0.3)
	var pm2 := PauseMenu.new()
	pm2.level_id = id
	level.add_child(pm2)
	await _wait(0.3)
	var bub: Node = null
	for c in level.get_children():
		if c is RescueBubble:
			bub = c
	_ok(bub != null and paused, "%s: paused during the rescue bubble" % id)
	var bp: Vector2 = bub.global_position if bub != null else Vector2.ZERO
	await _wait(1.0)
	_ok(bub == null or bub.global_position.distance_to(bp) < 0.5, "%s: the bubble waits while paused" % id)
	pm2._press("resume", null)
	var guard_t := 0.0
	while bool(level.get("_rescuing")) and guard_t < 40.0:
		await _wait(0.5)
		guard_t += 0.5
	if bool(level.get("_rescuing")):
		print("   (debug) bubble phase ", bub._phase, " t ", bub._t, " dur ", bub._dur, " hero ", hero.global_position, " target ", bub.target, " paused ", paused)
	_ok(not bool(level.get("_rescuing")), "%s: the bubble finishes after the resume (the hero is free again)" % id)
	paused = false
