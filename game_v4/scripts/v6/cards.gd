class_name Cards
extends CanvasLayer
## TASK_44 row 6 (V6_07, S5): the story cards of a pair of parts (entry 3, middle 2 full / partial, end 2) and the memory book.
## Text under the picture, a narrator wav when one exists (res://audio/vo/vo_nar_<key>.wav), skip after 3 s the first time.
## The pictures are PLACEHOLDERS drawn with flat shapes (docs/art_prompts/V6_STORY_CARDS_NEEDED.md). Data: data/story_cards.json.

signal done

const SEEN := "user://cards_seen.json"

var keys: Array = []
var title := ""
var index := 0
var t := 0.0
var skip_after := 3.0
var book := false             ## opened from the memory book: skip at once, nothing is recorded
var _view := Vector2.ZERO
var _pic: CardArt
var _text: Label
var _dots: Node2D
var _hint: Label
var _voice: AudioStreamPlayer
var skip_button: Button
var next_button: Button


static func data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/story_cards.json"))


## the card keys of `part` ("in" | "mid" | "out") of the pair `pair` ("ch01_l2"); partial when the old world's work is missing
static func keys_of(pair: String, part: String) -> Array:
	var d: Dictionary = data().get(pair, {})
	if d.is_empty():
		return []
	if part == "mid" and not Pieces.has_all(d.get("full_needs", [])):
		return d.get("mid_partial", [])
	return d.get(part, [])


static func _path() -> String:
	var p := OS.get_environment("CARDS_PATH")
	return p if p != "" else SEEN


static func seen() -> Array:
	if not FileAccess.file_exists(_path()):
		return []
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path()))
	return v if v is Array else []


static func record(key: String) -> void:
	var a := seen()
	if not a.has(key):
		a.append(key)
		var f := FileAccess.open(_path(), FileAccess.WRITE)
		f.store_string(JSON.stringify(a))


## the memory book (S5): every card already seen, in order, replayed (null when there is none)
static func open_book(host: Node) -> Cards:
	if seen().is_empty():
		return null
	var c := Cards.new()
	c.keys = seen()
	c.book = true
	host.add_child(c)
	return c


## shows the cards of `part` over `host` (null when the pair has none); the tree is paused while they show
static func open(host: Node, pair: String, part: String, extra_line := "") -> Cards:
	var k := keys_of(pair, part)
	if k.is_empty():
		return null
	var c := Cards.new()
	c.keys = k.duplicate()
	c.title = pair
	if extra_line != "":
		c.keys.insert(0, extra_line)
	host.add_child(c)
	return c


static func panel_style() -> StyleBox:
	var sb := KitArt.style("f_wide", 200.0, 0.24, 0.3)
	for side in 4:                                    # (the wooden frame lies outside the words)
		sb.set_expand_margin(side, 13.0)
	return sb


static func line(box: Control, value: String, y: float, size: int, color := Color("fff6dc")) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color("1a2a55"))
	GameFont.style(l, "title")
	l.position = Vector2(20, y)
	l.size = Vector2(box.size.x - 40, size * 1.8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return l


## a line longer than its place is written smaller
static func fit_line(l: Label) -> void:
	var size := l.get_theme_font_size("font_size")
	var wide := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if wide > l.size.x - 4.0:
		l.add_theme_font_size_override("font_size", int(size * (l.size.x - 4.0) / wide))


static func button(box: Node, value: String, at: Vector2, size: Vector2, color: Color) -> Button:
	var b := Button.new()
	b.text = value
	b.position = at
	b.size = size
	var pill := color.g > color.b * 1.2 and color.g > color.r           # (green in the code = the way forward: the golden pill; "×": the painted close button)
	var sb: StyleBox = KitArt.style("f_close", size.y, 0.0) if value == "×" else KitArt.style("b_pill_m" if pill else "plate_wide", size.y, 0.3)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, sb)
	var off := sb.duplicate() as StyleBoxTexture
	off.modulate_color = Color(0.5, 0.52, 0.56)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_color_override("font_outline_color", Color("3a2208") if pill else Color("101c36"))
	if value == "×":
		for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_outline_color"]:
			b.add_theme_color_override(s, Color(0, 0, 0, 0))
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_font_override("font", GameFont.font("title"))
	box.add_child(b)
	return b


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("story_cards")
	get_tree().paused = true
	_view = get_viewport().get_visible_rect().size
	var k := UI.fit(_view)
	var back := ColorRect.new()
	back.color = Color(0.015, 0.025, 0.05, 0.98)
	back.size = _view
	add_child(back)
	_pic = CardArt.new()
	_pic.size = _view                      # Q176: the painting fills the screen; the words lie over its quiet foot
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", KitArt.style("plate_wide", 128.0 * k, 0.24, 0.0, Color(1, 1, 1, 0.94)))
	box.size = Vector2(1060, 120) * k
	box.position = Vector2((_view.x - box.size.x) * 0.5, 540 * k)          # (over the foot of the picture, clear of the «next» button)
	add_child(box)
	_text = line(box, "", 30 * k, int(30 * k))
	_text.size = Vector2(box.size.x - 60 * k, box.size.y - 40 * k)
	_text.position.x = 30 * k
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next_button = button(self, Strings.t("card_next"), Vector2(_view.x * 0.5 - 110 * k, 690 * k - 8), Vector2(220, 50) * k, Color("2f7d4f"))
	next_button.position.y = minf(next_button.position.y, _view.y - next_button.size.y - 4)
	next_button.pressed.connect(advance)
	skip_button = button(self, Strings.t("card_skip"), Vector2(24, 24) * k, Vector2(170, 56) * k, Color("31476e"))
	skip_button.pressed.connect(close)
	for c in [back, box]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots = Dots.new()
	_dots.cards = self
	_dots.position = Vector2(_view.x * 0.5, 526 * k)
	_dots.scale = Vector2(k, k)
	add_child(_dots)
	_hint = line(box, Strings.t("card_unfinished_hint"), box.size.y - 34 * k, int(20 * k), Color("9fe6c8"))
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	var unseen := false
	for key in keys:
		unseen = unseen or not seen().has(key)
	if book or not unseen:
		skip_after = 0.0
	skip_button.visible = skip_after <= 0.0
	_show()


