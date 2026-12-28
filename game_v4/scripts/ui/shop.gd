class_name Shop
extends CanvasLayer
## The shop, screens S1/S2 of docs/design_sheets/SCREENS_V6_SHOP_PREP.md, in the V4 kit (1920x1080). PLACEHOLDER art: the kit's icons and the
## part rigs stand in for creature portraits and tool pictures (rule 10).
## Right column, top to bottom: companions | helpers | hero (the grandfather, S2) | tools | hearts and arrows | looks | coins and diamonds.
## Game things cost coins only (scripts/inventory.gd); the coin / diamond packs are real money: parent gate, then "soon" (no billing exists).
## Helpers upgrade in three levels (V6_01 §1.8, data/party.json "upgrade"). Text only from strings_fa.json.
## `closed` is emitted when it closes. `spot(key)` gives the middle of a button, for the click test.

signal closed

const SIZE := Vector2(1920, 1080)
const TABS := ["companions", "helpers", "hero", "tools", "supplies", "looks", "money"]
const SUPPLY_ICONS := {"wedge": "i_hammer", "rope": "i_friends", "lamp_oil": "i_dew"}
## swaps red and blue where the pixel is bluish: the drop turns amber, its gold leaves stay
const OIL_TINT := "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); if (c.b > c.r) { c.rgb = vec3(c.b, c.g * 0.85, c.r); } COLOR = c; }"
const TAB_ICONS := ["i_paw", "i_friends", "i_hero", "i_hammer", "i_heart", "i_crown", "i_coin"]
const TAB_X := 1752.0
const TAB_Y0 := 236.0
const TAB_STEP := 120.0
const TOOL_ICONS := {"hammer": "i_hammer", "cloak": "i_hidden", "rope": "i_friends", "wedge_rope_kit": "i_chest", "lever_hook": "i_key",
	"rhythm_hammer": "i_hammer", "gutter_kit": "i_dew", "seed_pouch": "i_egg", "lantern_bell": "i_star", "song_mark": "i_scroll"}
const SELF := ["extra_heart", "speed_jump", "carry"]
const SELF_ICONS := {"extra_heart": "i_heart", "speed_jump": "i_star", "carry": "i_chest"}
const POWER_ICONS := {"weight_plate": "i_paw", "small_gap": "i_seen", "spark": "i_star", "hold_platform": "i_friends"}
const DIM := Color(0.42, 0.42, 0.48)
const GREY := Color(0.62, 0.64, 0.68)       ## a button that cannot be used yet

