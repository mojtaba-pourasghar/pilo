class_name UI
extends RefCounted
## Builds screens exactly on the approved design pictures (art/ui): a design-sized "stage" scaled to the window,
## pieces and invisible buttons at the design's own places. Text always comes from strings_fa.json.

static var _layout := {}


## screen px per unit of the 1280 x 720 design: the whole design always fits, in a narrow window too (step 131)
static func fit(view: Vector2) -> float:
	return minf(view.x / 1280.0, view.y / 720.0)


static func tex(name: String) -> Texture2D:
	return load("res://art/ui/%s.png" % name)


static func piece_rect(screen: String, piece: String, size: Vector2) -> Rect2:
	if _layout.is_empty():
		_layout = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui_layout.json"))
	var d: Dictionary = _layout[screen]
	var r: Array = d.pieces[piece].rect if d.pieces.has(piece) else d.areas[piece]
	return Rect2(r[0] * size.x, r[1] * size.y, r[2] * size.x, r[3] * size.y)


## A dark full-window backing and a stage of the design's size, fitted and centred.
static func stage(parent: Node, size: Vector2, back_alpha := 1.0) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(root)
	var back := ColorRect.new()
	back.color = Color(0.063, 0.129, 0.227, back_alpha) if back_alpha >= 1.0 else Color(0.02, 0.03, 0.07, back_alpha)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	var s := Control.new()
	s.size = size
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(s)
	var place := func():
		var view := root.get_viewport_rect().size
		var k := minf(view.x / size.x, view.y / size.y)
		s.scale = Vector2(k, k)
		s.position = (view - size * k) * 0.5
	root.ready.connect(place)
	root.resized.connect(place)
	if root.is_inside_tree():
		place.call()
	return s


static func picture(parent: Control, t: Texture2D, r: Rect2) -> TextureRect:
	var p := TextureRect.new()
	p.texture = t
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_SCALE
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


static func text(parent: Control, value: String, r: Rect2, size := 30, color := Color.WHITE, outline := 7) -> Label:
	var l := Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color("1a1030"))
	GameFont.style(l, "title" if size >= 34 else "body")
	l.position = r.position
	l.size = r.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## An invisible pressable area; `look` (if given) darkens while held.
static func hot(parent: Control, r: Rect2, on_press: Callable, look: CanvasItem = null) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = r.position
	b.size = r.size
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	if look:
		b.button_down.connect(func(): look.modulate = Color(0.82, 0.82, 0.82))
		b.button_up.connect(func(): look.modulate = Color.WHITE)
	b.pressed.connect(func():
		Snd.play("click")
		on_press.call())
	parent.add_child(b)
	return b


static func toast(parent: Control, value: String) -> void:
	var l := text(parent, value, Rect2(0, parent.size.y * 0.84, parent.size.x, 70), 38, Color("ffe9a8"), 10)
	var tw := l.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


static func fa(n: int) -> String:
	var out := ""
	for ch in str(n):
		out += "۰۱۲۳۴۵۶۷۸۹"[int(ch)] if ch >= "0" and ch <= "9" else ch
	return out


## The top bar the g2 designs share (painted in the background): the coin and diamond plates get their numbers.
static func topbar(s: Control) -> void:
	text(s, fa(Economy.coins()), Rect2(1112, 40, 116, 64), 34, Color("fff3d0"), 0)
	text(s, fa(Economy.diamonds()), Rect2(1346, 40, 116, 64), 34, Color("fff3d0"), 0)


## A round soft-white press mark / selection ring over a painted button.
static func ring(s: Control, c: Vector2, r: float, color := Color(1, 0.9, 0.4, 0.95), width := 6, fill := Color(0, 0, 0, 0)) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = color
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(int(r))
	p.add_theme_stylebox_override("panel", sb)
	p.position = c - Vector2(r, r)
	p.size = Vector2(r, r) * 2.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(p)
	return p
