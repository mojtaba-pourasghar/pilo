class_name RescueBubble
extends Node2D
## TASK_24 (owner's fix 4): level 1 has no lives. A fall or a catch makes a soap bubble around the hero (it forms, 0.55 s), floats him in a soft arc
## to the last safe place (the camera follows him all the way: no sudden swap of the picture), and pops there. Nothing is lost.

var level: Node
var hero: HeroBody
var target := Vector2.ZERO
var kind := "fall"
var _t := 0.0
var _p0 := Vector2.ZERO
var _ctrl := Vector2.ZERO
var _dur := 1.6
var _sp: Sprite2D
var _pop: Sprite2D
var _phase := 0
var _spark: CPUParticles2D
const OFF := 100.0                 ## the bubble's centre above the hero's feet
const FORM := 0.55
const POP := 0.45
const D := 275.0                   ## TASK_34 row 4: about 1.3x the hero (he is ~170 px tall)
## TASK_34 row 4: a clear soap bubble - a thin glowing rim, a faint rainbow sheen, an inside at most 15 % opaque, one soft highlight.
## (The old painted bubble was opaque watercolour with a burst sprite after it.)
const SHADER := """shader_type canvas_item;
uniform float fade = 1.0;
void fragment() {
	float m = COLOR.a;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = 1.0 - smoothstep(0.985, 1.0, r);
	float rim = smoothstep(0.86, 0.975, r) * edge;
	float inner = 0.07 + 0.05 * (0.5 + 0.5 * sin(atan(p.y, p.x) * 3.0 + TIME * 1.4));
	vec3 irid = 0.5 + 0.5 * cos(6.2831 * (r * 1.4 + vec3(0.0, 0.33, 0.67) + TIME * 0.12));
	vec3 col = mix(vec3(0.92, 0.98, 1.0), irid, 0.30);
	float glow = smoothstep(0.80, 0.96, r) * edge * 0.35;
	float hl = smoothstep(0.24, 0.0, length(p - vec2(-0.40, -0.44))) * 0.75 + smoothstep(0.08, 0.0, length(p - vec2(0.42, 0.40))) * 0.4;
	float a = (inner * (1.0 - rim) + rim * 0.95) * edge + hl * edge + glow;
	COLOR = vec4(col + vec3(hl) + vec3(rim * 0.25), clamp(a, 0.0, 1.0) * fade * m);
}
"""


func _ready() -> void:
	z_index = 14
	_p0 = hero.global_position + Vector2(0, -OFF)
	var dest := target + Vector2(0, -OFF)
	_dur = clampf(_p0.distance_to(dest) / 1500.0, 1.5, 3.4)
	_ctrl = (_p0 + dest) * 0.5 + Vector2(0, -280.0 - minf(_p0.distance_to(dest) * 0.12, 260.0))
	hero.frozen = true
	hero.velocity = Vector2.ZERO
	hero.vine = null if hero.vine == null else hero.vine
	hero.pose = ""
	_sp = Sprite2D.new()
	var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	_sp.texture = ImageTexture.create_from_image(im)
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	sm.shader = sh
	_sp.material = sm
	_sp.modulate = Color(1, 1, 1, 0.0)
	add_child(_sp)
	_pop = Sprite2D.new()                       # (no burst sprite any more: the bubble fades softly)
	_pop.visible = false
	add_child(_pop)
	_spark = CPUParticles2D.new()
	_spark.amount = 6
	_spark.lifetime = 1.0
	_spark.emitting = true
	_spark.direction = Vector2(0, -1)
	_spark.spread = 180.0
	_spark.initial_velocity_min = 30.0
	_spark.initial_velocity_max = 90.0
	_spark.gravity = Vector2(0, -40)
	_spark.scale_amount_min = 0.06
	_spark.scale_amount_max = 0.12
	_spark.texture = L1.tex("bubble_small")
	_spark.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	_spark.emission_sphere_radius = D * 0.48
	_spark.modulate = Color(1, 1, 1, 0.55)
	add_child(_spark)
	global_position = _p0
	Snd.play("dew", -10.0, 1.25)                 # soft
	_apply_scale(0.15)


func _apply_scale(k: float) -> void:
	var t := _sp.texture
	if t == null:
		return
	var s := D * k / float(t.get_width())
	_sp.scale = Vector2(s, s)


func _process(delta: float) -> void:
	_t += delta
	match _phase:
		0:
			var u := clampf(_t / FORM, 0.0, 1.0)
			global_position = hero.global_position + Vector2(0, -OFF)
			var k := 1.0 + 2.7 * pow(u - 1.0, 3.0) + 1.7 * pow(u - 1.0, 2.0)      # a soft "puff": out a little past its size and back
			_apply_scale(lerpf(0.15, 1.0, k))
			_sp.modulate.a = minf(1.0, u * 1.6)
			if u >= 1.0:
				_phase = 1
				_t = 0.0
				_p0 = global_position
		1:
			var u := clampf(_t / _dur, 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			var dest := target + Vector2(0, -OFF)
			var a := _p0.lerp(_ctrl, e)
			var b := _ctrl.lerp(dest, e)
			global_position = a.lerp(b, e) + Vector2(sin(_t * 3.0) * 10.0, sin(_t * 2.2) * 8.0)
			hero.global_position = global_position + Vector2(0, OFF)
			hero.velocity = Vector2.ZERO
			_apply_scale(1.0 + 0.03 * sin(_t * 5.0))
			if u >= 1.0:
				_phase = 2
				_t = 0.0
				_spark.emitting = false
				Snd.play("dew", -12.0, 1.5)
				hero.global_position = target
				hero.frozen = false
				hero.velocity = Vector2.ZERO
				hero.invuln = 1.0
				level.call("on_rescue_done", kind)
		2:
			var u := clampf(_t / POP, 0.0, 1.0)           # a soft fade, a touch wider
			_apply_scale(1.0 + 0.12 * u)
			_sp.modulate.a = 1.0 - u
			if u >= 1.0:
				queue_free()
