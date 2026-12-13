class_name PrepWindow
extends CanvasLayer
## S3 (docs/design_sheets/SCREENS_V6_SHOP_PREP.md), before an A part: what this level needs from the shop (Inventory.missing),
## suggested upgrades, the coins, and "start" (closed until the needed things are owned). Also opened inside a level by a job
## that asks for a tool that is not owned. PLACEHOLDER look (plain panels in the V4 colours), coins only.

signal closed(go: bool)

var level_id := ""
var in_level := false                ## opened from inside the level: "start" reads "go on"
var start_button: Button
var buy_buttons := {}                ## id -> Button
var _box: Panel
var _k := 1.0


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("prep_window")
	get_tree().paused = true
	var view := get_viewport().get_visible_rect().size
	_k = view.y / 720.0
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.08, 0.82)
	dim.size = view
	add_child(dim)
	_box = Panel.new()
	_box.add_theme_stylebox_override("panel", Cards.panel_style())
	_box.size = Vector2(880, 640) * _k
	_box.position = (view - _box.size) * 0.5
	add_child(_box)
	_build()


func _build() -> void:
	for c in _box.get_children():
		c.queue_free()
	buy_buttons.clear()
	Cards.line(_box, Strings.t("prep_title"), 18 * _k, int(38 * _k), Color("ffe9a8"))
	Cards.line(_box, Strings.t("prep_coins") % UI.fa(Economy.coins()), 78 * _k, int(26 * _k), Color("ffd27a"))
	var y := 130.0
	var need := Inventory.missing(level_id)
	Cards.line(_box, Strings.t("prep_needed") if not need.is_empty() else Strings.t("prep_ready"), y * _k, int(26 * _k), Color("bcd2f0"))
	y += 48.0
	for n in need:
		_row(String(n.id), Strings.t("item_" + String(n.id)), int(n.coins), y, _buy_needed.bind(String(n.kind), String(n.id)))
		y += 74.0
	Cards.line(_box, Strings.t("prep_suggested"), y * _k, int(26 * _k), Color("bcd2f0"))
	y += 48.0
	if Inventory.self_level("extra_heart") == 0:
		_row("extra_heart", Strings.t("item_extra_heart"), int(Inventory.shop().self_upgrades.extra_heart.coins[0]), y, _buy_heart)
		y += 74.0
	if Inventory.tool_level("hammer") < 2:
		_row("hammer", Strings.t("item_hammer_up"), int(Inventory.shop().tool_upgrade_coins["2"]), y, _buy_hammer)
		y += 74.0
	start_button = Cards.button(_box, Strings.t("prep_go_on" if in_level else "prep_start"), Vector2(250, 556) * _k, Vector2(380, 66) * _k, Color("2f7d4f"))
	start_button.disabled = not need.is_empty() and not in_level
	start_button.pressed.connect(_close.bind(true))
	var back := Cards.button(_box, Strings.t("prep_back"), Vector2(30, 556) * _k, Vector2(190, 66) * _k, Color("31476e"))
	back.pressed.connect(_close.bind(false))


func _row(id: String, name_text: String, coins: int, y: float, buy: Callable) -> void:
	var l := Cards.line(_box, name_text, (y + 10.0) * _k, int(28 * _k))
	l.size.x = 480 * _k
	l.position.x = 340 * _k
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var b := Cards.button(_box, "%s %s" % [UI.fa(coins), Strings.t("prep_coin_word")], Vector2(90, y) * _k, Vector2(220, 62) * _k, Color("8a5a2b"))
	b.disabled = Economy.coins() < coins
	b.pressed.connect(buy)
	buy_buttons[id] = b


func _buy_needed(kind: String, id: String) -> void:
	var ok := Inventory.buy_tool(id) if kind == "tool" else Inventory.awaken(id)
	if ok:
		Snd.play("heart", -4.0, 1.2)
		_build()


func _buy_heart() -> void:
	if Inventory.upgrade_self("extra_heart"):
		_build()


func _buy_hammer() -> void:
	if Inventory.upgrade_tool("hammer"):
		_build()


func _close(go: bool) -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	closed.emit(go)
	queue_free()
