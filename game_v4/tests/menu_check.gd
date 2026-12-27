extends SceneTree
## The menu flow: menu -> map -> level A -> result -> B, locks, pause. SHOTS=<dir> saves a picture of each screen.
##   PROGRESS_PATH=<tmp file> godot --path game_v4 --resolution 1280x720 -s res://tests/menu_check.gd

var fails := 0
var n := 0
var shots := ""


func _init() -> void:
	preload("res://tests/safe_save.gd").use("menu")          # (never the player's own saves, Q127)
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	shots = OS.get_environment("SHOTS")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_menu_check.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_menu_check_deeds.json")
	DirAccess.remove_absolute(OS.get_user_data_dir() + "/pilo_menu_check.json")
	await process_frame
	change_scene_to_file(Flow.MENU)
	await _wait(1.0)
	_ok(current_scene != null and current_scene.get_script().resource_path.ends_with("menu.gd"), "the game opens on the main menu")
	_shot("menu")
	change_scene_to_file(Flow.MAP)
	await _wait(1.0)
	_ok(Flow.open(0, 0) and not Flow.open(0, 1) and not Flow.open(1, 0), "map: only level 1 A is open at first")
	_shot("map")
	# Q170: every place of chapter 1 can be reached, in order (nothing stays locked behind PLAYABLE_NODES)
	var order: Array = []
	for pair in Flow.LEVELS:
		order.append_array(pair)
	var chain := true
	for i in order.size():
		var opened := 0
		for k in order.size():
			opened += int(Flow.open(k / 2, k % 2))
		chain = chain and opened == i + 1
		Flow.complete(order[i], 1, 0)
	_ok(chain and Flow.PLAYABLE_NODES == Flow.LEVELS.size(), "map: finishing a part opens exactly the next one, up to 8 B")
	change_scene_to_file(Flow.MAP)
	await _wait(0.6)
	_shot("map_all")
	DirAccess.remove_absolute(OS.get_environment("PROGRESS_PATH"))
	Flow.play(self, "ch01_l1_a")
	await _wait(2.0)
	var level := current_scene
	_ok(level.level_id == "ch01_l1_a", "the map starts the chosen level (%s)" % level.level_id)
	var p := PauseMenu.new()
	level.add_child(p)
	await _wait(0.5)
	_ok(paused, "pause stops the game")
	_shot("pause")
	p._press("resume", null)
	await _wait(0.3)
	_ok(not paused, "continue resumes")
	level.finish()
	await _wait(3.0)
	var res: ResultScreen = null
	for c in level.get_children():
		if c is ResultScreen:
			res = c
	_ok(res != null and Flow.stars("ch01_l1_a") >= 1, "finishing shows the result and keeps the progress")
	_ok(Flow.open(0, 1) and Flow.next_of("ch01_l1_a") == "ch01_l1_b", "level 1 B opens after A")
	_shot("result")
	Flow.play(self, Flow.next_of("ch01_l1_a"))
	await _wait(2.0)
	_ok(current_scene.level_id == "ch01_l1_b", "next goes on to B")
	Flow.go(self, Flow.MAP)
	await _wait(1.0)
	_shot("map_after")
	# TASK_27 rows 2-3: the player's own start: map -> story (first time) -> count 3-2-1 -> play, with the lesson
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_menu_check_new.json")
	OS.set_environment("TUTORIAL_PATH", OS.get_user_data_dir() + "/pilo_menu_check_tut.cfg")
	DirAccess.remove_absolute(OS.get_user_data_dir() + "/pilo_menu_check_new.json")
	DirAccess.remove_absolute(OS.get_user_data_dir() + "/pilo_menu_check_tut.cfg")
	Engine.remove_meta("story_seen")
	Flow.go(self, Flow.MAP)
	await _wait(0.6)
	current_scene._start_level("ch01_l1_a")
	await _wait(0.4)
	var story: StoryReel = null
	for c in current_scene.get_children():
		if c is StoryReel:
			story = c
	_ok(story != null, "the first start of level 1 tells the story")
	_shot("story")
	if story != null:
		story._close()
	await _wait(1.6)
	var card: GoalCard = null
	for c in current_scene.get_children():
		if c is GoalCard:
			card = c
	_ok(current_scene.get("level_id") == "ch01_l1_a" and paused and card != null, "skipping it opens the level's introduction card")
	_shot("card")
	if card != null:
		card._go()
	await _wait(1.6)
	_ok(paused, "the play button of the card starts the count")
	_shot("count")
	await _wait(3.5)
	_ok(not paused, "after 3-2-1 the game runs")
	var lesson: TutorialHand = null
	for c in current_scene.get_children():
		if c is TutorialHand:
			lesson = c
	_ok(lesson != null and lesson.current() == "move", "the lesson starts with the run gesture")
	print("%d checks, %d failed" % [n, fails])
	quit(1 if fails else 0)


func _ok(cond: bool, text: String) -> void:
	n += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + text)


func _wait(s: float) -> void:
	await create_timer(s, true).timeout


func _shot(name: String) -> void:
	if shots != "":
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, name])
