class_name V4
extends RefCounted
## The «Clockwork Forest» interface kit (TASK_29, art/ui/v4 made by tools/build_ui_v4.py): pictures, stretchable plates and
## frames, glossy buttons with their icon, and the small life they all have (shine sweep, pulse, press, swaying, additive glow).

const DIR := "res://art/ui/v4/%s.png"
const SHINE := """shader_type canvas_item;
uniform float period = 4.5;
uniform float offset = 0.0;
void fragment() {
	float p = fract(TIME / period + offset) * 4.0 - 0.6;
	float d = abs(UV.x + UV.y * 0.35 - p);
	COLOR.rgb += vec3(0.42, 0.38, 0.26) * smoothstep(0.16, 0.0, d) * COLOR.a;
}
"""
## the foot stays, the tips move (hang = 1: the top stays, the ends move)
const SWAY := """shader_type canvas_item;
uniform float amp = 10.0;
uniform float speed = 1.5;
uniform float phase = 0.0;
uniform float hang = 0.0;
void vertex() {
	float k = mix(1.0 - UV.y, UV.y, hang);
	VERTEX.x += (sin(TIME * speed + phase) + 0.35 * sin(TIME * speed * 2.3 + phase * 1.7)) * amp * k;
}
"""

static var _shaders := {}


static func tex(name: String) -> Texture2D:
	return load(DIR % name)


static func painting(name: String) -> Texture2D:
	return load("res://art/ui/v4/%s.jpg" % name)


static func shader(code: String, params := {}) -> ShaderMaterial:
	if not _shaders.has(code):
		var sh := Shader.new()
		sh.code = code
		_shaders[code] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[code]
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


## A picture of the kit, `width` wide (its own proportions), centred on `at`; its pivot is its centre.
static func pic(parent: Node, name: String, at: Vector2, width: float) -> TextureRect:
	var t := tex(name)
	var size := t.get_size() * (width / t.get_width())
	var p := TextureRect.new()
	p.texture = t
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_SCALE
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.position = at - size * 0.5
	p.size = size
	p.pivot_offset = size * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


## A picture fitted inside a box (never stretched out of shape).
static func fit(parent: Node, name: String, box: Rect2) -> TextureRect:
	var s := tex(name).get_size()
	var k := minf(box.size.x / s.x, box.size.y / s.y)
	return pic(parent, name, box.get_center(), s.x * k)


## A long plate (name plates, the coin bar): the ends keep their shape, only the middle grows.
static func plate(parent: Node, r: Rect2, name := "plate_s") -> NinePatchRect:
	var t := tex(name)
	var k := r.size.y / t.get_height()
	var n := NinePatchRect.new()
	n.texture = t
	n.patch_margin_left = int(t.get_width() * 0.27)
	n.patch_margin_right = n.patch_margin_left
	n.position = r.position
	n.size = Vector2(maxf(r.size.x / k, n.patch_margin_left * 2.0), t.get_height())
	n.scale = Vector2(r.size.x / n.size.x, k)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	return n


## A window frame stretched to `r`; `k` is the size of its border against the sheet.
static func frame(parent: Node, r: Rect2, name := "f_wide", k := 1.0) -> NinePatchRect:
	var t := tex(name)
	var n := NinePatchRect.new()
	n.texture = t
	var m := int(minf(t.get_width(), t.get_height()) * 0.27)
	n.patch_margin_left = m
	n.patch_margin_right = m
	n.patch_margin_top = m
	n.patch_margin_bottom = m
	n.position = r.position
	n.size = r.size / k
	n.scale = Vector2(k, k)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	return n


## The green title ribbon with its words.
static func ribbon(parent: Control, value: String, at: Vector2, width: float, size := 52) -> Control:
	var r := pic(parent, "f_ribbon", at, width)
	var h := r.size.y
	var l := UI.text(r, value, Rect2(width * 0.14, h * 0.1, width * 0.72, h * 0.52), size, Color("fff0b8"), 12)
	GameFont.style(l, "title")
	return r


