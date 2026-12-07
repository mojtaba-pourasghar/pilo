class_name TutorialHand
extends CanvasLayer
## TASK_27 row 2: the interactive lesson of level 1. When a move is needed a glassy finger shows the gesture on the spot (a drag to
## run, a flick up to jump, a resting finger on a vine, a flick down to dive, a tap on a creature for the bow, a tap on the cloak
## button to hide) and goes away as soon as the child has done it. It never stops the game; the words come from the hint banners.
## A lesson once learnt is remembered (user://tutorial.cfg) and not shown again.

const PATH := "user://tutorial.cfg"

var level: Node
var _pen: Pen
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


## the finger: a soft round tip, a trail along the way it moves, rings when it taps or rests
class Pen extends Node2D:
	var kind := ""
	var at := Vector2.ZERO
	var _t := 0.0
	var _a := 0.0
	var _shown := ""

	func _process(delta: float) -> void:
		_t += delta
		if kind != "":
			if kind != _shown:
				_shown = kind
				_t = 0.0
				_a = 0.0
			_a = move_toward(_a, 1.0, delta * 3.0)
		else:
			_a = move_toward(_a, 0.0, delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		if _a <= 0.01:
			return
		var u := fmod(_t, 1.5) / 1.5
		var move := Vector2.ZERO
		match _shown:
			"move":
				move = Vector2(210, 0)
			"jump":
				move = Vector2(20, -190)
			"swim":
				move = Vector2(30, 180)
		var p := at
		var fade := _a
		if move != Vector2.ZERO:
			var k := ease(clampf(u / 0.62, 0.0, 1.0), -2.0)
			p = at + move * k
			fade = _a * (1.0 - smoothstep(0.7, 0.95, u))
			for i in 9:
				var j := k * float(i) / 9.0
				draw_circle(at + move * j, 8.0 + 16.0 * float(i) / 9.0, Color(1.0, 0.9, 0.55, 0.16 * fade))
			var tip := at + move.normalized() * (move.length() + 52.0)
			var side := move.normalized().orthogonal() * 24.0
			draw_polyline(PackedVector2Array([tip - move.normalized() * 28.0 + side, tip, tip - move.normalized() * 28.0 - side]),
				Color(1.0, 0.92, 0.6, 0.95 * _a), 10.0, true)
		else:
			# a tap (a quick ring) or a resting finger (slow rings)
			var rings := 2 if _shown == "vine" else 1
			for i in rings:
				var r := fmod(u * (1.0 if _shown == "vine" else 1.6) + 0.5 * i, 1.0)
				draw_arc(p, 38.0 + 52.0 * r, 0.0, TAU, 48, Color(1.0, 0.92, 0.6, 0.9 * (1.0 - r) * _a), 6.0, true)
			if _shown != "vine":
				p += Vector2(0, -16.0 * absf(sin(u * PI * 2.0)))
		draw_circle(p + Vector2(4, 6), 36.0, Color(0, 0, 0, 0.22 * fade))
		draw_circle(p, 36.0, Color(1.0, 0.86, 0.5, 0.95 * fade))
		draw_circle(p, 29.0, Color(1.0, 0.97, 0.9, 0.95 * fade))
		draw_circle(p + Vector2(-9, -10), 9.0, Color(1, 1, 1, fade))
