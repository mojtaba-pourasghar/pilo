class_name PauseMenu
extends CanvasLayer
## Pause / settings, exactly art_in/ui_v4/pause_settings_v4.png: the arched panel with three rows (sound, music, vibration: icon,
## label plate, switch) and four round buttons (resume = gold play, again = blue, goal = green flag, exit = purple home), the X, the
## green back arrow, coin and diamond plates. The design has no text: labels, numbers and the switches' states are drawn here.
## settings_only (opened from the menu / map): resume/back/X just close it, the level buttons are dimmed and off.
## level_id: the level (for the green flag = show the level goal card again).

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
	UI.picture(_s, load("res://art/ui/g2/pause_settings_bg.png"), Rect2(Vector2.ZERO, SIZE))
	UI.topbar(_s)
	for i in 3:
		UI.text(_s, Strings.t("set_" + KEYS[i]), Rect2(650, ROW_Y[i] - 30.0, 380, 60), 34, Color("fff3d0"), 6)
		_switch(i)
	var btns := [[552.0, "resume"], [743.0, "restart"], [934.0, "goal"], [1127.0, "exit"]]
	for b in btns:
		var c := Vector2(b[0], 693.0)
		var off: bool = settings_only and b[1] != "resume"
		if off:
			UI.ring(_s, c, 78.0, Color(0, 0, 0, 0), 0, Color(0.03, 0.05, 0.12, 0.62))
			continue
		var mark := UI.ring(_s, c, 78.0, Color(1, 1, 1, 0), 0, Color(1, 1, 1, 0.0))
		UI.hot(_s, Rect2(c - Vector2(78, 78), Vector2(156, 156)), _press.bind(String(b[1]), mark))
	UI.hot(_s, Rect2(1172, 178, 80, 80), _press.bind("resume", null))
	UI.hot(_s, Rect2(54, 20, 112, 112), _press.bind("resume", null))


## My own switch over the painted one: dark track with a gold edge, cream knob left (off) / right (on, gold track).
func _switch(i: int) -> void:
	var y: float = ROW_Y[i]
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(holder)
	var draw := func():
		for c in holder.get_children():
			c.queue_free()
		var on := Settings.get_on(KEYS[i])
		var track := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.93, 0.7, 0.18) if on else Color(0.1, 0.17, 0.36)
		sb.border_color = Color(0.9, 0.68, 0.28)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(30)
		track.add_theme_stylebox_override("panel", sb)
		track.position = Vector2(1060, y - 31.0)
		track.size = Vector2(108, 62)
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(track)
		var knob := UI.ring(holder, Vector2(1112 if on else 1090, y), 22.0, Color(0.6, 0.45, 0.2), 2, Color(0.97, 0.92, 0.78))
		knob.z_index = 1
	draw.call()
	UI.hot(_s, Rect2(1050, y - 36.0, 128, 72), func():
		Settings.toggle(KEYS[i])
		draw.call())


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
