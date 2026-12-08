class_name MenuWorld
extends Node2D
## The layered picture behind the main menu (TASK_29): a still sunrise sky, crawling clouds, floating isles with falling water,
## the clock tree whose hands turn, Arsam sitting on the cliff with Pilo looking at him, swaying plants, rays and fireflies.
## Drawn below z = 0 so that the buttons stay above every part of the two puppets.

const SIZE := Vector2(1680, 944)
const SUN := Vector2(1097, 597)
## TASK_30: the tree, the rocks and the two sit smaller in the middle (the layout inside stays that of the wide picture)
const HERO_SCALE := 0.76
const HERO_AT := Vector2(-6, 92)
## water column of a waterfall piece without its painted rock sides, two copies half a turn apart so no seam shows
const WATER := """shader_type canvas_item;
uniform float speed = 0.45;
void fragment() {
	float x = mix(0.17, 0.83, UV.x);
	float a = fract(UV.y * 0.8 - TIME * speed);
	float b = fract(a + 0.5);
	vec4 ca = texture(TEXTURE, vec2(x, 0.05 + a * 0.8));
	vec4 cb = texture(TEXTURE, vec2(x, 0.05 + b * 0.8));
	vec4 c = mix(cb, ca, 1.0 - abs(a * 2.0 - 1.0));
	c.a *= smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x) * smoothstep(0.0, 0.05, UV.y) * smoothstep(1.0, 0.45, UV.y);
	COLOR = c;
}
"""

var arsam: ArsamRig
var pilo: PiloRig
var _t := 0.0
var _clouds: Array = []      ## [node, speed, y]
var _isles: Array = []       ## [node group, base y, phase]
var _rays: Array = []
var _flies: Array = []       ## [node, home, phase, size]
var _drift: Array = []       ## [node, speed, phase]
var _minute: Node2D
var _stage: Node2D          ## the tree and the cliff of the two
var _hour: Node2D


func _ready() -> void:
	z_index = -200
	var sky := TextureRect.new()
	sky.texture = V4.painting("menu_sky")
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.size = SIZE
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	_ray("ray_a", SUN + Vector2(-60, -190), 520.0, 0.0)
	_ray("ray_d", SUN + Vector2(190, -150), 480.0, 2.1)
	for c in [["cloud_a", 300.0, 120.0, 9.0, 300.0], ["cloud_b", 210.0, 268.0, 13.0, 1120.0], ["cloud_c", 250.0, 64.0, 7.0, 1480.0]]:
		var n := V4.pic(self, c[0], Vector2(c[4], c[2]), c[1])
		n.modulate.a = 0.92
		_clouds.append([n, c[3], c[2]])
	_isle("isle_c", Vector2(528, 292), 130.0, "", 0.0, 1.3)
	_isle("isle_a", Vector2(318, 444), 190.0, "fall_a", 360.0, 0.0)
	_isle("isle_b", Vector2(1420, 386), 230.0, "fall_b", 360.0, 3.4)
	_stage = Node2D.new()
	_stage.position = HERO_AT
	_stage.scale = Vector2.ONE * HERO_SCALE
	add_child(_stage)
	# the clock tree on its rock
	_still("res://art/l1/n/cliff_b.png", Vector2(1010, 1100), 760.0)
	var tree := V4.pic(_stage, "tree", Vector2(1010, 590), 545.0)
	var face_at := tree.position + tree.size * Vector2(0.505, 0.628)
	V4.pic(_stage, "clock", face_at, 142.0)
	_hour = _hand("hand_h", face_at, Vector2(30, 220), 0.215)
	_minute = _hand("hand_m", face_at, Vector2(33.5, 268), 0.232)
	_rig_glow(face_at, 230.0)
	# the cliff of the two
	_still("res://art/l1/n/cliff_a.png", Vector2(1530, 1158), 760.0)
	var ledge := 752.0
	_shadow(Vector2(1262, ledge + 14.0), Vector2(120, 34))
	_shadow(Vector2(1428, ledge + 8.0), Vector2(170, 38))
	pilo = PiloRig.make()
	pilo.mode = "sit"
	pilo.scale = Vector2(-0.3, 0.3)
	pilo.position = Vector2(1425, ledge + 6.0)
	_stage.add_child(pilo)
	arsam = ArsamRig.new()
	arsam.seated = true
	arsam.on_floor = true
	arsam.facing = -1.0
	arsam.set_base_scale(0.43)
	arsam.z_index = 40
	_stage.add_child(arsam)
	for p in ["wing_c", "wing_l", "wing_r"]:
		if arsam.bones.has(p):
			(arsam.bones[p] as Node2D).visible = false
	arsam.position = Vector2(1240, ledge + 16.0 + ArsamRig.SEAT_Y * 0.43)
	# plants in the wind, in front of everything
	for p in [["grass", Vector2(70, 938), 230.0, 9.0, 0.0, 0.0], ["fern", Vector2(1120, 950), 190.0, 7.0, 1.9, 0.0],
			["fern", Vector2(1640, 880), 260.0, 8.0, 0.7, 0.0], ["mush", Vector2(1592, 702), 130.0, 2.0, 2.6, 0.0],
			["grass", Vector2(1665, 942), 230.0, 10.0, 3.1, 0.0], ["grass", Vector2(1180, 945), 190.0, 8.0, 4.4, 0.0],
			["ivy", Vector2(1660, 230), 150.0, 7.0, 1.2, 1.0]]:
		var n := V4.pic(self, p[0], p[1], p[2])
		n.material = V4.shader(V4.SWAY, {"amp": p[3], "phase": p[4], "hang": p[5]})
		n.z_index = 120
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 22:
		var size := rng.randf_range(20.0, 46.0)
		var home := Vector2(rng.randf_range(720.0, 1660.0), rng.randf_range(420.0, 900.0)) if i < 16 \
				else Vector2(rng.randf_range(40.0, 720.0), rng.randf_range(760.0, 920.0))
		var n := V4.pic(self, ["fly_a", "fly_b", "fly_c", "fly_d"][i % 4], home, size)
		n.material = V4.additive()
		n.z_index = 121
		_flies.append([n, home, rng.randf_range(0.0, TAU), size])
	for i in 9:
		var n := V4.pic(self, ["leaf_a", "leaf_b", "leaf_c", "leaf_d", "dust_a", "dust_b"][i % 6],
				Vector2(rng.randf_range(0.0, SIZE.x), rng.randf_range(0.0, SIZE.y)), rng.randf_range(24.0, 40.0))
		n.material = V4.additive()
		n.modulate.a = 0.75
		n.z_index = 122
		_drift.append([n, rng.randf_range(18.0, 40.0), rng.randf_range(0.0, TAU)])
	_step(0.0)


