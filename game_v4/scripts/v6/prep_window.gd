class_name PrepWindow
extends CanvasLayer
## S3 (docs/design_sheets/SCREENS_V6_SHOP_PREP.md), before an A part: the level's name and three rows - «what is needed»
## (tools, companions, helpers: a lock and the price, then «pick», then a tick), «my group», «works for the future» (the W and P of
## this part) - then «start» and «back». Step 129 (Q174 row 2): «you need X to solve this part»: X is bought here if it is not owned,
## then picked to come along; «start» is closed until everything needed is owned and picked. Also opened inside a level by a job that
## asks for a tool that is not owned (there it can always be closed with «go on»).
## Q171: before B parts too (row 3: what the past left). «change» in «my group» opens the choice, in this same window: the helper who
## fights (parts with an arena gate, H8: from L5; elsewhere the story's helpers are fixed) and the aux companion of the one slot
## (H10). Whoever is sold can be bought here, coins only. The level reads the choice when the window closes (level.gd _v6_group).
## PLACEHOLDER look (plain panels in the V4 colours, part rigs as portraits).

signal closed(go: bool)

const SIZE := Vector2(980, 692)      ## in 720-high units

var level_id := ""
var in_level := false                ## opened from inside the level: "start" reads "go on"
var start_button: Button
var warning: Label                   ## shown while a needed tool is not owned (null = none)
var buy_buttons := {}                ## id -> Button
var pick_buttons := {}               ## id -> Button (owned: a tap brings it along or leaves it)
var need_line: Label
var _box: Panel
var _k := 1.0
var _data: Dictionary
var picking := false                 ## the choice of the group is open
var cards := {}                      ## id -> Button of the choice ("" = no aux companion)
var change_button: Button
var more := false                    ## step 132 (Q180): the rest of it (group, works of the future or the past) is behind «more»
var big_button: Button               ## the one big button of the simple page: «buy», «choose», then it is `start_button`
var more_button: Button
var _info := ""                      ## the line under the choice


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("prep_window")
	get_tree().paused = true
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % level_id))
	_frame()
	get_viewport().size_changed.connect(_frame)


## the dim ground and the frame, in the size of the window as it is now
func _frame() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var view := get_viewport().get_visible_rect().size
	_k = UI.fit(view)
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
	pick_buttons.clear()
	cards.clear()
	warning = null
	if picking:
		_build_choice()
		return
	if not more:
		_build_simple()
		return
	_say(Strings.t("prep_title"), Rect2(0, 8, SIZE.x, 46), 36, Color("ffe9a8"))
	_say(Strings.t("lvname_" + level_id), Rect2(0, 52, SIZE.x, 32), 24, Color("bcd2f0"))
	_say(Strings.t("prep_coins") % UI.fa(Economy.coins()), Rect2(24, 20, 260, 32), 22, Color("ffd27a"))
	_needed_row()
	_group_row()
	_future_row()
	if not ready_to_go() and not in_level:
		warning = _say(Strings.t("prep_all_first"), Rect2(0, 580, SIZE.x, 30), 21, Color("ffb070"))
	start_button = Cards.button(_box, Strings.t("prep_go_on" if in_level else "prep_start"), Vector2(300, 614) * _k,
			Vector2(380, 62) * _k, Color("b97a1e"))
	start_button.disabled = not ready_to_go() and not in_level
	start_button.pressed.connect(_close.bind(true))
	var back := Cards.button(_box, Strings.t("prep_back"), Vector2(40, 614) * _k, Vector2(200, 62) * _k, Color("31476e"))
	back.pressed.connect(func():                             # (back to the simple page)
		more = false
		_build())


