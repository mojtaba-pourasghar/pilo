class_name WorldLayers
extends Node
## The painted world behind and in front of the path (TASK_08 item 1, docs/CHAPTER_01_ART_ANIMATION_VFX §1.2):
##   L0 sky (almost still) -> L1 far forest (0.2) -> L3 middle scene (0.42) -> [the path, x1] -> L6 foreground (1.15)
## Every environment of the level has its own four painted layers (art/world/<env>_L0/L1/L3/L6.png, built by
## tools/build_world.py). Where the level passes from one environment to the next the layers cross-fade over FADE
## px of camera travel (about 1.2 s at running speed). The layers repeat left/right seamlessly, so
## no seam shows (cross-faded ends, see tools/build_world.py). The foreground only ever shows in the top and bottom bands of the screen: never over the path.
## A dark environment (cave) also gets a vignette. Screen-space drawing: independent of the camera zoom.

const FADE := 900.0                   ## ~1.1 s at running speed: the change happens behind a zone mouth (ZoneMouth) and the dark dip
const DIR := "res://art/world/%s_%s.png"
## per layer: [canvas layer, x factor, y factor, scale (of the screen height), bottom (of the screen height)]
const LAYERS := {
	"L0": [-30, 0.04, 0.02, 1.08, 1.04],
	"L1": [-29, 0.18, 0.10, 0.80, 0.80],
	"L3": [-28, 0.42, 0.26, 0.98, 0.99],
	"L6": [6, 1.15, 0.0, 1.12, 1.06],
}
const DARK := {"envB": 0.62, "l1_cage": 0.5, "l1_night": 0.3, "l1_trunk": 0.28, "l1_k2_hollow": 0.5}           ## vignette strength of dark environments
## The far and middle layers of a dark environment are dimmed and desaturated so the hero stands out from them
## (TASK_09 item 2): [brightness, desaturation]. The sky and the foreground keep their painting.
const DIM := {"envB": [0.78, 0.30]}

var zones: Array = []                  ## [[x from (world px), env name], ...] sorted by x
var cam: Camera2D
var ref_y := 0.0                       ## camera y where the vertical offset is zero (the level's start)
var steady := false                    ## Q177: a tall part (a shaft, a crown): the paintings never slide off the screen, however high he climbs
var _strips := {}                      ## env -> {layer: Strip}
var _vignette: Vignette
var _dip: ColorRect
var weights := {}                      ## env -> 0..1 (also read by the level, e.g. for the ground tint)


func _ready() -> void:
	var envs: Array = []
	for z in zones:
		if not envs.has(String(z[1])):
			envs.append(String(z[1]))
	var canvases := {}
	for key in LAYERS:
		var cl := CanvasLayer.new()
		cl.layer = int(LAYERS[key][0])
		add_child(cl)
		canvases[key] = cl
	for env in envs:
		_strips[env] = {}
		if FileAccess.file_exists(SceneKit.path_of(env)):
			_build_kit(env, canvases)
			continue
		for key in LAYERS:
			var path := DIR % [env, key]
			if not ResourceLoader.exists(path) or ((Quality.low or (String(env).begins_with("l1_") and not String(env).begins_with("l1_k2_"))) and key == "L6"):
				continue                      # low quality: no foreground layer
			var s := Strip.new()
			s.tex = load(path)
			s.cfg = LAYERS[key]
			if String(env).begins_with("l1_") and key == "L0":
				s.cfg = [-30, 0.10, 0.05, 1.12, 1.07]       # level 1's far picture is a whole painted scene: it drifts a little more
			s.fore = key == "L6"
			s.steady = steady
			s.mirror = String(env).begins_with("l1_k2_")       # (one painting per layer, not seamless: every other repeat is mirrored so no seam shows)
			s.sway = env == "l1_pond" and key == "L3"
			s.breeze = (key == "L3" or key == "L1") and env in ["l1_dawn", "l1_dusk", "l1_mdawn", "l1_garden", "l1_trunk", "l1_grey", "l1_k2_canopy", "l1_k2_fall", "l1_k2_hollow"] or (steady and env == "l1_night" and (key == "L3" or key == "L1"))
			s.modulate.a = 0.0
			if DIM.has(env) and (key == "L1" or key == "L3"):
				s.dim = DIM[env]
			canvases[key].add_child(s)
			_strips[env][key] = s
		if steady and env == "l1_night":                 # (rule 22: the night garden breathes too)
			var fl := Fireflies.new()
			canvases["L3"].add_child(fl)
			_strips[env]["flies"] = fl
	var vl := CanvasLayer.new()
	vl.layer = 5
	add_child(vl)
	_vignette = Vignette.new()
	vl.add_child(_vignette)
	# the dip: while the world behind changes (a border of two zones) it goes dark, and light again on the other side
	var dl := CanvasLayer.new()
	dl.layer = -20
	add_child(dl)
	_dip = ColorRect.new()
	_dip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dip.color = Color(0.01, 0.02, 0.04, 0.0)
	dl.add_child(_dip)
	_update()


