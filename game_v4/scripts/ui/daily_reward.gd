class_name DailyReward
extends CanvasLayer
## The daily reward, exactly art_in/ui_v4/daily_reward_v4.png (1680x944): a 7-day streak row (coins, heart, coins, sparkles, coins, diamond,
## chest) and three daily mission cards (flag, dew, dragon) with a progress bar and a coin reward each. The design sits on a white sheet; that
## is keyed out and the panel floats over the dimmed menu (tap outside = close). Its painted check marks and the painted glow of day 6 were
## inpainted away (tools/cut_ui_g3.py); the game draws the checks of the days already taken and a pulsing frame on today's day, and a numbered
## badge on the days still to come (the design has none; it hides the inpainted spot). Amounts are small labels (the design has none).
## Text only from strings_fa.json; rewards/missions in scripts/daily.gd.

signal closed

const SIZE := Vector2(1680, 944)
const DAY_C := [Vector2(357, 366), Vector2(511, 330), Vector2(668, 300), Vector2(828, 297), Vector2(985, 303), Vector2(1140, 322), Vector2(1312, 372)]
const CHECK_C := [Vector2(371, 422), Vector2(522, 384), Vector2(674, 357), Vector2(828, 350), Vector2(978, 357)]
const BAR := [Rect2(325, 716, 215, 42), Rect2(705, 713, 215, 42), Rect2(1085, 716, 215, 42)]
const COIN_C := [Vector2(567, 735), Vector2(947, 730), Vector2(1327, 732)]
const CARD := [Rect2(285, 480, 350, 315), Rect2(665, 480, 350, 315), Rect2(1045, 480, 350, 315)]
const MISSION_KEYS := ["dr_m_levels", "dr_m_dew", "dr_m_stars"]

var _s: Control
var _layer: Control
var _hint: Label


func _ready() -> void:
	layer = 42
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE, 0.62)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	UI.hot(_s, Rect2(Vector2.ZERO, SIZE), _close)        # tap outside the panel
	UI.picture(_s, load("res://art/ui/g3/daily_bg.png"), Rect2(Vector2.ZERO, SIZE))
	_layer = Control.new()
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(_layer)
	_hint = UI.text(_s, "", Rect2(420, 428, 840, 44), 28, Color("ffe9a8"), 6)
	_build()


func _build() -> void:
	for c in _layer.get_children():
		c.queue_free()
	var cur := Daily.current_day()
	var taken := Daily.claimed_days()
	_hint.text = Strings.t("dr_tap") if cur >= 0 else Strings.t("dr_all") if taken >= 7 else Strings.t("dr_come_back")
	var check: Texture2D = load("res://art/ui/g3/daily_check.png")
	for i in 7:
		var c: Vector2 = DAY_C[i]
		var r: Dictionary = Daily.REWARDS[i]
		var amount := ""
		for k in ["coins", "hearts", "diamonds"]:
			if r.has(k):
				amount = "×" + UI.fa(int(r[k]))
		UI.text(_layer, amount, Rect2(c.x - (95 if i < 5 else 55), c.y + 30, 110, 34), 26, Color("fff3d0"), 7)
		var spot: Vector2 = CHECK_C[i] if i < 5 else c + Vector2(8, 62)
		if i < taken:
			UI.picture(_layer, check, Rect2(spot - Vector2(26, 26), Vector2(52, 52)))
		elif i < 5:
			# a numbered badge over the inpainted spot of the removed check
			UI.ring(_layer, spot, 28.0, Color("e0b040"), 4, Color("12275f"))
			UI.text(_layer, UI.fa(i + 1), Rect2(spot - Vector2(26, 22), Vector2(52, 44)), 26, Color("ffe9a8"), 0)
		if i == cur:
			# today's card: a pulsing gold frame (the painted glow of day 6 could not be removed cleanly, so it stays painted)
			var g := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 0.85, 0.3, 0.12)
			sb.border_color = Color("ffe27a")
			sb.set_border_width_all(6)
			sb.set_corner_radius_all(26)
			g.add_theme_stylebox_override("panel", sb)
			g.position = c - Vector2(76, 76)
			g.size = Vector2(152, 152)
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_layer.add_child(g)
			var tw := g.create_tween().set_loops()
			tw.tween_property(g, "modulate:a", 0.4, 0.8)
			tw.tween_property(g, "modulate:a", 1.0, 0.8)
		UI.hot(_layer, Rect2(c - Vector2(78, 78), Vector2(156, 156)), _day_press.bind(i))
	for m in 3:
		var bar: Rect2 = BAR[m]
		var need := int(Daily.MISSIONS[m][1])
		var frac := float(Daily.progress(m)) / float(need)
		if frac > 0.0:
			var fill := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1.0, 0.8, 0.25, 0.85)
			sb.set_corner_radius_all(20)
			fill.add_theme_stylebox_override("panel", sb)
			fill.position = bar.position
			fill.size = Vector2(bar.size.x * frac, bar.size.y)
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_layer.add_child(fill)
		UI.text(_layer, Strings.t(MISSION_KEYS[m]), Rect2(CARD[m].position.x + 25, 686, 300, 28), 22, Color("fff3d0"), 6)
		UI.text(_layer, UI.fa(Daily.progress(m)) + " / " + UI.fa(need), bar, 26, Color("fff3d0"), 6)
		if Daily.mission_claimed(m):
			UI.picture(_layer, check, Rect2(COIN_C[m] - Vector2(31, 31), Vector2(62, 62)))
		else:
			UI.text(_layer, UI.fa(int(Daily.MISSIONS[m][2])), Rect2(COIN_C[m] - Vector2(31, 25), Vector2(62, 50)), 26, Color("5a3000"), 0)
		UI.hot(_layer, CARD[m], _mission_press.bind(m))


func _day_press(i: int) -> void:
	if i == Daily.current_day():
		var r := Daily.claim()
		if not r.is_empty():
			UI.toast(_s, Strings.t("dr_got"))
			_build()
	elif i < Daily.claimed_days():
		pass
	else:
		_hint.text = Strings.t("dr_come_back") if Daily.current_day() < 0 else Strings.t("dr_tap")


func _mission_press(m: int) -> void:
	if Daily.mission_claimed(m):
		UI.toast(_s, Strings.t("dr_m_claimed"))
	elif Daily.claim_mission(m):
		UI.toast(_s, Strings.t("dr_got"))
		_build()
	else:
		UI.toast(_s, Strings.t("dr_m_not_yet"))


func _close() -> void:
	closed.emit()
	queue_free()
