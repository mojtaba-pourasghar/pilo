class_name TutorialHand
extends CanvasLayer
## TASK_27 row 2: the interactive lesson of level 1. When a move is needed the painted hand of guide_v4 (TASK_29) shows the gesture on the spot (a drag to
## run, a flick up to jump, a resting finger on a vine, a flick down to dive, a tap on a creature for the bow, a tap on the cloak
## button to hide) and goes away as soon as the child has done it. It never stops the game; the words come from the hint banners.
## A lesson once learnt is remembered (user://tutorial.cfg) and not shown again.

const PATH := "user://tutorial.cfg"

var level: Node
var _pen: Pen
var _was := ""
var _done := {}
var _now := ""
var _start := Vector2.ZERO
var _water_t := 0.0
var _shot := false


func _ready() -> void:
	layer = 12
	var cfg := ConfigFile.new()
	if cfg.load(_path()) == OK:
		for k in cfg.get_section_keys("done") if cfg.has_section("done") else PackedStringArray():
			_done[k] = true
	_pen = Pen.new()
	add_child(_pen)
	_start = level.hero.global_position
	level.hero.shot_requested.connect(func(_a, _b): _shot = true)


static func _path() -> String:
	var p := OS.get_environment("TUTORIAL_PATH")
	return p if p != "" else PATH


func current() -> String:
	return _now


func _learnt(key: String) -> void:
	if _done.has(key):
		return
	_done[key] = true
	var cfg := ConfigFile.new()
	for k in _done:
		cfg.set_value("done", k, true)
	cfg.save(_path())


func _to_screen(p: Vector2) -> Vector2:
	return level.get_viewport().get_canvas_transform() * p


func _process(delta: float) -> void:
	var h: HeroBody = level.hero
	var view := get_viewport().get_visible_rect().size
	var rest := Vector2(view.x * 0.2, view.y * 0.72)
	if absf(h.global_position.x - _start.x) > 260.0:
		_learnt("move")
	if h.state == "jump" and h.velocity.y < -500.0:
		_learnt("jump")
	if h.cloak:
		_learnt("hide")
	if h.climbing:
		_learnt("vine")
	if h.swimming:
		_water_t += delta
		if _water_t > 6.0 or (_water_t > 0.8 and h.velocity.y > 220.0):
			_learnt("swim")
	if _shot:
		_learnt("bow")
	_now = ""
	var at := rest
	if not _done.has("move"):
		_now = "move"
	elif h.swimming and not _done.has("swim"):
		_now = "swim"
	elif not _done.has("vine") and h.climb_x < INF and not h.climbing:
		_now = "vine"
		at = _to_screen(h.global_position + Vector2(0, -110)) + Vector2(150, 0)
	elif not _done.has("jump") and h.is_on_floor() and _done.has("move"):
		_now = "jump"
	if _now == "" or _now == "jump":
		# a danger comes before a jump lesson
		var guard := _near("l1_guard", 640.0)
		var foe := _near("strikeable", 560.0)
		if not _done.has("hide") and bool(level.data.get("cloak", false)) and guard != null and not h.unseen and level.hud != null:
			_now = "hide"
			at = (level.hud._rects.get("skill_btn", Rect2()) as Rect2).get_center()
		elif not _done.has("bow") and h.ranged and foe != null:
			_now = "bow"
			at = _to_screen(foe.global_position + Vector2(0, -60))
	if _was != "" and _done.has(_was):
		_pen.cheer()                                      # learnt: a tick pops where the hand was
		_was = ""
	if _now != "":
		_was = _now
	# not while the card or the count is on the screen; its bubble stands in for the hint bar's words
	for c in level.get_children():
		if c is Countdown or c is GoalCard:
			_now = ""
			break
	if level.hint_bar != null:
		level.hint_bar.visible = _now == ""
	_pen.kind = _now
	_pen.at = at


func _near(group: String, reach: float) -> Node2D:
	var h: HeroBody = level.hero
	for n in get_tree().get_nodes_in_group(group):
		if n is Node2D and n.visible:
			var d: Vector2 = n.global_position - h.global_position
			if d.x > 0.0 and d.x < reach and absf(d.y) < 320.0:
				return n
	return null


