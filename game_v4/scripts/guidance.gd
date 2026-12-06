class_name Guidance
extends Control
## What the player needs to know (TASK_16 item D), in the glass style of the hint bar, all text from strings_fa.json:
##   - the start card: the level's name, its goal in one sentence, a key and a gate (3 s, a tap closes it; it never blocks)
##   - the goal bar under the top bar: the time key (0/1), then "go to the gate"; in an old part also the deeds (0/2)
##   - the guide arrow at the screen edge when he has not moved on for ~10 s, pointing at the key / the gate
##   - the tutorial of the first level's old part (step by step, each step only when its time has come, a tap skips it)
##   - the story: three panels before the very first level (only in a real game, never in the test robots)
## A test robot (it switches the touch control off) disables the story, the card and the tutorial: they would pause it.

var level: Node2D
var hero: HeroBody
var _t := 0.0
var _frames := 0
var _bot := false
var _card: Node
var _card_t := 0.0
var _goal: PanelContainer
var _goal_label: Label
var _arrow: Control
var _best_x := 0.0
var _still := 0.0
var _tut_i := 0
var _tut_bubble: PanelContainer
var _tut_label: Label
var _tut_t := 0.0
var _tut_start_dew := 0
var _jumped := false
var _struck := false
var _story: Control
var _ring_t := 0.0
const TUT_LEVELS := ["ch01_l1_a"]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = get_viewport_rect().size
	process_mode = Node.PROCESS_MODE_ALWAYS
	hero = level.hero
	_best_x = hero.global_position.x
	_build_goal_bar()
	hero.struck.connect(func(_a): _struck = true)


func _style(alpha := 0.46) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.08, 0.1, alpha)
	sb.border_color = Color(1, 1, 1, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	return sb


func _lbl(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("fff6dc"))
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color("2a1d12"))
	GameFont.style(l, "body")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_goal_bar() -> void:
	_goal = PanelContainer.new()
	_goal.add_theme_stylebox_override("panel", _style(0.62))
	_goal_label = _lbl(20)
	_goal.add_child(_goal_label)
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_goal)


func _fa(n: int) -> String:
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	var out := ""
	for ch in str(n):
		out += digits[int(ch)]
	return out


func _goal_text() -> String:
	var parts: PackedStringArray = []
	if not level.has_key and level.key_spot >= 0:
		parts.append(Strings.t("goalbar_key").replace("{n}", _fa(0)))
	elif level.key_spot >= 0 and not level._finished:
		parts.append(Strings.t("goalbar_gate"))
	var deeds: Dictionary = level.data.get("deeds", {})
	if String(level.data.get("era", "")) == "old" and not deeds.is_empty():
		if deeds.has("bridge_wedges"):
			var n := 0
			for i in [1, 2]:
				if Deeds.has("bridge_wedges_%d" % i) or level.deed_flags.has("bridge_wedges"):
					n += 1
			parts.append(Strings.t("goalbar_wedges").replace("{n}", _fa(n)))
		else:
			var m := 0
			for k in deeds:
				if level.deed_flags.has(k):
					m += 1
			parts.append(Strings.t("goalbar_deeds").replace("{n}", _fa(m)))
	return "   ·   ".join(parts)


func _process(delta: float) -> void:
	_frames += 1
	_t += delta
	if _frames == 4:
		_bot = not level.control.is_processing()          # the robots switch the touch control off right away
		if not _bot:
			_open_intro()
		elif OS.get_environment("FORCE_UI") != "":
			_open_card()                                   # (recorded robot runs keep the card, the goal bar, the tutorial)
	if bool(level.data.get("l1", false)):
		_goal.visible = false
		return
	if _bot and OS.get_environment("FORCE_UI") == "":
		_goal.visible = false
		return
	# the goal bar: centred under the top bar
	var view := get_viewport_rect().size
	_goal_label.text = _goal_text()
	_goal.visible = _goal_label.text != "" and not (_story != null and _story.visible)
	_goal.reset_size()
	_goal.position = Vector2(view.x * 0.5 - _goal.size.x * 0.5, 122.0)
	_update_card(delta)
	_update_arrow(delta)
	_update_tutorial(delta)
	_ring_t += delta


