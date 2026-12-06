class_name ChapterEnd
extends CanvasLayer
## End of chapter 1: three painted panels (E1 the green heart, E2 the colour returns to the village, E3 the tower), soft fades,
## a tap skips to the next one. The art (art/ch01_end, keyed from art_in/ch01/story) sits on the game's own painted backgrounds
## (art/world); the green heart, the colour wave and the tower glow are effects made here. Text only from strings_fa.json.
## Afterwards `done` fires (the caller shows the "chapter finished" result screen).

signal done

const SIZE := Vector2(1680, 944)
const HOLD := 6.5                          ## seconds a panel stays when nobody taps
const FADE := 0.9
var _s: Control
var _panel: Control
var _skip := false
var _fx: Array = []
var _t := 0.0
var _sfx_tick := false


static var _soft_cache := {}


## a round soft light: white, alpha falling off from the centre (`core` = how much of the radius stays bright)
static func _soft(core := 0.0) -> Texture2D:
	if _soft_cache.has(core):
		return _soft_cache[core]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
			var a := 1.0 - smoothstep(core, 1.0, d)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	var t := ImageTexture.create_from_image(img)
	_soft_cache[core] = t
	return t


static func _add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE)
	var hot := UI.hot(_s, Rect2(Vector2.ZERO, SIZE), func(): _skip = true)
	hot.z_index = 100
	_run()


func _process(delta: float) -> void:
	_t += delta
	for n in _fx:
		if is_instance_valid(n):
			n.queue_redraw()


func _cover(parent: Node, name: String, tint := Color.WHITE) -> TextureRect:
	var t: Texture2D = load("res://art/world/%s.png" % name)
	var k := maxf(SIZE.x / t.get_width(), SIZE.y / t.get_height())
	var sz := Vector2(t.get_width(), t.get_height()) * k
	var r := UI.picture(parent as Control, t, Rect2((SIZE - sz) * 0.5, sz))
	r.modulate = tint
	return r


## a far/near scenery band, as wide as the stage, its bottom edge `below` px under the stage bottom
func _band(parent: Node, name: String, tint := Color.WHITE, below := 40.0) -> TextureRect:
	var t: Texture2D = load("res://art/world/%s.png" % name)
	var k := SIZE.x / t.get_width()
	var sz := Vector2(t.get_width(), t.get_height()) * k
	var r := UI.picture(parent as Control, t, Rect2(0, SIZE.y - sz.y + below, sz.x, sz.y))
	r.modulate = tint
	return r


func _art(parent: Node, name: String) -> TextureRect:
	return UI.picture(parent as Control, load("res://art/ch01_end/%s.png" % name), Rect2(Vector2.ZERO, SIZE))


func _caption(parent: Control, key: String) -> void:
	var back := ColorRect.new()
	back.color = Color(0.04, 0.03, 0.1, 0.55)
	back.position = Vector2(0, 790)
	back.size = Vector2(SIZE.x, 120)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(back)
	UI.text(parent, Strings.t(key), Rect2(120, 796, SIZE.x - 240, 108), 44, Color("fff3d0"), 10)
	Snd.voice(key)
	var hint := UI.text(parent, Strings.t("ce_tap"), Rect2(SIZE.x - 470, 24, 440, 46), 26, Color(1, 1, 1, 0.75), 6)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _new_panel() -> Control:
	if _panel != null:
		_panel.queue_free()
	_fx.clear()
	_panel = Control.new()
	_panel.size = SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	_s.add_child(_panel)
	_s.move_child(_panel, 0)
	return _panel


func _wait(sec: float) -> void:
	_skip = false
	var left := sec
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		left -= get_process_delta_time()
	_skip = false


func _fade(p: Control, to: float, sec := FADE) -> void:
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", to, sec)
	await tw.finished


func _run() -> void:
	await _e1()
	await _e2()
	await _e3()
	done.emit()
	queue_free()


# ---------------------------------------------------------------- E1: the green heart between Antlerion and the hero
func _e1() -> void:
	var p := _new_panel()
	_cover(p, "envE_L0", Color(0.8, 0.82, 0.78))
	_band(p, "envE_L1", Color(0.62, 0.66, 0.58), 120.0)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.08, 0.05, 0.28)
	shade.size = SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(shade)
	_art(p, "e1")
	var hf := HeartFx.new()
	hf.centre = Vector2(955, 560)
	hf.rise = 90.0
	hf.start_t = _t
	hf.size = SIZE
	hf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hf)
	_fx.append(hf)
	_caption(p, "ch01.end.1")
	await _fade(p, 1.0)
	_sfx("heart")
	await _wait(HOLD)
	await _fade(p, 0.0)