## TASK_27: an environment with a scene kit is assembled from parts (no painted full pictures).
func _build_kit(env: String, canvases: Dictionary) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SceneKit.path_of(env)))
	var sky := SceneKit.new()
	sky.sky = data.sky
	canvases["L0"].add_child(sky)
	_strips[env]["sky"] = sky
	var n := 0
	for layer in data.layers:
		var k := SceneKit.new()
		k.cfg = layer
		k.kit = data.kit
		canvases["L0" if float(layer.factor) < 0.15 else ("L1" if float(layer.factor) < 0.35 else "L3")].add_child(k)
		_strips[env]["k%d" % n] = k
		n += 1


func _process(_delta: float) -> void:
	_update()


## Weight of each environment at world x: 1 inside its zone, cross-fading over FADE px around each border.
func weights_at(x: float) -> Dictionary:
	var w := {}
	for z in zones:
		w[String(z[1])] = 0.0
	for i in zones.size():
		var start: float = -INF if i == 0 else float(zones[i][0])
		var stop: float = INF if i == zones.size() - 1 else float(zones[i + 1][0])
		var a := 1.0
		if start > -INF:
			a = minf(a, smoothstep(start - FADE * 0.5, start + FADE * 0.5, x))
		if stop < INF:
			a = minf(a, 1.0 - smoothstep(stop - FADE * 0.5, stop + FADE * 0.5, x))
		var e := String(zones[i][1])
		w[e] = maxf(float(w[e]), a)
	return w


func _update() -> void:
	if cam == null:
		return
	var cx := cam.get_screen_center_position().x
	var cy := cam.get_screen_center_position().y - ref_y
	weights = weights_at(cx)
	var dark := 0.0
	for env in _strips:
		var w: float = weights.get(env, 0.0)
		dark += w * float(DARK.get(env, 0.0))
		for key in _strips[env]:
			var s: Node2D = _strips[env][key]
			s.visible = w > 0.005
			s.modulate.a = w
			s.cam = Vector2(cx, cy)
			s.queue_redraw()
	_vignette.k = dark
	var dip := 0.0
	var wood := false                    # TASK_30 row 6: into and out of the hollow trunk the dip is a light, warm wood shade
	for i in range(1, zones.size()):
		var d := absf(cx - float(zones[i][0])) / (FADE * 0.5)
		var here := 1.0 - smoothstep(0.0, 1.0, d)
		if here > dip:
			dip = here
			wood = String(zones[i][1]) == "l1_trunk" or String(zones[i - 1][1]) == "l1_trunk"
	_dip.color = Color(0.2, 0.11, 0.03, dip * 0.2) if wood else Color(0.01, 0.02, 0.04, dip * 0.38)


## Painted fireflies wandering through the night between the trees and the path, each breathing its own light.
class Fireflies extends Node2D:
	var cam := Vector2.ZERO
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta

	func _draw() -> void:
		var view := get_viewport_rect().size
		var span := view.x + 200.0
		for i in 30:
			var a := float(i) * 2.399
			var x := fposmod(i * 173.0 - cam.x * 0.45 + 46.0 * sin(_t * 0.37 + a) + 14.0 * sin(_t * 1.3 + a * 2.0), span) - 100.0
			var y := view.y * (0.2 + 0.52 * fposmod(i * 0.618, 1.0)) + 26.0 * sin(_t * 0.53 + a * 1.7)
			var lit := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(_t * (0.9 + 0.1 * (i % 5)) + a * 3.0), 2.0)
			var r := 40.0 + 16.0 * (i % 3)
			KitArt.glow(self, Vector2(x, y), r, Color(0.95, 0.9, 0.45, 0.5 * lit))
			KitArt.mid(self, "bee_a" if i % 2 == 0 else "bee_b", Vector2(x, y), 20.0 + 4.0 * (i % 3), Color(1, 1, 1, 0.5 + 0.5 * lit), 0.0, i % 4 < 2)