# ------------------------------------------------------------- start card
func _open_intro() -> void:
	if bool(level.data.get("l1", false)):
		return                                         # TASK_24 fix 1: no goal card, story panels or hatching scene; the HUD's goal chip says it
	if String(level.level_id) == "ch01_l1_b" and OS.get_environment("NO_INTRO") == "" and level.companion != null:
		level.companion.visible = false              # Tikkit is not there yet: it hatches from the egg
		var bs := BirthScene.new()
		bs.size = get_viewport_rect().size
		bs.level = level
		bs.finished.connect(func():
			bs.queue_free()
			level.companion.visible = true
			level.companion.global_position = level.hero.global_position + Vector2(-60, -150)
			level.companion.cheer()
			_open_card())
		add_child(bs)
		return
	var first := String(level.level_id) == "ch01_l1_a" and OS.get_environment("NO_INTRO") == ""
	if first and not FileAccess.file_exists("user://intro_seen_dev_disabled"):
		_story = StoryIntro.new()
		_story.size = get_viewport_rect().size
		_story.finished.connect(func():
			_story.queue_free()
			_story = null
			_open_card())
		add_child(_story)
	else:
		_open_card()


func _open_card() -> void:
	if OS.get_environment("NO_CARD") != "" or bool(level.data.get("l1", false)):
		return
	# TASK_21 group 2: the designed goal card (GoalCard) before the level; the level is paused until its play button
	var gc := GoalCard.new()
	gc.level_id = String(level.level_id)
	if _bot:
		gc.auto_close = 3.0                      # recorded robot runs
	gc.started.connect(func(): _card = null)
	_card = gc
	add_child(gc)


func _update_card(delta: float) -> void:
	if _card == null or _card is GoalCard:
		return
	_card_t += delta
	var fade_in := clampf(_card_t / 0.3, 0.0, 1.0)
	var fade_out := clampf((3.0 - _card_t) / 0.5, 0.0, 1.0)
	_card.modulate.a = minf(fade_in, fade_out)
	if _card_t >= 3.0:
		_card.queue_free()
		_card = null


# ------------------------------------------------------------- guide arrow
func _target() -> Node2D:
	if not level.has_key and level.key_node != null and is_instance_valid(level.key_node):
		return level.key_node
	return level.gate_node


func _update_arrow(delta: float) -> void:
	if hero.global_position.x > _best_x + 160.0:
		_best_x = hero.global_position.x
		_still = 0.0
	else:
		_still += delta
	var show: bool = _still > 10.0 and _card == null and not level._finished
	if show and _arrow == null:
		_arrow = Control.new()
		_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arrow.set_script(load("res://scripts/guide_arrow.gd"))
		add_child(_arrow)
	if _arrow != null:
		_arrow.set("target", _target())
		_arrow.set("shown", show)
		_arrow.set("level", level)
		if not show and _arrow.modulate.a <= 0.02:
			_arrow.queue_free()
			_arrow = null


# ------------------------------------------------------------- tutorial (first level, old part)
func _tut_steps() -> Array:
	return [
		{"id": "move", "text": "tut_move", "ready": func(): return true, "done": func(): return hero.global_position.x > _tut_x0 + 300.0, "target": func(): return null},
		{"id": "jump", "text": "tut_jump", "ready": func(): return true, "done": func(): return _jumped, "target": func(): return null},
		{"id": "dew", "text": "tut_dew", "ready": func(): return _near_group("dew", 700.0, true) != null, "done": func(): return level.dew > _tut_start_dew, "target": func(): return _near_group("dew", 700.0, true)},
		{"id": "spring", "text": "tut_spring", "ready": func(): return _near_group("spring", 900.0, true) != null, "done": func(): return hero.velocity.y < -1100.0, "target": func(): return _near_group("spring", 900.0, true)},
		{"id": "strike", "text": "tut_strike", "ready": func(): return _near_group("strikeable", 800.0, true) != null, "done": func(): return _struck, "target": func(): return _near_group("strikeable", 800.0, true)},
		{"id": "key", "text": "tut_key", "ready": func(): return not level.has_key and level.key_node != null and absf(level.key_node.global_position.x - hero.global_position.x) < 800.0, "done": func(): return level.has_key, "target": func(): return level.key_node},
		{"id": "gate", "text": "tut_gate", "ready": func(): return level.has_key, "done": func(): return level._finished, "target": func(): return level.gate_node},
	]

