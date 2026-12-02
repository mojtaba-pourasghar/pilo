class_name GrandfatherRig
extends PartRig
## The young grandfather, SIDE VIEW (TASK_10): a cut-out of the profile figure of his model sheet (torso with hood, head,
## arm, the long cloak behind the legs, thigh + boot for each leg; far side darker), built by
## tools/build_rig_grandfather.py. Same interface as ArsamRig (vel, on_floor, facing, gliding, on_vine, sliding,
## begin_jump(), landed(), set_base_scale()) so HeroView drives either one; his tool replaces Arsam's bow: `work`
## (0..1) raises the hammer and swings it (the deed work, see WorkSpot).
## Angles: limbs hang down at rest, negative = forward (right), positive = backward; torso lean forward = positive.
## He always faces right; a change of direction is a short soft turn.

signal anticipation_done

const RUN_MAX := 480.0
const ANTICIPATION := 0.09
const MAX_TURN := 14.0
const BODY_SCALE := 0.2
const SOLE_X := 0.62                  ## the boot's sole point: this fraction across the shin picture, at its bottom
const TURN_TIME := 0.16

var vel := Vector2.ZERO
var on_floor := true
var facing := 1.0
var gliding := false
var on_vine := false
var sliding := false
var work := 0.0                       ## 0..1: the work pose with the hammer (the owner of the spot sets it)
var work_swing := 0.0                 ## radians of the hammer's swing, driven by the work spot

var t := 0.0
var phase := 0.0
var state := "idle"
var w_run := 0.0
var w_air := 0.0
var w_glide := 0.0
var w_vine := 0.0
var w_slide := 0.0
var w_crouch := 0.0
var w_work := 0.0
var _crouch_target := 0.0
var _anticipating := 0.0
var _land_t := 0.0
var _prev_vel := Vector2.ZERO
var _acc := Vector2.ZERO
var _sq := 0.0
var _sq_v := 0.0
var _smooth := {}
var _spr := {}
var _face_x := 1.0
var _turn_from := 1.0
var _turn_t := 1.0
var _last_facing := 1.0
var _scale_base := 0.0
var _look := 0.0
var _look_target := 0.0
var _look_timer := 2.0
var _still_t := 0.0


func _ready() -> void:
	if bones.is_empty():
		build("grandfather")
	_init_springs()


func _init_springs() -> void:
	_spr.clear()
	for n in ["cloak_tail", "head", "arm_n", "arm_f"]:
		_spr[n] = [0.0, 0.0]
	if bones.has("hammer"):
		(bones["hammer"] as Node2D).visible = false


func set_base_scale(s: float) -> void:
	_scale_base = s


func BODY_SCALE_USED() -> float:
	return _scale_base if _scale_base > 0.0 else BODY_SCALE


func is_turning() -> bool:
	return _turn_t < 1.0


func begin_jump() -> void:
	_anticipating = ANTICIPATION
	_crouch_target = 1.0


func landed(fall_speed: float) -> void:
	var k := clampf(fall_speed / 900.0, 0.15, 1.0)
	_sq_v += 9.0 * k
	_land_t = 0.06 + 0.1 * k
	_crouch_target = 0.45 + 0.55 * k


func _process(delta: float) -> void:
	if bones.is_empty():
		return
	t += delta
	delta = minf(delta, 1.0 / 20.0)
	var sp_x := absf(vel.x)
	var sp := clampf(sp_x / RUN_MAX, 0.0, 1.0)
	var moving := smoothstep(15.0, 140.0, sp_x)
	_acc = _acc.lerp(((vel - _prev_vel) / maxf(delta, 0.0001)) * Vector2(facing, 1.0), 1.0 - exp(-14.0 * delta))
	_prev_vel = vel
	if _anticipating > 0.0:
		_anticipating -= delta
		if _anticipating <= 0.0:
			_crouch_target = 0.0
			anticipation_done.emit()
	elif _land_t > 0.0:
		_land_t -= delta
		if _land_t <= 0.0:
			_crouch_target = 0.0
	w_run = lerpf(w_run, moving if (on_floor and not sliding) else 0.0, 1.0 - exp(-13.0 * delta))
	w_air = lerpf(w_air, 0.0 if (on_floor or on_vine or sliding) else 1.0, 1.0 - exp(-16.0 * delta))
	w_glide = lerpf(w_glide, 1.0 if (gliding and not on_floor and not on_vine) else 0.0, 1.0 - exp(-9.0 * delta))
	w_vine = lerpf(w_vine, 1.0 if on_vine else 0.0, 1.0 - exp(-12.0 * delta))
	w_slide = lerpf(w_slide, 1.0 if sliding else 0.0, 1.0 - exp(-12.0 * delta))
	w_crouch = lerpf(w_crouch, _crouch_target, 1.0 - exp(-24.0 * delta))
	w_work = lerpf(w_work, work, 1.0 - exp(-14.0 * delta))
	if on_floor and not sliding:
		phase += delta * lerpf(1.0, 2.0, sp) * w_run
	var idle_w := maxf(0.0, 1.0 - w_run - w_air - w_vine - w_slide)
	state = _state_name()
	var pose := _compose(sp, idle_w)
	for k in pose:
		var target: float = pose[k]
		var cur: float = _smooth.get(k, target)
		cur += clampf((target - cur) * (1.0 - exp(-34.0 * delta)), -MAX_TURN * delta, MAX_TURN * delta)
		_smooth[k] = cur
		if k != "lift":
			set_angle(String(k), cur)
	_secondary(delta, sp)
	(bones["hammer"] as Node2D).visible = w_work > 0.05
	_turn(delta)
	_squash(delta)
	_anchor(float(_smooth.get("lift", 0.0)))


