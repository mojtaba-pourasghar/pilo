extends Node
## Main menu, «Clockwork Forest», compact (TASK_30 row 1): profile top right; coins, diamonds, hearts and settings top left; the
## living picture (MenuWorld) small in the middle under the title; reward, competition and story down the left side; the five-part
## bar at the bottom (heroes, shop, map, missions, settings); the big play button bottom right with the week of rewards above it.

const SIZE := Vector2(1680, 944)
## left column: [name, centre y, base, icon, label]
const SIDE := [["chest", 262.0, "b_purple", "i_chest", "menu_chest"], ["crown", 434.0, "b_red", "i_crown", "menu_crown"],
		["story", 606.0, "b_teal", "i_egg", "ui_story"]]
## bottom bar, right to left (RTL): [name, base, icon, label]
const NAV := [["castle", "b_blue", "i_hero", "menu_castle"], ["shop", "b_orange", "i_coin", "menu_shop"],
		["map", "b_green", "i_paw", "menu_map"], ["scroll", "b_teal", "i_scroll", "menu_scroll"], ["gear", "b_purple", "i_gear", "menu_gear"]]
const NAV_X := [870.0, 703.0, 536.0, 369.0, 202.0]
const PLAY_AT := Vector2(1420, 826)

var _s: Control
var _coins: Label
var _dia: Label
var _hearts: Label
var _daily_row: Control
var _art := {}
var _t := 0.0


func _ready() -> void:
	get_tree().paused = false
	# started with LEVEL=<id> (tests, direct play): skip the menus
	if OS.get_environment("LEVEL") != "" and Flow.level == "" and not Engine.has_meta("menu_seen"):
		get_tree().change_scene_to_file.call_deferred(Flow.GAME)
		return
	Engine.set_meta("menu_seen", true)
	Snd.music("menu")
	Snd.ambient("")
	_s = UI.stage(self, SIZE, 0.0)
	_s.add_child(MenuWorld.new())
	V4.ribbon(_s, Strings.t("ui_game_title"), Vector2(840, 196), 560.0, 68)
	_profile()
	_bar()
	var actions := {
		"chest": _daily,
		"crown": func():
			var g := GhostRace.new()
			g.closed.connect(_numbers)
			add_child(g),
		"story": func(): add_child(StoryReel.new()),
		"castle": _loadout,
		"shop": _shop,
		"map": _play,
		"scroll": _daily,
		"gear": _settings,
	}
	var i := 0
	for b in SIDE:
		_art[b[0]] = V4.button(_s, b[2], Vector2(104, b[1]), 122.0, b[3], actions[b[0]], "", 30, i * 0.13)
		_label(b[4], Vector2(104, float(b[1]) + 68.0), 160.0)
		i += 1
	V4.plate(_s, Rect2(46, 766, 980, 164), "plate_wide")
	for n in NAV.size():
		var b: Array = NAV[n]
		_art[b[0]] = V4.button(_s, b[1], Vector2(NAV_X[n], 832), 108.0, b[2], actions[b[0]], "", 30, 0.4 + n * 0.11)
		UI.text(_s, Strings.t(b[3]), Rect2(NAV_X[n] - 92.0, 878, 184, 40), 24, Color("fff3d0"), 7)
	_art["play"] = V4.button(_s, "b_pill_xl", PLAY_AT, 400.0, "i_play", _play, Strings.t("menu_play"), 64)
	_daily_row = Control.new()
	_daily_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(_daily_row)
	_week()
	const OWNER := "res://scripts/dev_menu/owner_menu.gd"      # Q168: debug builds only; not in the release package
	if Dev.owner_menu() and ResourceLoader.exists(OWNER):
		load(OWNER).attach(self, _s)


## the buttons live: play breathes, its arrow nudges, the chest rattles now and then, the gear turns, the crown rocks
func _process(delta: float) -> void:
	_t += delta
	if _art.is_empty():
		return
	var play: Control = _art["play"]
	if not play.has_meta("held"):
		play.scale = Vector2.ONE * (1.0 + 0.025 * sin(_t * 2.6))
	var arrow: Control = play.get_meta("icon")
	arrow.scale = Vector2.ONE * (1.0 + 0.07 * maxf(0.0, sin(_t * 2.6)))
	var rattle := maxf(0.0, sin(_t * 1.4) - 0.7) / 0.3
	(_art["chest"].get_meta("icon") as Control).rotation = sin(_t * 28.0) * 0.12 * rattle
	(_art["gear"].get_meta("icon") as Control).rotation = _t * 0.7
	(_art["crown"].get_meta("icon") as Control).rotation = sin(_t * 1.9) * 0.1
	var i := 0
	for n in ["story", "castle", "shop", "map", "scroll"]:
		(_art[n].get_meta("icon") as Control).scale = Vector2.ONE * (1.0 + 0.04 * sin(_t * 2.0 + i * 1.3))
		i += 1


