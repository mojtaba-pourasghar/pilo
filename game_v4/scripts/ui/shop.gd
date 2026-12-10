class_name Shop
extends CanvasLayer
## The shop in the V4 kit (TASK_29), the owner's layout kept (1920x1080): a back button, the coin / diamond plates, the parents' lock and the gear
## on top, five category tabs on the left (coins, diamonds, hearts, looks, specials), six cards (icon, name plate, gold button) and the
## bottom banner (chest, red ribbon, gold button). Text only from strings_fa.json; pack sizes in data/shop.json.
##   hearts tab: really buys hearts with coins / diamonds (placeholder prices, data/economy.json).
##   coins / diamonds tabs and the banner are real-money items: parent gate, then "soon" (no billing exists).
##   looks tab: no content yet -> "soon"; specials tab: packs of arrows for coins (TASK_37 row 2).
## `closed` is emitted when it closes.

signal closed

const SIZE := Vector2(1920, 1080)
const COL_X := [455.0, 845.0, 1235.0]
const ROW_Y := [228.0, 503.0]
const TAB_Y := [207.0, 352.0, 497.0, 642.0, 787.0]
const ICONS := ["i_coin", "i_gem", "i_heart", "i_hero", "i_star"]

var _s: Control
var _tab := 0
var _cards: Control
var _coins: Label
var _dia: Label
var _ring: Control
var _data: Dictionary


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/shop.json"))
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.backdrop(_s, SIZE, 0.62)
	V4.button(_s, "f_close", Vector2(150, 78), 118.0, "", _close)
	for what in 2:
		var x := 680.0 + 345.0 * what
		V4.plate(_s, Rect2(x + 30, 32, 210, 68))
		V4.fit(_s, ICONS[what], Rect2(x - 4, 22, 88, 88))
	_coins = UI.text(_s, "", Rect2(765, 36, 140, 60), 34, Color("fff3d0"), 6)
	_dia = UI.text(_s, "", Rect2(1110, 36, 140, 60), 34, Color("fff3d0"), 6)
	V4.button(_s, "b_teal", Vector2(1604, 74), 124.0, "i_lock", func(): ParentGate.ask(self, func(): UI.toast(_s, Strings.t("shop_parents"))))
	var gear := V4.button(_s, "b_purple", Vector2(1792, 76), 128.0, "i_gear", func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	V4.spin(gear.get_meta("icon"), 9.0)
	V4.frame(_s, Rect2(212, 176, 1496, 868), "f_wide")
	V4.ribbon(_s, Strings.t("shop_title"), Vector2(960, 188), 400.0, 40)
	_ring = V4.chosen(_s, Vector2(313, TAB_Y[0] + 67.0), 172.0)
	for i in 5:
		var tab := V4.button(_s, ["b_orange", "b_blue", "b_red", "b_purple", "b_teal"][i], Vector2(313, TAB_Y[i] + 67.0), 132.0, ICONS[i], _pick.bind(i), "", 40, 0.15 * i)
		V4.pulse(tab.get_meta("icon"), 0.07, 1.8, 0.3 * i)
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(_cards)
	# the bottom banner
	V4.frame(_s, Rect2(450, 790, 1190, 220), "f_wide", 0.72)
	V4.pulse(V4.pic(_s, "i_chest_open", Vector2(600, 900), 190.0), 0.05, 2.0)
	V4.ribbon(_s, Strings.t("shop_special"), Vector2(1030, 904), 470.0, 38)
	V4.button(_s, "b_pill_m", Vector2(1461, 916), 270.0, "", _money, Strings.t("shop_buy"), 40, 0.6)
	_pick(0)


func _numbers() -> void:
	_coins.text = UI.fa(Economy.coins())
	_dia.text = UI.fa(Economy.diamonds())


func _pick(i: int) -> void:
	_tab = i
	_ring.position = Vector2(313, TAB_Y[i] + 67.0) - _ring.size * 0.5
	_numbers()
	for c in _cards.get_children():
		c.queue_free()
	var items := _items()
	for k in 6:
		var col: int = k % 3
		var row: int = k / 3
		var x0: float = COL_X[col]
		var y0: float = ROW_Y[row]
		var it: Dictionary = items[k]
		V4.frame(_cards, Rect2(x0 + 6, y0, 330, 264), "f_square", 0.72)
		V4.glow(_cards, Vector2(x0 + 171, y0 + 66), 150.0, 0.3)
		V4.pulse(V4.fit(_cards, String(it.icon), Rect2(x0 + 171 - 50, y0 + 16, 100, 100)), 0.05, 2.0, 0.2 * k)
		UI.text(_cards, String(it.name), Rect2(x0 + 40, y0 + 114, 262, 44), 27, Color("fff3d0"), 6)
		V4.pic(_cards, "b_pill_s", Vector2(x0 + 171, y0 + 212), 172.0)
		UI.text(_cards, String(it.price), Rect2(x0 + 66, y0 + 184, 210, 56), 28, Color("fff8e0"), 10)
		UI.hot(_cards, Rect2(x0 + 20, y0 + 10, 303, 244), it.act)


func _items() -> Array:
	var out: Array = []
	var soon := func(): UI.toast(_s, Strings.t("ui_soon"))
	match _tab:
		0, 1:
			var unit := Strings.t("shop_unit_coins" if _tab == 0 else "shop_unit_diamonds")
			for n in _data["coins" if _tab == 0 else "diamonds"]:
				out.append({"icon": ICONS[_tab], "name": UI.fa(int(n)) + " " + unit, "price": Strings.t("shop_buy"), "act": _money})
		2:
			var heart := Strings.t("shop_unit_hearts")
			var pc := int(Economy.cfg.heart_price_coins)
			var pd := int(Economy.cfg.heart_price_diamonds)
			var missing := maxi(int(Economy.cfg.hearts_max) - Economy.hearts(), 0)
			out.append({"icon": "i_heart", "name": UI.fa(1) + " " + heart, "price": UI.fa(pc) + " " + Strings.t("shop_unit_coins"), "act": _buy_hearts.bind(1, false)})
			out.append({"icon": "i_heart", "name": UI.fa(1) + " " + heart, "price": UI.fa(pd) + " " + Strings.t("shop_unit_diamonds"), "act": _buy_hearts.bind(1, true)})
			out.append({"icon": "i_heart", "name": Strings.t("shop_fill_hearts"), "price": UI.fa(pc * maxi(missing, 1)) + " " + Strings.t("shop_unit_coins"), "act": _buy_hearts.bind(0, false)})
			out.append({"icon": "i_heart", "name": Strings.t("shop_fill_hearts"), "price": UI.fa(pd * maxi(missing, 1)) + " " + Strings.t("shop_unit_diamonds"), "act": _buy_hearts.bind(0, true)})
			for k in 2:
				out.append({"icon": "i_heart", "name": Strings.t("ui_soon"), "price": Strings.t("ui_soon"), "act": soon})
		4:                                  # TASK_37 row 2: packs of light arrows for coins (placeholder prices, data/economy.json)
			var packs: Array = Economy.cfg.get("arrow_packs", [])
			for k in packs.size():
				out.append({"icon": "i_bow", "name": UI.fa(int(packs[k][0])) + " " + Strings.t("shop_unit_arrows"),
					"price": UI.fa(int(packs[k][1])) + " " + Strings.t("shop_unit_coins"), "act": _buy_arrows.bind(k)})
			while out.size() < 6:
				out.append({"icon": ICONS[_tab], "name": Strings.t("ui_soon"), "price": Strings.t("ui_soon"), "act": soon})
		_:
			for k in 6:
				out.append({"icon": ICONS[_tab], "name": Strings.t("ui_soon"), "price": Strings.t("ui_soon"), "act": soon})
	return out


## n = 0: fill up to the maximum.
func _buy_hearts(n: int, with_diamonds: bool) -> void:
	var missing := int(Economy.cfg.hearts_max) - Economy.hearts()
	if missing <= 0:
		UI.toast(_s, Strings.t("ho_full"))
		return
	var count := missing if n == 0 else mini(n, missing)
	var price := int(Economy.cfg.heart_price_diamonds if with_diamonds else Economy.cfg.heart_price_coins) * count
	if (Economy.diamonds() if with_diamonds else Economy.coins()) < price:
		UI.toast(_s, Strings.t("ho_need_diamonds" if with_diamonds else "ho_need_coins"))
		return
	for k in count:
		if not (Economy.buy_heart_diamonds() if with_diamonds else Economy.buy_heart_coins()):
			break
	UI.toast(_s, Strings.t("shop_bought"))
	_pick(_tab)


func _buy_arrows(k: int) -> void:
	if not Economy.buy_arrows(k):
		UI.toast(_s, Strings.t("ho_need_coins"))
		return
	UI.toast(_s, Strings.t("shop_bought_arrows"))
	_pick(_tab)


func _money() -> void:
	ParentGate.ask(self, func(): UI.toast(_s, Strings.t("ui_soon")))


func _close() -> void:
	closed.emit()
	queue_free()
