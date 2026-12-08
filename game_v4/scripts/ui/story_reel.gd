class_name StoryReel
extends CanvasLayer
## The story in six painted panels (TASK_29, art_in/ch01/ui_v4/story_0x): each one slowly pushes in toward what matters
## (Ken Burns) with its own drifting lights, a Persian line under it. A tap goes on, the button top left skips it all.
## `done` fires when it closes.

signal done

## "" = the whole six-panel story (menu); a level id = that part's own 3-6 panels from data/level_stories.json
var level_id := ""
var _seq: Array = []              ## [{panel, key}]

const SIZE := Vector2(1680, 944)
const HOLD := 7.0
const FADE := 0.55
## [the point the camera pushes toward, pan, glows [[at, width]], particle picture, particle colour, particle drift]
const PANELS := [
	[Vector2(900, 430), Vector2(30, 0), [[Vector2(850, 395), 190.0]], "dust_a", Color(0.75, 0.82, 0.95), Vector2(12, -6)],
	[Vector2(900, 520), Vector2(-34, 0), [[Vector2(1090, 600), 380.0]], "fly_a", Color(1, 1, 1), Vector2(8, -14)],
	[Vector2(840, 480), Vector2(40, 0), [[Vector2(840, 590), 420.0]], "dust_b", Color(0.75, 0.55, 1.0), Vector2(-14, -26)],
	[Vector2(760, 520), Vector2(-60, 0), [[Vector2(800, 520), 300.0]], "leaf_a", Color(1, 1, 1), Vector2(-120, 40)],
	[Vector2(760, 560), Vector2(34, 0), [[Vector2(1000, 640), 300.0]], "fly_b", Color(1.0, 0.92, 0.6), Vector2(22, -10)],
	[Vector2(840, 540), Vector2(0, 18), [[Vector2(840, 560), 340.0]], "dust_a", Color(0.7, 0.55, 1.0), Vector2(4, -22)],
]

var _s: Control
var _panel: Control
var _line: Label
var _i := -1
var _t := 0.0
var _closing := false
var _glows: Array = []       ## [node, phase]
var _bits: Array = []        ## [node, drift, phase]
var _dots: Array = []


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE)
	_s.clip_contents = true
	if level_id != "":
		_seq = Flow.story_panels(level_id)
	if _seq.is_empty():
		for k in PANELS.size():
			_seq.append({"panel": k + 1, "key": "story_l1_%d" % (k + 1)})
	UI.hot(_s, Rect2(Vector2.ZERO, SIZE), _next).z_index = 40
	V4.plate(_s, Rect2(150, 770, 1380, 150), "plate_wide").z_index = 30
	_line = UI.text(_s, "", Rect2(270, 786, 1140, 118), 40, Color("fff3d0"), 6)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.z_index = 31
	# where in the story: one small leaf light for each panel
	for k in _seq.size():
		var d := V4.pic(_s, "i_dew", Vector2(SIZE.x * 0.5 + (float(_seq.size() - 1) * 0.5 - k) * 40.0, 756), 24.0)
		d.z_index = 32
		_dots.append(d)
	var skip := V4.button(_s, "plate_s", Vector2(150, 70), 220.0, "", _close, Strings.t("story_skip"), 32, 0.3)
	skip.z_index = 41
	(skip.get_meta("hot") as Button).z_index = 43
	_next()


func _next() -> void:
	if _closing:
		return
	if _i >= 0 and _t < 0.35:
		return                                        # a double tap does not jump over a panel
	_i += 1
	if _i >= _seq.size():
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
	_line.text = Strings.t(String(_seq[_i].key))
	Snd.voice_stop()
	Snd.voice(String(_seq[_i].key))                 # (silent until the line is recorded: tools/voice)
	_line.modulate.a = 0.0
	create_tween().tween_property(_line, "modulate:a", 1.0, FADE)
	for k in _dots.size():
		(_dots[k] as Control).modulate.a = 1.0 if k == _i else 0.22


func _close() -> void:
	if _closing:
		return
	_closing = true
	Snd.voice_stop()
	done.emit()
	queue_free()


func _build(i: int) -> Control:
	var pn: int = int(_seq[i].panel)
	var d: Array = PANELS[pn - 1]
	var root := Control.new()
	root.size = SIZE
	root.pivot_offset = d[0]
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(root)
	UI.picture(root, V4.painting("story_%d" % pn), Rect2(Vector2.ZERO, SIZE))
	_glows = []
	_bits = []
	for g in d[2]:
		var n := V4.pic(root, "orb", g[0], g[1])
		n.material = V4.additive()
		_glows.append([n, float(_glows.size()) * 2.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + pn
	for k in 18:
		var n := V4.pic(root, d[3], Vector2(rng.randf_range(0.0, SIZE.x), rng.randf_range(80.0, 760.0)), rng.randf_range(18.0, 44.0))
		n.material = V4.additive()
		n.self_modulate = d[4]
		_bits.append([n, (d[5] as Vector2) * rng.randf_range(0.6, 1.5), rng.randf_range(0.0, TAU)])
	return root


func _process(delta: float) -> void:
	_t += delta
	if _panel != null and is_instance_valid(_panel):
		var u := smoothstep(0.0, 1.0, clampf(_t / HOLD, 0.0, 1.0)) * 0.6 + clampf(_t / HOLD, 0.0, 1.0) * 0.4
		var pan: Vector2 = PANELS[int(_seq[_i].panel) - 1][1]
		_panel.scale = Vector2.ONE * (1.05 + 0.1 * u)
		_panel.position = pan * (u - 0.5)
	for g in _glows:
		var n: Control = g[0]
		n.scale = Vector2.ONE * (1.0 + 0.1 * sin(_t * 2.4 + float(g[1])))
		n.modulate.a = 0.5 + 0.22 * sin(_t * 1.7 + float(g[1]))
	for b in _bits:
		var n: Control = b[0]
		var ph: float = b[2]
		n.position += ((b[1] as Vector2) + Vector2(sin(_t * 1.3 + ph), cos(_t * 1.1 + ph)) * 14.0) * delta
		n.rotation = sin(_t + ph) * 0.7
		n.modulate.a = 0.4 + 0.4 * sin(_t * 2.0 + ph * 3.0)
	if _t >= HOLD:
		_next()