## step 132 (Q180 row 3 ح): one row «you need» with pictures and ONE big button: buy, then choose, then start. A tap on a picture does the
## same for that one. All the rest is behind «more».
func _build_simple() -> void:
	_say(Strings.t("lvname_" + level_id), Rect2(0, 22, SIZE.x, 40), 28, Color("bcd2f0"))
	V4.pic(_box, "i_coin", Vector2(60, 44) * _k, 40 * _k)
	_say(UI.fa(Economy.coins()), Rect2(86, 26, 150, 36), 26, Color("ffd27a"), HORIZONTAL_ALIGNMENT_LEFT)
	need_line = _say(Strings.t("prep_you_need"), Rect2(0, 78, SIZE.x, 56), 42, Color("ffe9a8"))
	var all := needs()
	var with := Inventory.picked(level_id)
	var gap := 18.0
	var w := minf(270.0, (SIZE.x - 80.0 - gap * (all.size() - 1)) / maxf(all.size(), 1.0))
	var x0 := (SIZE.x + all.size() * w + (all.size() - 1) * gap) * 0.5
	var next := {}                                            # the first thing that is not done yet
	for i in all.size():
		var n: Dictionary = all[i]
		var id := String(n.id)
		var kind := String(n.kind)
		var on: bool = bool(n.owned) and with.has(id)
		if not on and next.is_empty():
			next = n
		var r := Rect2(x0 - w - i * (w + gap), 156, w, 270)
		_card(r, on)
		var c := r.get_center().x
		if kind == "tool":
			V4.pic(_box, "i_hammer", Vector2(c, r.position.y + 104) * _k, 120 * _k)
		else:
			var rig := _portrait(id, Vector2(c, r.position.y + 176), minf(w / 270.0 + 0.2, 1.0) * (1.25 if kind == "companion" else 0.84))
			if not bool(n.owned):
				rig.modulate = rig.modulate * Color(0.42, 0.46, 0.6)
		_say(_name(kind, id), Rect2(r.position.x + 6, r.position.y + 180, w - 12, 34), 25 if w > 200.0 else 19)
		if on:
			_say("✓", Rect2(r.position.x, r.position.y + 214, w, 42), 34, Color("9fe68a"))
		elif not bool(n.owned):
			V4.pic(_box, "i_lock", Vector2(r.end.x - 34, r.position.y + 38) * _k, 36 * _k)
			V4.pic(_box, "i_coin", Vector2(c + 34, r.position.y + 236) * _k, 30 * _k)
			_say(UI.fa(int(n.coins)), Rect2(c - 74, r.position.y + 218, 88, 36), 25, Color("ffd27a"), HORIZONTAL_ALIGNMENT_RIGHT)
		var b := Button.new()                                 # the picture itself is a button too
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = r.position * _k
		b.size = r.size * _k
		_box.add_child(b)
		if not bool(n.owned):
			b.disabled = Economy.coins() < int(n.coins)
			b.pressed.connect(_buy_needed.bind(kind, id))
			buy_buttons[id] = b
		else:
			b.pressed.connect(_pick.bind(id, not on))
			pick_buttons[id] = b
	var at := Vector2(270, 484) * _k
	var size := Vector2(440, 100) * _k
	start_button = Cards.button(_box, Strings.t("prep_go_on" if in_level else "prep_start"), at, size, Color("2f7d4f"))
	start_button.pressed.connect(_close.bind(true))
	start_button.add_theme_font_size_override("font_size", int(42 * _k))
	start_button.disabled = not next.is_empty() and not in_level
	big_button = start_button
	if not next.is_empty():
		var id := String(next.id)
		start_button.visible = false
		if bool(next.owned):
			big_button = Cards.button(_box, Strings.t("prep_big_pick"), at, size, Color("b97a1e"))
			big_button.pressed.connect(_pick.bind(id, true))
		else:
			big_button = Cards.button(_box, Strings.t("prep_big_buy"), at, size, Color("2d6a8f"))
			big_button.pressed.connect(_buy_needed.bind(String(next.kind), id))
			if Economy.coins() < int(next.coins):
				big_button.disabled = true
				warning = _say(Strings.t("prep_short") % UI.fa(int(next.coins) - Economy.coins()), Rect2(0, 440, SIZE.x, 34), 24, Color("ffb070"))
		big_button.add_theme_font_size_override("font_size", int(42 * _k))
	var back := Cards.button(_box, Strings.t("prep_go_on" if in_level else "prep_back"), Vector2(40, 612) * _k, Vector2(190, 56) * _k, Color("31476e"))
	back.pressed.connect(_close.bind(in_level))
	back.visible = not (in_level and next.is_empty())
	more_button = Cards.button(_box, Strings.t("prep_more"), Vector2(SIZE.x - 230, 612) * _k, Vector2(190, 56) * _k, Color("31476e"))
	more_button.pressed.connect(func():
		more = true
		_build())


