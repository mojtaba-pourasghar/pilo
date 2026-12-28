class_name Loadout
extends CanvasLayer
## TASK_21 group 4: the hero / companion choice, in the V4 kit (TASK_29). Q170: two halves side by side, right to left: the old world
## (the young grandfather, his companions and helpers) and the new world (Arsam and his). Each half keeps the first design's pieces: the
## hero's card with his name plate, medallions beside it; under both the description frame and the big play button. Who has not joined
## yet stands dark with a padlock and a sign saying where he is found. PLACEHOLDER layout with the screen's own frames until the
## manager's design (docs/design_sheets/SCREEN_DESIGNS.md has none for it).
## Who stands where comes from data/companions.json and data/party.json. Back = close, gear = settings. Text only from strings_fa.json.

signal closed

const SIZE := Vector2(1680, 944)
const HALF_X := {"old": 858.0, "new": 42.0}      ## the left edge of each half (old = right: read first)
const HERO := {"old": "grandfather", "new": "arsam"}
const CARD := Rect2(530, 212, 250, 376)          ## the hero's card inside a half
const COLS := [420.0, 250.0, 80.0]               ## medallions inside a half, right to left
const ROWS := [284.0, 540.0]
const MEDAL := 150.0
const DIM := Color(0.3, 0.33, 0.45)

var slots := {}                 ## id -> {"at", "open", "where"} (tests read it)
var _s: Control
var _desc: Label
var _sel: Control
var _rigs: Array = []
var _t := 0.0


func _ready() -> void:
	layer = 42
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.backdrop(_s, SIZE, 0.7)
	V4.topbar(_s, self, _close)
	_sel = V4.chosen(_s, Vector2.ZERO, 200.0)
	for world in ["old", "new"]:
		_half(world)
	V4.frame(_s, Rect2(560, 742, 1060, 168), "f_wide", 0.62)
	_desc = UI.text(_s, "", Rect2(606, 760, 968, 132), 30, Color("fff3d0"), 6)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	V4.pulse(V4.button(_s, "b_pill_l", Vector2(310, 826), 400.0, "i_play", _play, Strings.t("menu_play"), 52), 0.035)
	_pick("pilo")


## who stands beside the hero of a world: his companions, then the helpers of that world, in the data's order
static func members(world: String) -> Array:
	var comps: Dictionary = Inventory.companions().companions
	var helpers: Dictionary = Inventory.party().helpers
	return comps.keys().filter(func(c): return comps[c].hero == HERO[world]) \
			+ helpers.keys().filter(func(h): return helpers[h].world == world)


static func is_open(id: String) -> bool:
	if id in HERO.values():
		return true
	return Inventory.has_companion(id) if Inventory.companions().companions.has(id) else Inventory.helper_open(id)


## the sign under a locked place: where this one is found
static func where(id: String) -> String:
	if Inventory.helper_def(id).is_empty():
		return Strings.t("ld_at_" + id)
	if Inventory.helper_card_open(id):
		return Strings.t("ld_at_shop")
	var after := String(Inventory.helper_def(id).get("card_after", Inventory.helper_def(id).get("join_after", "")))      # (step 129: all are bought)
	return Strings.t("ld_at_shop_after").replace("{n}", UI.fa(int(after.substr(6, 1))))


static func name_of(id: String) -> String:
	if id == "arsam":
		return Profile.hero_name()
	if id == "grandfather":
		return Strings.t("shop_grandfather")
	if id == "verdlin":
		return Strings.t("form_verdlin")
	if Inventory.companions().companions.has(id):
		return Strings.t(String(Inventory.companions().companions[id].names[maxi(Inventory.stage(id), 1) - 1]))
	return Strings.t(String(Inventory.helper_def(id).name))


