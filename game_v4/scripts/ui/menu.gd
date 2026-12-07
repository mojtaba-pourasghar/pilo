extends Node
## Main menu (TASK_27 row 1): the painted clock-tree dawn (art_in/ch01/ui/menu_main_v1), Arsam and the fox of menu_key_art_v3 looking
## toward it on the right, and the glossy buttons of the owner's earlier menu design on the calm left side, each with its label.
## Pictures: tools/build_ui_v3.py. No design sheet shows this layout yet (see comms/DECISION_QUEUE.md).
## Meaning (owner): play = the game, crown = competition, chest = the daily reward, scroll = missions, castle = heroes, fountain =
## companions, friends, trophy = ranks, gear = settings. A button whose screen does not exist yet says "به‌زودی".

const SIZE := Vector2(1680, 944)
const DIR := "res://art/ui/v3/%s.png"
## button: [centre, width, round corners (part of the short side), label offset below the centre, label width]
const BTN := {
	"play": [Vector2(390, 262), 470.0, 0.5, 108.0, 250.0],
	"crown": [Vector2(390, 478), 390.0, 0.5, 90.0, 230.0],
	"chest": [Vector2(132, 650), 140.0, 0.2, 74.0, 168.0],
	"scroll": [Vector2(304, 650), 140.0, 0.2, 74.0, 160.0],
	"castle": [Vector2(476, 650), 140.0, 0.2, 74.0, 160.0],
	"fountain": [Vector2(648, 650), 140.0, 0.2, 74.0, 160.0],
	"friends": [Vector2(218, 826), 124.0, 0.5, 78.0, 160.0],
	"trophy": [Vector2(390, 826), 124.0, 0.5, 78.0, 160.0],
	"gear": [Vector2(562, 826), 124.0, 0.5, 78.0, 160.0],
}
const BAR_AT := Vector2(40, 22)
const BAR_K := 0.86

var _s: Control
var _coins: Label
var _dia: Label
var _art := {}
var _figure: TextureRect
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
	_s = UI.stage(self, SIZE)
	UI.picture(_s, load("res://art/ui/v3/menu_bg.jpg"), Rect2(Vector2.ZERO, SIZE))
	var hill: Texture2D = load("res://art/l1/n/cliff_b.png")             # the grassy hill the two sit on
	UI.picture(_s, hill, Rect2(Vector2(1270 - 450, 944 - 168), hill.get_size() * 2.3))
	var fig: Texture2D = load(DIR % "figure_menu")
	var fs := fig.get_size() * 1.12
	_figure = UI.picture(_s, fig, Rect2(Vector2(1270, 858) - Vector2(fs.x * 0.5, fs.y), fs))
	_figure.pivot_offset = Vector2(fs.x * 0.5, fs.y)
	var title := UI.text(_s, Strings.t("ui_game_title"), Rect2(760, 36, 880, 130), 92, Color("ffe7a3"), 18)
	GameFont.style(title, "title")
	title.add_theme_color_override("font_outline_color", Color("4a2c12"))
	var bar: Texture2D = load(DIR % "bar")
	UI.picture(_s, bar, Rect2(BAR_AT, bar.get_size() * BAR_K))
	_coins = UI.text(_s, "", Rect2(BAR_AT + Vector2(152, 31) * BAR_K, Vector2(204, 52) * BAR_K), 32, Color("fff3d0"), 0)
	_dia = UI.text(_s, "", Rect2(BAR_AT + Vector2(508, 31) * BAR_K, Vector2(204, 52) * BAR_K), 32, Color("fff3d0"), 0)
	_numbers()
	UI.hot(_s, Rect2(BAR_AT, Vector2(388, 113) * BAR_K), _shop)
	UI.hot(_s, Rect2(BAR_AT + Vector2(388, 0) * BAR_K, Vector2(388, 113) * BAR_K), _shop)
	for n in BTN:
		var t: Texture2D = load(DIR % ("btn_" + String(n)))
		var sz: Vector2 = t.get_size() * (float(BTN[n][1]) / t.get_width())
		var p := UI.picture(_s, t, Rect2(BTN[n][0] - sz * 0.5, sz))
		p.pivot_offset = sz * 0.5
		_art[n] = p
	_labels()
	_wire("play", _play)
	_wire("chest", _daily)
	_wire("gear", func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	_wire("crown", func():
		var g := GhostRace.new()
		g.closed.connect(_numbers)
		add_child(g))
	for n in ["castle", "fountain"]:
		_wire(n, func():
			var l := Loadout.new()
			l.closed.connect(_numbers)
			add_child(l))
	for n in ["scroll", "friends", "trophy"]:
		_wire(n, _soon)
	_story_button()


## the menu breathes: the pair on the hill and the play button move a little
func _process(delta: float) -> void:
	_t += delta
	if _figure != null:
		_figure.scale = Vector2(1.0, 1.0 + 0.006 * sin(_t * 1.8))
	if _art.has("play") and not (_art["play"] as Control).has_meta("held"):
		(_art["play"] as Control).scale = Vector2.ONE * (1.0 + 0.022 * sin(_t * 2.6))


func _story_button() -> void:
	var r := Rect2(736, 48, 160, 60)
	var plate := _plate(r)
	var t := UI.text(_s, Strings.t("ui_story"), r, 30, Color("fff3d0"), 5)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hot(_s, r, func(): add_child(StoryReel.new()))
	h.button_down.connect(func(): plate.modulate = Color(0.75, 0.75, 0.75))
	h.button_up.connect(func(): plate.modulate = Color.WHITE)


func _plate(r: Rect2) -> Panel:
	var plate := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.22, 0.78)
	sb.border_color = Color(1.0, 0.86, 0.5, 0.92)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(r.size.y * 0.5))
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	plate.add_theme_stylebox_override("panel", sb)
	plate.position = r.position
	plate.size = r.size
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(plate)
	return plate


## TASK_24 (owner's fix 2): a short label under every button, on a small dark plate so it reads on any picture.
func _labels() -> void:
	for n in BTN:
		var b: Array = BTN[n]
		var big: bool = n in ["play", "crown"]
		var h := 34.0 if not big else 42.0
		var c: Vector2 = b[0] + Vector2(0, float(b[3]))
		var r := Rect2(c - Vector2(float(b[4]) * 0.5, h * 0.5), Vector2(float(b[4]), h))
		_plate(r)
		var t := UI.text(_s, Strings.t("menu_" + String(n)), r, 25 if not big else 32, Color("fff3d0"), 5)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _numbers() -> void:
	_coins.text = UI.fa(Economy.coins())
	_dia.text = UI.fa(Economy.diamonds())


func _wire(name: String, on_press: Callable) -> void:
	var p: Control = _art[name]
	var r := Rect2(p.position, p.size)
	var h := UI.hot(_s, r, on_press)
	# the painted button itself sinks while it is held
	h.button_down.connect(func():
		p.set_meta("held", true)
		p.scale = Vector2.ONE * 0.92
		p.modulate = Color(0.82, 0.82, 0.82))
	h.button_up.connect(func():
		p.remove_meta("held")
		p.scale = Vector2.ONE
		p.modulate = Color.WHITE)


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
