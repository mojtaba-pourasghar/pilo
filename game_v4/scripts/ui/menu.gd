extends Node
## Main menu, exactly the approved sheet_screen_main_menu_v1: the title over the top-centre sky, three blue
## buttons on the right (play, settings, story).

const SIZE := Vector2(1280, 720)


func _ready() -> void:
	get_tree().paused = false
	# started with LEVEL=<id> (tests, direct play): skip the menus
	if OS.get_environment("LEVEL") != "" and Flow.level == "" and not Engine.has_meta("menu_seen"):
		get_tree().change_scene_to_file.call_deferred(Flow.GAME)
		return
	Engine.set_meta("menu_seen", true)
	var s := UI.stage(self, SIZE)
	UI.picture(s, UI.tex("main_menu_bg"), Rect2(Vector2.ZERO, SIZE))
	UI.text(s, Strings.t("ui_game_title"), UI.piece_rect("main_menu", "logo", SIZE).grow_individual(60, 20, 60, 20), 70, Color("ffd76a"), 16)
	var items := [
		["btn_1", "ui_play", func():
			if Profile.has_name():
				get_tree().change_scene_to_file(Flow.MAP)
			else:
				var ne := NameEntry.new()
				ne.done.connect(func(): get_tree().change_scene_to_file(Flow.MAP))
				add_child(ne)],
		["btn_2", "ui_settings", func():
			var p := PauseMenu.new()
			p.settings_only = true
			add_child(p)],
		["btn_3", "ui_story", func(): UI.toast(s, Strings.t("ui_soon"))],
	]
	for it in items:
		var r := UI.piece_rect("main_menu", it[0], SIZE)
		var pic := UI.picture(s, UI.tex("main_menu_" + String(it[0])), r)
		UI.text(s, Strings.t(it[1]), r, 38)
		UI.hot(s, r, it[2], pic)
