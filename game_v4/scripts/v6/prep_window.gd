class_name PrepWindow
extends CanvasLayer
## S3 (docs/design_sheets/SCREENS_V6_SHOP_PREP.md), before an A part: the level's name and three rows - «what is needed»
## (tool, companion, helper: a tick if owned, a lock and its price if not), «my group», «works for the future» (the W and P of
## this part) - then «start» and «back». A missing TOOL does not close «start» (a warning; the job inside offers it again); a
## missing companion does (Q113: it has to be woken, and nothing inside the level could offer it). Also opened inside a level by
## a job that asks for a tool that is not owned. PLACEHOLDER look (plain panels in the V4 colours, part rigs as portraits).

signal closed(go: bool)

const SIZE := Vector2(980, 692)      ## in 720-high units

var level_id := ""
var in_level := false                ## opened from inside the level: "start" reads "go on"
var start_button: Button
var warning: Label                   ## shown while a needed tool is not owned (null = none)
var buy_buttons := {}                ## id -> Button
var _box: Panel
var _k := 1.0
var _data: Dictionary


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("prep_window")
	get_tree().paused = true
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % level_id))
	var view := get_viewport().get_visible_rect().size
	_k = view.y / 720.0
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.08, 0.82)
	dim.size = view
	add_child(dim)
	_box = Panel.new()
	_box.add_theme_stylebox_override("panel", Cards.panel_style())
	_box.size = SIZE * _k
	_box.position = (view - _box.size) * 0.5
	add_child(_box)
	_build()


func _build() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	buy_buttons.clear()
	warning = null
	_say(Strings.t("prep_title"), Rect2(0, 8, SIZE.x, 46), 36, Color("ffe9a8"))
	_say(Strings.t("lvname_" + level_id), Rect2(0, 52, SIZE.x, 32), 24, Color("bcd2f0"))
	_say(Strings.t("prep_coins") % UI.fa(Economy.coins()), Rect2(24, 20, 260, 32), 22, Color("ffd27a"))
	var missing := Inventory.missing(level_id)
	_needed_row(missing)
	_group_row()
	_future_row()
	var no_tool := missing.any(func(n): return n.kind == "tool")
	var no_companion := missing.any(func(n): return n.kind == "companion")
	if no_tool and not no_companion:
		warning = _say(Strings.t("prep_gate_warning"), Rect2(0, 580, SIZE.x, 30), 22, Color("ffb070"))
	start_button = Cards.button(_box, Strings.t("prep_go_on" if in_level else "prep_start"), Vector2(300, 614) * _k,
			Vector2(380, 62) * _k, Color("b97a1e"))
	start_button.disabled = no_companion and not in_level
	start_button.pressed.connect(_close.bind(true))
	var back := Cards.button(_box, Strings.t("prep_back"), Vector2(40, 614) * _k, Vector2(200, 62) * _k, Color("31476e"))
	back.pressed.connect(_close.bind(false))


# ------------------------------------------------------------ row 1: what is needed
func _needed_row(missing: Array) -> void:
	_heading(Strings.t("prep_needed"), 90)
	var need: Dictionary = Inventory.shop().required.get(level_id, {})
	var slots := [["tool", need.get("tools", [])], ["companion", need.get("companions", [])], ["helper", _helpers()]]
	for i in 3:
		var r := Rect2(SIZE.x - 40 - 290 - i * 305, 122, 290, 150)        # right to left
		_card(r)
		var kind := String(slots[i][0])
		var ids: Array = slots[i][1]
		_say(Strings.t("prep_slot_" + kind), Rect2(r.position.x, r.position.y + 6, r.size.x, 28), 20, Color("bcd2f0"))
		if ids.is_empty():
			_say(Strings.t("prep_slot_none"), Rect2(r.position.x, r.position.y + 62, r.size.x, 30), 20, Color("8fa4c8"))
			continue
		var id := String(ids[0])
		var lack: Dictionary = {}
		for n in missing:
			if n.id == id:
				lack = n
		var name_text := ""
		match kind:
			"tool":
				name_text = Strings.t("item_" + id)
				V4.pic(_box, "i_hammer", Vector2(r.get_center().x, r.position.y + 62) * _k, 46 * _k)
			"companion":
				name_text = _companion_name(id)
				_portrait(id, Vector2(r.get_center().x, r.position.y + 89), 0.55)
			"helper":
				name_text = Strings.t(String(Inventory.helper_def(id).name))
				_portrait(id, Vector2(r.get_center().x, r.position.y + 89), 0.28)
		_say(name_text, Rect2(r.position.x, r.position.y + 90, r.size.x, 28), 21)
		if lack.is_empty():
			_say("✓ " + Strings.t("prep_owned"), Rect2(r.position.x, r.position.y + 116, r.size.x, 28), 21, Color("9fe68a"))
		else:
			V4.pic(_box, "i_lock", Vector2(r.end.x - 34, r.position.y + 128) * _k, 26 * _k)
			var b := Cards.button(_box, Strings.t("prep_buy") % UI.fa(int(lack.coins)),
					Vector2(r.position.x + 40, r.position.y + 114) * _k, Vector2(200, 32) * _k, Color("8a3a2b"))
			b.disabled = Economy.coins() < int(lack.coins)
			b.pressed.connect(_buy_needed.bind(String(lack.kind), id))
			buy_buttons[id] = b


