class_name SafeSave
extends RefCounted
## Test robots never touch the player's own saves (Q127): every save file is pointed at a throw-away folder under user://.
## Call SafeSave.use("tag") before the first level / Economy call. "fresh" deletes what the last run left.

const PATHS := {"EC_PATH": "economy", "DEEDS_PATH": "deeds", "PROGRESS_PATH": "progress", "PIECES_PATH": "pieces", "CARDS_PATH": "cards",
	"STORY_PATH": "story_seen", "PROFILE_PATH": "profile", "SETTINGS_PATH": "settings", "DAILY_PATH": "daily", "TUTORIAL_PATH": "tutorial"}


static func use(tag: String, fresh := true) -> void:
	var dir := OS.get_user_data_dir() + "/testsave_" + tag
	DirAccess.make_dir_recursive_absolute(dir)
	OS.set_environment("OWNER_MENU", "0")                  # Q170: a robot never meets the owner's test menu
	for k in PATHS:
		var path: String = dir + "/" + String(PATHS[k]) + ".json"
		OS.set_environment(k, path)
		if fresh:
			DirAccess.remove_absolute(path)
