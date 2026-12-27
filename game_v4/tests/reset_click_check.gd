extends SceneTree
## TASK_41 row 5: «پاک‌کردن اطلاعات و شروع از اول», driven by real mouse events: fill every save, open the pause window with the pause button,
## click the reset plate, "no" keeps everything, "yes" erases everything (economy, progress, deeds, story, tutorial, daily, name) and goes to the menu;
## the sound / music switches stay. Run in a window:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --fixed-fps 60 -s res://tests/reset_click_check.gd -- [--out=dir]
var level: Node
var fails := 0
var checks := 0
var out := ""
var T := OS.get_user_data_dir() + "/rs_"          # (not /tmp: it does not exist on Windows)


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func click(p: Vector2) -> void:
	p = root.get_final_transform() * p          # (canvas -> window: a small screen shrinks the window)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)
		await create_timer(0.08, true, false, true).timeout


func wait(t: float) -> void:
	await create_timer(t, true, false, true).timeout


func shot(name: String) -> void:
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")


func _init() -> void:
	OS.set_environment("OWNER_MENU", "0")          # Q170: no test menu in the pictures and checks
	for k in ["DEEDS_PATH", "PROGRESS_PATH", "EC_PATH", "STORY_PATH", "PROFILE_PATH", "DAILY_PATH", "TUTORIAL_PATH", "SETTINGS_PATH"]:
		OS.set_environment(k, T + k.to_lower() + ".json")
		DirAccess.remove_absolute(T + k.to_lower() + ".json")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _fill() -> void:
	Economy.add_coins(777)
	Economy.add_diamonds(9)
	Economy.state.stars = {"ch01_l1_a": 3}
	Economy._save()
	var f := FileAccess.open(Flow._path(), FileAccess.WRITE)
	f.store_string(JSON.stringify({"ch01_l1_a": 3, "dew": 40}))
	f = null
	Flow.mark_story_seen("ch01_l1_a")
	Deeds.set_done("nest_built")
	Profile.choose("پیلو")
	var cfg := ConfigFile.new()
	cfg.set_value("done", "jump", true)
	cfg.save(TutorialHand._path())
	Daily._load()
	Daily.claim()


func _filled() -> bool:
	return Economy.coins() >= 777 and Flow.stars("ch01_l1_a") == 3 and Flow.story_seen("ch01_l1_a") and Deeds.has("nest_built") and Profile.has_name() \
		and FileAccess.file_exists(TutorialHand._path()) and Daily.claimed_days() > 0


func _menu_open() -> Node:
	for c in level.get_children():
		if c is PauseMenu:
			return c
	return null


func _run() -> void:
	_fill()
	print("   coins=", Economy.coins(), " stars=", Flow.stars("ch01_l1_a"), " story=", Flow.story_seen("ch01_l1_a"), " deed=", Deeds.has("nest_built"), " name=", Profile.has_name(), " tut=", FileAccess.file_exists(TutorialHand._path()), " daily=", Daily.claimed_days())
	ok(_filled(), "all saves are filled before the test")
	Settings.toggle("music")
	var music_before := Settings.get_on("music")
	Flow.level = "ch01_l1_b"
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
	var pr: Rect2 = level.hud._rect("pause")
	await click(pr.get_center())
	ok(_menu_open() != null and paused, "the pause window is open")
	await wait(0.6)
	var vs := root.get_visible_rect().size
	var s := minf(vs.x / 1680.0, vs.y / 944.0)
	var off := (vs - Vector2(1680, 944) * s) * 0.5
	var pt := func(x: float, y: float) -> Vector2: return off + Vector2(x, y) * s
	shot("1_pause_with_reset")
	await click(pt.call(840.0, 872.0))
	await wait(0.4)
	ok(_menu_open()._s.has_meta("ask"), "clicking the reset plate asks first")
	shot("2_reset_ask")
	await click(pt.call(980.0, 600.0))            # no
	ok(not _menu_open()._s.has_meta("ask") and _filled(), "«نه» keeps everything")
	await click(pt.call(840.0, 872.0))
	await wait(0.3)
	await click(pt.call(700.0, 600.0))            # yes
	await wait(0.5)
	shot("3_reset_done_toast")
	await wait(2.2)
	ok(not paused, "the game runs again (menu)")
	var scene := current_scene
	print("   scene=", scene.scene_file_path if scene != null else "null")
	ok(scene != null and scene.scene_file_path == Flow.MENU, "the game restarts from the menu")
	ok(Economy.coins() == int(Economy.cfg.start_coins) and Economy.diamonds() == 0 and Economy.hearts() == int(Economy.cfg.start_hearts), "coins/diamonds/hearts are the first-start values (%d/%d/%d)" % [Economy.coins(), Economy.diamonds(), Economy.hearts()])
	ok(Flow.stars("ch01_l1_a") == 0 and not Flow.story_seen("ch01_l1_a") and not Deeds.has("nest_built"), "stars, story and deeds are erased")
	ok(not Profile.has_name() and Profile.hero_name() == "آرسام", "the hero name is the default again")
	ok(not FileAccess.file_exists(TutorialHand._path()) and Daily.claimed_days() == 0, "tutorial lessons and the daily streak are erased")
	ok(Settings.get_on("music") == music_before, "the sound/music switches are kept")
	await wait(1.0)
	shot("4_menu_after")
	print("reset_click_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)
