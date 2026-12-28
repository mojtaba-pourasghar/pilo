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


## The picture of a card (step 129, Q174 row 7): one of the owner's painted scenes (art/cards, cropped), the people of the story with their
## own rigs and the kit pieces the line speaks of, in a painted frame. data/story_cards.json "art": {key: {"bg", "crop": [centre x, centre y,
## width] in parts of the picture, "who": [[id, x, foot y, height, faces]], "put": [[world, piece, x, foot y, height]], "bridge": "whole" |
## "loose" | "gap", "smoke", "tint"}}. It drifts slowly and they breathe (rule 22).
class CardArt extends Control:
	const W := 900.0
	const H := 500.0
	var seed_key := "":
		set(v):
			seed_key = v
			_build()
	var t := 0.0
	var _art := {}
	var _bg: Texture2D
	var _rigs: Array = []

	func _build() -> void:
		size = Vector2(W, H)
		clip_contents = true
		for c in get_children():
			c.queue_free()
		_rigs.clear()
		_art = (Cards.data().get("art", {}) as Dictionary).get(seed_key, {"bg": "forest_new"})
		_bg = load("res://art/cards/%s.jpg" % String(_art.bg))
		for w in _art.get("who", []):
			var rig := figure(self, String(w[0]), float(w[3]))
			rig.position = Vector2(float(w[1]), float(w[2]))
			rig.scale.x *= float(w[4]) if w.size() > 4 else 1.0
			_rigs.append(rig)
		V4.frame(self, Rect2(-16, -16, W + 32, H + 32), "f_wide", 0.62).draw_center = false

	## a member of the story, `h` px tall, feet at its origin
	static func figure(parent: Node, id: String, h: float) -> Node2D:
		var rig: Node2D
		if id.begins_with("pilo"):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
			var f := FoxRig.new()
			f.build(d.stages[0].rig)
			f.scale = Vector2.ONE * h * 0.00088
			if id == "pilo_elder":
				f.modulate = Companion.ELDER_TINT
			rig = f
			parent.add_child(rig)
		elif id == "arsam" or id == "grandfather":
			rig = ArsamRig.new() if id == "arsam" else GrandfatherRig.new()
			if id == "grandfather":
				(rig as GrandfatherRig).build("grandfather_v6")
			rig.call("set_base_scale", h / 747.0)
			rig.scale = Vector2.ONE * h / 747.0
			rig.set("on_floor", true)
			parent.add_child(rig)
			if id == "arsam":
				for p in ["wing_c", "wing_l", "wing_r"]:
					if (rig as ArsamRig).bones.has(p):
						((rig as ArsamRig).bones[p] as Node2D).visible = false
		else:
			var b := BlankRig.make(id)
			b.scale = Vector2.ONE * h / b.height
			rig = b
			parent.add_child(rig)
		return rig

	func _process(delta: float) -> void:
		for r in _rigs:
			if r.has_method("anim"):                     # (the heroes breathe by themselves)
				r.anim("idle", t, delta)

	func _draw() -> void:
		if _bg == null:
			return
		var c: Array = _art.get("crop", [0.5, 0.5, 0.9])
		var full := _bg.get_size()
		var cw := minf(float(c[2]) * full.x, full.y * W / H)
		var part := Vector2(cw, cw * H / W)
		var at := Vector2(float(c[0]) * full.x + sin(t * 0.16) * 14.0, float(c[1]) * full.y) - part * 0.5
		at = at.clamp(Vector2.ZERO, full - part)
		draw_texture_rect_region(_bg, Rect2(0, 0, W, H), Rect2(at, part), Color(String(_art.get("tint", "ffffff"))))
		var sad := seed_key.contains("partial")
		if _art.has("bridge"):
			_bridge(String(_art.bridge), "old" if seed_key.contains("_in_") else "new", sad)
		for p in _art.get("put", []):
			var foot := Vector2(float(p[2]), float(p[3]))
			var glow := ["lantern", "egg_nest", "crystal", "sign_sun", "clock"].has(String(p[1])) and String(p[0]) == "old"
			if glow:
				for i in 4:
					draw_circle(foot - Vector2(0, float(p[4]) * 0.5), float(p[4]) * (0.45 + 0.16 * i) + sin(t * 2.0) * 3.0, Color(1.0, 0.8, 0.4, 0.09))
			KitArt.stand(self, String(p[0]), String(p[1]), foot, float(p[4]))
		if _art.has("smoke"):
			for i in 5:
				var puff: Texture2D = L1.tex(["smoke_puff_a", "smoke_puff_b", "smoke_puff_c"][i % 3])
				Props.draw_at(self, puff, Vector2(120.0 + i * 170.0 + sin(t * 0.5 + i) * 24.0, 470.0 - (i % 2) * 60.0), 190.0, i % 2 == 1, Color(0.72, 0.55, 0.95, 0.62))

	## the log bridge of L2 on its stone legs; "loose": its middle boards shake; "gap": the middle leg was never laid
	func _bridge(how: String, w: String, _sad: bool) -> void:
		for x in [210.0, 450.0, 690.0]:
			if how == "gap" and x == 450.0:
				continue
			for i in 3:
				KitArt.box(self, w, "slab", Rect2(x - 52.0 + i * 3.0, 452.0 - i * 40.0, 104.0 - i * 6.0, 56.0))
		for i in 12:
			var mid := i >= 5 and i <= 6
			if how == "gap" and mid:
				continue
			var shake := sin(t * 9.0 + i) * 3.0 if how != "whole" and i >= 4 and i <= 7 else 0.0
			KitArt.plank(self, w, i, Rect2(60.0 + i * 65.0, 356.0 + shake, 69.0, 26.0))
		KitArt.along(self, w, "beam", Vector2(40, 392), Vector2(860 if how != "gap" else 385, 392), 22.0)
		if how == "gap":
			KitArt.along(self, w, "beam", Vector2(515, 392), Vector2(860, 392), 22.0)
