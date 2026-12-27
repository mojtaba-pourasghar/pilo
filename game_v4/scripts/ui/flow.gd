class_name Flow
extends RefCounted
## Which level the menus asked for, and what has been finished (user://progress.json: {level id: stars}).

const MENU := "res://scenes/menu.tscn"
const MAP := "res://scenes/map.tscn"
const GAME := "res://scenes/main.tscn"
const LOADING := "res://scenes/loading.tscn"
## The levels that exist, per chapter-map node: [old part (A), new part (B)].
const LEVELS := [["ch01_l1_a", "ch01_l1_b"], ["ch01_l2_a", "ch01_l2_b"], ["ch01_l3_a", "ch01_l3_b"], ["ch01_l4_a", "ch01_l4_b"], ["ch01_l5_a", "ch01_l5_b"], ["ch01_l6_a", "ch01_l6_b"], ["ch01_l7_a", "ch01_l7_b"], ["ch01_l8_a", "ch01_l8_b"]]

static var level := ""          ## "" = the level was started directly (tests, LEVEL env)


static func progress() -> Dictionary:
	var path := _path()
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


static func _path() -> String:
	var p := OS.get_environment("PROGRESS_PATH")
	return p if p != "" else "user://progress.json"


static func stars(id: String) -> int:
	return int(progress().get(id, 0))


static func complete(id: String, n: int, dew: int) -> void:
	var d := progress()
	d[id] = maxi(int(d.get(id, 0)), maxi(n, 1))
	d["dew"] = int(d.get("dew", 0)) + dew
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


## How many places of the chapter map can be played: all 8 of chapter 1 (Q170, 27 Dec 2026; it was 1 while levels 2-8 were being
## built, TASK_24). A place beyond this number stays locked («soon») whatever has been finished; the ones within it open in order (open()).
## DEV_UNLOCK_ALL=1 lifts the limit for developer tests.
const PLAYABLE_NODES := 8


## A is open once the level before it is finished (level 1 always); B once its A is finished.
static func open(node: int, part: int) -> bool:
	if node >= LEVELS.size():
		return false
	if node >= PLAYABLE_NODES and Dev.env("DEV_UNLOCK_ALL") == "":
		return false
	if part == 1:
		return stars(LEVELS[node][0]) > 0
	return node == 0 or stars(LEVELS[node - 1][1]) > 0


## The part that follows `id` ("" = back to the map).
static func next_of(id: String) -> String:
	for pair in LEVELS:
		if pair[0] == id:
			return pair[1]
	return ""


static var intro := false          ## the next level counts 3-2-1 first (set when the player starts it, not by tests)


static func play(tree: SceneTree, id: String, count := false) -> void:
	level = id
	intro = count
	tree.paused = false
	# TASK_33 row 1: loading screen (real progress), then the game scene. Robot runs (headless, or SKIP_LOADING=1) go straight in.
	if DisplayServer.get_name() == "headless" or OS.get_environment("SKIP_LOADING") != "":
		tree.change_scene_to_file(GAME)
	else:
		tree.change_scene_to_file(LOADING)


static func go(tree: SceneTree, scene: String) -> void:
	level = ""
	tree.paused = false
	tree.change_scene_to_file(scene)


# ---------------------------------------------------------------- the story of a level (TASK_30 row 12)
## The first time a level (each old/new part on its own) is started, its story is told before the level card and the count.
## data/level_stories.json: {level id: [{panel: the painting's number, key: the Persian line}]}; seen_story[level id] is saved in user://story_seen.json.
static func _story_path() -> String:
	var p := OS.get_environment("STORY_PATH")
	return p if p != "" else "user://story_seen.json"


static func story_panels(id: String) -> Array:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/level_stories.json"))
	if v is Dictionary and (v as Dictionary).get(id) is Array:
		return (v as Dictionary)[id]
	return []


static func seen_story() -> Dictionary:
	if not FileAccess.file_exists(_story_path()):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_story_path()))
	return v if v is Dictionary else {}


static func story_seen(id: String) -> bool:
	return bool(seen_story().get(id, false))


static func mark_story_seen(id: String) -> void:
	var d := seen_story()
	d[id] = true
	var f := FileAccess.open(_story_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


static func needs_story(id: String) -> bool:
	return not story_panels(id).is_empty() and not story_seen(id)


## Map -> story (first time only) -> level card -> count -> game. The story's "skip" counts as seen too.
static func begin(host: Node, id: String) -> void:
	if not needs_story(id):
		play(host.get_tree(), id, true)
		return
	var reel := StoryReel.new()
	reel.level_id = id
	reel.done.connect(func():
		mark_story_seen(id)
		play(host.get_tree(), id, true))
	host.add_child(reel)