var _tut_x0 := 0.0
var _tut_steps_cache: Array = []


func _near_group(g: String, dist: float, ahead: bool) -> Node2D:
	var best: Node2D = null
	var bd := dist
	for n in get_tree().get_nodes_in_group(g):
		if not (n is Node2D) or not is_instance_valid(n):
			continue
		if n is Enemy and n.released:
			continue
		var dx: float = n.global_position.x - hero.global_position.x
		if (ahead and dx < -150.0) or absf(dx) > bd:
			continue
		bd = absf(dx)
		best = n
	return best


func _update_tutorial(delta: float) -> void:
	if bool(level.data.get("l1", false)):
		return
	if not (String(level.level_id) in TUT_LEVELS) or _card != null or (_story != null):
		return
	if _tut_steps_cache.is_empty():
		_tut_steps_cache = _tut_steps()
		_tut_x0 = hero.global_position.x
		_tut_start_dew = level.dew
		hero.jumped.connect(func(): _jumped = true)
	if hero.state == "jump" and hero.velocity.y < -200.0:
		_jumped = true
	if _tut_i >= _tut_steps_cache.size():
		if _tut_bubble != null:
			_tut_bubble.queue_free()
			_tut_bubble = null
		return
	var st: Dictionary = _tut_steps_cache[_tut_i]
	if level.text_busy():                       # TASK_26: the tutorial bubble waits for a banner / the companion's line
		if _tut_bubble != null:
			_tut_bubble.visible = false
		return
	if not (st.ready as Callable).call():
		if _tut_bubble != null:
			_tut_bubble.visible = false
		return
	_tut_t += delta
	if (st.done as Callable).call() or _tut_t > 14.0:
		_tut_i += 1
		_tut_t = 0.0
		if st.id == "dew":
			_tut_start_dew = level.dew
		return
	if _tut_bubble == null:
		_tut_bubble = PanelContainer.new()
		_tut_bubble.add_theme_stylebox_override("panel", _style(0.88))
		var vb := VBoxContainer.new()
		_tut_bubble.add_child(vb)
		var who := _lbl(21)
		who.text = Strings.t("speaker_grandfather")
		who.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
		vb.add_child(who)
		_tut_label = _lbl(29)
		_tut_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tut_label.custom_minimum_size.x = 560.0
		vb.add_child(_tut_label)
		var skip := _lbl(20)
		skip.text = Strings.t("tut_skip")
		skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
		vb.add_child(skip)
		_tut_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
		_tut_bubble.gui_input.connect(func(ev):
			if ev is InputEventMouseButton or ev is InputEventScreenTouch:
				_tut_t = 99.0)
		add_child(_tut_bubble)
	_tut_bubble.visible = true
	_tut_label.text = Strings.t(String(st.text))
	_tut_bubble.reset_size()
	var cv := get_viewport().get_canvas_transform()
	var sp: Vector2 = cv * (hero.global_position + Vector2(0, -260))
	_tut_bubble.position = Vector2(clampf(sp.x - _tut_bubble.size.x * 0.5, 10.0, get_viewport_rect().size.x - _tut_bubble.size.x - 10.0), clampf(sp.y - _tut_bubble.size.y, _goal.position.y + _goal.size.y + 14.0, 600.0))
	_tut_bubble.modulate.a = minf(1.0, _tut_t * 4.0)
	queue_redraw()


