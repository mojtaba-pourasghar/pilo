class_name Dev
extends RefCounted
## Developer switches (environment variables: DEEDS, FREE_MODE, DEV_UNLOCK_ALL, KEY_SEED...) exist only in the editor / test runs; an exported
## build (the demo: feature "template") ignores them all, so a player can never get a shortcut (TASK_41 row 5).

static func env(name: String) -> String:
	return "" if OS.has_feature("template") else OS.get_environment(name)


## Q168 / Q170: the owner's test menu: on in every debug run, the editor's too (the owner plays from the editor). The robots, the checks and
## the baseline turn it off with OWNER_MENU=0. A release build has neither this answer nor the menu's files (export_presets.cfg).
static func owner_menu() -> bool:
	return OS.is_debug_build() and env("OWNER_MENU") != "0"
