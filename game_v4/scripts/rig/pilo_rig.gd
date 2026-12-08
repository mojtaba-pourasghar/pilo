class_name PiloRig
extends PartRig
## TASK_27 row 14: the baby fox Pilo as a V3 part rig (data/rig_pilo.json). The owner sets `mode` and `speed` and calls tick().
##   mode: idle, run, scared, eat, sleep, try, fail, ok, happy, sit (on the haunches, looking up at someone)

var mode := "idle"
var speed := 0.0
var _t := 0.0
var _gait := 0.0
var _blink := 2.0
var _sit := 0.0                  ## 0 standing .. 1 lying down (sleep)
var _crouch := 0.0
var _head := 0.0
var _ears := 0.0
var _haunch := 0.0                ## 0 .. 1 sitting on the haunches


static func make() -> PiloRig:
	var r := PiloRig.new()
	r.build("pilo")
	return r


func _k(v: float, to: float, delta: float, rate := 8.0) -> float:
	return lerpf(v, to, 1.0 - exp(-delta * rate))


func tick(delta: float) -> void:
	_t += delta
	_blink -= delta
	if _blink < -0.14:
		_blink = randf_range(1.4, 4.0)
	var run := clampf(absf(speed) / 220.0, 0.0, 1.0)
	_gait += delta * (6.0 + absf(speed) * 0.022)
	_sit = _k(_sit, 1.0 if mode == "sleep" else 0.0, delta, 3.0)
	_crouch = _k(_crouch, 1.0 if mode in ["scared", "fail"] else 0.0, delta)
	var head_to := 0.0
	var ears_to := 0.0
	var eye := "open"
	var mouth := "closed"
	var wag := 0.18
	var wag_f := 3.0
	var hop := 0.0
	_haunch = _k(_haunch, 1.0 if mode == "sit" else 0.0, delta, 5.0)
	match mode:
		"sit":
			head_to = 0.22 + sin(_t * 0.6) * 0.09 - 0.12 * maxf(0.0, sin(_t * 0.23))
			ears_to = maxf(0.0, sin(_t * 1.1) - 0.8) * 1.6
			mouth = "grin" if sin(_t * 0.4) > 0.3 else "closed"
			wag = 0.3
			wag_f = 3.4
		"scared":
			head_to = 0.18
			ears_to = -0.55
			eye = "scared"
			mouth = "whimper"
			wag = 0.04
			wag_f = 18.0
		"eat":
			head_to = 0.55 + sin(_t * 11.0) * 0.08
			eye = "happy"
			mouth = "eat" if sin(_t * 11.0) > 0.0 else "open"
			wag = 0.3
			wag_f = 7.0
		"sleep":
			head_to = 0.42
			ears_to = -0.25
			eye = "closed"
			wag = 0.03
			wag_f = 1.2
		"try":
			head_to = -0.18
			ears_to = 0.12
			eye = "focus"
			mouth = "open"
		"fail":
			head_to = 0.3
			ears_to = -0.45
			eye = "sad"
			mouth = "whimper"
			wag = 0.03
		"ok":
			head_to = -0.1
			eye = "focus"
			mouth = "grin"
			wag = 0.42
			wag_f = 9.0
			hop = absf(sin(_t * 5.0))
		"happy":
			eye = "happy"
			mouth = "tongue"
			wag = 0.45
			wag_f = 10.0
			hop = absf(sin(_t * 6.0))
		_:
			head_to = sin(_t * 0.7) * 0.07
			mouth = "grin" if run > 0.2 else "closed"
	if eye == "open" and _blink < 0.0:
		eye = "closed"
	_head = _k(_head, head_to, delta)
	_ears = _k(_ears, ears_to + sin(_t * 2.3) * 0.04, delta)
	var shake := sin(_t * 55.0) * 2.2 * (1.0 if mode == "scared" else 0.0)
	var bounce := absf(sin(_gait)) * run * 20.0 + hop * 26.0
	var breath := sin(_t * (1.7 if mode == "sleep" else 3.0)) * (0.035 if mode == "sleep" else 0.012)
	var torso := bones["torso"] as Node2D
	torso.position = base_pos["torso"] + Vector2(shake, -bounce + _crouch * 26.0 + _sit * 62.0 + _haunch * 60.0)
	torso.rotation = float(rest["torso"]) + cos(_gait) * 0.07 * run - _haunch * 0.55
	torso.scale = Vector2(1.0 - breath, 1.0 + breath)
	# trot: diagonal pairs move together
	for leg in [["fore_n", "fore_low_n", 0.0], ["hind_f", "hind_low_f", 0.0], ["fore_f", "fore_low_f", PI], ["hind_n", "hind_low_n", PI]]:
		var ph: float = _gait + float(leg[2])
		var front: bool = String(leg[0]).begins_with("fore")
		var up := -sin(ph) * 0.65 * run + hop * (-0.35 if front else 0.3)
		var low := maxf(0.0, cos(ph)) * (0.9 if front else -0.5) * run
		up += _sit * (-1.15 if front else -1.25) + _crouch * (-0.28 if front else -0.45)
		low += _sit * (0.1 if front else 0.55) + _crouch * (0.35 if front else 0.5)
		up += _haunch * (0.5 if front else -0.95)
		low += _haunch * (0.05 if front else 1.95)
		set_angle(String(leg[0]), up)
		set_angle(String(leg[1]), low)
	set_angle("head", _head + sin(_gait * 2.0) * 0.03 * run)
	set_angle("ear_n", _ears)
	set_angle("ear_f", _ears * 0.8)
	for i in 3:
		var n := "tail_%d" % (i + 1)
		set_angle(n, sin(_t * wag_f - i * 0.8) * wag * (0.6 + 0.2 * i) - _sit * 0.42 - _crouch * 0.3 - run * 0.1 + _haunch * (0.18 if i == 0 else 0.12))
	set_variant("eye", eye)
	set_variant("mouth", mouth)