func _state_name() -> String:
	if w_work > 0.5 and on_floor:
		return "work"
	if on_vine:
		return "vine"
	if sliding:
		return "slide"
	if w_glide > 0.5:
		return "glide"
	if w_air > 0.5:
		return "jump" if vel.y < 0.0 else "fall"
	if _anticipating > 0.0:
		return "anticipate"
	if _land_t > 0.0:
		return "land"
	if _turn_t < 1.0:
		return "turn"
	if w_run > 0.5:
		return "run" if absf(vel.x) > 300.0 else "walk"
	return "rest" if _still_t > 5.0 else "idle"


func _compose(sp: float, idle_w: float) -> Dictionary:
	var breath := sin(t * 2.0)
	_look_timer -= get_process_delta_time()
	if _look_timer <= 0.0:
		_look_target = randf_range(-0.1, 0.1) if randf() < 0.6 else 0.0
		_look_timer = randf_range(1.5, 4.0)
	_look = lerpf(_look, _look_target, 0.05)
	if on_floor and not sliding and not on_vine and vel.length() < 15.0 and w_work < 0.1:
		_still_t += get_process_delta_time()
	else:
		_still_t = 0.0
	var shift := sin(t * 0.7)
	var idle := {"torso": 0.02 + 0.012 * breath, "head": -0.02 + _look - 0.01 * breath, "arm_n": 0.05 + 0.025 * breath, "arm_f": 0.0,
		"thigh_n": -0.05 + 0.03 * shift, "shin_n": 0.05, "thigh_f": 0.06 - 0.03 * shift, "shin_f": 0.06, "lift": 0.0}
	# run: legs from the shared 8-key tables; the arm swings opposite its leg, a little late
	var amp := 0.55 + 0.6 * sp
	var run := {}
	for pair in [["n", phase], ["f", phase + 0.5]]:
		var side: String = pair[0]
		var ph: float = pair[1]
		run["thigh_" + side] = ArsamRig.cycle(ArsamRig.K_THIGH, ph) * amp - 0.08 * sp
		run["shin_" + side] = ArsamRig.cycle(ArsamRig.K_SHIN, ph) * (0.55 + 0.45 * sp)
	run["arm_n"] = -ArsamRig.cycle(ArsamRig.K_THIGH, phase - 0.07) * (0.55 + 0.6 * sp) - 0.1
	run["arm_f"] = -ArsamRig.cycle(ArsamRig.K_THIGH, phase + 0.43) * (0.55 + 0.6 * sp) - 0.1
	run["torso"] = 0.06 + 0.16 * sp + 0.03 * sin(phase * TAU * 2.0 + 0.6)
	run["head"] = -0.04 - 0.1 * sp
	run["lift"] = (5.0 + 26.0 * sp) * (0.5 + 0.5 * cos(phase * TAU * 2.0 + 0.9))
	# air: rising = lead knee up, arms out; falling = leaning back, arms up, legs forward
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf((vel.y - 60.0) / 420.0, 0.0, 1.0)
	var air := {"thigh_n": lerpf(-1.3, -0.8, rise) - 0.5 * fall, "shin_n": lerpf(1.5, 0.9, rise), "thigh_f": lerpf(-0.6, 0.3, rise) - 0.5 * fall,
		"shin_f": lerpf(1.6, 0.6, rise), "arm_n": lerpf(-1.3, -2.2, rise) - 0.5 * fall, "arm_f": lerpf(1.4, 0.9, rise) + 0.9 * fall,
		"torso": lerpf(0.1, 0.12, rise) - 0.3 * fall, "head": -0.1 + 0.2 * fall, "lift": 0.0}
	var glide := {"thigh_n": 0.7, "shin_n": 0.5, "thigh_f": 0.9, "shin_f": 0.6, "arm_n": -2.5, "arm_f": -2.7, "torso": 0.7, "head": -0.5, "lift": 0.0}
	var vine := {"thigh_n": -0.8, "shin_n": 1.2, "thigh_f": -0.3, "shin_f": 1.0, "arm_n": -2.9, "arm_f": -2.2, "torso": 0.15, "head": -0.1, "lift": 0.0}
	var slide := {"thigh_n": -1.45, "shin_n": 0.2, "thigh_f": -1.3, "shin_f": 0.3, "arm_n": 0.9, "arm_f": 1.2, "torso": -0.62, "head": 0.1, "lift": 0.0}
	var crouch := {"thigh_n": -1.1, "shin_n": 1.8, "thigh_f": -0.7, "shin_f": 1.5, "arm_n": 0.6, "arm_f": 0.5, "torso": 0.5, "head": -0.3, "lift": 0.0}
	# work: the hammer arm raised and swinging, the body leaning into it
	var wk := {"torso": 0.2, "arm_n": -2.15 + work_swing, "arm_f": -0.9, "head": 0.12, "thigh_n": -0.35, "shin_n": 0.4, "thigh_f": 0.25, "shin_f": 0.3, "lift": 0.0}
	var ground_w := 1.0 - w_air
	var p := {}
	for k in idle:
		var v: float = idle[k] * idle_w + float(run.get(k, idle[k])) * w_run + float(air.get(k, idle[k])) * w_air
		v = lerpf(v, float(glide.get(k, v)), w_glide)
		v = lerpf(v, float(vine.get(k, v)), w_vine)
		v = lerpf(v, float(slide.get(k, v)), w_slide)
		v = lerpf(v, float(crouch.get(k, v)), w_crouch * ground_w * (1.0 - w_slide) * (1.0 - w_vine))
		v = lerpf(v, float(wk.get(k, v)), w_work * ground_w)
		p[k] = v
	p["torso"] = float(p["torso"]) + clampf(_acc.x * 0.00009, -0.2, 0.2) * ground_w
	return p