## a soft dark patch where somebody sits
func _shadow(at: Vector2, size: Vector2) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.1, 0.08, 0.2, 0.42))
	g.set_color(1, Color(0.1, 0.08, 0.2, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var s := Sprite2D.new()
	s.texture = t
	s.position = at
	s.scale = size / Vector2(t.get_width(), t.get_height())
	_stage.add_child(s)


func _ray(name: String, at: Vector2, width: float, phase: float) -> void:
	var n := V4.pic(self, name, at, width)
	n.material = V4.additive()
	_rays.append([n, phase])


func _rig_glow(at: Vector2, width: float) -> void:
	var n := V4.pic(_stage, "orb", at, width)
	n.material = V4.additive()
	_rays.append([n, 4.0])


func _isle(name: String, at: Vector2, width: float, fall: String, fall_len: float, phase: float) -> void:
	var group := Node2D.new()
	group.position = at
	add_child(group)
	if fall != "":
		var w := TextureRect.new()
		w.texture = V4.tex(fall)
		w.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		w.size = Vector2(width * 0.2, fall_len)
		w.position = Vector2(-width * 0.2, -width * 0.04)
		w.material = V4.shader(WATER)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_child(w)
	V4.pic(group, name, Vector2.ZERO, width)
	_isles.append([group, at.y, phase])


func _still(path: String, bottom: Vector2, width: float) -> void:
	var t: Texture2D = load(path)
	var size := t.get_size() * (width / t.get_width())
	var p := TextureRect.new()
	p.texture = t
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.size = size
	p.position = bottom - Vector2(size.x * 0.5, size.y)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(p)


## a clock hand turning about the middle of its ring
func _hand(name: String, at: Vector2, ring_px: Vector2, k: float) -> Node2D:
	var joint := Node2D.new()
	joint.position = at
	_stage.add_child(joint)
	var s := Sprite2D.new()
	s.texture = V4.tex(name)
	s.centered = false
	s.position = -ring_px * k
	s.scale = Vector2(k, k)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	joint.add_child(s)
	return joint


func _process(delta: float) -> void:
	_step(delta)


func _step(delta: float) -> void:
	_t += delta
	for c in _clouds:
		var n: Control = c[0]
		n.position.x += float(c[1]) * delta
		if n.position.x > SIZE.x:
			n.position.x = -n.size.x
		n.position.y = float(c[2]) - n.size.y * 0.5 + sin(_t * 0.35 + float(c[1])) * 4.0
	for i in _isles:
		(i[0] as Node2D).position.y = float(i[1]) + sin(_t * 0.8 + float(i[2])) * 11.0
	for r in _rays:
		(r[0] as Control).modulate.a = 0.34 + 0.2 * sin(_t * 0.7 + float(r[1]))
	_minute.rotation = _t * TAU / 24.0
	_hour.rotation = -1.2 + _t * TAU / 288.0
	for f in _flies:
		var n: Control = f[0]
		var ph: float = f[2]
		n.position = (f[1] as Vector2) + Vector2(sin(_t * 0.55 + ph) * 38.0 + sin(_t * 1.3 + ph * 2.0) * 12.0,
				cos(_t * 0.43 + ph) * 26.0 + sin(_t * 1.7 + ph) * 8.0) - n.size * 0.5
		n.modulate.a = clampf(0.55 + 0.55 * sin(_t * 2.1 + ph * 3.0), 0.05, 1.0)
	for d in _drift:
		var n: Control = d[0]
		var ph: float = d[2]
		n.position += Vector2(float(d[1]), float(d[1]) * 0.45 + sin(_t * 1.4 + ph) * 22.0) * delta
		n.rotation = sin(_t * 1.1 + ph) * 0.9
		if n.position.x > SIZE.x or n.position.y > SIZE.y:
			n.position = Vector2(fposmod(n.position.x - 600.0, SIZE.x) - 120.0, -40.0)
	if pilo != null:
		pilo.tick(delta)