func _draw() -> void:
	if (_bot and OS.get_environment("FORCE_UI") == "") or _tut_i >= _tut_steps_cache.size() or _tut_bubble == null or not _tut_bubble.visible:
		return
	var tg: Variant = (_tut_steps_cache[_tut_i].target as Callable).call()
	if tg == null or not is_instance_valid(tg):
		return
	# the highlight: a pulsing ring around the thing the step is about
	var sp: Vector2 = get_viewport().get_canvas_transform() * (tg as Node2D).global_position + Vector2(0, -60)
	var pulse := 0.5 + 0.5 * sin(_ring_t * 5.0)
	draw_arc(sp, 54.0 + 8.0 * pulse, 0.0, TAU, 40, Color(1.0, 0.9, 0.5, 0.35 + 0.4 * pulse), 5.0)
	draw_arc(sp, 70.0 + 10.0 * pulse, 0.0, TAU, 40, Color(1.0, 0.9, 0.5, 0.15), 3.0)


## The icons of the start card: the time key and the gate.
class CardIcons extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var key_c := c + Vector2(-70, 0)
		draw_circle(key_c + Vector2(-14, 0), 13.0, Color(1.0, 0.82, 0.3))
		draw_circle(key_c + Vector2(-14, 0), 6.0, Color(0.1, 0.14, 0.12, 0.9))
		draw_rect(Rect2(key_c + Vector2(-2, -3), Vector2(36, 7)), Color(1.0, 0.82, 0.3))
		draw_rect(Rect2(key_c + Vector2(22, 3), Vector2(6, 12)), Color(1.0, 0.82, 0.3))
		draw_rect(Rect2(key_c + Vector2(12, 3), Vector2(6, 9)), Color(1.0, 0.82, 0.3))
		draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), Color(1, 1, 1, 0.6), 3.0)
		draw_line(c + Vector2(4, -7), c + Vector2(12, 0), Color(1, 1, 1, 0.6), 3.0)
		draw_line(c + Vector2(4, 7), c + Vector2(12, 0), Color(1, 1, 1, 0.6), 3.0)
		var g := c + Vector2(70, 8)
		var arch := PackedVector2Array()
		arch.append(g + Vector2(-26, 28))
		arch.append(g + Vector2(-26, -8))
		for i in 11:
			var a := PI + PI * float(i) / 10.0
			arch.append(g + Vector2(cos(a) * 26.0, -8.0 + sin(a) * 26.0))
		arch.append(g + Vector2(26, 28))
		draw_polyline(arch, Color(0.55, 0.9, 1.0), 5.0)
		draw_circle(g + Vector2(0, 10), 8.0, Color(0.55, 0.9, 1.0, 0.5))


## The story: three panels (a tap goes on), the text from strings_fa.json (docs/SCENARIO.md layer 1).
class StoryIntro extends Control:
	signal finished
	var _i := 0
	var _t := 0.0
	var _bg: TextureRect
	var _text: Label
	var _tap: Label
	const BGS := ["res://art/world/envA_new_L1.png", "res://art/world/envA_new_L3.png", "res://art/world/envA_old_L3.png"]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
		_bg = TextureRect.new()
		_bg.size = size
		_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg)
		var shade := ColorRect.new()
		shade.size = size
		shade.color = Color(0.02, 0.05, 0.07, 0.55)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		var view := get_viewport_rect().size
		var panel := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.16, 0.14, 0.7)
		sb.border_color = Color(1, 1, 1, 0.5)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(24)
		sb.content_margin_left = 34
		sb.content_margin_right = 34
		sb.content_margin_top = 22
		sb.content_margin_bottom = 22
		panel.add_theme_stylebox_override("panel", sb)
		_text = Label.new()
		_text.add_theme_font_size_override("font_size", 30)
		_text.add_theme_color_override("font_color", Color("fff6dc"))
		_text.add_theme_constant_override("outline_size", 6)
		_text.add_theme_color_override("font_outline_color", Color("2a1d12"))
		GameFont.style(_text, "body")
		_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text.custom_minimum_size = Vector2(760, 0)
		var vb := VBoxContainer.new()
		panel.add_child(vb)
		vb.add_child(_text)
		_tap = Label.new()
		_tap.add_theme_font_size_override("font_size", 17)
		_tap.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
		_tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(_tap)
		add_child(panel)
		panel.position = Vector2(view.x * 0.5 - 430.0, view.y - 330.0)
		_show()

	func _show() -> void:
		_bg.texture = load(BGS[_i]) if ResourceLoader.exists(BGS[_i]) else null
		_text.text = Strings.t("ch01.intro.%d" % (_i + 1))
		Snd.voice_stop()
		Snd.voice("ch01.intro.%d" % (_i + 1))
		_tap.text = Strings.t("story_tap") + "   (%s/۳)" % "۱۲۳"[_i]
		_t = 0.0

	func _process(delta: float) -> void:
		_t += delta

	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			if _t < 0.25:
				return
			_i += 1
			if _i >= 3:
				get_tree().paused = false
				finished.emit()
			else:
				_show()