## One painted layer drawn across the screen, repeated with every second copy mirrored.
class Strip extends Node2D:
	var tex: Texture2D
	var cfg: Array
	var fore := false
	var sway := false                       ## the islands and reeds of the pond ride the water (Q54)
	var mirror := false                     ## TASK_40 row 5: alternate repeats are mirrored (the three painted spaces of key 2)
	var breeze := false                     ## TASK_38 row 3: the tree tops and plants of an outdoor painting move in the wind
	var dim: Array = []
	var steady := false
	var cam := Vector2.ZERO

	func _ready() -> void:
		if fore:
			var m := ShaderMaterial.new()
			m.shader = WorldLayers.fore_shader()
			material = m
		elif sway:
			var m3 := ShaderMaterial.new()
			m3.shader = WorldLayers.sway_shader()
			material = m3
		elif breeze:
			Living.sway(self, 5.0, 0.8, 1.0)
		elif not dim.is_empty():
			var m2 := ShaderMaterial.new()
			m2.shader = WorldLayers.dim_shader()
			m2.set_shader_parameter("mul", float(dim[0]))
			m2.set_shader_parameter("desat", float(dim[1]))
			material = m2

	func _draw() -> void:
		if tex == null:
			return
		var view := get_viewport_rect().size
		var s: float = view.y * float(cfg[3]) / tex.get_height()
		var w: float = tex.get_width() * s
		var h: float = tex.get_height() * s
		var dy: float = cam.y * float(cfg[2])
		if steady:
			var room: float = view.y * (float(cfg[4]) - 1.0 if dy > 0.0 else float(cfg[3]) - float(cfg[4])) if float(cfg[2]) < 0.06 else view.y * 0.1
			dy = room * 0.98 * tanh(dy / maxf(room, 1.0))
		var bottom: float = view.y * float(cfg[4]) - dy
		# the pictures are made seamless left-right by tools/build_world.py (cross-faded ends): plain repeat
		var raw: float = cam.x * float(cfg[1])
		var x: float = -fposmod(raw, w)
		var tile: int = int(floor(raw / w)) if mirror else 0
		var foot: float = _foot() if steady and not fore and float(cfg[2]) >= 0.06 else 1.0
		var soft: float = view.y * 0.09 if steady and not fore and float(cfg[2]) >= 0.06 and bottom - h * (1.0 - foot) < view.y - 1.0 else 0.0        # (its lower edge is in view: it melts into the layer behind)
		while x < view.x:
			if soft > 0.0:
				_soft_tile(Rect2(x - 0.5, bottom - h, w + 1.0, h), foot, soft, mirror and (tile & 1) == 1)
			elif mirror and (tile & 1) == 1:
				draw_set_transform(Vector2(x + w + 0.5, 0.0), 0.0, Vector2(-1.0, 1.0))
				draw_texture_rect(tex, Rect2(0.0, bottom - h, w + 1.0, h), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_texture_rect(tex, Rect2(x - 0.5, bottom - h, w + 1.0, h), false)
			if steady and bottom - h > 0.0:               # (its upper edge has come into view: the picture goes on, reflected - no ruled line across the sky)
				var gap := bottom - h + 1.0
				draw_set_transform(Vector2(x + w * 0.5, bottom - h + 0.5), 0.0, Vector2(-1.0 if mirror and (tile & 1) == 1 else 1.0, -1.0))
				draw_texture_rect_region(tex, Rect2(-w * 0.5 - 0.5, 0.0, w + 1.0, gap), Rect2(0, 0, tex.get_width(), gap / s))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			x += w
			tile += 1


	static var _feet := {}

	## where the painting really ends below (part of its height): under that line it is empty
	func _foot() -> float:
		var key := tex.resource_path
		if not _feet.has(key):
			var im := tex.get_image()
			if im == null:
				return 1.0
			if im.is_compressed():
				im.decompress()
			_feet[key] = float(im.get_used_rect().end.y) / im.get_height()
		return _feet[key]

	func _soft_tile(r: Rect2, foot: float, soft: float, flip: bool) -> void:
		var k := foot - soft / r.size.y
		var u := [1.0, 0.0] if flip else [0.0, 1.0]
		var clear := Color(1, 1, 1, 0)
		for part in [[0.0, k, Color.WHITE], [k, foot, clear]]:
			var y0: float = r.position.y + r.size.y * float(part[0])
			var y1: float = r.position.y + r.size.y * float(part[1])
			draw_polygon(PackedVector2Array([Vector2(r.position.x, y0), Vector2(r.end.x, y0), Vector2(r.end.x, y1), Vector2(r.position.x, y1)]),
					PackedColorArray([Color.WHITE, Color.WHITE, part[2], part[2]]),
					PackedVector2Array([Vector2(u[0], part[0]), Vector2(u[1], part[0]), Vector2(u[1], part[1]), Vector2(u[0], part[1])]), tex)


static var _sway_shader: Shader


## The islands and clusters bob out of step with each other; the tall reeds bend in the breeze, more near their tips.
## Every offset is continuous in x and repeats with the tile (rule 25: thirds that bobbed on their own cut a straight vertical line).
static func sway_shader() -> Shader:
	if _sway_shader == null:
		_sway_shader = Shader.new()
		_sway_shader.code = """shader_type canvas_item;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	float part = sin(UV.x * 6.2832);
	vec2 uv = UV;
	uv.y += sin(TIME * 1.15 + part * 2.1) * 0.0065 + sin(TIME * 2.3 + UV.x * 37.699) * 0.0012 * smoothstep(0.76, 0.84, UV.y);
	float tall = max(0.0, 0.78 - UV.y);
	uv.x += sin(TIME * 1.3 + UV.x * 25.133 + UV.y * 5.0) * 0.011 * tall;
	COLOR = texture(TEXTURE, uv) * tint;
}
"""
	return _sway_shader


static var _dim_shader: Shader


static func dim_shader() -> Shader:
	if _dim_shader == null:
		_dim_shader = Shader.new()
		_dim_shader.code = """shader_type canvas_item;
uniform float mul = 0.8;
uniform float desat = 0.3;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(g), desat) * mul;
	COLOR = c * COLOR;
}
"""
	return _dim_shader


## How dark the place is at world x (0 open, 1 the root hall): the hero's own light and rim follow it.
func darkness_at(x: float) -> float:
	var w := weights_at(x)
	var d := 0.0
	for env in w:
		d += float(w[env]) * float(DARK_FOR_HERO.get(env, 0.0))
	return clampf(d, 0.0, 1.0)


const DARK_FOR_HERO := {"l1_k2_hollow": 0.7, "envB": 1.0, "envA_new": 0.25, "l1_cage": 0.8, "l1_night": 0.6, "l1_trunk": 0.5, "l1_under": 0.4, "l1_grey": 0.2}

static var _fore_shader: Shader

## The foreground shows only in the top 24% and the bottom 9% of the screen, a little lighter and softer than the
## painting (it must frame the scene, not darken it or cover the path).
static func fore_shader() -> Shader:
	if _fore_shader == null:
		_fore_shader = Shader.new()
		_fore_shader.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float y = SCREEN_UV.y;
	float m = max(1.0 - smoothstep(0.14, 0.26, y), smoothstep(0.90, 0.97, y));
	c.rgb = mix(c.rgb, vec3(0.16, 0.27, 0.24), 0.18) * 1.12;
	COLOR = vec4(c.rgb, c.a * m * 0.92) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
"""
	return _fore_shader


## Darkness toward the screen's edges in a dark environment (k = strength, cross-faded with the zones).
class Vignette extends ColorRect:
	var k := 0.0:
		set(v):
			k = v
			if material:
				(material as ShaderMaterial).set_shader_parameter("k", v)

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
uniform float k = 0.0;
void fragment() {
	vec2 p = (SCREEN_UV - vec2(0.42, 0.56)) * vec2(1.6, 1.0);
	float d = smoothstep(0.25, 0.95, length(p));
	COLOR = vec4(0.01, 0.04, 0.06, d * k);
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		material = m
