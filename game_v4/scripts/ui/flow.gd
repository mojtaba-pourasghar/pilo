class_name Flow
extends RefCounted
## Which level the menus asked for, and what has been finished (user://progress.json: {level id: stars}).

const MENU := "res://scenes/menu.tscn"
const MAP := "res://scenes/map.tscn"
const GAME := "res://scenes/main.tscn"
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


## Only chapter-map node 1 (ch01_l1_a / ch01_l1_b) is playable for now: levels 2-8 stay locked (owner's order, 6 Dec 2026, TASK_24).
## DEV_UNLOCK_ALL=1 opens them for developer tests.
const PLAYABLE_NODES := 1


## A is open once the level before it is finished (level 1 always); B once its A is finished.
static func open(node: int, part: int) -> bool:
	if node >= LEVELS.size():
		return false
	if node >= PLAYABLE_NODES and OS.get_environment("DEV_UNLOCK_ALL") == "":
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
	tree.change_scene_to_file(GAME)


static func go(tree: SceneTree, scene: String) -> void:
	level = ""
	tree.paused = false
	tree.change_scene_to_file(scene)