func _pick(id: String, on: bool) -> void:
	Inventory.pick(level_id, id, on)
	Snd.play("switch_role", -6.0)
	_build()


# ------------------------------------------------------------ row 1: what is needed
func needs() -> Array:
	return Inventory.needs(level_id, fighter())


func ready_to_go() -> bool:
	var with := Inventory.picked(level_id)
	return needs().all(func(n): return bool(n.owned) and with.has(String(n.id)))


func _name(kind: String, id: String) -> String:
	match kind:
		"tool":
			return Strings.t("item_" + id)
		"companion":
			return _companion_name(id)
	return Strings.t(String(Inventory.helper_def(id).name))


func _needed_row() -> void:
	var all := needs()
	var names := all.map(func(n): return _name(String(n.kind), String(n.id)))
	var words := ""
	for i in names.size():
		words += (("" if i == 0 else (Strings.t("prep_and") if i == names.size() - 1 else "، ")) + String(names[i]))
	need_line = _say(Strings.t("prep_need_line") % words, Rect2(40, 86, SIZE.x - 80, 32), 22 if all.size() < 5 else 19, Color("ffe9a8"))
	var gap := 14.0
	var w := minf(290.0, (SIZE.x - 80.0 - gap * (all.size() - 1)) / maxf(all.size(), 1.0))
	var x0 := (SIZE.x + all.size() * w + (all.size() - 1) * gap) * 0.5
	var with := Inventory.picked(level_id)
	for i in all.size():
		var n: Dictionary = all[i]
		var id := String(n.id)
		var kind := String(n.kind)
		var r := Rect2(x0 - w - i * (w + gap), 122, w, 150)              # right to left, in the middle
		var on: bool = bool(n.owned) and with.has(id)
		_card(r, on)
		if kind == "tool":
			V4.pic(_box, "i_hammer", Vector2(r.get_center().x, r.position.y + 48) * _k, 56 * _k)
		else:
			var rig := _portrait(id, Vector2(r.get_center().x, r.position.y + 84), 0.62 if kind == "companion" else 0.42)
			if not bool(n.owned):
				rig.modulate = rig.modulate * Color(0.42, 0.46, 0.6)
		_say(_name(kind, id), Rect2(r.position.x, r.position.y + 84, r.size.x, 28), 20 if w > 200.0 else 17)
		var at := Rect2(r.position.x + 10, r.position.y + 113, r.size.x - 20, 32)
		if not bool(n.owned):
			V4.pic(_box, "i_lock", Vector2(r.end.x - 26, r.position.y + 28) * _k, 26 * _k)
			var b := Cards.button(_box, Strings.t("prep_buy") % UI.fa(int(n.coins)), at.position * _k, at.size * _k, Color("2d6a8f"))
			b.disabled = Economy.coins() < int(n.coins)
			b.add_theme_font_size_override("font_size", int((18 if w > 200.0 else 15) * _k))
			b.pressed.connect(_buy_needed.bind(kind, id))
			buy_buttons[id] = b
		else:
			var b := Cards.button(_box, ("✓ " + Strings.t("prep_picked")) if on else Strings.t("prep_pick_it"), at.position * _k, at.size * _k,
					Color("2f7d4f") if on else Color("b97a1e"))
			b.add_theme_font_size_override("font_size", int((18 if w > 200.0 else 15) * _k))
			b.pressed.connect(func():
				Inventory.pick(level_id, id, not on)
				Snd.play("switch_role", -6.0)
				_build())
			pick_buttons[id] = b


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
	var with := Inventory.picked(level_id)
	for n in needs():
		if String(n.kind) != "tool" and bool(n.owned) and with.has(String(n.id)):      # (step 129: who was picked comes along)
			members.append([n.kind, n.id])
	if Inventory.aux() != "":
		members.append(["aux", Inventory.aux()])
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
				role = Strings.t("prep_role_fight" if id == fighter() else "role_" + String(d.roles[0]))
				_portrait(id, Vector2(x, r.position.y + 90), 0.36)
			"aux":
				name_text = Strings.t(String(Inventory.aux_def(id).name))
				role = Strings.t("prep_role_aux")
				_portrait(id, Vector2(x, r.position.y + 88), 0.62)
		_say(name_text, Rect2(x - wide * 0.5, r.position.y + 88, wide, 26), 20 if members.size() < 6 else 17)
		_say(role, Rect2(x - wide * 0.5, r.position.y + 111, wide, 24), 17 if members.size() < 6 else 15, Color("ffd27a"))
		x -= step
	change_button = Cards.button(_box, Strings.t("prep_change"), Vector2(r.position.x + 24, r.position.y + 52) * _k, Vector2(150, 44) * _k, Color("2f7d4f"))
	change_button.disabled = in_level                  # (the group is chosen before the part, not in the middle of it)
	change_button.pressed.connect(_open_choice)