## TASK_30 row 8: the scene-name banner as a 3-slice (art/ui/v4/f_banner_l|m|r, tools/build_banner.py): two leafy ends that never change and
## a dead-flat middle that stretches with the words. One line, centred, never smaller than `size`; the whole banner is `h` tall and centred
## on `at`. Returns the root (a Control of the banner's size, positioned so the band is centred on `at`).
## the text box top, as a share of the ribbon height: puts the words on the middle of the green band (TASK_35 row 1)
const BANNER_TEXT_Y := -0.015

static func banner(parent: Control, value: String, at: Vector2, h := 84.0, size := 30, min_width := 0.0, max_width := 0.0) -> Control:
	var tl := tex("f_banner_l")
	var k := h / float(tl.get_height())
	var cw := float(tl.get_width()) * k                          # one end cap
	var core := cw * 0.5 + 26.0                                  # medallion + leaves, then 26 px of air before the words
	var text_w := GameFont.font("black").get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 2.0 * maxf(5.0, size * 0.16)
	var min_size := maxi(14, int(roundf(0.4 * size)))
	# TASK_35 row 1: a long text shrinks (down to 40%) until the whole ribbon fits max_width, never cut off
	while max_width > 0.0 and 2.0 * core + text_w > max_width and size > min_size:
		size -= 1
		text_w = GameFont.font("black").get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 2.0 * maxf(5.0, size * 0.16)
	var total := maxf(maxf(2.0 * core + text_w, 2.0 * cw + 40.0), min_width)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(total, h)
	root.position = at - Vector2(total * 0.5, h * 0.2)           # the band (not the tails below it) is what is centred on `at`
	parent.add_child(root)
	for part in [["f_banner_m", cw - 3.0, total - 2.0 * cw + 6.0], ["f_banner_l", 0.0, cw], ["f_banner_r", total - cw, cw]]:
		var t := TextureRect.new()
		t.texture = tex(String(part[0]))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.position = Vector2(float(part[1]), 0.0)
		t.size = Vector2(float(part[2]), h)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(t)
	var l := UI.text(root, value, Rect2(core, h * BANNER_TEXT_Y, total - 2.0 * core, h * 0.32), size, Color("fff0b8"), 12)
	GameFont.style(l, "title", size)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return root


## The clockmaker's workshop behind a screen, with dust drifting in its lamp light.
static func backdrop(s: Control, size: Vector2, dim := 1.0, name := "hero_bg") -> void:
	var k := maxf(size.x / 1680.0, size.y / 944.0)
	var bg := UI.picture(s, painting(name), Rect2((size - Vector2(1680, 944) * k) * 0.5, Vector2(1680, 944) * k))
	bg.modulate = Color(dim, dim, dim * 1.04)
	var m := Motes.new()
	m.area = size
	s.add_child(m)


## Back (the leaf button) on the left, coins and diamonds, the gear. Returns [coins label, diamonds label].
static func topbar(s: Control, host: Node, on_back: Callable, gear := true, width := 1680.0) -> Array:
	button(s, "f_close", Vector2(96, 78), 112.0, "", on_back)
	var out: Array = []
	var x := width - 600.0
	for what in ["i_coin", "i_gem"]:
		plate(s, Rect2(x + 26, 46, 190, 64))
		out.append(UI.text(s, UI.fa(Economy.coins() if what == "i_coin" else Economy.diamonds()), Rect2(x + 76, 46, 120, 64), 32, Color("fff3d0"), 6))
		fit(s, what, Rect2(x, 36, 84, 84))
		x += 232.0
	if gear:
		var g := button(s, "b_purple", Vector2(width - 82, 80), 124.0, "i_gear", func():
			var p := PauseMenu.new()
			p.settings_only = true
			host.add_child(p))
		spin(g.get_meta("icon"), 9.0)
	return out


static func glow(parent: Node, at: Vector2, width: float, alpha := 0.7) -> TextureRect:
	var g := pic(parent, "orb", at, width)
	g.material = additive()
	g.modulate.a = alpha
	return g


