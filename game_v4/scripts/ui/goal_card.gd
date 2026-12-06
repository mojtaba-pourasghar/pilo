class_name GoalCard
extends CanvasLayer
## The level goal card shown BEFORE every level (Guidance opens it from the real Flow), exactly art_in/ui_v4/level_goal_card_v4.png:
## the painted key in its arch, a title plate (the level's name), a plate with the goal, three star rings (the stars earned so far:
## an unearned one is covered by a grey star) and the gold play button. Text only from strings_fa.json.
## review (opened from the pause menu): just closes. Otherwise the level is paused until the play button; `started` is emitted.

signal started

const SIZE := Vector2(1680, 944)
const STAR_C := [Vector2(702, 662), Vector2(826, 662), Vector2(950, 662)]

var level_id := ""
var review := false
var auto_close := 0.0         ## > 0: closes by itself after this many seconds (recorded robot runs)


func _ready() -> void:
	layer = 60 if review else 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not review:
		get_tree().paused = true
	var s := UI.stage(self, SIZE)
	s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	UI.picture(s, load("res://art/ui/g2/level_goal_card_bg.png"), Rect2(Vector2.ZERO, SIZE))
	UI.topbar(s)
	UI.text(s, Strings.t("lvname_" + level_id), Rect2(765, 350, 450, 74), 40, Color("fff3d0"), 8)
	var key := "c1_" + level_id.split("_")[1] + level_id.split("_")[2] + "_goal"
	var goal := Strings.t(key) if Strings.t(key) != key else Strings.t("goal_default")
	var l := UI.text(s, goal, Rect2(785, 456, 372, 60), 26, Color("fff3d0"), 5)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var got := Flow.stars(level_id)
	var grey: Texture2D = load("res://art/ui/g1/result_star_grey.png")
	for i in 3:
		if i >= got:
			UI.ring(s, STAR_C[i], 44.0, Color(0, 0, 0, 0), 0, Color("12275f"))
			UI.picture(s, grey, Rect2(STAR_C[i] - Vector2(31, 32), Vector2(62, 64)))
	UI.hot(s, Rect2(1068, 566, 172, 172), _go)
	UI.hot(s, Rect2(54, 20, 112, 112), func():
		if review:
			queue_free()
		else:
			Flow.go(get_tree(), Flow.MAP))
	UI.hot(s, Rect2(1512, 20, 112, 112), func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	if auto_close > 0.0:
		get_tree().create_timer(auto_close, true, false, true).timeout.connect(_go)


func _go() -> void:
	if not review:
		get_tree().paused = false
		started.emit()
	queue_free()
