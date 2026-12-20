class_name BatView
extends Node2D
## TASK_36 row 2: the flying Murkmoth («خفاش»), built from the painted bat cut into body + two wings (tools/cut_bat.py):
##   - the wings BEAT: a cycle (down fast, up slow) with the wing tip lagging (skew) and foreshortening (scale), the far wing a little late
##   - the body bobs against the beat (up on the down-stroke), tilts into the climb / dive, the ears and fur follow with a delay
##   - states (set by Enemy._drive_interim): idle / walk (patrol: a calm beat), hover (the warning: a fast beat, wings raised), attack (dust: wings wide),
##     droop (recover: a slow tired beat), dive (wings swept back, body pitched down), free (the light frees it: the wings fold, it fades with motes)
##   - purple dust is a few soft round motes that fall from the wing tips (not a pasted lump); a soft shadow lies on the ground below
## Same interface as InterimSprite (tex, h, state, hit(), free_it()) so Enemy can use it as its look.

const ROOT_N := Vector2(594.0, 445.0)       ## the wing roots in the picture (1215 x 882 px)
const ROOT_F := Vector2(945.0, 405.0)
const TIPS := [Vector2(371.0, 689.0), Vector2(7.0, 250.0), Vector2(1046.0, 682.0), Vector2(250.0, 560.0)]

var tex: Texture2D
var h := 186.0
var state := "idle"
var flash := Color(2.0, 1.7, 1.7)          ## the hit blink (Q143: warm amber from level 3 on, set by Enemy)
var placeholder_anim := false
var _t := 0.0
var _beat := 0.0
var _hit_t := 0.0
var _free_t := -1.0
var _s := 0.2
var _body: Sprite2D
var _wn: Sprite2D
var _wf: Sprite2D
var _dust: Array = []
var _dust_t := 0.0
var _shadow: Sprite2D
var _motes: Array = []
var _ground_y := INF
var _ray_t := 0.0


func _tex(n: String) -> Texture2D:
	return load("res://art/rig3/murkmoth/%s.png" % n)


func _piece(n: String, pivot: Vector2, z: int) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _tex(n)
	sp.centered = false
	sp.offset = -pivot
	sp.scale = Vector2(_s, _s)
	sp.position = (pivot - Vector2(tex.get_width() * 0.5, tex.get_height())) * _s
	sp.z_index = z
	return sp


func _ready() -> void:
	_s = h / float(tex.get_height())
	_body = _piece("bat_body", Vector2.ZERO, 0)
	_body.position = Vector2(-tex.get_width() * 0.5, -tex.get_height()) * _s
	_wf = _piece("bat_wing_f", ROOT_F, -1)
	_wn = _piece("bat_wing_n", ROOT_N, 1)
	add_child(_wf)
	add_child(_body)
	add_child(_wn)
	_shadow = Sprite2D.new()
	_shadow.texture = BowShot._soft_dot()
	_shadow.modulate = Color(0.04, 0.02, 0.08, 0.0)
	_shadow.top_level = true
	_shadow.z_index = 2
	add_child(_shadow)
	for i in 12:
		var d := Sprite2D.new()
		d.texture = BowShot._soft_dot()
		d.modulate = Color(0.62, 0.36, 0.86, 0.0)
		d.top_level = true
		d.z_index = 6
		add_child(d)
		_dust.append({"n": d, "life": 0.0, "v": Vector2.ZERO})


func hit() -> void:
	_hit_t = 0.45


func free_it() -> void:
	if _free_t < 0.0:
		_free_t = 0.0
		for i in 14:
			_motes.append({"p": Vector2(randf_range(-0.5, 0.5) * h, -randf_range(0.1, 0.9) * h), "v": Vector2(randf_range(-20.0, 20.0), -randf_range(40.0, 110.0)), "t": randf() * 0.4})


## flap rate (Hz) and the stroke size for each state
func _rates() -> Vector2:
	match state:
		"walk":
			return Vector2(3.2, 0.55)
		"hover":
			return Vector2(7.5, 0.7)
		"attack":
			return Vector2(2.0, 0.9)
		"droop":
			return Vector2(1.4, 0.4)
		"dive":
			return Vector2(0.0, 0.0)
		_:
			return Vector2(2.6, 0.5)


