class_name DeathWindow
extends CanvasLayer
## TASK_41 row 4: the window that comes when the hearts of the level run out (the hero is on his knees behind it), in the V4 kit like the pause /
## hearts windows (frame, plates, round buttons; every text from strings_fa.json). Three ways to go on:
##   1. SHOP: coins or diamonds <- a heart (Economy.buy_heart_*), 2. VIDEO: a test ad (no ad service yet), one heart, 3. TIMER: a wait, then
##   "ready, go!" - level 1 (Economy.is_free): the 10 s of `death_wait_free_seconds` and no life is taken from the economy; other levels: the
##   regeneration time of a heart (`heart_regen_seconds`); and, when he still has a life in the economy (not free levels), a first row "go on
##   with one life". A round button goes back to the map. `closed(go_on)`: true = go on from the save point with full hearts, false = to the map.
## `level_id`: the level (free or not). `pause`: the game behind is paused while it is open. Row centres are `row_center(i)` (tests click them).

signal closed(go_on: bool)

const SIZE := Vector2(1680, 944)
const PLATE_X := 560.0
const PLATE_W := 560.0

var level_id := ""
var pause := true
var free := false
var _s: Control
var _body: Control
var _rows: Array = []                  ## [{id, y}] of the main screen
var _mode := "main"
var _wait_left := -1.0                 ## the timer row: seconds left (-1 = not started)
var _ready_t := -1.0
var _ad: Control
var _ad_left := 0.0
var _ad_lbl: Label
var _wait_lbl: Label
var _done := false
var _age := 0.0
var shop_rows: Array = []              ## the two plates of the shop screen (tests)


func _ready() -> void:
	layer = 72
	process_mode = Node.PROCESS_MODE_ALWAYS
	free = Economy.is_free(level_id)
	if pause:
		get_tree().paused = true
	_s = UI.stage(self, SIZE, 0.62)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	_body = Control.new()
	_body.size = SIZE
	_s.add_child(_body)
	_main()
	Snd.voice("hp_death_title")


## the click that made him lose (a touch and its emulated mouse twin) must not press a button under it
func _input(event: InputEvent) -> void:
	if _age < 0.4 and (event is InputEventMouseButton or event is InputEventScreenTouch):
		get_viewport().set_input_as_handled()


func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()
	_rows.clear()
	shop_rows.clear()
	_wait_lbl = null


func _frame_and_title(title_key: String) -> void:
	V4.frame(_body, Rect2(490, 176, 700, 680), "f_wide")
	V4.glow(_body, Vector2(840, 168), 300.0, 0.4)
	V4.pulse(V4.pic(_body, "i_heart", Vector2(840, 168), 150.0), 0.09, 1.0)
	var t := UI.text(_body, Strings.t(title_key), Rect2(540, 246, 600, 84), 38, Color("fff3d0"), 6)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _plate(y: float, icon: String, label: String, id: String) -> Label:
	V4.plate(_body, Rect2(PLATE_X, y - 46.0, PLATE_W, 92))
	V4.fit(_body, icon, Rect2(PLATE_X + 6.0, y - 36.0, 72, 72))
	var lb := UI.text(_body, label, Rect2(PLATE_X + 200.0, y - 34.0, 350, 68), 30, Color("fff3d0"), 6)
	UI.hot(_body, Rect2(PLATE_X - 35.0, y - 48.0, PLATE_W + 80.0, 96), _press.bind(id))
	return lb


func _main() -> void:
	_mode = "main"
	_clear()
	_frame_and_title("death_title")
	var ids: Array = []
	if not free and Economy.hearts() > 0:
		ids.append("life")
	ids += ["shop", "video", "wait"]
	var y0 := 372.0 if ids.size() == 3 else 352.0
	var gap := 118.0 if ids.size() == 3 else 106.0
	for i in ids.size():
		var y := y0 + gap * float(i)
		var id: String = ids[i]
		var lb: Label = _plate(y, {"life": "i_heart", "shop": "i_coin", "video": "i_play", "wait": "i_hero"}[id], Strings.t("death_" + id), id)
		if id == "wait":
			_wait_lbl = lb
		_rows.append({"id": id, "y": y})
	if free:
		UI.text(_body, Strings.t("death_free"), Rect2(540, 672.0, 600, 44), 24, Color("ffe9a8"), 5)
	V4.button(_body, "b_purple", Vector2(840, 810), 110.0, "gl_home", _to_map)
	_refresh_wait()