## top right: who plays — the portrait, the name, the level (one more for every part finished)
func _profile() -> void:
	V4.plate(_s, Rect2(1300, 36, 340, 112), "plate_wide")
	var window := Control.new()
	window.position = Vector2(1530, 44)
	window.size = Vector2(96, 96)
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(window)
	var face := ArsamRig.new()
	face.on_floor = true
	face.set_base_scale(0.52)
	face.position = Vector2(44, 410)
	window.add_child(face)
	V4.pic(_s, "g_ring", Vector2(1578, 92), 124.0)
	UI.text(_s, Profile.hero_name(), Rect2(1330, 50, 186, 46), 34, Color("fff3d0"), 8)
	UI.text(_s, Strings.t("menu_level") % UI.fa(1 + Flow.progress().size()), Rect2(1330, 96, 186, 36), 24, Color("ffe08a"), 6)
	UI.hot(_s, Rect2(1300, 36, 340, 112), _loadout)


## top left: coins, diamonds, hearts (each opens the shop) and the settings gear
func _bar() -> void:
	var gear := V4.button(_s, "b_blue", Vector2(78, 76), 96.0, "i_gear", _settings)
	V4.spin(gear.get_meta("icon"), 9.0)
	var x := 140.0
	var labels: Array = []
	for what in ["i_coin", "i_gem", "i_heart"]:
		V4.plate(_s, Rect2(x + 22, 46, 166, 60))
		labels.append(UI.text(_s, "", Rect2(x + 66, 46, 108, 60), 30, Color("fff3d0"), 6))
		V4.fit(_s, what, Rect2(x, 38, 76, 76))
		UI.hot(_s, Rect2(x, 36, 188, 80), _shop)
		x += 200.0
	_coins = labels[0]
	_dia = labels[1]
	_hearts = labels[2]
	_numbers()


## above play: the seven days of the daily reward
func _week() -> void:
	for c in _daily_row.get_children():
		c.queue_free()
	V4.plate(_daily_row, Rect2(1198, 646, 444, 84), "plate_wide")
	var icons := ["i_coin", "i_heart", "i_coin", "i_star", "i_coin", "i_gem", "i_chest"]
	var cur := Daily.current_day()
	var taken := Daily.claimed_days()
	for i in 7:
		var c := Vector2(1594.0 - i * 59.0, 688)          # day 1 on the right
		if i == cur:
			V4.chosen(_daily_row, c, 68.0)
		var ic := V4.fit(_daily_row, icons[i], Rect2(c - Vector2(24, 24), Vector2(48, 48)))
		if i < taken:
			ic.modulate = Color(0.55, 0.55, 0.65)
			V4.fit(_daily_row, "g_check", Rect2(c - Vector2(18, 14), Vector2(36, 34)))
		elif i == cur:
			V4.pulse(ic, 0.14, 0.9)
		else:
			ic.modulate.a = 0.8
	UI.hot(_daily_row, Rect2(1198, 646, 444, 84), _daily)


## TASK_24 (owner's fix 2): a short label under every button, on a small plate so it reads on any picture.
func _label(key: String, c: Vector2, width: float) -> void:
	var r := Rect2(c - Vector2(width * 0.5, 20), Vector2(width, 40))
	V4.plate(_s, r)
	UI.text(_s, Strings.t(key), r, 22, Color("fff3d0"), 5)


func _numbers() -> void:
	_coins.text = UI.fa(Economy.coins())
	_dia.text = UI.fa(Economy.diamonds())
	_hearts.text = UI.fa(Economy.hearts())
	if _daily_row != null:
		_week()


func _settings() -> void:
	var p := PauseMenu.new()
	p.settings_only = true
	add_child(p)


func _loadout() -> void:
	var l := Loadout.new()
	l.closed.connect(_numbers)
	add_child(l)


func _soon() -> void:
	UI.toast(_s, Strings.t("ui_soon"))


func _play() -> void:
	if Profile.has_name():
		get_tree().change_scene_to_file(Flow.MAP)
	else:
		var ne := NameEntry.new()
		ne.done.connect(func(): get_tree().change_scene_to_file(Flow.MAP))
		add_child(ne)


func _daily() -> void:
	var d := DailyReward.new()
	d.closed.connect(_numbers)
	add_child(d)


func _shop() -> void:
	var sh := Shop.new()
	sh.closed.connect(_numbers)
	add_child(sh)