## The lesson's pictures: the joystick for running, a hand flicking with its chevrons, a hand resting, a hand tapping inside the
## gear ring, a bubble with the words, and a tick when it has been done.
class Pen extends Node2D:
	var kind := ""
	var at := Vector2.ZERO
	var _t := 0.0
	var _a := 0.0
	var _shown := ""
	var _parts := {}
	var _bubble: Node2D
	var _words: Label
	var _tick := 0.0

	func _ready() -> void:
		for n in [["ring", "g_ring", 150.0], ["base", "g_stick_base", 210.0], ["knob", "g_stick_knob", 74.0], ["swipe", "g_swipe", 84.0],
				["right", "g_hand_right", 170.0], ["up", "g_hand_up", 120.0], ["tap", "g_hand_tap", 128.0], ["hold", "g_hold", 120.0],
				["check", "g_check", 140.0]]:
			var p := Sprite2D.new()
			p.texture = V4.tex(n[1])
			p.set_meta("k", float(n[2]) / p.texture.get_width())
			p.scale = Vector2.ONE * float(p.get_meta("k"))
			p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			p.visible = false
			add_child(p)
			_parts[n[0]] = p
		_bubble = Node2D.new()
		add_child(_bubble)
		var back := Sprite2D.new()
		back.texture = V4.tex("g_bubble")
		back.scale = Vector2(430.0, 164.0) / back.texture.get_size()
		back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_bubble.add_child(back)
		_words = Label.new()
		_words.position = Vector2(-136, -62)
		_words.size = Vector2(272, 104)
		_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_words.add_theme_font_size_override("font_size", 23)
		_words.add_theme_color_override("font_color", Color("4a2c12"))
		GameFont.style(_words, "body")
		_words.add_theme_color_override("font_color", Color("4a2c12"))
		_words.add_theme_constant_override("outline_size", 0)
		_words.add_theme_constant_override("shadow_outline_size", 0)
		_words.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.4))
		_bubble.add_child(_words)
		_bubble.visible = false

	func cheer() -> void:
		_tick = 1.0

	func _show(name: String, p: Vector2, alpha: float, grow := 1.0, turn := 0.0) -> void:
		var s: Sprite2D = _parts[name]
		s.visible = alpha > 0.01
		s.position = p
		s.modulate.a = alpha
		s.scale = Vector2.ONE * float(s.get_meta("k")) * grow
		s.rotation = turn

	func _process(delta: float) -> void:
		_t += delta
		if kind != "":
			if kind != _shown:
				_shown = kind
				_t = 0.0
				_a = 0.0
				_words.text = Strings.t("tut_" + kind)
			_a = move_toward(_a, 1.0, delta * 3.0)
		else:
			_a = move_toward(_a, 0.0, delta * 4.0)
		for s in _parts.values():
			s.visible = false
		_tick = move_toward(_tick, 0.0, delta * 0.9)
		if _tick > 0.0:
			_show("check", at, minf(1.0, _tick * 2.0), 1.0 + 0.4 * maxf(0.0, _tick - 0.75) * 4.0)
		_bubble.visible = _a > 0.01 and _tick <= 0.0
		if _a <= 0.01 or _tick > 0.0:
			return
		var u := fmod(_t, 1.6) / 1.6
		var k := ease(clampf(u / 0.62, 0.0, 1.0), -2.0)
		var fade := _a * (1.0 - smoothstep(0.75, 0.98, u))
		var view := get_viewport_rect().size
		var above := Vector2(0, -190)
		match _shown:
			"move":
				_show("base", at + Vector2(0, 34), _a)
				_show("knob", at + Vector2(66.0 * k, -14), _a)
				_show("right", at + Vector2(-70 + 66.0 * k, 44), fade)
			"jump":
				_show("swipe", at + Vector2(0, -110), fade)
				_show("up", at + Vector2(46, 40.0 - 150.0 * k), fade)
				above = Vector2(0, -250)
			"swim":
				_show("swipe", at + Vector2(0, 40), fade, 1.0, PI)
				_show("up", at + Vector2(46, -110.0 + 150.0 * k), fade)
				above = Vector2(0, -220)
			"vine":
				_show("ring", at, _a * 0.9, 1.0 + 0.08 * sin(_t * 5.0), _t * 0.8)
				_show("hold", at + Vector2(10, 40), _a)
			_:                                          # hide, bow: tap here
				var press := absf(sin(_t * 3.6))
				_show("ring", at, _a, 1.0 + 0.1 * press, _t * 0.8)
				_show("tap", at + Vector2(14, -74.0 + 26.0 * press), _a)
				above = Vector2(0, -230)
		var spot := at + above
		_bubble.position = Vector2(clampf(spot.x, 230.0, view.x - 230.0), clampf(spot.y, 190.0, view.y - 100.0)) + Vector2(0, sin(_t * 2.2) * 5.0)
		_bubble.modulate.a = _a
