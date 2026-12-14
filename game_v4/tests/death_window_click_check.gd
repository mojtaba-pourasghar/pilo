extends SceneTree
## TASK_41 row 4: the window of the three ways to go on after the hearts run out, driven ONLY by real mouse events (Input.parse_input_event at the
## on-screen centre of every row) after a real defeat (level.hurt until health 0). Also: a non-free level shows the "one life" row; map button.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --fixed-fps 60 -s res://tests/death_window_click_check.gd -- [--out=dir]
var level: Node
var fails := 0
var checks := 0
var out := ""


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


## Wait until something HAS happened (at most `timeout` seconds of GAME time, the clock the game itself runs on: a slow
## machine draws fewer frames a second, so a timeout on the wall clock gave up too early).
func until(cond: Callable, timeout := 12.0) -> void:
	var t := 0.0
	while not cond.call() and t < timeout:
		await process_frame
		t += root.get_process_delta_time()


## A real click that must do something. A click that did nothing is made again (twice at most) and SAID, so it stays visible.
func click_for(where: Callable, done: Callable, what: String) -> void:
	for attempt in 3:
		var p: Vector2 = where.call()
		if p != Vector2.INF:
			await click(p)
		await until(done, 1.5)
		if done.call():
			return
		print("   click again: ", what)


func click(p: Vector2) -> void:
	p = root.get_final_transform() * p          # (canvas -> window: a small screen shrinks the window)
	var move := InputEventMouseMotion.new()      # the pointer is there before it presses
	move.position = p
	move.global_position = p
	Input.parse_input_event(move)
	for i in 3:
		await process_frame
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		for i in 3:
			await process_frame
		await create_timer(0.08, true, false, true).timeout


func wait(t: float) -> void:
	await create_timer(t, true, false, true).timeout


func shot(name: String) -> void:
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")


func _init() -> void:
	OS.set_environment("NO_INTRO", "1")          # (level 2 opens with its preparation window and story cards)
	for k in ["DEEDS_PATH", "PROGRESS_PATH", "EC_PATH"]:
		OS.set_environment(k, OS.get_user_data_dir() + "/dw_%s.json" % k.to_lower())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _win() -> DeathWindow:
	for c in level.get_children():
		if c is DeathWindow:
			return c
	return null


func _start() -> void:
	if level != null:
		level.queue_free()
		await wait(0.3)
	var want := OS.get_environment("LEVEL")
	Flow.level = want if want != "" else "ch01_l1_b"
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for c in level.get_children():
		if c is GoalCard:
			c._go()
	await wait(3.0)
	for c in level.get_children():
		if c is Countdown:
			c.queue_free()
	await wait(0.5)


func _knock_out() -> void:
	for i in 4:
		level.hero.invuln = 0.0
		level.hurt(level.hero.global_position.x + 50.0, "test", 2)
		if level.health <= 0:
			break
		await wait(0.1)