## a tap anywhere: first the whole line at once, then the next card
func tap() -> void:
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
	else:
		advance()


func _unhandled_input(event: InputEvent) -> void:
	var touch: bool = event is InputEventScreenTouch and event.pressed
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if touch or click or key:
		get_viewport().set_input_as_handled()
		if t > 0.3 and not (touch and DisplayServer.is_touchscreen_available() and event.index > 0):
			tap()


func _show() -> void:
	var key := String(keys[index])
	_text.text = Strings.t(key)
	_text.visible_ratio = 0.0
	_dots.queue_redraw()
	_hint.visible = key.contains("partial")
	_pic.seed_key = key
	_pic.queue_redraw()
	_voice.stop()
	var wav: String = preload("res://scripts/sfx.gd").voice_path(key)            # vo_nar_<key> (docs/audio/L2_VOICE_SCRIPT.md)
	if wav != "":
		_voice.stream = load(wav)
		_voice.play()
	if not book:
		record(key)


func advance() -> void:
	index += 1
	if index >= keys.size():
		close()
	else:
		_show()


func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	done.emit()
	queue_free()


func _process(delta: float) -> void:
	t += delta
	_text.visible_ratio = minf(1.0, _text.visible_ratio + delta * 42.0 / maxf(1.0, float(_text.text.length())))
	if not skip_button.visible and t >= skip_after:
		skip_button.visible = true
	_pic.t = t
	_pic.queue_redraw()


## where we are among the cards
class Dots extends Node2D:
	var cards: Cards

	func _draw() -> void:
		var n := cards.keys.size()
		if n < 2 or n > 14:
			return
		for i in n:
			var at := Vector2((i - (n - 1) * 0.5) * -22.0, 0)      # right to left, like the words
			KitArt.mid(self, "gold_drop", at, 24.0 if i == cards.index else 17.0, Color.WHITE if i <= cards.index else Color(0.4, 0.45, 0.6))


## The picture of a card (Q176): ONE whole painting of the owner's, edge to edge, with no frame and nothing put upon it (no game sprite, no
## kit piece, no code shape). data/story_cards.json "art": {key: {"bg": art/cards/<bg>.jpg, "crop": [centre x, centre y, width] in parts of
## the picture}}. It drifts very slowly (rule 22).
class CardArt extends Control:
	var seed_key := "":
		set(v):
			seed_key = v
			_art = (Cards.data().get("art", {}) as Dictionary).get(seed_key, {"bg": "forest_new"})
			_bg = load("res://art/cards/%s.jpg" % String(_art.bg))
	var t := 0.0
	var _art := {}
	var _bg: Texture2D

	func _draw() -> void:
		if _bg == null:
			return
		var c: Array = _art.get("crop", [0.5, 0.5, 1.0])
		var full := _bg.get_size()
		var cw := minf(float(c[2]) * full.x, full.y * size.x / size.y)
		var part := Vector2(cw, cw * size.y / size.x)
		var at := Vector2(float(c[0]) * full.x + sin(t * 0.16) * 14.0, float(c[1]) * full.y) - part * 0.5
		draw_texture_rect_region(_bg, Rect2(Vector2.ZERO, size), Rect2(at.clamp(Vector2.ZERO, full - part), part))
