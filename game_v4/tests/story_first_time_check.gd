extends SceneTree
## TASK_30 row 12: the story of a level is told the FIRST time it starts (each old/new part on its own), never again.
##   godot --headless --path game_v4 -s res://tests/story_first_time_check.gd
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)


func _init() -> void:
	var path := OS.get_user_data_dir() + "/story_check_seen.json"      # (a folder that exists on every system)
	OS.set_environment("STORY_PATH", path)
	DirAccess.remove_absolute(path)
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		var panels := Flow.story_panels(id)
		ok(panels.size() >= 3 and panels.size() <= 6, "%s: 3-6 panels (%d)" % [id, panels.size()])
		for p in panels:
			ok(String(Strings.t(String(p.key))) != String(p.key) and Strings.t(String(p.key)) != "", "%s: Persian text for %s in strings_fa.json" % [id, p.key])
			ok(ResourceLoader.exists("res://art/ui/v4/story_%d.jpg" % int(p.panel)), "%s: painting %d exists" % [id, int(p.panel)])
		ok(Flow.needs_story(id), id + ": first start needs the story")
	ok(Strings.t("gc_story") != "gc_story", "the card's «داستان» button has its text")
	Flow.mark_story_seen("ch01_l1_a")
	ok(not Flow.needs_story("ch01_l1_a"), "ch01_l1_a: second start has NO story")
	ok(Flow.needs_story("ch01_l1_b"), "ch01_l1_b: still unseen (every part has its own story)")
	ok(Flow.seen_story().get("ch01_l1_a", false) == true, "seen_story[ch01_l1_a] saved")
	Flow.mark_story_seen("ch01_l1_b")
	ok(not Flow.needs_story("ch01_l1_b"), "ch01_l1_b: seen")
	ok(not Flow.needs_story("ch01_l9_z"), "a level without a story goes straight on")
	# the reel itself: it opens on panel 1 with the level's text, a skip closes it and counts as seen
	DirAccess.remove_absolute(path)
	_reel.call_deferred()


func _reel() -> void:
	var host := Node.new()
	root.add_child(host)
	var started := [false]
	var map_like := Control.new()
	host.add_child(map_like)
	var reel := StoryReel.new()
	reel.level_id = "ch01_l1_b"
	reel.done.connect(func():
		Flow.mark_story_seen("ch01_l1_b")
		started[0] = true)
	host.add_child(reel)
	await create_timer(0.2, true, false, true).timeout
	ok(reel._i == 0 and reel._seq.size() == 3, "the reel shows panel 1 of 3 of the level's own story")
	reel._close()
	await process_frame
	ok(started[0] and Flow.story_seen("ch01_l1_b"), "«رد کردن» closes the story, the level goes on and the story counts as seen")
	print("story_first_time_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)
