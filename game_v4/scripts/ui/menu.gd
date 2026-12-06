extends Node
## Main menu, exactly art_in/ui_v4/menu_main_v4.png (1680x944): the coin and diamond plates on top, the big gold play button, the crown
## button under it, chest / scroll on the left, castle / fountain on the right, three round buttons (friends, trophy, settings) below.
## The design has no text on the buttons, so none is drawn; the two number plates get the real coins / diamonds (and open the shop).
## Meaning (owner): play = the game, crown = competition, chest = the daily reward, scroll = missions, castle = heroes, fountain = companions,
## friends, trophy = ranks, gear = settings (TASK_21 g4: crown opens the ghost race window, castle / fountain the loadout). A button whose screen does not exist yet says "به‌زودی".

const SIZE := Vector2(1680, 944)
## button: [name, centre, size, round?]
const BTN := {
	"play": [Vector2(840, 340), Vector2(420, 170), true],
	"crown": [Vector2(840, 538), Vector2(420, 170), true],
	"chest": [Vector2(500, 352), Vector2(190, 160), false],
	"scroll": [Vector2(500, 538), Vector2(190, 160), false],
	"castle": [Vector2(1178, 332), Vector2(200, 200), false],
	"fountain": [Vector2(1178, 540), Vector2(200, 180), false],
	"friends": [Vector2(593, 748), Vector2(176, 176), true],
	"trophy": [Vector2(836, 748), Vector2(176, 176), true],
	"gear": [Vector2(1083, 748), Vector2(176, 176), true],
}

var _s: Control
var _coins: Label
var _dia: Label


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
	UI.picture(_s, load("res://art/ui/g3/menu_main_bg.png"), Rect2(Vector2.ZERO, SIZE))
	_coins = UI.text(_s, "", Rect2(588, 58, 204, 52), 36, Color("fff3d0"), 0)
	_dia = UI.text(_s, "", Rect2(944, 58, 204, 52), 36, Color("fff3d0"), 0)
	_numbers()
	_labels()
	UI.hot(_s, Rect2(500, 34, 380, 98), _shop)
	UI.hot(_s, Rect2(870, 34, 340, 98), _shop)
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


## TASK_24 (owner's fix 2): a short label under every icon (the painted design has none). A small dark plate keeps it readable on any picture.
func _labels() -> void:
	for n in BTN:
		var b: Array = BTN[n]
		var big: bool = n in ["play", "crown"]
		var h := 34.0 if not big else 40.0
		var w := 190.0 if not big else 250.0
		var c: Vector2 = b[0] + Vector2(0, b[1].y * 0.5 + h * 0.5 - (6.0 if big else 14.0))
		var plate := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.16, 0.74)
		sb.border_color = Color(1.0, 0.86, 0.5, 0.8)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(h * 0.5))
		plate.add_theme_stylebox_override("panel", sb)
		plate.position = c - Vector2(w * 0.5, h * 0.5)
		plate.size = Vector2(w, h)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_s.add_child(plate)
		var t := UI.text(_s, Strings.t("menu_" + String(n)), Rect2(plate.position, plate.size), 26 if not big else 30, Color("fff3d0"), 5)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _numbers() -> void:
	_coins.text = UI.fa(Economy.coins())
	_dia.text = UI.fa(Economy.diamonds())


func _wire(name: String, on_press: Callable) -> void:
	var b: Array = BTN[name]
	var r := Rect2(b[0] - b[1] * 0.5, b[1])
	# a soft dark mark that shows only while the button is held (the painted button itself does not move)
	var mark := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.28)
	sb.set_corner_radius_all(int(minf(r.size.x, r.size.y) * (0.5 if b[2] else 0.18)))
	mark.add_theme_stylebox_override("panel", sb)
	mark.position = r.position
	mark.size = r.size
	mark.visible = false
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(mark)
	var h := UI.hot(_s, r, on_press)
	h.button_down.connect(func(): mark.visible = true)
	h.button_up.connect(func(): mark.visible = false)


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
