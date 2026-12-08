class_name PauseMenu
extends CanvasLayer
## Pause / settings in the V4 kit (TASK_29), the owner's layout kept: three rows (sound, music, vibration: picture, name plate,
## switch) and four round buttons (resume, again, goal, exit), the close button, coins and diamonds.
## settings_only (opened from the menu / map): resume/back just close it, the level buttons are dimmed and off.
## level_id: the level (for the flag = show the level goal card again).

const SIZE := Vector2(1680, 944)
const ROW_Y := [289.0, 405.0, 522.0]
const KEYS := ["sound", "music", "vibration"]

var settings_only := false
var level_id := ""
var _s: Control


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not settings_only:
		get_tree().paused = true
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.backdrop(_s, SIZE, 0.7)
	V4.topbar(_s, self, _press.bind("resume", null), false)
	V4.frame(_s, Rect2(430, 160, 820, 660), "f_wide")
	for i in 3:
		var y: float = ROW_Y[i]
		V4.button(_s, "b_blue", Vector2(554, y), 100.0, "gl_" + ["sound", "music", "vibe"][i])
		V4.plate(_s, Rect2(636, y - 40.0, 390, 80))
		UI.text(_s, Strings.t("set_" + KEYS[i]), Rect2(650, y - 40.0, 360, 80), 36, Color("fff3d0"), 6)
		_switch(i)
	var btns := [[552.0, "resume", "b_orange", "i_play"], [743.0, "restart", "b_blue", "gl_restart"],
			[934.0, "goal", "b_green", "gl_goal"], [1127.0, "exit", "b_purple", "gl_home"]]
	for b in btns:
		var off: bool = settings_only and b[1] != "resume"
		var holder := V4.button(_s, b[2], Vector2(b[0], 693.0), 168.0, b[3], Callable() if off else _press.bind(String(b[1]), null), "", 40, float(b[0]) * 0.001)
		if off:
			holder.modulate = Color(0.38, 0.4, 0.5, 0.85)
		elif b[1] == "resume":
			V4.pulse(holder)


## The switch: the brass bar of the kit, filled gold when on, with a round knob that slides.
func _switch(i: int) -> void:
	var y: float = ROW_Y[i]
	V4.fit(_s, "f_bar", Rect2(1042, y - 30.0, 164, 60))
	var fill := V4.fit(_s, "f_bar_fill", Rect2(1062, y - 20.0, 124, 40))
	var on_knob := V4.pic(_s, "b_orange", Vector2(1162, y), 78.0)
	var off_knob := V4.pic(_s, "b_blue", Vector2(1086, y), 78.0)
	var look := func():
		var on := Settings.get_on(KEYS[i])
		fill.visible = on
		on_knob.visible = on
		off_knob.visible = not on
	look.call()
	UI.hot(_s, Rect2(1042, y - 38.0, 164, 76), func():
		Settings.toggle(KEYS[i])
		look.call())


func _press(id: String, mark: Panel) -> void:
	if mark != null:
		mark.modulate.a = 1.0
	match id:
		"resume":
			if not settings_only:
				get_tree().paused = false
			queue_free()
		"restart":
			get_tree().paused = false
			Flow.intro = true
			get_tree().reload_current_scene()
		"exit":
			Flow.go(get_tree(), Flow.MAP)
		"goal":
			var lv := get_parent()
			if lv != null and lv.has_method("l1_show_goal") and bool(lv.get("data").get("l1", false)):
				# level 1: the green flag shows the goal as the HUD chip (no separate card)
				get_tree().paused = false
				queue_free()
				lv.call("l1_show_goal")
				return
			var g := GoalCard.new()
			g.level_id = level_id
			g.review = true
			add_child(g)
