extends CanvasLayer
## Q168: the owner's test menu: jump to any of the 16 parts of chapter 1, test coins and hearts, the old world's deeds on/off.
## Q170: a jump also gives every story reward of the parts before it; «open everything» gives all of chapter 1.
## Debug builds only (Dev.owner_menu); the release presets leave this whole folder out of the package.

const DIR := "res://scripts/dev_menu/"
const GameUI := preload("res://scripts/ui/ui.gd")
## the deed each old part (levels 1..8) leaves behind
const DEEDS := ["nest_built", "bridge_wedges", "new_channel", "root_song", "root_fence", "mushroom_water", "memory_bell", "song_stone"]
const COINS := 5000
const HEARTS := 5

var _t: Dictionary
var _wallet: Label
var _said: Label
var _deed_buttons: Array[Button] = []


## the small button on the main menu
static func attach(menu: Node, stage: Control) -> void:
	var b := Button.new()
	b.name = "OwnerMenuButton"
	b.text = JSON.parse_string(FileAccess.get_file_as_string(DIR + "strings.json")).open
	b.position = Vector2(24, 150)
	b.size = Vector2(250, 66)
	b.add_theme_font_size_override("font_size", 30)
	var script: GDScript = load(DIR + "owner_menu.gd")
	b.pressed.connect(func(): menu.add_child(script.new()))
	stage.add_child(b)


func _ready() -> void:
	layer = 60
	_t = JSON.parse_string(FileAccess.get_file_as_string(DIR + "strings.json"))
	var back := ColorRect.new()
	back.color = Color(0.05, 0.07, 0.12, 0.97)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)
	col.add_child(_label(_t.title, 30))
	var parts := _grid(col, 4)
	for n in 8:
		for p in ["a", "b"]:                       # (the grid runs right to left: the old part is read first)
			var id := "ch01_l%d_%s" % [n + 1, p]
			_button(parts, _t["part_old" if p == "a" else "part_new"] % GameUI.fa(n + 1), func(): _jump(id)).name = id
	_wallet = _label("", 26)
	col.add_child(_wallet)
	_said = _label("", 26)
	_said.add_theme_color_override("font_color", Color("9fe68a"))
	col.add_child(_said)
	var gifts := _grid(col, 2)
	_button(gifts, _t.unlock_all, _unlock_all).name = "UnlockAll"
	_button(gifts, _t.money, _give).name = "Money"
	var tech := _button(gifts, "", func(): pass)                # step 132 (Q180): the technical signs, off for players
	tech.name = "Technical"
	var show := func(): tech.text = _t.tech_on if V6Hud.technical else _t.tech_off
	tech.pressed.connect(func():
		V6Hud.technical = not V6Hud.technical
		show.call())
	show.call()
	col.add_child(_label(_t.deeds, 26))
	var deeds := _grid(col, 4)
	for n in DEEDS.size():
		var key: String = DEEDS[n]
		var b := _button(deeds, "", func(): _set_deed(key, not Deeds.has(key)))
		b.name = key
		_deed_buttons.append(b)
	var all := _grid(col, 2)
	_button(all, _t.all_on, func():
		for k in DEEDS:
			_set_deed(k, true))
	_button(all, _t.all_off, func():
		for k in DEEDS:
			_set_deed(k, false))
	_button(col, _t.close, queue_free).name = "Close"
	_refresh()


## straight into a part, as a player who got there: every earlier part is finished and everything its story gave is in the bag
func _jump(id: String) -> void:
	_finish_before(id)
	# what the part itself asks for is still bought in its own window (part of the test), but never out of reach
	var need := 0
	for m in Inventory.missing(id):
		need += int(m.coins)
	if Economy.coins() < need:
		Economy.add_coins(need - Economy.coins())
	Flow.play(get_tree(), id)


## finish the parts before `id` ("" = all 16) with their pieces and rewards. The story helpers and the free evolutions follow the
## finished parts by themselves (Inventory.helper_open / stage).
func _finish_before(id: String) -> void:
	for pair in Flow.LEVELS:
		for part in pair:
			if part == id:
				return
			if Flow.stars(part) == 0:
				Flow.complete(part, 1, 0)
			_rewards(part)


## what a player holds after `part`: its pieces, the tools and companions it asked for, the one that hatched in it, its gift
func _rewards(part: String) -> void:
	for p in Pieces.table():
		if String(Pieces.table()[p].made_in) == part:
			Pieces.grant(p)
	var inv := Inventory._st()
	var need: Dictionary = Inventory.shop().required.get(part, {})
	for t in need.get("tools", []):
		if Inventory.tool_level(t) == 0:
			inv.tools[t] = 1
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % part))
	for c in need.get("companions", []) + ([data.hatch] if data.has("hatch") else []):
		if not Inventory.has_companion(c):
			inv.companions[c] = 1
	if data.has("gift"):
		Inventory.gift_stage(String(data.gift.companion), int(data.gift.stage))
	if part == "ch01_l8_b":                       # the chapter's end (level.gd finish)
		Economy.state["map_keys"] = maxi(2, int(Economy.state.get("map_keys", 0)))
		Inventory.grant_bow(2)
	Economy._save()


## all of chapter 1: the 16 parts with their rewards, and what the shop sells (the optional helpers, the little aux companions)
func _unlock_all() -> void:
	_finish_before("")
	var inv := Inventory._st()
	for k in ["own_helpers", "aux"]:
		if not inv.has(k):
			inv[k] = {}
	for h in Inventory.party().helpers:
		if bool(Inventory.helper_def(h).get("optional", false)):
			inv.own_helpers[h] = true
	for a in Inventory.aux_ids():
		inv.aux[a] = true
	Economy._save()
	_said.text = _t.unlocked
	_refresh()


func _give() -> void:
	Economy.add_coins(COINS)
	Economy.add_heart(HEARTS)
	_refresh()


func _set_deed(key: String, on: bool) -> void:
	Deeds.set_value(key, on)
	_refresh()


func _refresh() -> void:
	_wallet.text = _t.wallet % [GameUI.fa(Economy.coins()), GameUI.fa(Economy.hearts())]
	for n in DEEDS.size():
		_deed_buttons[n].text = _t["on" if Deeds.has(DEEDS[n]) else "off"] % GameUI.fa(n + 1)


func _label(value: String, size: int) -> Label:
	var l := Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	return l


func _grid(parent: Control, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.layout_direction = Control.LAYOUT_DIRECTION_RTL
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	parent.add_child(g)
	return g


func _button(parent: Control, value: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(0, 62)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b