# ------------------------------------------------------------ the choice (Q171)
func _open_choice() -> void:
	picking = true
	more = true
	_info = ""
	_build()


func _world() -> String:
	return "old" if String(_data.get("hero_id", "")) == "grandfather" else "new"


## the arena gate of this part ({} = its arena has no choice of helper, or it has no arena)
func gate() -> Dictionary:
	for p in _data.get("props", []):
		if String(p.get("type", "")) == "v6_arena_gate":
			return p
	return {}


func _may_fight(id: String) -> bool:
	return Inventory.helper_open(id) and (gate().get("helpers", []).has(id) or bool(Inventory.helper_def(id).get("optional", false)))


## the helper who goes into this part's arena ("" = no choice here)
func fighter() -> String:
	if gate().is_empty():
		return ""
	var id := Inventory.fight_helper(_world())
	if id != "" and _may_fight(id):
		return id
	for h in gate().helpers:                                 # (the first one owned)
		if Inventory.owns_helper(String(h)):
			return String(h)
	return String(gate().helpers[0])


func _build_choice() -> void:
	_say(Strings.t("prep_group"), Rect2(0, 8, SIZE.x, 46), 36, Color("ffe9a8"))
	_say(Strings.t("prep_coins") % UI.fa(Economy.coins()), Rect2(24, 20, 260, 32), 22, Color("ffd27a"))
	var fight := not gate().is_empty()
	_heading(Strings.t("prep_pick_helper" if fight else "prep_fixed_helper"), 58)
	var ids: Array = gate().get("helpers", []) if fight else _helpers()
	ids = ids.duplicate()
	for h in Inventory.party().helpers:
		if bool(Inventory.helper_def(h).get("optional", false)) and String(Inventory.helper_def(h).world) == _world() and not ids.has(h):
			ids.append(h)
	for i in ids.size():
		var id := String(ids[i])
		var optional := bool(Inventory.helper_def(id).get("optional", false))
		var state := "with" if not fight else ("chosen" if id == fighter() else "free")
		if not Inventory.helper_open(id):
			state = "sold" if Inventory.helper_card_open(id) else "locked"
		_choice(id, Rect2(SIZE.x - 40 - 172 - i * 182.0, 92, 172, 142), state, int(Inventory.helper_def(id).get("coins", 0)),
				Strings.t(String(Inventory.helper_def(id).name)), _after(String(Inventory.helper_def(id).card_after)) if optional else Loadout.where(id), 0.34)
	_heading(Strings.t("prep_pick_aux"), 240)
	var aux: Array = [""] + Inventory.aux_ids()
	for i in aux.size():
		var id := String(aux[i])
		var state := "chosen" if Inventory.aux() == id else "free"
		if id != "" and not Inventory.has_aux(id):
			state = "sold" if Inventory.aux_card_open(id) else "locked"
		var d := Inventory.aux_def(id)
		_choice(id, Rect2(SIZE.x - 40 - 172 - (i % 5) * 182.0, 274 + (i / 5) * 150, 172, 142), state, int(d.get("coins", 0)),
				Strings.t("prep_no_aux") if id == "" else Strings.t(String(d.name)), "" if id == "" else _after(String(d.get("open_after", ""))), 0.6)
	var line := _say(_info, Rect2(30, 572, SIZE.x - 60, 46), 20, Color("bcd2f0"))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", int(20 * _k))
	var done := Cards.button(_box, Strings.t("prep_choice_done"), Vector2(300, 622) * _k, Vector2(380, 58) * _k, Color("b97a1e"))
	done.pressed.connect(func():
		picking = false
		_build())
	cards["done"] = done


