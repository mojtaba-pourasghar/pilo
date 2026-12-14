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


static func panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.13, 0.24, 0.97)
	sb.border_color = Color("e8b94a")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(26)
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


static func button(box: Node, value: String, at: Vector2, size: Vector2, color: Color) -> Button:
	var b := Button.new()
	b.text = value
	b.position = at
	b.size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = Color("e8b94a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, sb)
	var off := sb.duplicate()
	off.bg_color = Color(0.3, 0.32, 0.36)
	b.add_theme_stylebox_override("disabled", off)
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
	var k := _view.y / 720.0
	var back := ColorRect.new()
	back.color = Color(0.015, 0.025, 0.05, 0.98)
	back.size = _view
	add_child(back)
	_pic = CardArt.new()
	_pic.position = Vector2((_view.x - 900.0 * k * 0.94) * 0.5, 30.0 * k)
	_pic.scale = Vector2(k, k) * 0.94
	add_child(_pic)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", panel_style())
	box.size = Vector2(1060, 130) * k
	box.position = Vector2((_view.x - box.size.x) * 0.5, 524 * k)          # (under the picture, clear of the «next» button)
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
	_dots.position = Vector2(_view.x * 0.5, 512 * k)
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
			draw_circle(at, 7.0 if i == cards.index else 5.0, Color("e8b94a") if i <= cards.index else Color("31476e"))


## PLACEHOLDER picture: sky, hills, river, bridge and a small figure, tinted by the card's key; things move (rule 22).
class CardArt extends Node2D:
	var seed_key := ""
	var t := 0.0

	func _draw() -> void:
		var old := seed_key.contains("_in_")
		var sad := seed_key.contains("partial")
		var sky := Color("d9a86a") if old else (Color("56708a") if sad else Color("7fb3c8"))
		draw_rect(Rect2(0, 0, 900, 500), sky)
		for i in 3:
			var x := fmod(i * 340.0 + t * (8.0 + i * 4.0), 1000.0) - 60.0
			draw_circle(Vector2(x, 70 + i * 34), 30, Color(sky.lightened(0.22), 0.8))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 300), Vector2(180, 190), Vector2(420, 300), Vector2(640, 170), Vector2(900, 290), Vector2(900, 500), Vector2(0, 500)]), Color("4d7a5c") if not sad else Color("46585a"))
		var wave := PackedVector2Array([Vector2(0, 500)])
		for i in 19:
			wave.append(Vector2(i * 50.0, 420 + sin(i * 0.9 + t * 1.6) * 6.0))
		wave.append(Vector2(900, 500))
		draw_colored_polygon(wave, Color("2f6d86"))
		for x in [190.0, 450.0, 710.0]:
			if sad and x == 450.0:
				continue
			draw_rect(Rect2(x - 22, 350, 44, 110), Color("6f7f6a"))
		for i in 13:
			var shake := sin(t * 9.0 + i) * 3.0 if sad and i >= 5 and i <= 7 else 0.0
			draw_rect(Rect2(90 + i * 56.0, 330 + shake, 50, 22), Color("8a5a2b"))
		var px := 260.0 + sin(t * 0.7) * 10.0
		draw_circle(Vector2(px, 268), 18, Color("e2b48c"))
		draw_rect(Rect2(px - 16, 284, 32, 46), Color("7a5230") if old else Color("3f5a7a"))
		draw_rect(Rect2(0, 0, 900, 500), Color("e8b94a"), false, 8.0)
