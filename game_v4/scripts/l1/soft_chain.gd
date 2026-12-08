class_name SoftChain
extends Node2D
## TASK_27 row 21, TASK_30 row 2: a soft hanging vine. Each point has a side offset with a damped spring to rest, coupled to its
## neighbours; wind, the weight and the speed of whoever touches it push it. Drawn from the P17 sheet (tools/build_vine.py): two
## twisted stems of changing thickness with leaf pairs and curled shoots on springs of their own, draped over the end of the ledge
## it hangs from (`drape_to`) and running down into the soil. The grab point is read from the SAME axis that is drawn (offset_at).

const SEG := 36.0
const FINE := 12.0                  ## drawn points are this far apart (the twist stays smooth)

var top := 0.0                      ## local y of the highest point one can hold
var length := 400.0
var drape_to := Vector2.INF         ## local point on the ledge the vine comes over (INF: it just starts at the top)
var wind := 5.0
var _off: PackedFloat32Array
var _vel: PackedFloat32Array
var _strands: Array = []            ## [Line2D, twist amplitude, twist phase]
var _leaves: Array = []             ## [sprite, local y, side, base angle, angle, spin]
var _t := 0.0


func _ready() -> void:
	var n := maxi(3, int(ceil(length / SEG)) + 1)
	_off.resize(n)
	_vel.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x) * 7.0 + length)
	_t = rng.randf() * 7.0
	for st in [[30.0, 8.0, 0.0, Color(0.9, 0.92, 0.8)], [19.0, 12.0, PI, Color(1.08, 1.08, 0.92)]]:
		var l := Line2D.new()
		l.texture = L1.tex("vine_core")
		l.texture_mode = Line2D.LINE_TEXTURE_TILE
		l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		l.width = st[0]
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.default_color = st[3]
		var c := Curve.new()                      # knots and thin places along it
		c.max_value = 1.4
		for i in 9:
			c.add_point(Vector2(i / 8.0, rng.randf_range(0.82, 1.18) if i < 8 else 0.55))
		l.width_curve = c
		add_child(l)
		_strands.append([l, st[1], st[2]])
	var y := top - 8.0
	var i := 0
	while y < top + length - 70.0:
		var side := 1.0 if i % 2 == 0 else -1.0
		var curl := i % 5 == 3
		var s := Sprite2D.new()
		s.texture = L1.tex("vine_curl_%d" % (i % 2) if curl else "vine_leaf_%d" % (i % 3))
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.centered = false
		s.offset = Vector2(-12.0, -s.texture.get_height() * (0.75 if curl else 0.5))
		var k := rng.randf_range(0.26, 0.4) * (0.8 if curl else 1.0)
		s.scale = Vector2(k, k * side)
		s.show_behind_parent = false
		s.z_index = -1 if i % 3 != 1 else 0
		add_child(s)
		var base := rng.randf_range(0.15, 0.75) if side > 0.0 else PI - rng.randf_range(0.15, 0.75)
		_leaves.append([s, y + rng.randf_range(-14.0, 14.0), side, base, 0.0, 0.0])
		y += rng.randf_range(44.0, 68.0)
		i += 1
	if drape_to != Vector2.INF:               # leaves lie over its end on the ledge
		for j in 3:
			var s := Sprite2D.new()
			s.texture = L1.tex("vine_leaf_%d" % j)
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			s.position = drape_to + Vector2(-signf(drape_to.x) * (j * 22.0 - 8.0), -6.0 - j * 7.0)
			s.scale = Vector2.ONE * (0.3 - j * 0.04)
			s.rotation = [0.5, -0.4, 0.15][j] + (0.0 if drape_to.x > 0.0 else PI)
			add_child(s)
	_redraw()


func _physics_process(delta: float) -> void:
	_t += delta
	var n := _off.size()
	for i in range(1, n):
		var k := float(i) / float(n - 1)
		var rest := sin(_t * 1.3 + i * 0.22) * wind * k * (1.0 - k * k)      # the foot is rooted
		var left: float = _off[i - 1]
		var right: float = _off[i + 1] if i + 1 < n else 0.0
		var a := (rest - _off[i]) * 14.0 + (left + right - 2.0 * _off[i]) * 90.0 - _vel[i] * 2.6
		_vel[i] += a * delta
	for i in range(1, n):
		_off[i] = clampf(_off[i] + _vel[i] * delta, -60.0, 60.0)
	_off[n - 1] = 0.0
	for l in _leaves:
		l[5] += (-60.0 * float(l[4]) - 4.0 * float(l[5])) * delta
		l[4] = clampf(float(l[4]) + float(l[5]) * delta, -0.9, 0.9)
	_redraw()


## Someone touches the chain at local height `y` with side speed `vx`: it swings (damped) and the leaves near shiver.
func push(y: float, vx: float, delta: float) -> void:
	var i := clampi(int(round((y - top) / SEG)), 1, _off.size() - 1)
	for j in range(maxi(1, i - 2), mini(_off.size(), i + 3)):
		_vel[j] += clampf(vx, -500.0, 500.0) * delta * 2.2 / (1.0 + absf(j - i))
	for l in _leaves:
		var near := 1.0 - absf(float(l[1]) - y) / 150.0
		if near > 0.0:
			l[5] += clampf(vx, -500.0, 500.0) * delta * 0.09 * near


func offset_at(y: float) -> float:
	if _off.is_empty():
		return 0.0
	var f := clampf((y - top) / SEG, 0.0, float(_off.size() - 1))
	var i := int(f)
	var j := mini(i + 1, _off.size() - 1)
	return lerpf(_off[i], _off[j], f - float(i))


func _redraw() -> void:
	var axis := PackedVector2Array()
	if drape_to != Vector2.INF:
		# from lying on the ledge, up over its end, and down to the first hold
		var a := drape_to
		var b := Vector2(drape_to.x * 0.55, drape_to.y - 62.0)
		var c := Vector2(0.0, minf(drape_to.y, top) - 58.0)
		var d := Vector2(offset_at(top), top)
		for i in 14:
			axis.append(a.bezier_interpolate(b, c, d, i / 14.0))
	var y := top
	while y < top + length:
		axis.append(Vector2(offset_at(y), y))
		y += FINE
	axis.append(Vector2(0.0, top + length))
	for s in _strands:
		var pts := PackedVector2Array()
		for p in axis:
			var twist := sin(p.y * 0.052 + float(s[2])) * float(s[1])
			pts.append(p + Vector2(twist, 0.0))
		(s[0] as Line2D).points = pts
	for l in _leaves:
		var n: Sprite2D = l[0]
		n.position = Vector2(offset_at(l[1]), l[1])
		n.rotation = float(l[3]) + float(l[4]) + 0.07 * sin(_t * 2.2 + float(l[1]) * 0.05)
