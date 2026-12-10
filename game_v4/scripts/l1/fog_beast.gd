class_name FogBeast
extends Node2D
## TASK_39 row 1 / Q96 (V5-6b): the smoke beast that chases the hero, assembled from the painted pieces of fog_chaser_v5b (art/l1/n/fogv5_*):
## a faceless smoke body with the dark crown ball, two clawed arms, a tail, eight frowning eyes (variants), four mouths, puffs at its foot and
## a crown of spikes. Eyes and mouth are SEPARATE sprites on the rig (they change with the mood: growl, roar, wind-up, blink); the arms swing,
## the tail sways, the body breathes. Same little interface as the old CreatureRig (mood, speed, roar, tick) so the SmokeWall drives it.
## The node's origin is the middle of the beast's foot, on the ground; the hero is to the right.
const K := 0.6                         ## art pixels -> world pixels (at scale 1)
const MOUTH := Vector2(46.0, -92.0)    ## where bolts leave (relative to the origin, before the node's own scale)

var mood := "idle"
var speed := 0.0
var roar := 0.0                        ## 0..1: mouth wide, arms thrown out (decays by itself)
var wind := 0.0                        ## 0..1: the wind-up of a shot (set by the SmokeWall): mouth set, eyes wide
var _t := randf() * 6.0
var _blink := 0.0
var _blink_in := 2.0
var _body: Sprite2D
var _arm_a: Sprite2D
var _arm_b: Sprite2D
var _tail: Sprite2D
var _eyes: Array[Sprite2D] = []
var _mouth: Sprite2D
var _puffs: Array[Sprite2D] = []
var _crown: Sprite2D
var _bw := 0.0
var _bh := 0.0


static func _tex(n: String) -> Texture2D:
	return load("res://art/l1/n/%s.png" % n) as Texture2D


func _sp(n: String, z: int, pivot_frac: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(n)
	s.scale = Vector2(K, K)
	s.offset = -Vector2(s.texture.get_width() * pivot_frac.x, s.texture.get_height() * pivot_frac.y)   # the pivot sits at the node's position
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
	return s


func _ready() -> void:
	var bt := _tex("fogv5_body")
	_bw = float(bt.get_width())
	_bh = float(bt.get_height())
	_tail = _sp("fogv5_tail", -2, Vector2(0.95, 0.85))
	_tail.position = Vector2(-0.28 * _bw, -0.2 * _bh) * K
	_arm_a = _sp("fogv5_arm_a", -1, Vector2(0.05, 0.75))                   # the far arm, behind the body
	_arm_a.position = Vector2(0.08 * _bw, -0.5 * _bh) * K
	_arm_a.scale = Vector2(K, K) * 0.7
	_body = _sp("fogv5_body", 0, Vector2(0.5, 1.0))
	for i in 3:
		var p := _sp("fogv5_puff_%d" % i, 1, Vector2(0.5, 0.8))
		p.position = Vector2((-0.34 + 0.34 * float(i)) * _bw, 0.02 * _bh) * K
		_puffs.append(p)
	_crown = _sp("fogv5_crown", 1, Vector2(0.5, 0.9))
	_crown.position = Vector2(0.1 * _bw, -0.88 * _bh) * K
	_crown.scale = Vector2(K, K) * 0.9
	for k in 2:
		var e := _sp("fogv5_eye_0", 3, Vector2(0.5, 0.5))
		e.position = Vector2((0.06 + 0.2 * float(k)) * _bw, -(0.55 + 0.04 * float(k)) * _bh) * K
		e.scale = Vector2(K, K) * (0.62 if k == 0 else 0.55)
		_eyes.append(e)
	_mouth = _sp("fogv5_mouth_0", 3, Vector2(0.5, 0.5))
	_mouth.position = Vector2(0.16 * _bw, -0.36 * _bh) * K
	_mouth.scale = Vector2(K, K) * 0.7
	_arm_b = _sp("fogv5_arm_b", 4, Vector2(0.05, 0.6))                      # the near arm, in front
	_arm_b.position = Vector2(0.2 * _bw, -0.1 * _bh) * K
	_arm_b.scale = Vector2(K, K) * 0.7


## the body breathes, the arms swing (more with speed, thrown out in a roar), the tail sways, the eyes/mouth follow the mood
func tick(delta: float) -> void:
	_t += delta
	roar = maxf(0.0, roar - delta * 1.3)
	var go := clampf(speed / 230.0, 0.0, 1.0)
	var r := clampf(roar, 0.0, 1.0)
	var step := sin(_t * (3.0 + 3.0 * go))
	_body.scale = Vector2(K * (1.0 + 0.015 * sin(_t * 1.7)), K * (1.0 + 0.03 * sin(_t * 2.3) + 0.03 * r))
	_body.rotation = 0.03 * step * go - 0.04 * r
	_arm_a.rotation = 0.85 - 0.5 * r + 0.28 * sin(_t * (3.0 + 3.0 * go) + 1.5) * (0.4 + go) + 0.04 * sin(_t * 1.1)
	_arm_b.rotation = 0.08 - 0.5 * r + 0.34 * sin(_t * (3.0 + 3.0 * go)) * (0.4 + go) + 0.05 * sin(_t * 1.3)
	_tail.rotation = 0.25 * sin(_t * 2.0 + 0.7) + 0.15 * go * step
	for i in _puffs.size():
		_puffs[i].scale = Vector2(K, K) * (1.0 + 0.08 * sin(_t * 2.6 + float(i) * 2.0))
		_puffs[i].position.y = (0.02 + 0.02 * sin(_t * 2.2 + float(i))) * _bh * K
	_crown.rotation = 0.05 * sin(_t * 2.0)
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 0.14
		_blink_in = randf_range(2.0, 4.5)
	_blink = maxf(0.0, _blink - delta)
	var alert := mood == "alert"
	var face := "fogv5_eye_0" if alert else "fogv5_eye_7"                         # angry when it hunts, heavy lids when it only waits
	if r > 0.3 or wind > 0.2:
		face = "fogv5_eye_2"                                                   # wide, in a roar or before the shot
	if _blink > 0.0:
		face = "fogv5_eye_5"
	for e in _eyes:
		e.texture = _tex(face)
	var m := "fogv5_mouth_3" if alert else "fogv5_mouth_0"
	if r > 0.3:
		m = "fogv5_mouth_1"
	elif wind > 0.2:
		m = "fogv5_mouth_2"
	_mouth.texture = _tex(m)
