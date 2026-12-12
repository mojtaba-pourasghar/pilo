class_name ResetAll
extends RefCounted
## TASK_41 row 5 (the demo): «پاک‌کردن اطلاعات و شروع از اول». Deletes every save of the player (coins / diamonds / hearts / arrows / stars,
## progress + stars of the levels, deeds, story-seen flags, tutorial lessons learnt, daily reward, hero name) and the in-memory copies of them
## (the economy, the profile, the daily state), so the next screen is the first start of a new player. Kept on purpose: the sound / music /
## vibration switches and the quality (a setting of the device, not of the game). Developer flags are environment variables (DEEDS, FREE_MODE,
## DEV_UNLOCK_ALL, KEY_SEED...): they are never saved, and `Dev.env` ignores them in an exported build (the demo), see scripts/dev.gd.

static func files() -> Array:
	return [Economy._path(), Flow._path(), Flow._story_path(), Deeds._path(), Profile._path(), Daily._path(), TutorialHand._path(),
			"user://intro_seen", "user://intro_seen_dev_disabled"]


static func run() -> void:
	for p in files():
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Economy.cfg = {}
	Economy.state = {}
	Economy._ready_done = false
	Economy._deaths = 0
	Economy._continues = 0
	Economy._hits = 0
	Economy._entered = ""
	Economy._ensure()
	Profile._name = ""
	Daily._loaded = false
	Daily._s = {}
	Flow.level = ""
	Flow.intro = false
	if Engine.has_meta("menu_seen"):
		Engine.remove_meta("menu_seen")
