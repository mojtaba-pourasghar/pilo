class_name StoryReel
extends CanvasLayer
## TASK_27 row 3: the six painted panels of the story (art_in/ch01/ui/story_0x_v3, their figures cut out by tools/build_ui_v3.py) on
## the game's own painted worlds (art/world), each slowly pushing in (Ken Burns), a Persian line under it. A tap goes on, the button
## top left skips it all. `done` fires when it closes.

signal done

const SIZE := Vector2(1680, 944)
const HOLD := 7.0
const FADE := 0.55
## [world, figure, figure bottom-centre, figure scale, push from, push to (pan)]
const PANELS := [
	["l1_grey", 1, Vector2(840, 900), 1.05, Vector2(30, 0)],
	["l1_pond", 2, Vector2(520, 960), 1.05, Vector2(-36, 0)],
	["l1_dawn", 4, Vector2(960, 930), 0.9, Vector2(46, 0)],
	["l1_grey", 3, Vector2(600, 920), 0.95, Vector2(-30, 8)],
	["l1_cage", 6, Vector2(880, 790), 0.88, Vector2(0, 22)],
	["l1_garden", 5, Vector2(790, 796), 0.86, Vector2(34, 0)],
]

var _s: Control
var _panel: Control
var _line: Label
var _i := -1
var _t := 0.0
var _closing := false
var _lights: Array = []


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE)
	_s.clip_contents = true
	UI.hot(_s, Rect2(Vector2.ZERO, SIZE), _next).z_index = 40
	var bar := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.07, 0.17, 0.82)
	sb.border_color = Color(1.0, 0.86, 0.5, 0.85)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(34)
	bar.add_theme_stylebox_override("panel", sb)
	bar.position = Vector2(180, 806)
	bar.size = Vector2(1320, 112)
	bar.z_index = 30
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(bar)
	_line = UI.text(_s, "", Rect2(210, 810, 1260, 104), 40, Color("fff3d0"), 6)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.z_index = 31
	var skip := Rect2(36, 32, 210, 66)
	var plate := Panel.new()
	plate.add_theme_stylebox_override("panel", sb)
	plate.position = skip.position
	plate.size = skip.size
	plate.z_index = 41
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(plate)
	var st := UI.text(_s, Strings.t("story_skip"), skip, 30, Color("fff3d0"), 5)
	st.z_index = 42
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.hot(_s, skip, _close).z_index = 43
	_next()


func _next() -> void:
	if _closing:
		return
	if _i >= 0 and _t < 0.35:
		return                                        # a double tap does not jump over a panel
	_i += 1
	if _i >= PANELS.size():
		_close()
		return
	_t = 0.0
	var old := _panel
	_panel = _build(_i)
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, FADE)
	if old != null:
		var tw := create_tween()
		tw.tween_interval(FADE)
		tw.tween_callback(old.queue_free)
	_line.text = Strings.t("story_l1_%d" % (_i + 1))


func _close() -> void:
	if _closing:
		return
	_closing = true
	done.emit()
	queue_free()


func _build(i: int) -> Control:
	var d: Array = PANELS[i]
	var root := Control.new()
	root.size = SIZE
	root.pivot_offset = SIZE * 0.5
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(root)
	_cover(root, String(d[0]) + "_L0")
	_band(root, String(d[0]) + "_L3", Color(0.92, 0.94, 0.98))
	_lights = []
	match i:
		1:
			_glow(root, Vector2(1150, 560), 300.0, Color(1.0, 0.82, 0.35, 0.8))
			_piece(root, "res://art/l1/n/egg_gold.png", Vector2(1150, 660), 190.0)
		3:
			for k in 9:
				_glow(root, Vector2(900 + 80 * k, 830 - 30 * k + 22 * sin(k * 1.7)), 70.0 - 4.0 * k, Color(1.0, 0.85, 0.4, 0.85))
		4:
			_glow(root, Vector2(880, 600), 460.0, Color(0.6, 0.35, 1.0, 0.5))
		5:
			_glow(root, Vector2(900, 640), 420.0, Color(1.0, 0.85, 0.45, 0.35))
	var fig: Texture2D = load("res://art/ui/v3/figure_story_%d.png" % int(d[1]))
	var fs := fig.get_size() * float(d[3])
	var at: Vector2 = d[2]
	UI.picture(root, fig, Rect2(at - Vector2(fs.x * 0.5, fs.y), fs))
	return root


func _process(delta: float) -> void:
	_t += delta
	if _panel != null and is_instance_valid(_panel):
		var u := clampf(_t / HOLD, 0.0, 1.0)
		var pan: Vector2 = PANELS[_i][4]
		_panel.scale = Vector2.ONE * (1.07 + 0.07 * u)
		_panel.position = pan * (u - 0.5)
	for g in _lights:
		if is_instance_valid(g):
			g.scale = Vector2.ONE * (1.0 + 0.08 * sin(_t * 2.6 + g.position.x))
	if _t >= HOLD:
		_next()


func _cover(parent: Control, name: String) -> void:
	var t: Texture2D = load("res://art/world/%s.png" % name)
	var k := maxf(SIZE.x / t.get_width(), SIZE.y / t.get_height())
	var sz := t.get_size() * k
	UI.picture(parent, t, Rect2((SIZE - sz) * 0.5, sz))


func _band(parent: Control, name: String, tint: Color) -> void:
	if not ResourceLoader.exists("res://art/world/%s.png" % name):
		return
	var t: Texture2D = load("res://art/world/%s.png" % name)
	var k := SIZE.x / t.get_width()
	var sz := t.get_size() * k
	UI.picture(parent, t, Rect2(0, SIZE.y - sz.y + 60.0, sz.x, sz.y)).modulate = tint


func _piece(parent: Control, path: String, bottom: Vector2, height: float) -> void:
	var t: Texture2D = load(path)
	var sz := t.get_size() * (height / t.get_height())
	UI.picture(parent, t, Rect2(bottom - Vector2(sz.x * 0.5, sz.y), sz))


func _glow(parent: Control, at: Vector2, size: float, col: Color) -> void:
	var g := UI.picture(parent, BowShot._soft_dot(), Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size)))
	g.pivot_offset = Vector2(size, size) * 0.5
	g.modulate = col
	g.material = BowShot._add()
	_lights.append(g)
