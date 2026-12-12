class_name Dev
extends RefCounted
## Developer switches (environment variables: DEEDS, FREE_MODE, DEV_UNLOCK_ALL, KEY_SEED...) exist only in the editor / test runs; an exported
## build (the demo: feature "template") ignores them all, so a player can never get a shortcut (TASK_41 row 5).

static func env(name: String) -> String:
	return "" if OS.has_feature("template") else OS.get_environment(name)