func _shop() -> void:
	_mode = "shop"
	_clear()
	_frame_and_title("death_shop_title")
	var coins := _plate(420.0, "i_coin", Strings.t("ho_coins").replace("{n}", UI.fa(int(Economy.cfg.heart_price_coins))), "buy_coins")
	var gems := _plate(545.0, "i_gem", Strings.t("ho_diamond").replace("{n}", UI.fa(int(Economy.cfg.heart_price_diamonds))), "buy_gems")
	coins.modulate = Color.WHITE if Economy.coins() >= int(Economy.cfg.heart_price_coins) else Color(1, 1, 1, 0.55)
	gems.modulate = Color.WHITE if Economy.diamonds() >= int(Economy.cfg.heart_price_diamonds) else Color(1, 1, 1, 0.55)
	shop_rows = [{"id": "buy_coins", "y": 420.0}, {"id": "buy_gems", "y": 545.0}]
	V4.button(_body, "b_blue", Vector2(840, 740), 110.0, "gl_restart", _main)


## the screen position (in the window's 1680x944 design space mapped to the viewport) of the centre of a row: what a finger would touch
func row_center(id: String) -> Vector2:
	for r in _rows + shop_rows:
		if r.id == id:
			return _to_screen(Vector2(PLATE_X + PLATE_W * 0.5, float(r.y)))
	return Vector2.INF


func map_button_center() -> Vector2:
	return _to_screen(Vector2(840, 810))


func back_button_center() -> Vector2:
	return _to_screen(Vector2(840, 740))


func _to_screen(p: Vector2) -> Vector2:
	return _s.get_global_transform() * p


func _press(id: String) -> void:
	if _done or _ad != null or _ready_t >= 0.0:
		return
	match id:
		"life":
			_go()
		"shop":
			Snd.voice("hp_death_shop")
			_shop()
		"video":
			Snd.voice("hp_death_ad")
			_play_ad()
		"wait":
			if _wait_left < 0.0:
				Snd.voice("hp_death_wait")
				_wait_left = float(Economy.cfg.get("death_wait_free_seconds", 10)) if free else float(Economy.cfg.heart_regen_seconds)
		"buy_coins":
			if Economy.buy_heart_coins():
				_gave()
			else:
				UI.toast(_s, Strings.t("ho_need_coins") if Economy.coins() < int(Economy.cfg.heart_price_coins) else Strings.t("ho_full"))
		"buy_gems":
			if Economy.buy_heart_diamonds():
				_gave()
			else:
				UI.toast(_s, Strings.t("ho_need_diamonds") if Economy.diamonds() < int(Economy.cfg.heart_price_diamonds) else Strings.t("ho_full"))


func _process(d: float) -> void:
	_age += d
	if _done:
		return
	if _ad != null:
		_ad_left -= d
		_ad_lbl.text = Strings.t("ho_ad_left").replace("{t}", UI.fa(int(ceil(maxf(_ad_left, 0.0)))))
		if _ad_left <= 0.0:
			_ad.queue_free()
			_ad = null
			if Economy.hearts() < int(Economy.cfg.hearts_max):
				Economy.add_heart(1)                          # one video = one heart
			_gave()
		return
	if _wait_left > 0.0:
		_wait_left -= d
		if _wait_left <= 0.0:
			_wait_left = -1.0
			_ready_t = 1.0
			Snd.voice("hp_death_ready")
			if not free:
				if Economy.hearts() < int(Economy.cfg.hearts_max):
					Economy.add_heart(1)                     # (the heart that came back while he waited)
	elif _ready_t > 0.0:
		_ready_t -= d
		if _ready_t <= 0.0:
			_ready_t = -1.0
			_go()
	_refresh_wait()


func _refresh_wait() -> void:
	if _wait_lbl == null:
		return
	if _ready_t >= 0.0:
		_wait_lbl.text = Strings.t("death_ready")
	elif _wait_left >= 0.0:
		var left := int(ceil(_wait_left))
		_wait_lbl.text = Strings.t("death_wait_left").replace("{t}", UI.fa(left))
	else:
		_wait_lbl.text = Strings.t("death_wait")


func _play_ad() -> void:
	_ad_left = float(Economy.cfg.get("ad_test_seconds", 5.0))
	_ad = ColorRect.new()
	(_ad as ColorRect).color = Color(0.04, 0.03, 0.09, 0.97)
	_ad.size = SIZE
	_ad.mouse_filter = Control.MOUSE_FILTER_STOP
	_s.add_child(_ad)
	UI.text(_ad, Strings.t("ho_ad_playing"), Rect2(240, 340, 1200, 110), 58, Color("fff3d0"), 8)
	_ad_lbl = UI.text(_ad, "", Rect2(240, 480, 1200, 90), 40, Color("ffd76a"), 8)


func _gave() -> void:
	UI.toast(_s, Strings.t("ho_got"))
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(_go)


func _go() -> void:
	_finish(true)


func _to_map() -> void:
	if _done or _ad != null:
		return
	_finish(false)


func _finish(go_on: bool) -> void:
	if _done:
		return
	_done = true
	if pause:
		get_tree().paused = false
	closed.emit(go_on)
	queue_free()