func _secondary(delta: float, sp: float) -> void:
	var fall := clampf(vel.y / 900.0, 0.0, 1.0)
	var rise := clampf(-vel.y / 900.0, 0.0, 1.0)
	# the cloak trails back with speed (positive = back), lifts when falling, flares in a glide
	var wind := 0.05 + 0.22 * sp + 0.35 * fall - 0.1 * rise + 0.3 * w_glide + clampf(_acc.x * 0.0002, -0.1, 0.2)
	wind = lerpf(wind, 0.1, w_crouch * (1.0 - w_air))
	_spring("cloak_tail", wind + sin(t * (4.0 + 3.0 * sp)) * (0.02 + 0.03 * sp), 50.0, 5.0, delta)
	set_angle("cloak_tail", clampf(_spr["cloak_tail"][0], -0.15, 0.5))
	# the head rides on the neck a moment late
	var torso_a := float(_smooth.get("torso", 0.0))
	_spring("head", 0.0, 120.0, 10.0, delta)
	set_angle("head", float(_smooth.get("head", 0.0)) + clampf(_spr["head"][0], -0.2, 0.2) - 0.25 * (torso_a - float(_smooth.get("torso", 0.0))))
	# the arms follow with a little lag (a slack swing)
	for n in ["arm_n", "arm_f"]:
		var slack := (1.0 - w_glide) * (1.0 - w_vine) * (1.0 - w_work)
		_spring(n, 0.0, 70.0, 8.0, delta)
		set_angle(n, float(_smooth.get(n, 0.0)) + clampf(_spr[n][0], -0.4, 0.4) * slack)


func _spring(n: String, target: float, k: float, c: float, delta: float) -> void:
	var s: Array = _spr[n]
	var h := delta / 2.0
	for i in 2:
		s[1] += (-k * (s[0] - target) - c * s[1]) * h
		s[0] += s[1] * h
	s[0] = clampf(s[0], -2.2, 3.4)


func _turn(delta: float) -> void:
	if facing != _last_facing:
		_turn_from = _face_x
		_turn_t = 0.0
		_last_facing = facing
	if _turn_t < 1.0:
		_turn_t = minf(1.0, _turn_t + delta / TURN_TIME)
	_face_x = _turn_from if _turn_t < 0.5 else facing


func _squash(delta: float) -> void:
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf(vel.y / 800.0, 0.0, 1.0)
	var target := -0.1 * rise - 0.06 * fall * (1.0 - w_glide) + 0.08 * w_crouch
	var h := delta / 2.0
	for i in 2:
		_sq_v += (-300.0 * (_sq - target) - 19.0 * _sq_v) * h
		_sq += _sq_v * h
	_sq = clampf(_sq, -0.12, 0.12)
	# a turn passes through a narrower body (there is no 3/4 view of him yet: art request)
	var narrow := lerpf(1.0, 0.62, sin(clampf(_turn_t, 0.0, 1.0) * PI)) if _turn_t < 1.0 else 1.0
	scale = Vector2(_face_x * (1.0 + _sq * 0.8) * BODY_SCALE_USED() * narrow, (1.0 - _sq) * BODY_SCALE_USED())


## The lowest sole rests on the ground (in a slide, the seat).
func _anchor(lift: float) -> void:
	var hips: Node2D = bones["torso"]
	var base: Vector2 = base_pos["torso"]
	hips.position = base
	if not on_floor and not sliding:
		return
	var low := -INF
	for n in ["shin_n", "shin_f"]:
		var szv: Vector2 = Vector2((sprites[n] as Sprite2D).texture.get_size())
		low = maxf(low, rig_point(n, Vector2(szv.x * SOLE_X, szv.y)).y)
	if sliding:
		low = maxf(low, rig_point("torso", Vector2(120.0, 330.0)).y)
	hips.position.y = base.y - low - lift
