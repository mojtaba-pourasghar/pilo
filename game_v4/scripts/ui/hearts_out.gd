class_name HeartsOut
extends CanvasLayer
## "Out of hearts", in the V4 kit (TASK_29), the owner's layout kept: a panel with a heart on top and five rows (video, coins,
## diamond, heart pack, hourglass) over the dimmed game, a close button. Text only from strings_fa.json. Economy:
##   coins / diamond rows really buy one heart (Economy.buy_heart_*; placeholder prices); the video row says "soon"; the heart-pack
##   row (real money) goes through the parent gate and then says "soon"; the hourglass row counts down to the next free heart.
## `closed(got_heart)` is emitted when it closes. `pause`: the game behind is paused while it is open.

signal closed(got_heart: bool)

const SIZE := Vector2(1680, 944)
const ROW_Y := [285.0, 397.0, 509.0, 622.0, 735.0]

var pause := false
var _s: Control
var _got := false
var _wait: Label
var _coins: Label
var _dia: Label
var _ad: Control                   ## the test ad (no ad service is connected yet): a dark cover with a countdown, then one heart
var _ad_left := 0.0
var _ad_lbl: Label


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	if pause:
		get_tree().paused = true
	_s = UI.stage(self, SIZE, 0.62)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.frame(_s, Rect2(490, 176, 700, 660), "f_wide")
	V4.glow(_s, Vector2(840, 168), 300.0, 0.4)
	V4.pulse(V4.pic(_s, "i_heart", Vector2(840, 168), 150.0), 0.09, 1.0)
	var icons := ["i_play", "i_coin", "i_gem", "i_heart", "i_hero"]
	for i in 5:
		V4.plate(_s, Rect2(560, ROW_Y[i] - 46.0, 560, 92))
		V4.fit(_s, icons[i], Rect2(566, ROW_Y[i] - 36.0, 72, 72))
	var ink := Color("fff3d0")
	var plate := func(i: int) -> Rect2: return Rect2(760, ROW_Y[i] - 34.0, 350, 68)
	UI.text(_s, Strings.t("ho_ad"), plate.call(0), 30, ink, 6)
	_coins = UI.text(_s, Strings.t("ho_coins").replace("{n}", UI.fa(int(Economy.cfg.heart_price_coins))), plate.call(1), 30, ink, 6)
	_dia = UI.text(_s, Strings.t("ho_diamond").replace("{n}", UI.fa(int(Economy.cfg.heart_price_diamonds))), plate.call(2), 30, ink, 6)
	UI.text(_s, Strings.t("ho_pack"), plate.call(3), 32, ink, 6)
	_wait = UI.text(_s, "", plate.call(4), 32, ink, 6)
	_refresh()
	for i in 5:
		UI.hot(_s, Rect2(525, ROW_Y[i] - 48.0, 640, 96), _row.bind(i))
	V4.button(_s, "f_close", Vector2(1190, 196), 100.0, "", _close)


func _process(d: float) -> void:
	_refresh()
	if _got:
		return
	if _ad != null:
		_ad_left -= d
		_ad_lbl.text = Strings.t("ho_ad_left").replace("{t}", UI.fa(int(ceil(maxf(_ad_left, 0.0)))))
		if _ad_left <= 0.0:
			_ad.queue_free()
			_ad = null
			Economy.add_heart(1)                    # one heart per video
			_gave()
		return
	if Economy.hearts() > 0:                        # the timer ran out: the next heart came, the game goes on
		_gave()


## TEST ad (to be replaced by the real rewarded video): covers the screen and counts down; one video = one heart
func _play_ad() -> void:
	if _ad != null:
		return
	_ad_left = float(Economy.cfg.get("ad_test_seconds", 5.0))
	_ad = ColorRect.new()
	(_ad as ColorRect).color = Color(0.04, 0.03, 0.09, 0.97)
	_ad.position = Vector2.ZERO
	_ad.size = SIZE
	_ad.mouse_filter = Control.MOUSE_FILTER_STOP
	_s.add_child(_ad)
	UI.text(_ad, Strings.t("ho_ad_playing"), Rect2(240, 340, 1200, 110), 58, Color("fff3d0"), 8)
	_ad_lbl = UI.text(_ad, "", Rect2(240, 480, 1200, 90), 40, Color("ffd76a"), 8)


func _refresh() -> void:
	var left := int(Economy.next_heart_in())
	_wait.text = Strings.t("ho_wait").replace("{t}", UI.fa(left / 60) + ":" + ("۰" if left % 60 < 10 else "") + UI.fa(left % 60)) if left > 0 else Strings.t("ho_full")
	_coins.modulate = Color.WHITE if Economy.coins() >= int(Economy.cfg.heart_price_coins) else Color(1, 1, 1, 0.55)
	_dia.modulate = Color.WHITE if Economy.diamonds() >= int(Economy.cfg.heart_price_diamonds) else Color(1, 1, 1, 0.55)


func _row(i: int) -> void:
	match i:
		0:
			_play_ad()                                      # rewarded video (a test ad until a real one is connected): one heart each
		1:
			if Economy.hearts() >= int(Economy.cfg.hearts_max):
				UI.toast(_s, Strings.t("ho_full"))
			elif Economy.buy_heart_coins():
				_gave()
			else:
				UI.toast(_s, Strings.t("ho_need_coins"))
		2:
			if Economy.hearts() >= int(Economy.cfg.hearts_max):
				UI.toast(_s, Strings.t("ho_full"))
			elif Economy.buy_heart_diamonds():
				_gave()
			else:
				UI.toast(_s, Strings.t("ho_need_diamonds"))
		3:
			ParentGate.ask(self, func(): UI.toast(_s, Strings.t("ui_soon")))   # real money: gate, then "soon"
		_:
			pass


func _gave() -> void:
	_got = true
	UI.toast(_s, Strings.t("ho_got"))
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(_close)


func _close() -> void:
	if pause:
		get_tree().paused = false
	closed.emit(_got)
	queue_free()