func _half(world: String) -> void:
	var o := Vector2(HALF_X[world], 0)
	V4.plate(_s, Rect2(o.x + 235, 140, 310, 62), "plate_wide")
	V4.fit(_s, "medal_" + world, Rect2(o.x + 470, 140, 62, 62))
	UI.text(_s, Strings.t("ld_world_" + world), Rect2(o.x + 255, 140, 215, 62), 30, Color("fff3d0"), 6)
	# the hero on his card (a live puppet; its feet at the card's floor)
	var hero: String = HERO[world]
	var card := Rect2(CARD.position + o, CARD.size)
	V4.frame(_s, card, "f_arch", 0.68)
	V4.glow(_s, card.get_center(), 330.0, 0.35)
	var rig: Node2D = ArsamRig.new() if hero == "arsam" else GrandfatherRig.new()
	if hero == "grandfather":
		(rig as GrandfatherRig).build("grandfather_v6")
	rig.call("set_base_scale", 0.36 if hero == "arsam" else 0.38)
	rig.set("on_floor", true)
	rig.position = Vector2(card.get_center().x, card.end.y - 42)
	_s.add_child(rig)
	if hero == "arsam":
		for p in ["wing_c", "wing_l", "wing_r"]:
			if (rig as ArsamRig).bones.has(p):
				((rig as ArsamRig).bones[p] as Node2D).visible = false
	V4.plate(_s, Rect2(card.position.x - 4, card.end.y + 8, card.size.x + 8, 62))
	UI.text(_s, name_of(hero), Rect2(card.position.x, card.end.y + 8, card.size.x, 62), 28, Color("fff3d0"), 7)
	UI.hot(_s, card, _pick.bind(hero))
	slots[hero] = {"at": card.get_center(), "open": true, "where": ""}
	var ids := members(world)
	for i in ids.size():
		_medal(String(ids[i]), o + Vector2(COLS[i % 3], ROWS[i / 3]), 0.12 * i)


func _medal(id: String, at: Vector2, shine: float) -> void:
	var open := is_open(id)
	var medal := V4.button(_s, "b_purple" if Inventory.companions().companions.has(id) else "b_blue", at, MEDAL, "", _pick.bind(id), "", 40, shine)
	var rig := _figure(id)
	rig.position = Vector2(MEDAL * 0.5, medal.size.y * 0.5 + 46)
	medal.add_child(rig)
	if not open:
		medal.get_child(0).modulate = Color(0.55, 0.58, 0.7)
		rig.modulate = DIM
		V4.fit(medal, "i_lock", Rect2(medal.size * 0.5 + Vector2(22, 12), Vector2(50, 56)))
	var its_name := name_of(id)
	UI.text(_s, its_name, Rect2(at + Vector2(-92, 72), Vector2(184, 38)), 21 if its_name.length() > 14 else 26, Color("fff3d0"), 7)
	if not open:
		var sign_text := UI.text(_s, "", Rect2(at + Vector2(-79, 106), Vector2(158, 62)), 18, Color("ffd27a"), 6)
		sign_text.add_theme_constant_override("line_spacing", -8)
		sign_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		sign_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sign_text.text = where(id)                              # (after the wrapping: else it grows to the width of the unbroken line, over its neighbour)
	slots[id] = {"at": at, "open": open, "where": "" if open else where(id)}


## a small standing figure from his own rig, feet at the origin
func _figure(id: String) -> Node2D:
	if id.begins_with("pilo"):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
		var form := maxi(Inventory.stage(id), 1) if id == "pilo" else 1
		var f := FoxRig.new()
		f.build(d.stages[form - 1].rig)
		f.scale = Vector2.ONE * float(d.stage_rules["1"].scale) * 1.25
		if id == "pilo_elder":
			f.modulate = Companion.ELDER_TINT
		_rigs.append(f)
		return f
	var b := BlankRig.make("verdlin_elder" if id.begins_with("verdlin") else id)
	b.scale = Vector2.ONE * ((96.0 if b.kind == "person" else 74.0) / b.height)
	_rigs.append(b)
	return b


func _process(delta: float) -> void:
	_t += delta
	for r in _rigs:
		r.anim("idle", _t, delta)


func _pick(id: String) -> void:
	var at: Vector2 = slots[id].at
	var hero := id in HERO.values()
	_sel.visible = not hero
	_sel.position = at - _sel.size * 0.5
	if not slots[id].open:
		_desc.text = Strings.t("ld_locked_line").replace("{name}", name_of(id)).replace("{where}", slots[id].where)
	elif id == "pilo":
		_desc.text = Strings.t("ld_fox_desc")
	elif hero or Inventory.companions().companions.has(id):
		_desc.text = Strings.t("ld_desc_" + id).replace("{name}", name_of(id))
	else:
		var h := Inventory.helper_def(id)
		_desc.text = Strings.t("ld_helper_line").replace("{name}", name_of(id)).replace("{way}", Strings.t(String(h.utility.name))) \
				.replace("{arena}", Strings.t(String(h.active.name)))


func _play() -> void:
	get_tree().change_scene_to_file(Flow.MAP)


func _close() -> void:
	closed.emit()
	queue_free()
