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
