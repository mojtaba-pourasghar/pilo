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
const FORM := 0.55
const POP := 0.45
const D := 330.0                   ## the bubble's diameter (the hero is ~170 px tall)


func _ready() -> void:
	z_index = 14
	_p0 = hero.global_position + Vector2(0, -85)
	var dest := target + Vector2(0, -85)
	_dur = clampf(_p0.distance_to(dest) / 1500.0, 1.5, 3.4)
	_ctrl = (_p0 + dest) * 0.5 + Vector2(0, -280.0 - minf(_p0.distance_to(dest) * 0.12, 260.0))
	hero.frozen = true
	hero.velocity = Vector2.ZERO
	hero.vine = null if hero.vine == null else hero.vine
	hero.pose = ""
	_sp = Sprite2D.new()
	_sp.texture = L1.tex("bub_1")
	_sp.modulate = Color(1, 1, 1, 0.0)
	add_child(_sp)
	_pop = Sprite2D.new()
	_pop.texture = L1.tex("bub_pop")
	_pop.modulate = Color(1, 1, 1, 0.0)
	add_child(_pop)
	_spark = CPUParticles2D.new()
	_spark.amount = 14
	_spark.lifetime = 1.0
	_spark.emitting = true
	_spark.direction = Vector2(0, -1)
	_spark.spread = 180.0
	_spark.initial_velocity_min = 30.0
	_spark.initial_velocity_max = 90.0
	_spark.gravity = Vector2(0, -40)
	_spark.scale_amount_min = 0.1
	_spark.scale_amount_max = 0.22
	_spark.texture = L1.tex("bubble_small")
	_spark.modulate = Color(1, 1, 1, 0.8)
	add_child(_spark)
	global_position = _p0
	Snd.play("dew", -3.0)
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
			global_position = hero.global_position + Vector2(0, -85)
			_apply_scale(lerpf(0.15, 1.0, 1.0 - pow(1.0 - u, 3.0)) * (1.0 + 0.05 * sin(_t * 14.0)))
			_sp.modulate.a = u * 0.85
			if u >= 1.0:
				_phase = 1
				_t = 0.0
				_p0 = global_position
		1:
			var u := clampf(_t / _dur, 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			var dest := target + Vector2(0, -85)
			var a := _p0.lerp(_ctrl, e)
			var b := _ctrl.lerp(dest, e)
			global_position = a.lerp(b, e) + Vector2(sin(_t * 3.0) * 10.0, sin(_t * 2.2) * 8.0)
			hero.global_position = global_position + Vector2(0, 85)
			hero.velocity = Vector2.ZERO
			_apply_scale(1.0 + 0.03 * sin(_t * 5.0))
			if u >= 1.0:
				_phase = 2
				_t = 0.0
				_sp.modulate.a = 0.0
				_pop.modulate.a = 1.0
				Snd.play("dew", -2.0)
				hero.global_position = target
				hero.frozen = false
				hero.velocity = Vector2.ZERO
				hero.invuln = 1.0
				level.call("on_rescue_done", kind)
		2:
			var u := clampf(_t / POP, 0.0, 1.0)
			var pt := _pop.texture
			if pt != null:
				var s := D * (0.8 + u * 0.9) / float(pt.get_width())
				_pop.scale = Vector2(s, s)
			_pop.modulate.a = 1.0 - u
			if u >= 1.0:
				queue_free()
