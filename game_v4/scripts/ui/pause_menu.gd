class_name PauseMenu
extends CanvasLayer
## Pause, exactly screen_pause_settings_v1: four pill buttons on the left (continue, restart, settings, exit),
## the settings panel on the right. The sliders and switches are not connected yet (the game has no sound).
## settings_only (from the menus): continue closes it, restart and exit are off.

const SIZE := Vector2(1280, 720)

var settings_only := false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not settings_only:
		get_tree().paused = true
	var s := UI.stage(self, SIZE)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	UI.picture(s, UI.tex("pause_bg"), Rect2(Vector2.ZERO, SIZE))
	UI.text(s, Strings.t("ui_settings" if settings_only else "ui_pause"), UI.piece_rect("pause", "ribbon", SIZE), 34)
	for piece in ["track_sound", "track_music", "track_light", "knob", "knob_m", "knob_l", "toggle_vib", "toggle_bell", "knob_on", "knob_off", "lang"]:
		UI.picture(s, UI.tex("pause_" + piece), UI.piece_rect("pause", piece, SIZE))
	UI.text(s, Strings.t("ui_language_fa"), UI.piece_rect("pause", "lang", SIZE), 28)
	for pair in [["btn_play", "resume"], ["btn_restart", "restart"], ["btn_settings", "settings"], ["btn_exit", "exit"]]:
		var r := UI.piece_rect("pause", pair[0], SIZE)
		var pic := UI.picture(s, UI.tex("pause_" + String(pair[0])), r)
		if settings_only and pair[1] in ["restart", "exit"]:
			pic.modulate = Color(0.55, 0.55, 0.6)
			continue
		UI.hot(s, r, _press.bind(String(pair[1]), s), pic)


func _press(id: String, s: Control) -> void:
	match id:
		"resume":
			if not settings_only:
				get_tree().paused = false
			queue_free()
		"restart":
			get_tree().paused = false
			get_tree().reload_current_scene()
		"exit":
			Flow.go(get_tree(), Flow.MAP)
		_:
			UI.toast(s, Strings.t("ui_soon"))
