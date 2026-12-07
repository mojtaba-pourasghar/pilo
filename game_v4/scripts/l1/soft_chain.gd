class_name SoftChain
extends Node2D
## TASK_27 row 21: a soft hanging chain (vine). Each point has a side offset with a damped spring to rest, coupled to its neighbours;
## wind, the weight and the speed of whoever touches it push it. Drawn as one tiled painted vine (art/v3/vines_v3) along the points.
## The grab point is read from the SAME axis that is drawn (offset_at), so the hand is always on the vine.

const SEG := 36.0

var top := 0.0                      ## local y of the fixed top
var length := 400.0
var width := 58.0
var tex: Texture2D
var wind := 5.0
var _off: PackedFloat32Array
var _vel: PackedFloat32Array
var _line: Line2D
var _t := 0.0


func _ready() -> void:
	var n := maxi(3, int(ceil(length / SEG)) + 1)
	_off.resize(n)
	_vel.resize(n)
	_t = randf() * 7.0
	_line = Line2D.new()
	_line.texture = tex
	_line.texture_mode = Line2D.LINE_TEXTURE_TILE
	_line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_line.width = width
	_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_line)
	_redraw()


func _physics_process(delta: float) -> void:
	_t += delta
	var n := _off.size()
	for i in range(1, n):
		var k := float(i) / float(n - 1)
		var rest := sin(_t * 1.3 + i * 0.22) * wind * k
		var left: float = _off[i - 1]
		var right: float = _off[i + 1] if i + 1 < n else _off[i]
		var a := (rest - _off[i]) * 14.0 + (left + right - 2.0 * _off[i]) * 90.0 - _vel[i] * 2.6
		_vel[i] += a * delta
	for i in range(1, n):
		_off[i] = clampf(_off[i] + _vel[i] * delta, -60.0, 60.0)
	_redraw()


## Someone touches the chain at local height `y` with side speed `vx`: it swings (damped).
func push(y: float, vx: float, delta: float) -> void:
	var i := clampi(int(round((y - top) / SEG)), 1, _off.size() - 1)
	for j in range(maxi(1, i - 2), mini(_off.size(), i + 3)):
		_vel[j] += clampf(vx, -500.0, 500.0) * delta * 2.2 / (1.0 + absf(j - i))


func offset_at(y: float) -> float:
	if _off.is_empty():
		return 0.0
	var f := clampf((y - top) / SEG, 0.0, float(_off.size() - 1))
	var i := int(f)
	var j := mini(i + 1, _off.size() - 1)
	return lerpf(_off[i], _off[j], f - float(i))


func _redraw() -> void:
	var pts := PackedVector2Array()
	for i in _off.size():
		pts.append(Vector2(_off[i], top + minf(i * SEG, length)))
	_line.points = pts