## The birth of Tikkit (TASK_17-ب, ~6 s, a tap skips it): Arsam finds the glowing egg in the silent forest; it trembles, cracks,
## and Tikkit hatches. The egg pictures are the fox egg of art/ch01_items/fox_egg (the nearest art that exists; CC57 asks for Tikkit's own).
class BirthScene extends Control:
	signal finished
	var level: Node2D
	var _t := 0.0
	var _done := false
	var _tex := {}
	var _line: Label
	var _said1 := false
	var _said2 := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		for n in ["egg", "egg_cracked", "egg_rays", "egg_hatching", "egg_halves", "nest_empty"]:
			_tex[n] = load("res://art/ch01_items/fox_egg/%s.png" % n)
		_line = Label.new()
		_line.add_theme_font_size_override("font_size", 30)
		_line.add_theme_color_override("font_color", Color("fff6dc"))
		_line.add_theme_constant_override("outline_size", 6)
		_line.add_theme_color_override("font_outline_color", Color("2a1d12"))
		GameFont.style(_line, "body")
		_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line.size = Vector2(size.x, 50)
		_line.position = Vector2(0, size.y - 120)
		add_child(_line)

	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_finish()

	func _finish() -> void:
		if not _done:
			_done = true
			finished.emit()

	func _process(delta: float) -> void:
		_t += delta
		_line.text = Strings.t("ch01.birth.1") if _t < 3.0 else Strings.t("ch01.birth.2")
		if not _said1:
			_said1 = true
			Snd.voice("ch01.birth.1")
		if _t >= 3.0 and not _said2:
			_said2 = true
			Snd.voice("ch01.birth.2")
			Snd.voice("ch01.birth.c1")
		if _t > 6.0:
			_finish()
		queue_redraw()

	func _draw() -> void:
		var a := clampf(minf(_t / 0.6, (6.0 - _t) / 0.6), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.07, 0.62 * a))
		var name := "egg"
		if _t > 1.8:
			name = "egg_cracked"
		if _t > 3.4:
			name = "egg_rays"
		if _t > 4.4:
			name = "egg_hatching"
		if _t > 5.3:
			name = "egg_halves"
		var t: Texture2D = _tex[name]
		var h := size.y * 0.5
		var w := h * float(t.get_width()) / float(t.get_height())
		var shake := sin(_t * 55.0) * 4.0 * clampf((_t - 1.0) / 1.0, 0.0, 1.0) * (1.0 if _t < 4.4 else 0.0)
		var pulse := 1.0 + 0.03 * sin(_t * 6.0)
		draw_set_transform(Vector2(size.x * 0.5 + shake, size.y * 0.58), 0.0, Vector2(pulse, pulse))
		draw_texture_rect(t, Rect2(-w * 0.5, -h * 0.5, w, h), false, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)
		var glow := clampf((_t - 3.0) / 2.5, 0.0, 1.0)
		draw_circle(Vector2(size.x * 0.5, size.y * 0.5), 150.0 + 90.0 * glow, Color(1, 0.9, 0.5, 0.12 * glow * a))
