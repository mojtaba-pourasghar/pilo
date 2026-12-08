extends Node
## Main menu, «Clockwork Forest» (TASK_29): the layered living picture (MenuWorld) on the right, the owner's buttons in the same
## places and order on the calm left side, dressed in the V4 kit (art/ui/v4), each with its label.
## Meaning (owner): play = the game, crown = competition, chest = the daily reward, scroll = missions, castle = heroes, fountain =
## companions, friends, trophy = ranks, gear = settings. A button whose screen does not exist yet says "به‌زودی".

const SIZE := Vector2(1680, 944)
## button: [centre, width, base, icon, label offset below the centre (0 = the words are on the button), label width]
const BTN := {
	"play": [Vector2(390, 262), 500.0, "b_pill_xl", "i_play", 0.0, 0.0],
	"crown": [Vector2(390, 468), 400.0, "b_pill_l", "i_crown", 0.0, 0.0],
	"chest": [Vector2(132, 642), 156.0, "b_purple", "i_chest", 84.0, 176.0],
	"scroll": [Vector2(304, 642), 156.0, "b_teal", "i_scroll", 84.0, 170.0],
	"castle": [Vector2(476, 642), 156.0, "b_blue", "i_hero", 84.0, 170.0],
	"fountain": [Vector2(648, 642), 156.0, "b_green", "i_paw", 84.0, 170.0],
	"friends": [Vector2(218, 826), 128.0, "b_orange", "i_friends", 78.0, 160.0],
	"trophy": [Vector2(390, 826), 128.0, "b_red", "i_trophy", 78.0, 160.0],
	"gear": [Vector2(562, 826), 128.0, "b_blue", "i_gear", 78.0, 160.0],
}

var _s: Control
var _coins: Label
var _dia: Label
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
	V4.ribbon(_s, Strings.t("ui_game_title"), Vector2(1240, 128), 640.0, 78)
	_bar()
	var actions := {
		"play": _play,
		"crown": func():
			var g := GhostRace.new()
			g.closed.connect(_numbers)
			add_child(g),
		"chest": _daily,
		"scroll": _soon,
		"castle": _loadout,
		"fountain": _loadout,
		"friends": _soon,
		"trophy": _soon,
		"gear": func():
			var p := PauseMenu.new()
			p.settings_only = true
			add_child(p),
	}
	var i := 0
	for n in BTN:
		var b: Array = BTN[n]
		var big: bool = float(b[4]) == 0.0
		_art[n] = V4.button(_s, b[2], b[0], b[1], b[3], actions[n], Strings.t("menu_" + String(n)) if big else "",
				66 if n == "play" else 50, i * 0.11)
		if not big:
			_label(n, b)
		i += 1
	_story_button()


## the buttons live: play breathes, its arrow nudges, the chest rattles now and then, the gear turns, the crown and cup rock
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
	(_art["trophy"].get_meta("icon") as Control).rotation = sin(_t * 1.6 + 2.0) * 0.08
	for n in ["scroll", "castle", "fountain", "friends"]:
		var ic: Control = _art[n].get_meta("icon")
		ic.scale = Vector2.ONE * (1.0 + 0.035 * sin(_t * 2.0 + float(BTN[n][0].x) * 0.02))


func _bar() -> void:
	var x := 36.0
	for what in ["i_coin", "i_gem"]:
		V4.plate(_s, Rect2(x + 26, 40, 220, 66))
		var l := UI.text(_s, "", Rect2(x + 76, 40, 140, 66), 34, Color("fff3d0"), 6)
		V4.fit(_s, what, Rect2(x, 30, 86, 86))
		UI.hot(_s, Rect2(x, 30, 246, 86), _shop)
		if what == "i_coin":
			_coins = l
		else:
			_dia = l
		x += 276.0
	_numbers()


func _story_button() -> void:
	V4.button(_s, "plate_s", Vector2(760, 73), 180.0, "", func(): add_child(StoryReel.new()), Strings.t("ui_story"), 32, 0.5)


## TASK_24 (owner's fix 2): a short label under every button, on a small plate so it reads on any picture.
func _label(n: String, b: Array) -> void:
	var c: Vector2 = b[0] + Vector2(0, float(b[4]))
	var r := Rect2(c - Vector2(float(b[5]) * 0.5, 22), Vector2(float(b[5]), 44))
	V4.plate(_s, r)
	UI.text(_s, Strings.t("menu_" + n), r, 24, Color("fff3d0"), 5)


func _numbers() -> void:
	_coins.text = UI.fa(Economy.coins())
	_dia.text = UI.fa(Economy.diamonds())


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