func _after(part: String) -> String:
	return Strings.t("prep_after_old" if part.ends_with("_a") else "prep_after_new").replace("{n}", UI.fa(int(part.substr(6, 1))))


## one card. state: chosen / free (tap = pick) / with (goes along, nothing to pick) / sold (its price) / locked (where it opens)
func _choice(id: String, r: Rect2, state: String, coins: int, title: String, where: String, k: float) -> void:
	var b := Cards.button(_box, "", r.position * _k, r.size * _k, Color("2c4f7c") if state == "chosen" else Color(0.1, 0.19, 0.34, 0.95))
	var sb := KitArt.style("f_square", 120.0, 0.24, 0.24, Color(1.15, 1.12, 1.0) if state == "chosen" else Color(0.62, 0.66, 0.74))
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(_tap.bind(id, state, coins))
	cards[id] = b
	if id != "":
		var rig := _portrait(id, Vector2(r.get_center().x, r.position.y + 74), k)
		if state == "locked":
			rig.modulate = Color(0.32, 0.35, 0.46)
			V4.pic(_box, "i_lock", Vector2(r.end.x - 24, r.position.y + 24) * _k, 24 * _k)
	_say(title, Rect2(r.position.x, r.position.y + (76 if id != "" else 48), r.size.x, 26), 19)
	var foot := Rect2(r.position.x + 12, r.position.y + 102, r.size.x - 24, 26)
	match state:
		"chosen":
			_say("✓ " + Strings.t("prep_chosen"), foot, 18, Color("9fe68a"))
		"free":
			_say(Strings.t("prep_choose"), foot, 18, Color("ffd27a"))
		"with":
			_say(Strings.t("prep_goes_along"), foot, 18, Color("9fe68a"))
		"sold":
			_say(Strings.t("prep_buy") % UI.fa(coins), foot, 18, Color("ffd27a") if Economy.coins() >= coins else Color("ff9d80"))
		"locked":
			_say(where, foot, 15, Color("bcd2f0"))


func _tap(id: String, state: String, coins: int) -> void:
	var helper: bool = Inventory.party().helpers.has(id)
	if id != "":
		_info = _line_of(id, helper)
	if state == "sold":
		if Economy.coins() < coins:
			_info = Strings.t("shop_short").replace("{n}", UI.fa(coins - Economy.coins()))
			Snd.play("deny", -8.0)
		elif Inventory.buy_helper(id) if helper else Inventory.buy_aux(id):
			Snd.play("heart", -4.0, 1.2)
			state = "free"
	if state == "free":
		if not helper:
			Inventory.equip_aux(id)
		elif not gate().is_empty():
			Inventory.set_fight_helper(_world(), id)
		Snd.play("switch_role", -6.0)
	_build()


## what he does, in one line: a helper's work and act, an aux companion's power and perk
func _line_of(id: String, helper: bool) -> String:
	if helper:
		var h := Inventory.helper_def(id)
		return Strings.t("ld_helper_line").replace("{name}", Strings.t(String(h.name))).replace("{way}", Strings.t(String(h.utility.name))) \
				.replace("{arena}", Strings.t(String(h.active.name)))
	var d := Inventory.aux_def(id)
	return Strings.t("prep_aux_line").replace("{name}", Strings.t(String(d.name))).replace("{power}", Strings.t(String(d.power.name))) \
			.replace("{perk}", Strings.t(String(d.perk.name)))


# ------------------------------------------------------------ row 3: the works for the future
func _future_row() -> void:
	if level_id.ends_with("_b"):
		_past_row()
		return
	_heading(Strings.t("prep_future"), 472)
	var r := Rect2(40, 504, SIZE.x - 80, 72)
	_card(r)
	var x := r.end.x - 430.0
	for id in Pieces.table():
		var p: Dictionary = Pieces.table()[id]
		if String(p.made_in) != level_id:
			continue
		var done := Pieces.has(id)
		_say("%s %s — %s" % ["✓" if done else "•", Strings.t("piece_" + id), Strings.t("prep_done" if done else "prep_not_done")],
				Rect2(x, r.position.y + 20, 420, 32), 20, Color("9fe68a") if done else Color("fff6dc"))
		x -= 440.0