## the old levels name the fox "companion_fox": its own string (no "_short" key)
func _companion_name(id: String) -> String:
	return Strings.t(id + "_name" if id.begins_with("companion_") else "companion_%s_short" % id)


# ------------------------------------------------------------ row 2: my group
func _group_row() -> void:
	_heading(Strings.t("prep_group"), 282)
	var r := Rect2(40, 314, SIZE.x - 80, 148)
	_card(r)
	var party: Dictionary = _data.get("party", {})
	var x := r.end.x - 130.0
	var members: Array = [["hero", String(party.get("hero", _data.get("hero_id", "")))]]
	if String(_data.get("companion_id", "")) != "":
		members.append(["companion", String(_data.companion_id)])
	for other in _data.get("companions", []):                 # TASK_49: the second companion, when he has it
		if String(other) != String(_data.get("companion_id", "")) and Inventory.has_companion(String(other)):
			members.append(["companion", String(other)])
	for h in _helpers():
		members.append(["helper", h])
	# (Q150) four members do not fit at 220 apart beside the «change» button: they share the room right of it
	var step := 220.0
	if members.size() > 3:
		step = (r.end.x - (r.position.x + 184.0)) / members.size()
		x = r.end.x - step * 0.5
	var wide := minf(200.0, step)
	for m in members:
		var kind := String(m[0])
		var id := String(m[1])
		var name_text := ""
		var role := Strings.t("prep_role_hero")
		match kind:
			"hero":
				name_text = Strings.t("prep_hero_" + id)
				_portrait(id, Vector2(x, r.position.y + 90), 0.21)
			"companion":
				name_text = _companion_name(id)
				role = Strings.t("prep_role_companion")
				_portrait(id, Vector2(x, r.position.y + 90), 0.7)
			"helper":
				var d := Inventory.helper_def(id)
				name_text = Strings.t(String(d.name))
				role = Strings.t("role_" + String(d.roles[0]))
				_portrait(id, Vector2(x, r.position.y + 90), 0.36)
		_say(name_text, Rect2(x - wide * 0.5, r.position.y + 92, wide, 26), 20)
		_say(role, Rect2(x - wide * 0.5, r.position.y + 118, wide, 24), 17, Color("ffd27a"))
		x -= step
	# (one fixed group per level so far: there is nothing to change to)
	var change := Cards.button(_box, Strings.t("prep_change"), Vector2(r.position.x + 24, r.position.y + 52) * _k, Vector2(150, 44) * _k, Color("31476e"))
	change.disabled = true


# ------------------------------------------------------------ row 3: the works for the future
func _future_row() -> void:
	_heading(Strings.t("prep_future"), 472)
	var r := Rect2(40, 504, SIZE.x - 80, 72)
	_card(r)
	var x := r.end.x - 430.0
	for id in Pieces.table():
		var p: Dictionary = Pieces.table()[id]
		if String(p.made_in) != level_id:
			continue
		var done := Pieces.has(id)
		_say("⏳ %s · %s — %s" % [String(id).left(1), Strings.t("piece_" + id), Strings.t("prep_done" if done else "prep_not_done")],
				Rect2(x, r.position.y + 20, 420, 32), 20, Color("9fe68a") if done else Color("fff6dc"))
		x -= 440.0


func _helpers() -> Array:
	var out := []
	for p in (_data.get("party", {}) as Dictionary).get("posts", []):
		var h := Inventory.helper_def(String(p.helper))
		if not out.has(p.helper) and not (h.has("met_in") and not Inventory.helper_open(String(p.helper))):     # (Q151: not met yet)
			out.append(p.helper)
	return out


## a standing figure of a member of the group (its own rig), feet at `feet`
func _portrait(id: String, feet: Vector2, scale: float) -> void:
	var rig: Node2D
	if id == "pilo" or id == "pilo_elder" or id == "companion_fox":
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
		var f := FoxRig.new()
		f.build(d.stages[0].rig)
		if id == "pilo_elder":
			f.modulate = Companion.ELDER_TINT
		f.scale = Vector2.ONE * 0.12 * scale * _k
		rig = f
	elif id.begins_with("verdlin"):
		var v := BlankRig.make("verdlin_elder")
		v.scale = Vector2.ONE * 1.3 * scale * _k
		rig = v
	elif id == "grandfather":
		var g := PartRig.new()
		g.build("grandfather")
		g.scale = Vector2.ONE * 0.5 * scale * _k
		rig = g
	else:
		var b := BlankRig.make(id)
		b.scale = Vector2.ONE * scale * _k
		rig = b
	rig.position = feet * _k
	_box.add_child(rig)


func _heading(value: String, y: float) -> void:
	_say(value, Rect2(40, y, SIZE.x - 80, 30), 23, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT)


func _card(r: Rect2) -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.19, 0.34, 0.9)
	sb.border_color = Color(0.91, 0.72, 0.29, 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position * _k
	p.size = r.size * _k
	_box.add_child(p)


func _say(value: String, r: Rect2, size: int, color := Color("fff6dc"), align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Cards.line(_box, value, r.position.y * _k, int(size * _k), color)
	l.position.x = r.position.x * _k
	l.size = r.size * _k
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func _buy_needed(kind: String, id: String) -> void:
	var ok := Inventory.buy_tool(id) if kind == "tool" else Inventory.awaken(id)
	if ok:
		Snd.play("heart", -4.0, 1.2)
		_build()


func _close(go: bool) -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	closed.emit(go)
	queue_free()
