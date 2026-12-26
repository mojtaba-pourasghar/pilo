extends Node
## Q166: the «کمان رد» rank 2: given at the end of chapter 1 (saved), 25 % quicker in a level and an arena, only in the campaign,
## never in level 1.   godot --headless --path game_v4 --fixed-fps 60 res://tests/bow_rank_check.tscn
var fails := 0
var checks := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func _ready() -> void:
	for k in ["PROGRESS_PATH", "EC_PATH", "STORY_PATH", "CARDS_PATH", "DEEDS_PATH", "PIECES_PATH"]:
		var f := OS.get_user_data_dir() + "/bow_%s.json" % k.to_lower()
		DirAccess.remove_absolute(f)
		OS.set_environment(k, f)
	OS.unset_environment("BOW_RANK")
	for k in ["NO_CARD", "NO_INTRO", "NO_AUX", "NO_CHAPTER_END"]:
		OS.set_environment(k, "1")
	OS.set_environment("ECON_TEST", "1")
	OS.set_environment("LEVEL", "ch01_l8_b")
	Economy._ready_done = false
	Economy._ensure()
	ok(Inventory.bow_rank() == 1 and Inventory.bow_speed(null) == 1.0, "a new player has rank 1")
	var t1 := await shot_frames()
	Flow.level = "ch01_l8_b"
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	for i in 30:
		await get_tree().physics_frame
	l.finish()
	for i in 400:                                       # (the story cards of the end: tapped through)
		await get_tree().process_frame
		if i % 20 == 0:
			for c in l.find_children("*", "CanvasLayer", true, false):
				if c is Cards:
					c.advance()
	Economy._ready_done = false
	Economy._ensure()
	ok(Inventory.bow_rank() == 2, "the end of chapter 1 gives rank 2 and it is saved (%d)" % Inventory.bow_rank())
	ok(Strings.t("ce_bow_rank") != "ce_bow_rank", "the reward card has its line")
	get_tree().paused = false
	for c in get_children():
		c.queue_free()
	await get_tree().process_frame
	var t2 := await shot_frames()
	ok(absf(float(t1) / t2 - 1.25) < 0.08, "a shot in a level takes %d frames at rank 1, %d at rank 2 (x%.2f)" % [t1, t2, float(t1) / t2])
	for c2 in [["campaign", "ch01_l8_b", 1.25], ["race", "ch01_l8_b", 1.0], ["duel", "ch01_l8_b", 1.0], ["campaign", "ch01_l1_b", 1.0]]:
		var lv := FakeLevel.new()
		lv.set_meta("play_mode", c2[0])
		lv.level_id = c2[1]
		add_child(lv)
		var ar := Arena.make("arena_l8_b", lv)
		ar.manual = true
		lv.add_child(ar)
		await get_tree().process_frame
		ar.do_attack()
		ok(absf(0.55 / ar.attack_cool - float(c2[2])) < 0.01, "arena, %s %s: the bow's speed is x%.2f" % [c2[0], c2[1], 0.55 / ar.attack_cool])
		get_tree().paused = false
		lv.queue_free()
		await get_tree().process_frame
	print("bow_rank_check: %d checks, %d failed" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


## frames from the order to shoot until the bow is at rest again, in a real level
func shot_frames() -> int:
	Flow.level = ""
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	for i in 30:
		await get_tree().physics_frame
	var bow: BowShot = l.hero.get_parent().find_children("*", "Node2D", true, false).filter(func(n): return n is BowShot)[0]
	var n := 0
	bow.fire(l.hero.global_position + Vector2(400, -80))
	while bow.active() and n < 300:
		await get_tree().process_frame
		n += 1
	l.queue_free()
	await get_tree().process_frame
	return n


class FakeLevel extends Node2D:
	var level_id := ""