func _process(delta: float) -> void:
	_t += delta
	var r := _rates()
	if _free_t >= 0.0:
		r = Vector2(0.6, 0.15)
	_beat += delta * r.x * TAU
	# the stroke: down fast, up slow (a skewed wave)
	var w := sin(_beat) + 0.3 * sin(2.0 * _beat + 0.9)
	var amp := r.y
	var rot_n := -w * amp
	var rot_f := -(sin(_beat - 0.5) + 0.3 * sin(2.0 * (_beat - 0.5) + 0.9)) * amp * 0.9
	var tip := cos(_beat) * 0.28 * clampf(r.x / 3.0, 0.0, 1.0)             # the wing tip lags: a bend through the stroke
	if state == "dive":
		rot_n = 0.95                                                          # wings swept back and down
		rot_f = 0.75
		tip = 0.0
	elif state == "hover" or state == "attack":
		rot_n -= 0.28                                                         # wings raised
		rot_f -= 0.2
	_wn.rotation = lerp_angle(_wn.rotation, rot_n, 1.0 - exp(-delta * 25.0))
	_wf.rotation = lerp_angle(_wf.rotation, rot_f, 1.0 - exp(-delta * 25.0))
	_wn.skew = -tip
	_wf.skew = tip * 0.8
	_wn.scale = Vector2(_s, _s * (1.0 - 0.14 * absf(sin(_wn.rotation))))
	_wf.scale = Vector2(_s * 0.96, _s * 0.96 * (1.0 - 0.14 * absf(sin(_wf.rotation))))
	# the body goes up on the down-stroke, a little tilt; a dive pitches it down
	var bob := w * 7.0 * clampf(r.y * 1.4, 0.0, 1.0)
	var pitch := 0.0
	if state == "dive":
		pitch = 0.42
	elif state == "walk":
		pitch = -0.05
	_body.rotation = lerp_angle(_body.rotation, pitch + sin(_t * 1.3) * 0.02, 1.0 - exp(-delta * 8.0))
	var off := Vector2(0.0, bob)
	if _hit_t > 0.0:
		_hit_t = maxf(0.0, _hit_t - delta)
		off.x += sin(_t * 70.0) * 4.0 * (_hit_t / 0.45)
	if state == "hover":
		off.x += sin(_t * 60.0) * 3.0                                         # the warning tremble
	for sp in [_body, _wn, _wf]:
		(sp as Sprite2D).modulate = Color(1, 1, 1).lerp(flash, _hit_t / 0.45) if _hit_t > 0.0 else Color.WHITE
	position = off
	if _free_t >= 0.0:
		_free_t += delta
		var a := clampf(1.0 - _free_t / 1.0, 0.0, 1.0)
		for sp in [_body, _wn, _wf]:
			(sp as Sprite2D).modulate.a = a
		for m in _motes:
			m.t += delta
	# dust from the wing tips (soft round motes that fall and fade)
	_dust_t -= delta
	var dusting := state in ["hover", "attack", "droop"]
	if _dust_t <= 0.0 and _free_t < 0.0:
		_dust_t = 0.07 if dusting else 0.22
		for d in _dust:
			if d.life <= 0.0:
				var tp: Vector2 = TIPS[randi() % TIPS.size()]
				var sprite: Sprite2D = [_wn, _wf][1 if tp.x > 900.0 else 0]
				d.n.global_position = to_global((tp - Vector2(tex.get_width() * 0.5, tex.get_height())) * _s)
				d.life = 1.0
				d.v = Vector2(randf_range(-14.0, 14.0), randf_range(18.0, 40.0)) * (1.6 if dusting else 1.0)
				var sc := randf_range(0.10, 0.2) * (1.4 if dusting else 1.0)
				d.n.scale = Vector2(sc, sc)
				break
	for d in _dust:
		if d.life > 0.0:
			d.life -= delta * 0.9
			d.n.global_position += d.v * delta
			d.n.modulate.a = clampf(d.life, 0.0, 1.0) * (0.34 if state in ["hover", "attack"] else 0.2)
		else:
			d.n.modulate.a = 0.0
	# the shadow on the ground under it
	_ray_t -= delta
	if _ray_t <= 0.0:
		_ray_t = 0.15
		var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -60), global_position + Vector2(0, 1500), 1)
		var res := get_world_2d().direct_space_state.intersect_ray(q)
		_ground_y = res.position.y if not res.is_empty() else INF
	if _ground_y != INF and _free_t < 0.0:
		var hh := clampf(_ground_y - global_position.y, 0.0, 900.0)
		_shadow.global_position = Vector2(global_position.x, _ground_y)
		var k := clampf(1.0 - hh / 900.0, 0.2, 1.0)
		_shadow.scale = Vector2(2.4 * k, 0.4 * k)
		_shadow.modulate.a = 0.3 * k * (0.8 + 0.2 * sin(_beat))
	else:
		_shadow.modulate.a = 0.0
	queue_redraw()


func _draw() -> void:
	for m in _motes:
		if m.t > 0.0:
			var u: float = clampf(m.t / 1.0, 0.0, 1.0)
			var p: Vector2 = m.p + m.v * m.t
			draw_circle(p, 4.0 * (1.0 - u * 0.5), Color(1.0, 0.82, 0.45, (1.0 - u) * 0.85))
