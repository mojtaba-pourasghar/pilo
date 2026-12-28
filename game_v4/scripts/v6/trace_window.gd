class_name TraceWindow
extends CanvasLayer
## TASK_44 row 3 (S4 «ردِّ زمان»): what is missing, where it has to be done, and a button that takes the player there.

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
	_build()
	get_viewport().size_changed.connect(_build)


## step 131 (Q179): the window is as high as its lines need; many lines stand closer together, a long line is written smaller:
## whatever is missing, the button stays inside the frame and the frame inside the screen
func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var view: Vector2 = level.get_viewport_rect().size
	var k := UI.fit(view)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.08, 0.6)
	dim.size = view
	add_child(dim)
	var steps := Pieces.chain(need)
	var step := minf(52.0, 400.0 / maxf(steps.size(), 1.0))
	var high := maxf(440.0, 262.0 + step * steps.size())
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Cards.panel_style())
	box.size = Vector2(860, high) * k
	box.position = (view - box.size) * 0.5
	add_child(box)
	Cards.line(box, Strings.t("trace_title"), 24 * k, int(40 * k), Color("ffe9a8"))
	var y := 104.0
	for i in steps.size():
		var id := String(steps[i])
		var where: String = Strings.t("level_" + String(Pieces.table()[id].made_in))
		var words := "%s  —  %s" % [Strings.t("piece_" + id), where]
		if steps.size() > 1:
			words = "%s. %s" % [UI.fa(i + 1), words]
		Cards.fit_line(Cards.line(box, words, y * k, int(minf(30.0, step * 0.6) * k)))
		y += step
	Cards.fit_line(Cards.line(box, Strings.t("trace_take_l1" if _only_given() else "trace_note"), (high - 152.0) * k, int(24 * k), Color("bcd2f0")))
	go_button = Cards.button(box, Strings.t("trace_take" if _only_given() else "trace_go"), Vector2(200, high - 100.0) * k, Vector2(460, 76) * k, Color("2f7d4f"))
	go_button.add_theme_font_size_override("font_size", int(30 * k))
	go_button.pressed.connect(_go)
	close_button = Cards.button(box, "×", Vector2(790, 14) * k, Vector2(56, 56) * k, Color("7a3a30"))
	close_button.pressed.connect(close)


func close() -> void:
	get_tree().paused = false
	queue_free()


## the level to go back to for the first thing still missing ("" = nothing): the deepest one of the chain
func target_level() -> String:
	var steps := Pieces.chain(need)
	return "" if steps.is_empty() else String(Pieces.table()[steps[0]].made_in)


## everything missing is a thing an earlier, closed level gives by itself: no trip, it is taken here (rule 28)
func _only_given() -> bool:
	var any := false
	for id in need:
		if Pieces.has(String(id)):
			continue
		any = true
		if String(Pieces.table()[id].get("auto", "")) != String(level.level_id):
			return false
	return any


func _go() -> void:
	if _only_given():
		for id in need:
			Pieces.grant(String(id))
		Snd.play("piece_found", -4.0)
		close()
		return
	var to := target_level()
	Pieces.set_back(String(level.level_id), return_x)
	for id in Pieces.chain(need):              # the past starts near the unfinished work, not at its beginning
		var w: Dictionary = Pieces.table()[id]
		if w.has("at"):
			Pieces.set_resume(String(w.made_in), float(w.at))
			break
	get_tree().paused = false
	queue_free()
	if to != "":
		Flow.play(get_tree(), to)