## turns for ever, once in `seconds`
static func spin(c: Control, seconds: float) -> void:
	var start := func():
		var tw := c.create_tween().set_loops()
		tw.tween_property(c, "rotation", TAU, seconds).from(0.0)
	if c.is_inside_tree():
		start.call()
	else:
		c.ready.connect(start)


## breathes for ever
static func pulse(c: Control, amount := 0.05, seconds := 1.4, wait := 0.0) -> void:
	var start := func():
		var tw := c.create_tween().set_loops()
		tw.tween_interval(wait)
		tw.tween_property(c, "scale", Vector2.ONE * (1.0 + amount), seconds * 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(c, "scale", Vector2.ONE, seconds * 0.5).set_trans(Tween.TRANS_SINE)
	if c.is_inside_tree():
		start.call()
	else:
		c.ready.connect(start)


## the gear ring round the chosen thing
static func chosen(parent: Control, at: Vector2, width: float) -> TextureRect:
	var r := pic(parent, "g_ring", at, width)
	spin(r, 7.0)
	return r


class Motes extends Control:
	var area := Vector2(1680, 944)
	var _t := 0.0
	var _bits: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 17
		for i in 22:
			var home := Vector2(rng.randf_range(0.0, area.x), rng.randf_range(0.0, area.y))
			var n := V4.pic(self, ["fly_c", "fly_d", "dust_a", "dust_b"][i % 4], home, rng.randf_range(16.0, 34.0))
			n.material = V4.additive()
			_bits.append([n, home, rng.randf_range(0.0, TAU)])

	func _process(delta: float) -> void:
		_t += delta
		for b in _bits:
			var n: Control = b[0]
			var ph: float = b[2]
			n.position = (b[1] as Vector2) + Vector2(sin(_t * 0.4 + ph) * 40.0, cos(_t * 0.55 + ph) * 30.0) - n.size * 0.5
			n.modulate.a = clampf(0.4 + 0.45 * sin(_t * 1.6 + ph * 3.0), 0.0, 1.0)


## A glossy button: the painted base (with a shine passing over it now and then), an optional icon, optional words.
## Returns the holder; its pivot is the middle, it sinks while held. Meta "icon" is the icon picture (to move it).
static func button(parent: Control, base: String, at: Vector2, width: float, icon := "", on_press := Callable(), label := "", font := 40, shine_at := 0.0) -> Control:
	var t := tex(base)
	var size := t.get_size() * (width / t.get_width())
	var holder := Control.new()
	holder.position = at - size * 0.5
	holder.size = size
	holder.pivot_offset = size * 0.5
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var face := pic(holder, base, size * 0.5, width)
	face.material = shader(SHINE, {"offset": shine_at})
	var wide := size.x > size.y * 1.4
	if icon != "" and label != "":
		holder.set_meta("icon", fit(holder, icon, Rect2(size.x * 0.70, size.y * 0.2, size.x * 0.18, size.y * 0.58)))
		UI.text(holder, label, Rect2(size.x * 0.1, size.y * 0.16, size.x * 0.6, size.y * 0.66), font, Color("fff8e0"), 14)
	elif icon != "":
		holder.set_meta("icon", fit(holder, icon, Rect2(size * 0.19, size * 0.62)))
	elif label != "":
		UI.text(holder, label, Rect2(size.x * 0.08, size.y * (0.16 if wide else 0.2), size.x * 0.84, size.y * (0.66 if wide else 0.6)), font, Color("fff8e0"), 12)
	if on_press.is_valid():
		var h := UI.hot(parent, Rect2(holder.position + size * 0.06, size * 0.88), on_press)
		h.button_down.connect(func():
			holder.set_meta("held", true)
			holder.scale = Vector2.ONE * 0.92
			holder.modulate = Color(0.82, 0.82, 0.82))
		h.button_up.connect(func():
			holder.remove_meta("held")
			holder.scale = Vector2.ONE
			holder.modulate = Color.WHITE)
		holder.set_meta("hot", h)
	return holder
