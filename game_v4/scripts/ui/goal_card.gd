class_name GoalCard
extends CanvasLayer
## The level introduction card shown before a level (TASK_29, TASK_28 ب-3/4): the level's name on the ribbon, a scroll with the
## medallion of its world (clock = old, leaf = new), the goal with its picture, the stars earned so far and the play button.
## review (opened from the pause menu): just closes. Otherwise the level is paused until the play button; `started` is emitted.

signal started

const SIZE := Vector2(1680, 944)
const STAR_C := [Vector2(738, 674), Vector2(840, 674), Vector2(942, 674)]
const INK := Color("4a2c12")

var level_id := ""
var review := false
var auto_close := 0.0         ## > 0: closes by itself after this many seconds (recorded robot runs)

var _t := 0.0
var _medal: Control
var _icon: Control
var _play: Control
var _stars: Array = []


func _ready() -> void:
	layer = 60 if review else 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not review:
		get_tree().paused = true
	var s := UI.stage(self, SIZE)
	s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UI.picture(s, V4.painting("hero_bg"), Rect2(Vector2.ZERO, SIZE))
	bg.modulate = Color(0.72, 0.72, 0.8)
	var old := level_id.ends_with("_a")
	V4.pic(s, "c_scroll", Vector2(840, 482), 1130.0).scale = Vector2(1.0, 0.93)
	V4.ribbon(s, Strings.t("lvname_" + level_id), Vector2(840, 112), 700.0, 50)
	_medal = V4.pic(s, "medal_old" if old else "medal_new", Vector2(840, 286), 150.0)
	_ink(s, Strings.t("lvsub_" + level_id), Rect2(540, 364, 600, 46), 32)
	# the goal: its picture on the right, the words beside it
	var is_l1 := level_id.begins_with("ch01_l1_")
	var picture := "goal_run"
	if is_l1:
		picture = "goal_egg" if old else "goal_pilo"
	var halo := V4.pic(s, "orb", Vector2(1058, 520), 320.0)
	halo.material = V4.additive()
	halo.modulate.a = 0.5
	_icon = V4.fit(s, picture, Rect2(946, 410, 224, 224))
	var key := "c1_" + level_id.split("_")[1] + level_id.split("_")[2] + "_goal"
	var goal := Strings.t(key) if Strings.t(key) != key else Strings.t("goal_default")
	var short := "goalshort_" + level_id
	if Strings.t(short) != short:
		var head := _ink(s, Strings.t(short), Rect2(500, 428, 440, 84), 54)
		head.add_theme_color_override("font_color", Color("8a2f10"))
	var l := _ink(s, goal, Rect2(520, 516, 400, 100), 28)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	V4.pic(s, "c_stars", Vector2(840, 678), 340.0)
	var got := Flow.stars(level_id)
	for i in 3:
		if i < got:
			_stars.append(V4.pic(s, "c_star", STAR_C[i], 92.0))
	_play = V4.button(s, "b_pill_m", Vector2(840, 836), 360.0, "i_play", _go, Strings.t("menu_play"), 56)
	if not Flow.story_panels(level_id).is_empty():          # TASK_30 row 12: the level's story can be watched again from its card
		V4.button(s, "plate_s", Vector2(330, 836), 240.0, "", func():
			var reel := StoryReel.new()
			reel.level_id = level_id
			add_child(reel), Strings.t("gc_story"), 36)
	V4.button(s, "f_close", Vector2(88, 80), 112.0, "", func():
		if review:
			queue_free()
		else:
			Flow.go(get_tree(), Flow.MAP))
	V4.button(s, "b_blue", Vector2(1590, 80), 124.0, "i_gear", func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	if auto_close > 0.0:
		get_tree().create_timer(auto_close, true, false, true).timeout.connect(_go)


func _ink(s: Control, value: String, r: Rect2, size: int) -> Label:
	var l := UI.text(s, value, r, size, INK, 0)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_constant_override("shadow_outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.5))
	return l


func _process(delta: float) -> void:
	_t += delta
	_medal.rotation = sin(_t * 1.4) * 0.06
	_icon.scale = Vector2.ONE * (1.0 + 0.05 * sin(_t * 2.4))
	if not _play.has_meta("held"):
		_play.scale = Vector2.ONE * (1.0 + 0.03 * sin(_t * 3.0))
	for i in _stars.size():
		(_stars[i] as Control).scale = Vector2.ONE * (1.0 + 0.08 * sin(_t * 2.6 + i * 1.3))


func _go() -> void:
	if not review:
		get_tree().paused = false
		started.emit()
	queue_free()