# ---------------------------------------------------------------- E2: the new green spreads over the grey village (a colour mask, not a still picture)
func _e2() -> void:
	var p := _new_panel()
	_cover(p, "envA_new_L0")
	_band(p, "envA_new_L1", Color.WHITE, 40.0)
	var reveal := Control.new()                 # the coloured world, clipped to the part the wave has crossed
	reveal.clip_contents = true
	reveal.size = Vector2(0, SIZE.y)
	reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(reveal)
	_cover(reveal, "envA_old_L0")
	_band(reveal, "envA_old_L1", Color.WHITE, 40.0)
	var wave := WaveFx.new()
	wave.size = SIZE
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(wave)
	_fx.append(wave)
	_art(p, "e2")
	_caption(p, "ch01.end.2")
	await _fade(p, 1.0)
	_sfx("wave")
	var tw := create_tween()
	tw.tween_method(func(x: float):
		reveal.size.x = x
		wave.edge = x, -260.0, SIZE.x + 260.0, HOLD - 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(HOLD)
	tw.kill()
	reveal.size.x = SIZE.x
	await _fade(p, 0.0)


# ---------------------------------------------------------------- E3: dusk, the tower with its first heart lit; at the end the tick-tock from the shore
func _e3() -> void:
	var p := _new_panel()
	_cover(p, "envE_L0", Color(0.85, 0.62, 0.55))
	_band(p, "envA_new_L1", Color(0.5, 0.34, 0.3), 140.0)
	_art(p, "e3")
	var hf := HeartFx.new()
	hf.centre = Vector2(1198, 172)
	hf.glow_only = true
	hf.start_t = _t
	hf.size = SIZE
	hf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hf)
	_fx.append(hf)
	_caption(p, "ch01.end.3")
	await _fade(p, 1.0)
	_sfx("heart")
	await _wait(HOLD * 0.55)
	_sfx("tick")
	await _wait(HOLD * 0.6)
	await _fade(p, 0.0, 1.2)


func _sfx(name: String) -> void:
	match name:
		"heart":
			Snd.play("heart")
		"wave":
			Snd.play("free")
		"tick":
			Snd.play("tick", -8.0)                       # the tick-tock from the shore, far away and soft


## the green glowing heart: it grows between the two, pulses, throws light motes; `glow_only` = just the pulsing light over a painted heart
class HeartFx extends Control:
	var centre := Vector2.ZERO
	var rise := 0.0
	var glow_only := false
	var start_t := 0.0
	var _t0 := -1.0

	static func heart(c: Vector2, sc: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0
			var x := 16.0 * pow(sin(a), 3.0)
			var y := -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
			pts.append(c + Vector2(x, y) * sc)
		return pts

	func _draw() -> void:
		if _t0 < 0.0:
			_t0 = Time.get_ticks_msec() * 0.001
		var t := Time.get_ticks_msec() * 0.001 - _t0
		var grow := smoothstep(0.0, 2.0, t)
		var pulse := 1.0 + 0.07 * sin(t * 4.2)
		var soft: Texture2D = ChapterEnd._soft(0.3)
		var mat := ChapterEnd._add_mat()
		material = mat
		var c := centre + Vector2(0, -rise * grow)
		if glow_only:
			var g := 0.65 + 0.35 * sin(t * 3.0)
			draw_texture_rect(soft, Rect2(c - Vector2(150, 150), Vector2(300, 300)), false, Color(0.5, 1.0, 0.35, 0.55 * g * grow))
			draw_texture_rect(soft, Rect2(c - Vector2(60, 60), Vector2(120, 120)), false, Color(0.8, 1.0, 0.6, 0.6 * g))
			return
		var s := (3.2 + 1.2 * grow) * pulse
		draw_texture_rect(soft, Rect2(c - Vector2(330, 330) * grow, Vector2(660, 660) * grow), false, Color(0.35, 1.0, 0.3, 0.55))
		draw_colored_polygon(heart(c, s * 1.18), Color(0.3, 0.95, 0.25, 0.35 * grow))
		draw_colored_polygon(heart(c, s), Color(0.28, 0.82, 0.22, 0.95 * grow))
		draw_colored_polygon(heart(c + Vector2(-2, -4), s * 0.72), Color(0.6, 1.0, 0.4, 0.9 * grow))
		draw_colored_polygon(heart(c + Vector2(-4, -8), s * 0.36), Color(0.95, 1.0, 0.8, 0.9 * grow))
		for i in 14:                               # light motes that drift up and away
			var ph := fmod(t * 0.35 + i * 0.137, 1.0)
			var a := i * 2.399
			var q := c + Vector2(cos(a) * (40.0 + 150.0 * ph), -sin(a * 0.7) * 30.0 - 260.0 * ph)
			draw_texture_rect(soft, Rect2(q - Vector2(14, 14), Vector2(28, 28)), false, Color(0.7, 1.0, 0.5, (1.0 - ph) * grow * 0.9))


## the leading edge of the colour wave: a soft green glow band with a wavy, spark-flecked rim
class WaveFx extends Control:
	var edge := -260.0

	func _draw() -> void:
		var soft: Texture2D = ChapterEnd._soft(0.2)
		material = ChapterEnd._add_mat()
		if edge <= -250.0:
			return
		var t := Time.get_ticks_msec() * 0.001
		for i in 24:
			var y := (i + 0.5) * size.y / 24.0
			var x := edge + 26.0 * sin(y * 0.018 + t * 2.4) + 14.0 * sin(y * 0.05 - t * 3.1)
			draw_texture_rect(soft, Rect2(Vector2(x - 120, y - 120), Vector2(240, 240)), false, Color(0.4, 1.0, 0.35, 0.28))
		for i in 18:
			var ph := fmod(t * 0.6 + i * 0.173, 1.0)
			var y := fmod(i * 197.0, size.y)
			var q := Vector2(edge - 160.0 * ph + 20.0 * sin(i), y - 60.0 * ph)
			draw_texture_rect(soft, Rect2(q - Vector2(10, 10), Vector2(20, 20)), false, Color(0.8, 1.0, 0.55, 1.0 - ph))
