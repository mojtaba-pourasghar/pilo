class_name TraceWindow
extends CanvasLayer
## TASK_44 row 3 (S4 «ردِّ زمان»): what is missing, where it has to be done, and a button that takes the player there.
## Placeholder look (plain panels in the V4 colours).

var level: Node
var need: Array = []
var return_x := 0.0
var go_button: Button
var close_button: Button


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("trace_window")
	get_tree().paused = true
	var view: Vector2 = level.get_viewport_rect().size
	var k := view.y / 720.0
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.08, 0.6)
	dim.size = view
	add_child(dim)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Cards.panel_style())
	box.size = Vector2(760, 440) * k
	box.position = (view - box.size) * 0.5
	add_child(box)
	Cards.line(box, Strings.t("trace_title"), 24 * k, 40, Color("ffe9a8"))
	var y := 110.0
	for id in need:
		if Pieces.has(String(id)):
			continue
		var where: String = Strings.t("level_" + String(Pieces.table()[id].made_in))
		Cards.line(box, "%s  —  %s" % [Strings.t("piece_" + String(id)), where], y * k, 30)
		y += 52.0
	Cards.line(box, Strings.t("trace_note"), (y + 16.0) * k, 24, Color("bcd2f0"))
	go_button = Cards.button(box, Strings.t("trace_go"), Vector2(150, 320) * k, Vector2(460, 76) * k, Color("2f7d4f"))
	go_button.pressed.connect(_go)
	close_button = Cards.button(box, "×", Vector2(690, 14) * k, Vector2(56, 56) * k, Color("7a3a30"))
	close_button.pressed.connect(close)


func close() -> void:
	get_tree().paused = false
	queue_free()


## the level to go back to for the first thing still missing ("" = nothing)
func target_level() -> String:
	for id in need:
		if not Pieces.has(String(id)):
			return String(Pieces.table()[id].made_in)
	return ""


func _go() -> void:
	var to := target_level()
	Pieces.set_back(String(level.level_id), return_x)
	for id in need:                            # the past starts near the unfinished work, not at its beginning
		var w: Dictionary = Pieces.table()[id]
		if not Pieces.has(String(id)) and w.has("at"):
			Pieces.set_resume(String(w.made_in), float(w.at))
			break
	get_tree().paused = false
	queue_free()
	if to != "":
		Flow.play(get_tree(), to)