var _s: Control
var _tab := 0
var _page: Control
var _marks: Control
var _coins: Label
var _dia: Label
var _data: Dictionary
var _rigs: Array = []                ## the creature previews of the open page
var _spots := {}
var _t := 0.0
var _world := "new"                 ## step 129 (Q174 row 5): companions and helpers are shown world by world, never together
var _who := "pilo"                   ## the chosen companion
var _helper := "quorin"
var _first := 0                      ## first helper card shown
var _power := ""                     ## the chosen power of the companion


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/shop.json"))
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.backdrop(_s, SIZE, 0.62)
	V4.button(_s, "f_close", Vector2(150, 78), 118.0, "", _close)
	_spots["close"] = Vector2(150, 78)
	for what in 2:
		var x := 680.0 + 345.0 * what
		V4.plate(_s, Rect2(x + 30, 32, 210, 68))
		V4.fit(_s, ["i_coin", "i_gem"][what], Rect2(x - 4, 22, 88, 88))
	_coins = UI.text(_s, "", Rect2(765, 36, 140, 60), 34, Color("fff3d0"), 6)
	_dia = UI.text(_s, "", Rect2(1110, 36, 140, 60), 34, Color("fff3d0"), 6)
	V4.button(_s, "b_teal", Vector2(1604, 74), 124.0, "i_lock", func(): ParentGate.ask(self, func(): _say("shop_parents")))
	var gear := V4.button(_s, "b_purple", Vector2(1792, 76), 128.0, "i_gear", func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	V4.spin(gear.get_meta("icon"), 9.0)
	V4.frame(_s, Rect2(48, 168, 1590, 884), "f_wide")
	V4.ribbon(_s, Strings.t("shop_title"), Vector2(843, 172), 400.0, 40)
	_marks = _layer(_s)
	for i in TABS.size():
		var y := TAB_Y0 + TAB_STEP * i
		V4.plate(_s, Rect2(TAB_X - 110, y - 52, 220, 104))
		V4.fit(_s, TAB_ICONS[i], Rect2(TAB_X + 40, y - 30, 60, 60))
		UI.text(_s, Strings.t("shop_tab_" + TABS[i]), Rect2(TAB_X - 92, y - 30, 134, 60), 22, Color("fff3d0"), 8)
		UI.hot(_s, Rect2(TAB_X - 110, y - 52, 220, 104), _pick.bind(i))
		_spots["tab_" + TABS[i]] = Vector2(TAB_X, y)
	_page = _layer(_s)
	_pick(0)


func _process(delta: float) -> void:
	_t += delta
	for r in _rigs:
		if is_instance_valid(r) and (r is FoxRig or r is BlankRig):
			r.anim("idle", _t, delta)


func spot(key: String) -> Vector2:
	return _s.get_global_transform() * (_spots.get(key, Vector2.INF) as Vector2)


func has_spot(key: String) -> bool:
	return _spots.has(key)


func _layer(parent: Control) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _say(key: String) -> void:
	UI.toast(_s, Strings.t(key))


func _pick(i: int) -> void:
	_tab = i
	for c in _marks.get_children():
		c.queue_free()
	V4.glow(_marks, Vector2(TAB_X, TAB_Y0 + TAB_STEP * i), 320.0, 0.75)
	for c in _page.get_children():
		c.queue_free()
	_rigs.clear()
	for k in _spots.keys():
		if not (String(k).begins_with("tab_") or String(k) == "close"):
			_spots.erase(k)
	_coins.text = UI.fa(Economy.coins())
	_dia.text = UI.fa(Economy.diamonds())
	call("_page_" + String(TABS[i]))


func _redraw() -> void:
	_pick(_tab)


# ------------------------------------------------------------ small parts
func _frame(r: Rect2, k := 0.6, lit := false) -> void:
	if lit:
		V4.glow(_page, r.get_center(), maxf(r.size.x, r.size.y) * 1.25, 0.45)
	V4.frame(_page, r, "f_square", k)


func _text(value: String, r: Rect2, size := 26, color := Color("fff3d0")) -> Label:
	var l := UI.text(_page, value, r, size, color, 6)
	return l


func _hot(key: String, r: Rect2, on_press: Callable) -> void:
	UI.hot(_page, r, on_press)
	_spots[key] = r.get_center()


func _dots(at: Vector2, have: int, total := 3) -> void:
	for i in total:
		var d := V4.pic(_page, "g_ring", at + Vector2(-34.0 * i, 0), 30.0)         # (right to left)
		if i < have:
			V4.pic(_page, "orb", at + Vector2(-34.0 * i, 0), 26.0).material = V4.additive()
		else:
			d.modulate = DIM


## A purchase button. `price` in coins; `block` is a reason it cannot be bought yet (shown instead of buying).
## Not enough coins: the button is grey, the missing sum is written under it and a "video / mission" button stands beside it.
func _buy(key: String, at: Vector2, width: float, label: String, price: int, act: Callable, block := "") -> void:
	var short := price - Economy.coins()
	var off := block != "" or short > 0
	var words := label + " · " + UI.fa(price) if price > 0 else label
	var h := V4.button(_page, "b_pill_m", at, width, "", Callable(), words, int(width * 0.115))
	if off:
		h.modulate = GREY
	var size := h.size
	_hot(key, Rect2(at - size * 0.5, size), func():
		if block != "":
			UI.toast(_s, block)
		elif price > Economy.coins():
			UI.toast(_s, Strings.t("shop_short").replace("{n}", UI.fa(price - Economy.coins())))
		elif act.call():
			_celebrate(at)
			_redraw())
	var note := block
	if note == "" and short > 0:
		note = Strings.t("shop_short").replace("{n}", UI.fa(short))
	if note != "":
		_text(note, Rect2(at.x - width * 0.75, at.y + size.y * 0.33, width * 1.5, 34), 21, Color("ffb9a0"))


## «video / mission», the way to more coins that costs nothing (no ad service exists yet: it says soon).
func _earn(key: String, at: Vector2) -> void:
	V4.button(_page, "b_teal", at, 88.0, "i_play")
	_hot(key, Rect2(at - Vector2(44, 44), Vector2(88, 88)), func():
		Economy.request_rewarded_ad()
		_say("ui_soon"))
	_text(Strings.t("shop_earn"), Rect2(at.x - 90, at.y + 30, 180, 30), 18)


func _celebrate(at: Vector2) -> void:
	Snd.play("coin")
	var g := V4.pic(_s, "i_gear", at, 190.0)
	var tw := g.create_tween().set_parallel(true)
	tw.tween_property(g, "rotation", TAU, 0.9)
	tw.tween_property(g, "scale", Vector2.ONE * 1.5, 0.9)
	tw.tween_property(g, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(g.queue_free)
	for i in 7:
		var p := V4.pic(_s, "spark_a", at, 90.0)
		p.material = V4.additive()
		var to := p.position + Vector2.from_angle(TAU * i / 7.0) * 150.0
		var t2 := p.create_tween().set_parallel(true)
		t2.tween_property(p, "position", to, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t2.tween_property(p, "modulate:a", 0.0, 0.7)
		t2.chain().tween_callback(p.queue_free)


func _stage_rule(stage: int) -> float:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
	return float(d.stage_rules[str(stage)].scale)


## A companion standing at `feet` in one of its three forms (its own part rig).
func _creature(id: String, form: int, feet: Vector2, k: float) -> Node2D:
	var rig: Node2D
	if id == "pilo":
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
		var f := FoxRig.new()
		f.build(d.stages[form - 1].rig)
		f.scale = Vector2.ONE * _stage_rule(form) * k
		rig = f
	else:
		if id == "pilo_elder":                         # the same fox shape, dark (Q131)
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
			var sizes: Array = Inventory.companions().sizes_px
			var e := FoxRig.new()
			e.build(d.stages[0].rig)
			e.scale = Vector2.ONE * _stage_rule(1) * Companion.ELDER_SIZE * k * (float(sizes[form - 1]) / float(sizes[0]))
			e.modulate = Companion.ELDER_TINT
			rig = e
		else:
			var b := BlankRig.make("verdlin_elder" if id.begins_with("verdlin") else id)
			b.scale = Vector2.ONE * k
			rig = b
	rig.position = feet
	_page.add_child(rig)
	_rigs.append(rig)
	return rig


func _lock(at: Vector2, width: float) -> void:
	V4.pic(_page, "i_lock", at, width)


## the two worlds: a tap shows only who lives in that one
func _world_chips() -> void:
	for i in 2:
		var w: String = ["old", "new"][i]
		var at := Vector2(210, 270 + 136 * i)
		if w == _world:
			V4.glow(_page, at, 230.0, 0.7)
		var m := V4.fit(_page, "medal_" + w, Rect2(at - Vector2(48, 48), Vector2(96, 96)))
		if w != _world:
			m.modulate = Color(0.62, 0.66, 0.78)
		_text(Strings.t("ld_world_" + w), Rect2(at.x - 110, at.y + 40, 220, 38), 24, Color("ffe9a8") if w == _world else Color("bcd2f0"))
		_hot("world_" + w, Rect2(at - Vector2(90, 56), Vector2(180, 134)), func():
			_world = w
			_redraw())


# ------------------------------------------------------------ tab: companions (S1)
func _page_companions() -> void:
	var all: Dictionary = Inventory.companions().companions
	var ids: Array = all.keys().filter(func(c): return all[c].hero == Loadout.HERO[_world])
	if not ids.has(_who):
		_who = String(ids[0])
		_power = ""
	_world_chips()
	for i in ids.size():
		var id := String(ids[i])
		var r := Rect2(1270.0 - 330.0 * i, 232, 310, 230)
		var owned := Inventory.has_companion(id)
		var stage := maxi(Inventory.stage(id), 1)
		_frame(r, 0.6, id == _who)
		var c := _creature(id, stage, r.position + Vector2(140, 170), 0.82 if id == "pilo" else 1.5)
		if not owned:
			c.modulate = DIM
			_lock(r.position + Vector2(258, 62), 46.0)
		_dots(r.position + Vector2(78, 38), Inventory.stage(id))
		_text(Strings.t(String(Inventory.companions().companions[id].names[stage - 1])), Rect2(r.position.x + 20, r.position.y + 176, 270, 40), 26)
		_hot("card_" + id, r, func():
			_who = id
			_power = ""
			_redraw())
	_companion_preview()
	_companion_info()


func _companion_preview() -> void:
	var id := _who
	var stage := Inventory.stage(id)
	var names: Array = Inventory.companions().companions[id].names
	for i in 3:                                      # right to left: small, middle, great
		var x := 1470.0 - 260.0 * i
		V4.pic(_page, "plate_wide", Vector2(x, 850), 230.0)
		if i + 1 == maxi(stage, 1):
			V4.glow(_page, Vector2(x, 750), 300.0, 0.55)
		var c := _creature(id, i + 1, Vector2(x - 12, 834), 1.05 if id == "pilo" else 2.0)
		if i + 1 > stage:
			c.modulate = DIM
		_text(Strings.t(String(names[i])), Rect2(x - 125, 892, 250, 38), 23)
		if i + 1 == stage:
			_text(Strings.t("shop_form_now"), Rect2(x - 125, 932, 250, 34), 21, Color("b8f08a"))


func _companion_info() -> void:
	var id := _who
	var d: Dictionary = Inventory.companions().companions[id]
	var owned := Inventory.has_companion(id)
	var stage := Inventory.stage(id)
	_frame(Rect2(86, 486, 760, 540), 0.8)
	_text(Strings.t(String(d.names[maxi(stage, 1) - 1])), Rect2(420, 508, 390, 44), 32, Color("ffe9a8"))
	_text(Strings.t("shop_world_new" if d.hero == "arsam" else "shop_world_old"), Rect2(130, 512, 290, 38), 22)
	var powers: Array = d.powers.keys()
	if _power == "" or not d.powers.has(_power):
		_power = String(powers[0])
	for i in powers.size():
		var p := String(powers[i])
		var r := Rect2(120, 556 + (56 if powers.size() < 4 else 51) * i, 690, 52 if powers.size() < 4 else 49)
		V4.plate(_page, r)
		if p == _power:
			V4.glow(_page, r.get_center(), 560.0, 0.22)
		V4.fit(_page, String(POWER_ICONS.get(p, "i_star")), Rect2(r.end.x - 70, r.position.y + 6, 44, 44))
		_text(Strings.t("power_" + p), Rect2(r.position.x + 190, r.position.y + 6, 420, 44), 25)
		_dots(Vector2(r.position.x + 140, r.position.y + 28), Inventory.companion_level(id) if owned else 0)
		if int(d.powers[p].stage) > maxi(stage, 1):
			_lock(Vector2(r.position.x + 200, r.position.y + 28), 30.0)
		_hot("power_" + p, r, func():
			_power = p
			_redraw())
	_text(Strings.t("shop_companion_fx"), Rect2(150, 728 if powers.size() < 4 else 754, 640, 34), 20, Color("bcd2f0"))
	# experience towards the next form
	var rule: Dictionary = Inventory.companions().growth.get(str(maxi(stage, 1) + 1), {})
	if not rule.is_empty():
		var have := Inventory.xp(id)
		var need := int(rule.xp)
		V4.pic(_page, "f_bar", Vector2(466, 828), 270.0)
		var fill := V4.pic(_page, "f_bar_fill", Vector2(466, 828), 232.0)
		fill.scale.x = clampf(float(have) / need, 0.0, 1.0)
		fill.pivot_offset.x = fill.size.x                                            # (grows from the right)
		_text(Strings.t("shop_xp").replace("{n}", UI.fa(mini(have, need))).replace("{m}", UI.fa(need)), Rect2(256, 802, 420, 52), 20)
		if int(rule.seeds) > 0:
			_text(Strings.t("shop_seeds").replace("{n}", UI.fa(Inventory.seeds())).replace("{m}", UI.fa(int(rule.seeds))), Rect2(640, 808, 180, 40), 20)
	# «upgrade» (the chosen power) and «awaken / evolve»
	if owned:
		var coins: Array = Inventory.companions().upgrade.coins
		var lv := Inventory.companion_level(id)
		if lv >= coins.size():
			_text(Strings.t("shop_max"), Rect2(520, 900, 250, 60), 28, Color("b8f08a"))
		else:
			_buy("upgrade_power", Vector2(610, 938), 220.0, Strings.t("shop_upgrade"),
				int(coins[lv]), func(): return Inventory.upgrade_companion(id))
			if int(coins[lv]) > Economy.coins():
				_earn("upgrade_power_earn", Vector2(780, 930))
		if rule.is_empty():
			_text(Strings.t("shop_max_form"), Rect2(230, 900, 260, 60), 26, Color("b8f08a"))
		else:
			var block := ""
			if Inventory.xp(id) < int(rule.xp):
				block = Strings.t("shop_need_xp")
			elif Inventory.seeds() < int(rule.seeds):
				block = Strings.t("shop_need_seed")
			_buy("evolve", Vector2(352, 938), 220.0, Strings.t("shop_evolve"), int(rule.coins), func(): return Inventory.grow(id), block)
	else:
		_buy("awaken", Vector2(520, 938), 250.0, Strings.t("shop_awaken"), int(d.awaken_coins), func(): return Inventory.awaken(id))
		if int(d.awaken_coins) > Economy.coins():
			_earn("awaken_earn", Vector2(780, 930))
	V4.button(_page, "b_purple", Vector2(172, 940), 92.0, "i_crown")
	_hot("looks_of_companion", Rect2(126, 894, 92, 92), func(): _say("ui_soon"))
	_text(Strings.t("shop_tab_looks"), Rect2(112, 972, 120, 30), 18)


# ------------------------------------------------------------ tab: helpers (no upgrade data yet: show only)
func _page_helpers() -> void:
	var ids: Array = Inventory.party().helpers.keys().filter(func(h): return Inventory.helper_def(h).world == _world)
	if not ids.has(_helper):
		_helper = String(ids[0])
		_first = 0
	_world_chips()
	_first = clampi(_first, 0, maxi(ids.size() - 3, 0))
	for k in mini(3, ids.size()):
		var id := String(ids[_first + k])
		var h := Inventory.helper_def(id)
		var r := Rect2(1150.0 - 340.0 * k, 232, 320, 330)
		_frame(r, 0.6, id == _helper)
		var c := _creature(id, 1, r.position + Vector2(160, 262), 1.1)
		if not Inventory.helper_open(id):
			c.modulate = DIM
			_lock(r.position + Vector2(262, 68), 48.0)
		_text(Strings.t(String(h.name)), Rect2(r.position.x + 20, r.position.y + 270, 280, 42), 28)
		_dots(r.position + Vector2(92, 40), Inventory.helper_level(id))
		_hot("card_" + id, r, func():
			_helper = id
			_redraw())
	if ids.size() > 3:
		for side in [[-1, Vector2(1530, 398), 0.0], [1, Vector2(382, 398), PI]]:
			var step := int(side[0])
			var at: Vector2 = side[1]
			var a := V4.pic(_page, "g_arrow_right", at, 80.0)
			a.rotation = float(side[2])
			_hot("page_prev" if step < 0 else "page_next", Rect2(at - Vector2(50, 50), Vector2(100, 100)), func():
				_first += step
				_redraw())
	_helper_info()


func _helper_info() -> void:
	var h := Inventory.helper_def(_helper)
	var open := Inventory.helper_open(_helper)
	_frame(Rect2(86, 590, 1500, 440), 0.9)
	_text(Strings.t(String(h.name)), Rect2(1120, 620, 420, 52), 36, Color("ffe9a8"))
	_text(Strings.t("shop_world_old" if h.get("world", "old") == "old" else "shop_world_new"), Rect2(1120, 674, 420, 40), 24)
	for i in (h.roles as Array).size():
		var y := 746.0 + 60.0 * i
		_text(Strings.t("shop_role_main" if i == 0 else "shop_role_second") + " " + Strings.t("role_" + String(h.roles[i])),
			Rect2(1120, y - 24, 420, 48), 27)
	var kinds := ["utility", "active", "special"]
	for i in 3:
		var p: Dictionary = h[kinds[i]]
		var r := Rect2(470, 628 + 96 * i, 600, 84)
		V4.plate(_page, r)
		V4.fit(_page, ["i_hammer", "i_star", "i_crown"][i], Rect2(r.end.x - 86, r.position.y + 14, 56, 56))
		_text(Strings.t(String(p.name)), Rect2(r.position.x + 190, r.position.y + 16, 320, 52), 30)
		_text(Strings.t("shop_power_" + kinds[i]), Rect2(r.position.x + 30, r.position.y + 20, 150, 44), 22, Color("ffd98a"))
	if open:
		_helper_upgrade()
	elif Inventory.helper_card_open(_helper):                 # step 129: story and optional helpers are bought (coins only)
		_lock(Vector2(275, 740), 90.0)
		var id := _helper
		_buy("helper_buy", Vector2(275, 890), 250.0, Strings.t("shop_hire"), int(h.coins), func(): return Inventory.buy_helper(id))
	else:
		_lock(Vector2(275, 750), 90.0)
		var note := _text("", Rect2(140, 820, 270, 90), 26)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.text = Loadout.where(_helper)


## The left column of the helper card: the level (1..3), what the next one gives, its price (V6_01 §1.8).
func _helper_upgrade() -> void:
	var coins: Array = Inventory.party().upgrade.coins
	var lv := Inventory.helper_level(_helper)
	_text(Strings.t("shop_level").replace("{n}", UI.fa(lv)), Rect2(150, 620, 250, 46), 28, Color("ffe9a8"))
	_dots(Vector2(309, 686), lv, coins.size())
	if lv >= coins.size():
		_text(Strings.t("shop_max"), Rect2(100, 780, 350, 60), 30, Color("b8f08a"))
		return
	_text(Strings.t("shop_helper_next"), Rect2(100, 708, 350, 36), 22, Color("ffd98a"))
	var l := _text(Strings.t("shop_helper_fx_%d" % (lv + 1)), Rect2(132, 746, 322, 96), 21)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var id := _helper
	_buy("helper_up", Vector2(318, 908), 220.0, Strings.t("shop_upgrade"), int(coins[lv]), func(): return Inventory.upgrade_helper(id))
	if int(coins[lv]) > Economy.coins():
		_earn("helper_earn", Vector2(146, 898))


# ------------------------------------------------------------ tab: the young grandfather (S2)
## Tools the next unfinished level asks for.
func _needed() -> Array:
	var req: Dictionary = Inventory.shop().required
	for lid in req:
		if Flow.stars(String(lid)) == 0:
			return req[lid].get("tools", [])
	return []


func _page_hero() -> void:
	_frame(Rect2(1270, 232, 320, 350), 0.8, true)
	var g := GrandfatherRig.new()
	g.build("grandfather_v6")
	g.set_base_scale(0.36)
	g.position = Vector2(1430, 540)
	_page.add_child(g)
	_rigs.append(g)
	_text(Strings.t("shop_grandfather"), Rect2(1280, 590, 300, 40), 26, Color("ffe9a8"))
	for i in SELF.size():
		var kind := String(SELF[i])
		var y := 290.0 + 124.0 * i
		var coins: Array = Inventory.shop().self_upgrades[kind].coins
		var lv := Inventory.self_level(kind)
		V4.plate(_page, Rect2(560, y - 46, 690, 92))
		V4.fit(_page, String(SELF_ICONS[kind]), Rect2(1170, y - 30, 60, 60))
		_text(Strings.t("shop_self_" + kind), Rect2(860, y - 28, 290, 56), 29)
		_dots(Vector2(720, y), lv, coins.size())
		if lv >= coins.size():
			_text(Strings.t("shop_max"), Rect2(300, y - 30, 220, 60), 28, Color("b8f08a"))
		else:
			_buy("self_" + kind, Vector2(440, y - 8), 190.0, Strings.t("shop_upgrade"), int(coins[lv]),
				func(): return Inventory.upgrade_self(kind))
	_earn("hero_earn", Vector2(190, 406))
	# the tools row
	var ids := _grandfather_tools(false)
	var need := _needed()
	for i in ids.size():
		var id := String(ids[i])
		var r := Rect2(1374.0 - 213.0 * i, 650, 205, 196)
		var lv := Inventory.tool_level(id)
		_frame(r, 0.45)
		var ic := V4.fit(_page, String(TOOL_ICONS.get(id, "i_hammer")), Rect2(r.position.x + 62, r.position.y + 18, 80, 72))
		if lv == 0:
			ic.modulate = DIM
		_text(Strings.t("item_" + id), Rect2(r.position.x + 6, r.position.y + 90, 193, 34), 20)
		if lv > 0:
			_dots(Vector2(r.position.x + 136, r.position.y + 148), lv)
		else:
			_text(UI.fa(int(Inventory.shop().tools[id].coins)) + " " + Strings.t("shop_unit_coins"), Rect2(r.position.x + 6, r.position.y + 130, 193, 36), 22, Color("ffd98a"))
		if id in need and lv == 0:
			_need_badge(r.position + Vector2(48, 24))
		_hot("row_" + id, r, func():
			_pick(TABS.find("tools")))
	_elder_row()


func _grandfather_tools(with_story: bool) -> Array:
	var out: Array = []
	var tools: Dictionary = Inventory.shop().tools
	for id in tools:
		if String(tools[id].hero) == "grandfather" and (with_story or not bool(tools[id].get("from_story", false))):
			out.append(String(id))
	return out


func _need_badge(at: Vector2) -> void:
	V4.pic(_page, "b_green", at, 78.0)
	_text(Strings.t("shop_required"), Rect2(at.x - 46, at.y - 20, 92, 40), 21, Color("ffffff"))


func _elder_row() -> void:
	var id := "pilo_elder"
	var d: Dictionary = Inventory.companions().companions[id]
	var owned := Inventory.has_companion(id)
	var stage := maxi(Inventory.stage(id), 1)
	V4.plate(_page, Rect2(360, 878, 1180, 150))
	var c := _creature(id, stage, Vector2(1450, 1010), 1.5)
	if not owned:
		c.modulate = DIM
	_text(Strings.t(String(d.names[stage - 1])), Rect2(1040, 908, 340, 48), 30, Color("ffe9a8"))
	_dots(Vector2(1260, 978), Inventory.stage(id))
	if not owned:
		_buy("elder_awaken", Vector2(720, 940), 240.0, Strings.t("shop_awaken"), int(d.awaken_coins), func(): return Inventory.awaken(id))
	else:
		V4.button(_page, "b_pill_m", Vector2(720, 944), 240.0, "", Callable(), Strings.t("shop_upgrade"), 28)
		_hot("elder_open", Rect2(600, 872, 240, 144), func():
			_who = id
			_world = "old"
			_power = ""
			_pick(0))


# ------------------------------------------------------------ tab: tools
func _page_tools() -> void:
	var ids := _grandfather_tools(true)
	var need := _needed()
	for i in ids.size():
		var id := String(ids[i])
		var r := Rect2(1300.0 - 303.0 * (i % 5), 228 + 366 * (i / 5), 290, 358)
		var lv := Inventory.tool_level(id)
		_frame(r, 0.6, id in need and lv == 0)
		var ic := V4.fit(_page, String(TOOL_ICONS.get(id, "i_hammer")), Rect2(r.position.x + 85, r.position.y + 26, 120, 104))
		if lv == 0:
			ic.modulate = DIM
		_text(Strings.t("item_" + id), Rect2(r.position.x + 12, r.position.y + 134, 266, 42), 26)
		_dots(Vector2(r.position.x + 179, r.position.y + 194), lv)
		var at := r.position + Vector2(145, 254)
		if lv == 0:
			_buy("buy_" + id, at, 196.0, Strings.t("shop_buy"), int(Inventory.shop().tools[id].coins), func(): return Inventory.buy_tool(id))
		elif lv < int(Inventory.shop().tool_max_level):
			_buy("up_" + id, at, 196.0, Strings.t("shop_upgrade"), int(Inventory.shop().tool_upgrade_coins[str(lv + 1)]), func(): return Inventory.upgrade_tool(id))
		else:
			_text(Strings.t("shop_max"), Rect2(at.x - 100, at.y - 30, 200, 60), 28, Color("b8f08a"))
		if id in need and lv == 0:
			_need_badge(r.position + Vector2(60, 40))
	_earn("tools_earn", Vector2(150, 990))


# ------------------------------------------------------------ tabs: hearts and arrows · looks · coins and diamonds
func _card(key: String, r: Rect2, icon: String, name: String, price: String, act: Callable) -> void:
	_frame(r, 0.72)
	V4.glow(_page, r.position + Vector2(r.size.x * 0.5, 66), 140.0, 0.3)
	V4.pulse(V4.fit(_page, icon, Rect2(r.position.x + r.size.x * 0.5 - 46, r.position.y + 18, 92, 92)), 0.05, 2.0, 0.001 * r.position.x)
	_text(name, Rect2(r.position.x + 12, r.position.y + 112, r.size.x - 24, 44), 27)
	var bw := minf(196.0, r.size.x * 0.74)
	V4.pic(_page, "b_pill_s", r.position + Vector2(r.size.x * 0.5, r.size.y - 60), bw)
	_text(price, Rect2(r.position.x + 10, r.position.y + r.size.y - 88, r.size.x - 20, 52), 26, Color("fff8e0"))
	_hot(key, r, act)


func _page_supplies() -> void:
	var heart := Strings.t("shop_unit_hearts")
	var pc := int(Economy.cfg.heart_price_coins)
	var pd := int(Economy.cfg.heart_price_diamonds)
	var missing := maxi(int(Economy.cfg.hearts_max) - Economy.hearts(), 0)
	var coin := " " + Strings.t("shop_unit_coins")
	var gem := " " + Strings.t("shop_unit_diamonds")
	var offers := [
		["heart_coin", UI.fa(1) + " " + heart, UI.fa(pc) + coin, _buy_hearts.bind(1, false)],
		["heart_gem", UI.fa(1) + " " + heart, UI.fa(pd) + gem, _buy_hearts.bind(1, true)],
		["fill_coin", Strings.t("shop_fill_hearts"), UI.fa(pc * maxi(missing, 1)) + coin, _buy_hearts.bind(0, false)],
		["fill_gem", Strings.t("shop_fill_hearts"), UI.fa(pd * maxi(missing, 1)) + gem, _buy_hearts.bind(0, true)]]
	for i in offers.size():
		_card(offers[i][0], Rect2(1224.0 - 376.0 * i, 250, 350, 350), "i_heart", offers[i][1], offers[i][2], offers[i][3])
	# row 2: the arrow packs (TASK_37 row 2), then the grandfather's consumables (Q143: wedge and rope; Q156: the lantern's
	# spare oil, put in this tab by the owner) - six cards of one size, right to left
	var packs: Array = Economy.cfg.get("arrow_packs", [])
	var n := 0
	for k in packs.size():
		_card("arrows_%d" % k, _supply_rect(n), "i_bow", UI.fa(int(packs[k][0])) + " " + Strings.t("shop_unit_arrows"),
			UI.fa(int(packs[k][1])) + coin, _buy_arrows.bind(k))
		n += 1
	var sup: Dictionary = Inventory.shop().get("supplies", {})
	for id in SUPPLY_ICONS:
		if sup.has(id):
			var before := _page.get_child_count()
			_card("supply_" + id, _supply_rect(n), SUPPLY_ICONS[id],
				Strings.t("supply_" + id) + " (" + UI.fa(Inventory.supply(id)) + ")", UI.fa(int(sup[id].coins)) + coin, _buy_supply.bind(id))
			if id == "lamp_oil":                 # PLACEHOLDER icon: the blue drop turned amber, so it is not read as dew
				var sh := Shader.new()
				sh.code = OIL_TINT
				var mat := ShaderMaterial.new()
				mat.shader = sh
				for c in _page.get_children().slice(before):
					if c is TextureRect and (c as TextureRect).texture == V4.tex("i_dew"):
						(c as TextureRect).material = mat
			n += 1


func _supply_rect(n: int) -> Rect2:
	return Rect2(1338.0 - 248.4 * n, 640, 236, 350)


func _buy_supply(id: String) -> void:
	if not Inventory.buy_supply(id):
		_say("ho_need_coins")
		return
	_say("shop_bought")
	_redraw()


func _page_looks() -> void:
	for i in 4:
		_card("look_%d" % i, Rect2(1224.0 - 376.0 * i, 420, 350, 350), "i_crown", Strings.t("ui_soon"), Strings.t("ui_soon"), func(): _say("ui_soon"))


func _page_money() -> void:
	for row in 2:
		var what: String = ["coins", "diamonds"][row]
		var unit := Strings.t("shop_unit_coins" if row == 0 else "shop_unit_diamonds")
		var packs: Array = _data[what]
		for i in packs.size():
			_card("%s_%d" % [what, i], Rect2(1326.0 - 249.0 * i, 232 + 290 * row, 238, 278), ["i_coin", "i_gem"][row],
				UI.fa(int(packs[i])) + " " + unit, Strings.t("shop_buy"), _money)
	V4.frame(_page, Rect2(250, 820, 1190, 205), "f_wide", 0.7)
	V4.pulse(V4.pic(_page, "i_chest_open", Vector2(400, 920), 180.0), 0.05, 2.0)
	V4.ribbon(_page, Strings.t("shop_special"), Vector2(830, 924), 470.0, 38)
	V4.button(_page, "b_pill_m", Vector2(1261, 930), 260.0, "", Callable(), Strings.t("shop_buy"), 40, 0.6)
	_hot("special", Rect2(1131, 852, 260, 156), _money)


## n = 0: fill up to the maximum.
func _buy_hearts(n: int, with_diamonds: bool) -> void:
	var missing := int(Economy.cfg.hearts_max) - Economy.hearts()
	if missing <= 0:
		_say("ho_full")
		return
	var count := missing if n == 0 else mini(n, missing)
	var price := int(Economy.cfg.heart_price_diamonds if with_diamonds else Economy.cfg.heart_price_coins) * count
	if (Economy.diamonds() if with_diamonds else Economy.coins()) < price:
		_say("ho_need_diamonds" if with_diamonds else "ho_need_coins")
		return
	for k in count:
		if not (Economy.buy_heart_diamonds() if with_diamonds else Economy.buy_heart_coins()):
			break
	_say("shop_bought")
	_redraw()


func _buy_arrows(k: int) -> void:
	if not Economy.buy_arrows(k):
		_say("ho_need_coins")
		return
	_say("shop_bought_arrows")
	_redraw()


func _money() -> void:
	ParentGate.ask(self, func(): _say("ui_soon"))


func _close() -> void:
	closed.emit()
	queue_free()
