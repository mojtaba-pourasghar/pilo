class_name PauseMenu
extends CanvasLayer
## Pause / settings in the V4 kit (TASK_29), the owner's layout kept: three rows (sound, music, vibration: picture, name plate,
## switch) and four round buttons (resume, again, goal, exit), the close button, coins and diamonds.
## settings_only (opened from the menu / map): resume/back just close it, the level buttons are dimmed and off.
## level_id: the level (for the flag = show the level goal card again).

const SIZE := Vector2(1680, 944)
const ROW_Y := [289.0, 405.0, 522.0]
const KEYS := ["sound", "music", "vibration"]
const PLATE_X := 540.0            ## TASK_41 row 5: «پاک‌کردن اطلاعات و شروع از اول», a plate under the frame (the owner's rows stay as they are)
const RESET_Y := 872.0

var settings_only := false
var level_id := ""
var _s: Control
var _age := 0.0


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
	V4.plate(_s, Rect2(PLATE_X, RESET_Y - 38.0, 600, 76))
	UI.text(_s, Strings.t("reset_btn"), Rect2(PLATE_X + 10.0, RESET_Y - 38.0, 580, 76), 30, Color("ffd9c0"), 6)
	UI.hot(_s, Rect2(PLATE_X - 20.0, RESET_Y - 44.0, 640, 88), func(): _confirm("reset_ask", _do_reset))
	var btns := [[552.0, "resume", "b_orange", "i_play"], [743.0, "restart", "b_blue", "gl_restart"],
			[934.0, "goal", "b_green", "gl_goal"], [1127.0, "exit", "b_purple", "gl_home"]]
	for b in btns:
		var off: bool = settings_only and b[1] != "resume"
		var holder := V4.button(_s, b[2], Vector2(b[0], 693.0), 168.0, b[3], Callable() if off else _press.bind(String(b[1]), null), "", 40, float(b[0]) * 0.001)
		if off:
			holder.modulate = Color(0.38, 0.4, 0.5, 0.85)
		elif b[1] == "resume":
			V4.pulse(holder)


func _process(delta: float) -> void:
	_age += delta


## The click that opened this window is still arriving (the touch and its emulated mouse twin): it must not press a button under it.
func _input(event: InputEvent) -> void:
	if _age < 0.4 and (event is InputEventMouseButton or event is InputEventScreenTouch):
		get_viewport().set_input_as_handled()


## «خانه» and «پاک‌کردن اطلاعات» ask first (TASK_31 row 2, TASK_41 row 5): a plate over the window with yes / no.
func _confirm_home() -> void:
	_confirm("pause_home_ask", func(): Flow.go(get_tree(), Flow.MAP))


func _confirm(text_key: String, on_yes: Callable) -> void:
	if _s.has_meta("ask"):
		return
	var ask := Control.new()
	ask.size = Vector2(1680, 944)
	ask.z_index = 60
	_s.set_meta("ask", true)
	_s.add_child(ask)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = ask.size
	ask.add_child(shade)
	V4.frame(ask, Rect2(480, 230, 720, 480), "f_wide")
	var t := UI.text(ask, Strings.t(text_key), Rect2(520, 290, 640, 170), 38, Color("fff3d0"), 6)
	if text_key == "reset_ask":
		Snd.voice("hp_reset_ask")
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	V4.button(ask, "b_orange", Vector2(700, 600), 200.0, "", on_yes, Strings.t("pause_yes" if text_key == "pause_home_ask" else "reset_yes"), 40)
	V4.button(ask, "b_blue", Vector2(980, 600), 200.0, "", func():
		_s.remove_meta("ask")
		ask.queue_free(), Strings.t("pause_no" if text_key == "pause_home_ask" else "reset_no"), 40)


## Everything of the player is erased (ResetAll), a line says so, and the game starts again from the menu (hero name, first level).
func _do_reset() -> void:
	ResetAll.run()
	UI.toast(_s, Strings.t("reset_done"))
	Snd.voice("hp_reset_done")
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(func(): Flow.go(get_tree(), Flow.MENU))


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
			_confirm_home()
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
