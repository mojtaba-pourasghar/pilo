class_name Loading
extends CanvasLayer
## TASK_33 row 1: the loading screen. Before every level (each old/new part, and after a retry) the game scene and the level's art are loaded on
## worker threads (ResourceLoader.load_threaded_request / load_threaded_get_status): the bar shows the REAL progress (the share of the requests done),
## never a made-up one. It stays at least MIN_SHOW seconds so it never flashes. Flow: story (first time) -> loading -> level card -> 3-2-1 -> play.
##   Flow.level / Flow.intro are already set by Flow.play.

const SIZE := Vector2(1680, 944)
const MIN_SHOW := 0.8
const BAR := Rect2(380, 760, 920, 70)

var _paths: Array = []
var _prog: Array = []             ## the last progress (0..1) of each request
var _shown := 0.0                 ## the bar as drawn (it only follows the real progress, never runs ahead)
var _real := 0.0                  ## the real progress 0..1
var _t := 0.0
var _done := false
var done_at := 0.0               ## seconds on screen when it was ready
var _fill: TextureRect
var _clip: Control
var _pilo: TextureRect
var _pct: Label
var _tip: Label
var _frames: Array = []
var _scene: PackedScene


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var s := UI.stage(self, SIZE)
	var bg := UI.picture(s, V4.painting("hero_bg"), Rect2(Vector2.ZERO, SIZE))
	bg.modulate = Color(0.7, 0.7, 0.8)
	var id := Flow.level
	V4.ribbon(s, Strings.t("lvname_" + id), Vector2(840, 150), 780.0, 54)
	var sub := UI.text(s, Strings.t("lvsub_" + id), Rect2(440, 232, 800, 52), 32, Color("fff0b8"), 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var is_old := id.ends_with("_a")
	var medal := V4.pic(s, "medal_old" if is_old else "medal_new", Vector2(840, 420), 190.0)
	V4.pulse(medal, 0.05, 1.6)
	# the brass bar (V4 kit): track + a fill revealed to the real progress, Pilo runs on its front
	V4.fit(s, "f_bar", Rect2(BAR.position.x - 40.0, BAR.position.y - 28.0, BAR.size.x + 80.0, BAR.size.y + 56.0))
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.position = BAR.position
	_clip.size = Vector2(0.0, BAR.size.y)
	s.add_child(_clip)
	_fill = UI.picture(_clip, V4.tex("f_bar_fill"), Rect2(Vector2.ZERO, BAR.size))
	_fill.stretch_mode = TextureRect.STRETCH_SCALE
	for i in 6:
		var t := L1.tex("pilo_run_%d" % i)
		if t != null:
			_frames.append(t)
	_pilo = TextureRect.new()
	_pilo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pilo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pilo.size = Vector2(130, 110)
	_pilo.position = Vector2(BAR.position.x - 60.0, BAR.position.y - 96.0)
	if not _frames.is_empty():
		_pilo.texture = _frames[0]
	s.add_child(_pilo)
	_pct = UI.text(s, UI.fa(0) + "٪", Rect2(BAR.position.x + BAR.size.x * 0.5 - 120.0, BAR.position.y + 6.0, 240, 58), 40, Color("fff0b8"), 8)
	_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tip_key := "loading_tip_%d" % (1 + int(Time.get_ticks_msec() / 997) % 6)
	_tip = UI.text(s, Strings.t(tip_key), Rect2(280, 850, 1120, 70), 30, Color("fff0b8"), 8)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# the real requests: the game scene and the pieces of art of the level's family
	_paths.append(Flow.GAME)
	if id.begins_with("ch01_l1_"):
		var dir := DirAccess.open("res://art/l1/n")
		if dir != null:
			for f in dir.get_files():
				var name := f.trim_suffix(".import")
				if name.ends_with(".png") and not _paths.has("res://art/l1/n/" + name):
					_paths.append("res://art/l1/n/" + name)
	for p in _paths:
		_prog.append(0.0)
		ResourceLoader.load_threaded_request(p)


func progress() -> float:
	return _real


func _process(delta: float) -> void:
	_t += delta
	if not _done:
		var sum := 0.0
		var all_done := true
		for i in _paths.size():
			var pr := []
			var st := ResourceLoader.load_threaded_get_status(_paths[i], pr)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				_prog[i] = 1.0
			elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_prog[i] = float(pr[0]) if pr.size() > 0 else 0.0
				all_done = false
			elif st == ResourceLoader.THREAD_LOAD_FAILED:
				_prog[i] = 1.0                           # a missing piece never blocks the level; the level reports it itself
			else:
				all_done = false
			sum += float(_prog[i])
		_real = clampf(sum / maxf(1.0, float(_paths.size())), 0.0, 1.0)
		if all_done:
			_real = 1.0
	# the drawn bar follows the real progress; it also never fills faster than MIN_SHOW allows (so 100% is never shown before the minimum)
	var cap := clampf(_t / MIN_SHOW, 0.0, 1.0)
	_shown = move_toward(_shown, minf(_real, cap), delta * 2.5)
	_clip.size.x = BAR.size.x * _shown
	_pilo.position.x = BAR.position.x - 60.0 + BAR.size.x * _shown
	if not _frames.is_empty():
		_pilo.texture = _frames[int(_t * 12.0) % _frames.size()]
	_pct.text = UI.fa(int(round(_shown * 100.0))) + "٪"
	if not _done and _real >= 1.0 and _shown >= 0.999 and _t >= MIN_SHOW:
		_done = true
		done_at = _t
		_pct.text = Strings.t("loading_ready")
		_finish.call_deferred()


func _finish() -> void:
	var packed := ResourceLoader.load_threaded_get(Flow.GAME) as PackedScene
	if packed == null:
		packed = load(Flow.GAME) as PackedScene
	get_tree().change_scene_to_packed(packed)
