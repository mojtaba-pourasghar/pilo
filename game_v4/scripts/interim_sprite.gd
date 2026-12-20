class_name InterimSprite
extends Node2D
## INTERIM enemy (TASK_23B; data/interim_sprites.json has placeholder_anim: true): one whole painted picture with
## procedural life, until the part rigs of the new art arrive. NOT final.
##   idle: breath (vertical scale +-2 %, the feet stay put), a slow sway   walk: a bob + a tilt   jump/attack: stretch / squash
##   hit: a shake and a white flash   free: the picture fades out while light motes rise (the enemy is released, never killed)
## The picture's bottom-centre is the origin (feet on the ground). `h` is its height in px.

var tex: Texture2D
var h := 160.0
var state := "idle"
var flash := Color(2.2, 2.2, 2.2)          ## the hit blink (Q143: warm amber from level 3 on, set by Enemy)
var _t := 0.0
var _hit_t := 0.0
var _free_t := -1.0
var _sp: Sprite2D
var _motes: Array = []
var placeholder_anim := true


func _ready() -> void:
	_sp = Sprite2D.new()
	_sp.texture = tex
	_sp.centered = false
	var s := h / float(tex.get_height())
	_sp.scale = Vector2(s, s)
	_sp.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height() + float(Props.bottom_pad(tex)))
	add_child(_sp)


func hit() -> void:
	_hit_t = 0.45


func free_it() -> void:
	if _free_t < 0.0:
		_free_t = 0.0
		for i in 14:
			_motes.append({"p": Vector2(randf_range(-0.4, 0.4) * h, -randf_range(0.1, 0.9) * h), "v": Vector2(randf_range(-20.0, 20.0), -randf_range(40.0, 110.0)), "t": randf() * 0.4})


func _process(delta: float) -> void:
	_t += delta
	var sx := 1.0
	var sy := 1.0
	var rot := 0.0
	var off := Vector2.ZERO
	match state:
		"idle":
			sy = 1.0 + 0.02 * sin(_t * TAU * 0.5)
			sx = 1.0 - 0.01 * sin(_t * TAU * 0.5)
			rot = 0.015 * sin(_t * TAU * 0.25)
		"walk":
			off.y = -absf(sin(_t * TAU * 1.4)) * 0.03 * h
			rot = 0.04 * sin(_t * TAU * 1.4)
			sy = 1.0 + 0.02 * sin(_t * TAU * 2.8)
		"jump":
			sy = 1.12
			sx = 0.92
		"attack":
			var u := fmod(_t, 1.2) / 1.2
			var k := sin(clampf(u * 2.0, 0.0, 1.0) * PI)
			sx = 1.0 + 0.16 * k
			sy = 1.0 - 0.1 * k
			off.x = 0.1 * h * k
	if _hit_t > 0.0:
		_hit_t = maxf(0.0, _hit_t - delta)
		off.x += sin(_t * 70.0) * 0.03 * h * (_hit_t / 0.45)
		_sp.modulate = Color(1, 1, 1).lerp(flash, _hit_t / 0.45)
	else:
		_sp.modulate = Color.WHITE
	if _free_t >= 0.0:
		_free_t += delta
		_sp.modulate.a = clampf(1.0 - _free_t / 1.0, 0.0, 1.0)
		sy *= 1.0 + 0.1 * _free_t
	scale = Vector2(sx, sy)
	rotation = rot
	position = off if false else position
	_sp.position = off
	queue_redraw()


func _draw() -> void:
	if _free_t < 0.0:
		return
	for m in _motes:
		m.t += get_process_delta_time()
		m.p += m.v * get_process_delta_time()
		var a := clampf(1.0 - (m.t - 0.2) / 1.0, 0.0, 1.0) if m.t > 0.2 else 0.0
		draw_circle(m.p, 9.0, Color(1.0, 0.92, 0.55, a * 0.25))
		draw_circle(m.p, 4.5, Color(1.0, 0.97, 0.75, a))
