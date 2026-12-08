class_name DailyReward
extends CanvasLayer
## The daily reward in the V4 kit (TASK_29), the owner's layout kept: a 7-day streak row (coins, heart, coins, stars, coins,
## diamond, chest) on its arc and three daily mission cards with a progress bar and a coin reward each, floating over the dimmed
## menu (tap outside = close). Today's day glows, taken days carry a tick. Rewards and missions in scripts/daily.gd.

signal closed

const SIZE := Vector2(1680, 944)
const DAY_C := [Vector2(357, 366), Vector2(511, 330), Vector2(668, 300), Vector2(828, 297), Vector2(985, 303), Vector2(1140, 322), Vector2(1312, 372)]
const BAR := [Rect2(320, 724, 210, 40), Rect2(700, 724, 210, 40), Rect2(1080, 724, 210, 40)]
const COIN_C := [Vector2(578, 744), Vector2(958, 744), Vector2(1338, 744)]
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
	V4.frame(_s, Rect2(240, 180, 1200, 660), "f_wide")
	_layer = Control.new()
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(_layer)
	_hint = UI.text(_s, "", Rect2(420, 436, 840, 44), 30, Color("ffe9a8"), 6)
	_build()


func _build() -> void:
	for c in _layer.get_children():
		c.queue_free()
	var cur := Daily.current_day()
	var taken := Daily.claimed_days()
	_hint.text = Strings.t("dr_tap") if cur >= 0 else Strings.t("dr_all") if taken >= 7 else Strings.t("dr_come_back")
	var icons := ["i_coin", "i_heart", "i_coin", "i_star", "i_coin", "i_gem", "i_chest"]
	for i in 7:
		var c: Vector2 = DAY_C[i]
		var r: Dictionary = Daily.REWARDS[i]
		var amount := ""
		for k in ["coins", "hearts", "diamonds"]:
			if r.has(k):
				amount = "×" + UI.fa(int(r[k]))
		if i == cur:
			V4.pulse(V4.glow(_layer, c, 260.0, 0.8), 0.12, 1.2)
		V4.frame(_layer, Rect2(c - Vector2(70, 74), Vector2(140, 148)), "f_square", 0.55)
		var ic := V4.fit(_layer, icons[i], Rect2(c - Vector2(42, 52), Vector2(84, 84)))
		UI.text(_layer, amount, Rect2(c.x - 60, c.y + 30, 120, 36), 28, Color("fff3d0"), 7)
		if i < taken:
			ic.modulate = Color(0.6, 0.6, 0.7)
			V4.fit(_layer, "g_check", Rect2(c - Vector2(36, 42), Vector2(72, 64)))
		elif i == cur:
			V4.pulse(ic, 0.12, 0.9)
			V4.chosen(_layer, c, 186.0)
		UI.hot(_layer, Rect2(c - Vector2(76, 76), Vector2(152, 152)), _day_press.bind(i))
	var faces := ["i_trophy", "i_dew", "i_star"]
	for m in 3:
		var bar: Rect2 = BAR[m]
		var need := int(Daily.MISSIONS[m][1])
		var frac := clampf(float(Daily.progress(m)) / float(need), 0.0, 1.0)
		V4.frame(_layer, CARD[m], "f_square", 0.72)
		V4.pulse(V4.fit(_layer, faces[m], Rect2(CARD[m].get_center().x - 60, 512, 120, 120)), 0.05, 1.8, 0.3 * m)
		var t := UI.text(_layer, Strings.t(MISSION_KEYS[m]), Rect2(CARD[m].position.x + 30, 636, 290, 78), 24, Color("fff3d0"), 6)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		V4.plate(_layer, bar.grow(4.0))
		if frac > 0.0:
			var clip := Control.new()                    # the golden fill grows from the left
			clip.position = bar.position + Vector2(8, 3)
			clip.size = Vector2((bar.size.x - 16.0) * frac, bar.size.y - 6.0)
			clip.clip_contents = true
			clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_layer.add_child(clip)
			UI.picture(clip, V4.tex("f_bar_fill"), Rect2(-20, -8, bar.size.x + 24.0, bar.size.y + 10.0))
		UI.text(_layer, UI.fa(Daily.progress(m)) + " / " + UI.fa(need), bar, 26, Color("fff3d0"), 6)
		V4.fit(_layer, "i_coin", Rect2(COIN_C[m] - Vector2(38, 38), Vector2(76, 76)))
		if Daily.mission_claimed(m):
			V4.fit(_layer, "g_check", Rect2(COIN_C[m] - Vector2(34, 30), Vector2(68, 60)))
		else:
			UI.text(_layer, UI.fa(int(Daily.MISSIONS[m][2])), Rect2(COIN_C[m] - Vector2(31, 25), Vector2(62, 50)), 26, Color("fff3d0"), 8)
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
