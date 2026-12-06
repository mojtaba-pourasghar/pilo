class_name Shop
extends CanvasLayer
## The shop, exactly art_in/ui_v4/shop_hub_v4.png (1920x1080): a green back button, the coin / diamond plates, the parents' lock and the gear
## on top, five category tabs on the left (coins, diamonds, hearts, looks, specials), six cards (icon, name plate, gold button) and the
## bottom banner (chest, red ribbon, gold button). Text only from strings_fa.json; pack sizes in data/shop.json.
##   hearts tab: really buys hearts with coins / diamonds (placeholder prices, data/economy.json).
##   coins / diamonds tabs and the banner are real-money items: parent gate, then "soon" (no billing exists).
##   looks / specials tabs: no content yet -> "soon".
## `closed` is emitted when it closes.

signal closed

const SIZE := Vector2(1920, 1080)
const COL_X := [455.0, 845.0, 1235.0]
const ROW_Y := [228.0, 503.0]
const TAB_Y := [207.0, 352.0, 497.0, 642.0, 787.0]
const ICONS := ["coins", "diamond", "heart", "turban", "star"]

var _s: Control
var _tab := 0
var _cards: Control
var _coins: Label
var _dia: Label
var _ring: Panel
var _data: Dictionary


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/shop.json"))
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	UI.picture(_s, load("res://art/ui/g3/shop_bg.png"), Rect2(Vector2.ZERO, SIZE))
	_coins = UI.text(_s, "", Rect2(745, 36, 150, 56), 34, Color("fff3d0"), 0)
	_dia = UI.text(_s, "", Rect2(1090, 36, 150, 56), 34, Color("fff3d0"), 0)
	UI.text(_s, Strings.t("shop_title"), Rect2(720, 126, 480, 76), 46, Color("ffe9a8"), 8)
	UI.hot(_s, Rect2(85, 25, 265, 95), _close)
	UI.hot(_s, Rect2(1540, 25, 128, 95), func(): ParentGate.ask(self, func(): UI.toast(_s, Strings.t("shop_parents"))))
	UI.hot(_s, Rect2(1730, 12, 125, 125), func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	_ring = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.85, 0.3, 0.16)
	sb.border_color = Color("ffe27a")
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(20)
	_ring.add_theme_stylebox_override("panel", sb)
	_ring.size = Vector2(142, 134)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(_ring)
	for i in 5:
		UI.hot(_s, Rect2(243, TAB_Y[i], 141, 134), _pick.bind(i))
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(_cards)
	# the bottom banner
	UI.text(_s, Strings.t("shop_special"), Rect2(840, 812, 380, 66), 38, Color("fff3d0"), 8)
	UI.text(_s, Strings.t("shop_buy"), Rect2(1342, 882, 238, 90), 38, Color("5a3000"), 0)
	UI.hot(_s, Rect2(1342, 882, 238, 90), _money)
	_pick(0)


func _numbers() -> void:
	_coins.text = UI.fa(Economy.coins())
	_dia.text = UI.fa(Economy.diamonds())


func _pick(i: int) -> void:
	_tab = i
	_ring.position = Vector2(243, TAB_Y[i])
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
		var icon: Texture2D = load("res://art/ui/g3/shop_icon_%s.png" % String(it.icon))
		UI.picture(_cards, icon, Rect2(x0 + 171 - 62, y0 + 12, 124, 124))
		UI.text(_cards, String(it.name), Rect2(x0 + 47, y0 + 133, 249, 40), 25, Color("fff3d0"), 5)
		UI.text(_cards, String(it.price), Rect2(x0 + 57, y0 + 177, 229, 62), 30, Color("5a3000"), 0)
		UI.hot(_cards, Rect2(x0 + 20, y0 + 10, 303, 230), it.act)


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
			out.append({"icon": "heart", "name": UI.fa(1) + " " + heart, "price": UI.fa(pc) + " " + Strings.t("shop_unit_coins"), "act": _buy_hearts.bind(1, false)})
			out.append({"icon": "heart", "name": UI.fa(1) + " " + heart, "price": UI.fa(pd) + " " + Strings.t("shop_unit_diamonds"), "act": _buy_hearts.bind(1, true)})
			out.append({"icon": "heart", "name": Strings.t("shop_fill_hearts"), "price": UI.fa(pc * maxi(missing, 1)) + " " + Strings.t("shop_unit_coins"), "act": _buy_hearts.bind(0, false)})
			out.append({"icon": "heart", "name": Strings.t("shop_fill_hearts"), "price": UI.fa(pd * maxi(missing, 1)) + " " + Strings.t("shop_unit_diamonds"), "act": _buy_hearts.bind(0, true)})
			for k in 2:
				out.append({"icon": "heart", "name": Strings.t("ui_soon"), "price": Strings.t("ui_soon"), "act": soon})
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


func _money() -> void:
	ParentGate.ask(self, func(): UI.toast(_s, Strings.t("ui_soon")))


func _close() -> void:
	closed.emit()
	queue_free()