func _run() -> void:
	DirAccess.remove_absolute(OS.get_environment("EC_PATH"))
	Economy.cfg = {}
	Economy._ready_done = false
	Economy._ensure()
	Economy.cfg["death_wait_free_seconds"] = 2
	Economy.cfg["ad_test_seconds"] = 1
	await _start()
	var hero: Node = level.hero
	# ---- 1. defeat -> window, hero kneeling behind it, paused
	await _knock_out()
	ok(level.health <= 0, "hearts at zero")
	await until(func(): return _win() != null and paused)
	var w := _win()
	ok(w != null and paused, "a defeat opens the window and pauses the level")
	if w == null:
		print("death_window_click_check: %d checks, %d FAIL" % [checks, fails]); quit(1); return
	var free := Economy.is_free(level.level_id)
	ok(w.free == free and (w.row_center("life") == Vector2.INF) == free, "%s: the 'one life' row only when the level is not free (free=%s)" % [level.level_id, free])
	await wait(0.6)
	shot("1_window_main")
	# ---- 2. shop: coins
	Economy.add_coins(100)
	var coins0 := Economy.coins()
	var hearts0 := Economy.hearts()
	await click_for(func(): return w.row_center("shop"), func(): return w._mode == "shop", "shop")
	ok(w._mode == "shop", "clicking the shop plate opens the shop screen")
	await wait(0.4)
	shot("2_window_shop")
	await click_for(func(): return w.back_button_center(), func(): return w._mode == "main", "back")
	ok(w._mode == "main", "the back button returns to the three rows")
	await click_for(func(): return w.row_center("shop"), func(): return w._mode == "shop", "shop again")
	Economy.state.hearts = 3
	Economy.state.regen_at = Time.get_unix_time_from_system() + 600.0      # (no heart may grow by itself in the middle of the count)
	await click_for(func(): return w.row_center("buy_coins"), func(): return Economy.coins() != coins0, "buy a heart")
	ok(Economy.coins() == coins0 - int(Economy.cfg.heart_price_coins) and Economy.hearts() == 4, "50 coins -> one heart (coins %d -> %d)" % [coins0, Economy.coins()])
	await until(func(): return _win() == null and not paused)
	ok(_win() == null and not paused and level.health == level.HEALTH_MAX, "after the purchase the window closes, the level runs, hearts are full")
	await wait(2.0)
	# ---- 3. video
	await _knock_out()
	await until(func(): return _win() != null and paused)
	w = _win()
	ok(w != null, "second defeat opens it again")
	await wait(0.6)
	Economy.state.regen_at = Time.get_unix_time_from_system() + 600.0      # (the 10 s regeneration must not tick in the middle of the count)
	var h1 := Economy.hearts()
	await click_for(func(): return w.row_center("video"), func(): return w._ad != null, "video")
	ok(w._ad != null, "the video row plays the test ad")
	shot("3_window_ad")
	await until(func(): return _win() == null and not paused)
	ok(_win() == null and not paused, "after the ad the window closes and the level goes on")
	var want := mini(h1 + 1, int(Economy.cfg.hearts_max)) - (0 if free else 1)          # (not free: going on spends a life, rule 6)
	ok(Economy.hearts() == want, "the video gave one heart%s (%d -> %d)" % ["" if free else ", spent on going on", h1, Economy.hearts()])
	await wait(2.0)
	# ---- 4. wait
	await _knock_out()
	await until(func(): return _win() != null and paused)
	w = _win()
	await wait(0.6)
	await click_for(func(): return w.row_center("wait"), func(): return w._wait_left > 0.0, "wait")
	await wait(0.5)
	ok(w._wait_left > 0.0, "the wait row starts the countdown")
	shot("4_window_wait")
	await until(func(): return _win() == null and not paused, 8.0 if free else float(Economy.cfg.heart_regen_seconds) + 8.0)
	print("   window=", _win() != null, " paused=", paused, " health=", level.health, " hearts=", Economy.hearts())
	ok(_win() == null and not paused and level.health == level.HEALTH_MAX, "after the wait: 'ready' and he goes on with full hearts")
	await wait(2.0)
	# ---- 5. map button
	await _knock_out()
	await until(func(): return _win() != null and paused)
	w = _win()
	await wait(0.6)
	await click_for(func(): return w.map_button_center(), func(): return _win() == null and not paused, "map")
	ok(_win() == null and not paused, "the map button closes the window (and leaves to the map)")
	# ---- 6. non-free level: the 'one life' row, wait = heart regeneration time
	paused = false
	var w2 := DeathWindow.new()
	w2.level_id = "ch01_l2_a"
	w2.pause = false
	root.add_child(w2)
	await wait(0.6)
	ok(not w2.free and w2.row_center("life") != Vector2.INF, "a non-free level shows the 'one life' row")
	shot("5_window_nonfree")
	var got := []
	w2.closed.connect(func(g): got.append(g))
	await click_for(func(): return w2.row_center("life"), func(): return not got.is_empty(), "one life")
	ok(got == [true], "'one life' goes on")
	print("death_window_click_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)