## S3, before a B part: the works of the past this part stands on; when one is missing, the way back to it
func _past_row() -> void:
	_heading(Strings.t("prep_from_past"), 472)
	var r := Rect2(40, 504, SIZE.x - 80, 72)
	_card(r)
	var need: Array = []
	for id in Pieces.table():
		var p: Dictionary = Pieces.table()[id]
		if (p.needed_in as Array).has(level_id) and String(p.made_in).ends_with("_a"):
			need.append(id)
	var lack := false
	for i in need.size():
		var done := Pieces.has(need[i])
		lack = lack or not done
		_say("%s %s — %s" % ["✓" if done else "•", Strings.t("piece_" + String(need[i])), Strings.t("prep_done" if done else "prep_not_done")],
				Rect2(r.end.x - 430.0 - i * 440.0, r.position.y + 20, 420, 32), 20, Color("9fe68a") if done else Color("fff6dc"))
	if lack and not in_level and get_parent() != null and get_parent().get("hero") != null:
		var b := Cards.button(_box, Strings.t("prep_to_past"), Vector2(r.position.x + 24, r.position.y + 14) * _k, Vector2(230, 44) * _k, Color("2f7d4f"))
		b.pressed.connect(_to_past.bind(need))


func _to_past(need: Array) -> void:
	var w := TraceWindow.new()
	w.level = get_parent()
	w.need = need
	w.return_x = (get_parent().get("hero") as Node2D).global_position.x
	get_parent().add_child(w)
	w.layer = layer + 1
	w.tree_exited.connect(func():
		if is_inside_tree() and not is_queued_for_deletion():      # (he stayed: this window is still open)
			get_tree().paused = true)


func _helpers() -> Array:
	var out := Inventory.helpers_of(level_id).duplicate()
	if fighter() != "" and not out.has(fighter()):
		out.append(fighter())
	return out


## a standing figure of a member of the group (its own rig), feet at `feet`
func _portrait(id: String, feet: Vector2, scale: float) -> Node2D:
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
		var g := GrandfatherRig.new()
		g.build("grandfather_v6")                            # (step 129: red cape and scarf: never taken for Arsam)
		g.set_base_scale(0.5 * scale * _k)
		g.scale = Vector2.ONE * 0.5 * scale * _k
		g.on_floor = true
		rig = g
	elif id == "arsam":
		var h := ArsamRig.new()
		h.set_base_scale(0.5 * scale * _k)
		h.on_floor = true
		_box.add_child(h)
		for w in ["wing_c", "wing_l", "wing_r"]:
			if h.bones.has(w):
				(h.bones[w] as Node2D).visible = false
		h.position = feet * _k
		return h
	else:
		var b := BlankRig.make(id)
		b.scale = Vector2.ONE * scale * _k
		rig = b
	rig.position = feet * _k
	_box.add_child(rig)
	return rig


func _heading(value: String, y: float) -> void:
	_say(value, Rect2(40, y, SIZE.x - 80, 30), 23, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT)


func _card(r: Rect2, on := false) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", KitArt.style("f_square", 90.0, 0.24, 0.24, Color(0.75, 0.78, 0.85) if not on else Color(0.95, 1.15, 0.85)))
	p.position = r.position * _k
	p.size = r.size * _k
	_box.add_child(p)


func _say(value: String, r: Rect2, size: int, color := Color("fff6dc"), align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Cards.line(_box, value, r.position.y * _k, int(size * _k), color)
	l.position.x = r.position.x * _k
	l.size = r.size * _k
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	Cards.fit_line(l)
	return l


func _buy_needed(kind: String, id: String) -> void:
	var ok := Inventory.buy_tool(id) if kind == "tool" else (Inventory.buy_helper(id) if kind == "helper" else Inventory.awaken(id))
	if ok:
		Snd.play("heart", -4.0, 1.2)
		_build()


func _close(go: bool) -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	closed.emit(go)
	queue_free()
