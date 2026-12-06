class_name HintBar
extends PanelContainer
## A small glass bar at the bottom of the screen that shows ONE short hint, only when it is needed (TASK_07):
##   move   at the start, until he has run a little      jump   if he stands still after that
##   glide  the first time he falls far without holding   shoot  the first time a creature or cage is near
## Each hint is shown at most twice and never longer than 5 s; text from data/strings_fa.json (hint keys).

var _label: Label
var _shown := {}
var _current := ""
var _t := 0.0
var _hero: HeroBody
var _start_x := 0.0
var _idle_t := 0.0
var _fall_from := 0.0
var _shot := false


func setup(hero: HeroBody) -> void:
	_hero = hero
	_start_x = hero.global_position.x
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.16, 0.14, 0.42)
	sb.border_color = Color(1, 1, 1, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	add_theme_stylebox_override("panel", sb)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 21)
	_label.add_theme_color_override("font_color", Color("fff6dc"))
	_label.add_theme_constant_override("outline_size", 5)
	_label.add_theme_color_override("font_outline_color", Color("2a1d12"))
	GameFont.style(_label, "body")
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := get_viewport_rect().size
	position = Vector2(view.x * 0.5, view.y - 62.0)
	pivot_offset = Vector2.ZERO
	hero.shot_requested.connect(func(_a, _b): _shot = true)


func current() -> String:
	return _current


func _show(key: String) -> void:
	if _current == key or int(_shown.get(key, 0)) >= 2:
		return
	_shown[key] = int(_shown.get(key, 0)) + 1
	_current = key
	_t = 0.0
	_label.text = Strings.t("v4_hint_" + key)
	reset_size()
	var view := get_viewport_rect().size
	position = Vector2(view.x * 0.5 - size.x * 0.5, view.y - 70.0)


func _process(delta: float) -> void:
	if _hero == null:
		return
	var h := _hero
	var moved := absf(h.global_position.x - _start_x) > 320.0
	if _current == "":
		if not moved and h.global_position.x - _start_x < 320.0:
			_show("move")
		elif h.is_on_floor() and absf(h.velocity.x) < 20.0:
			_idle_t += delta
			if _idle_t > 3.0:
				_show("jump")
		else:
			_idle_t = 0.0
		if h.is_on_floor():
			_fall_from = h.global_position.y
		elif h.ranged and h.velocity.y > 900.0 and not h.gliding and h.global_position.y - _fall_from > 260.0:       # the cloak glide is Arsam's (the grandfather, h.ranged == false, has none: no hint)
			_show("glide")
		if not _shot:
			for n in get_tree().get_nodes_in_group("strikeable"):
				if n.global_position.distance_to(h.global_position) < 700.0 and absf(h.velocity.x) < 400.0:
					_show("shoot" if h.ranged else "strike")
					break
		for w in get_tree().get_nodes_in_group("workspot"):
			if not w.done and absf(w.global_position.x - h.global_position.x) < 450.0 and absf(w.global_position.y - h.global_position.y) < 300.0:
				_show("work")
				break
	else:
		_t += delta
		var gone := _t > 5.0 or (_current == "move" and moved) or (_current == "jump" and _idle_t < 0.1) \
				or (_current == "glide" and h.gliding) or ((_current == "shoot" or _current == "strike") and _shot) or (_current == "work" and bool(h.get_meta("working", false)))
		if gone:
			_current = ""
			_idle_t = 0.0
	var want := 1.0 if _current != "" else 0.0
	modulate.a = move_toward(modulate.a, want, delta * 3.0)
