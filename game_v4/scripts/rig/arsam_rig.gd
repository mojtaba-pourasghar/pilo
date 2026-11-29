class_name ArsamRig
extends PartRig
## Arsam, SIDE VIEW (TASK_02): a profile cut-out rig built only from the v5 profile sheets.
## He always faces right (the direction of motion); turning is a short soft turn of the whole body,
## never a swap to a front picture.
##
## States: idle (breath, weight shift, glances, blinks), walk/run (8-key cycle: contact, down, passing,
## up for each leg, slack swinging arms with springs), anticipation, jump, fall, land, glide, vine, slide.
## Poses come from art_in/ch01/characters/arsam_keyposes_v2.png. The face is alive: random blinks every
## 2-5 s, eyes / brows / mouth follow the state; hands change shape with the action (never one fixed fist).
## The owner feeds motion (vel, on_floor, facing, gliding, vine, sliding) and calls begin_jump() / landed().

signal anticipation_done

const RUN_MAX := 480.0
const ANTICIPATION := 0.09
const MAX_TURN := 14.0             ## rad/s: no joint ever turns faster
const SOLE_Y := 206.0              ## boot picture px: the sole
const BODY_SCALE := 0.135          ## ~150 px tall on a 720p screen

var vel := Vector2.ZERO
var on_floor := true
var facing := 1.0
var gliding := false
var on_vine := false
var sliding := false

var t := 0.0
var phase := 0.0
var state := "idle"

var w_run := 0.0
var w_air := 0.0
var w_glide := 0.0
var w_vine := 0.0
var w_slide := 0.0
var w_crouch := 0.0
var _crouch_target := 0.0
var _anticipating := 0.0
var _land_t := 0.0
var _prev_vel := Vector2.ZERO
var _acc := Vector2.ZERO
var _sq := 0.0
var _sq_v := 0.0
var _spr := {}
var _smooth := {}
var _blink_t := 3.0
var _blink_phase := -1.0
var _look := 0.0
var _look_target := 0.0
var _look_timer := 2.0
var _face_x := 1.0                 ## the visible facing: eases through the turn
var _turn_from := 1.0
var _turn_t := 1.0
var _last_facing := 1.0
var _land_face := 0.0

# one run cycle, 8 keys per leg: contact, down, passing, up, toe-off, swing, swing-pass, reach
const K_THIGH := [-0.72, -0.42, 0.0, 0.42, 0.74, 0.18, -0.42, -0.74]
const K_SHIN := [0.22, 0.55, 0.14, 0.2, 0.9, 1.75, 1.35, 0.5]
const K_FOOT := [-0.28, 0.0, 0.0, 0.18, 0.55, 0.45, 0.05, -0.22]    ## world angle of the foot, + = toe down


func _ready() -> void:
	if bones.is_empty():
		build("arsam")
	_init_springs()


func setup(who_name := "arsam") -> void:
	build(who_name)
	_init_springs()


func _init_springs() -> void:
	_spr.clear()
	for n in ["scarf_1", "scarf_2", "scarf_3", "scarf_4", "hair_front", "hair_back", "bag", "hourglass", "forearm_n", "forearm_f", "hand_n", "hand_f", "head"]:
		_spr[n] = [0.0, 0.0]


func begin_jump() -> void:
	_anticipating = ANTICIPATION
	_crouch_target = 1.0


func landed(fall_speed: float) -> void:
	var k := clampf(fall_speed / 900.0, 0.15, 1.0)
	_sq_v += 9.0 * k
	_land_t = 0.06 + 0.1 * k
	_crouch_target = 0.45 + 0.55 * k
	_land_face = 0.18 + 0.1 * k


## Smooth periodic (Catmull-Rom) lookup in an 8-key table, p in cycles.
static func cycle(keys: Array, p: float) -> float:
	var n := keys.size()
	var x := fposmod(p, 1.0) * n
	var i := int(floor(x))
	var f := x - i
	var p0: float = keys[(i - 1 + n) % n]
	var p1: float = keys[i % n]
	var p2: float = keys[(i + 1) % n]
	var p3: float = keys[(i + 2) % n]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)


func _process(delta: float) -> void:
	if bones.is_empty():
		return
	t += delta
	delta = minf(delta, 1.0 / 20.0)
	var sp_x := absf(vel.x)
	var sp := clampf(sp_x / RUN_MAX, 0.0, 1.0)
	var moving := smoothstep(15.0, 140.0, sp_x)
	var a_world := (vel - _prev_vel) / maxf(delta, 0.0001)
	_prev_vel = vel
	_acc = _acc.lerp(a_world * Vector2(facing, 1.0), 1.0 - exp(-14.0 * delta))
	if _anticipating > 0.0:
		_anticipating -= delta
		if _anticipating <= 0.0:
			_crouch_target = 0.0
			anticipation_done.emit()
	elif _land_t > 0.0:
		_land_t -= delta
		if _land_t <= 0.0:
			_crouch_target = 0.0
	_land_face = maxf(0.0, _land_face - delta)
	var rate := 1.0 - exp(-13.0 * delta)
	w_run = lerpf(w_run, moving if (on_floor and not sliding) else 0.0, rate)
	w_air = lerpf(w_air, 0.0 if (on_floor or on_vine or sliding) else 1.0, 1.0 - exp(-16.0 * delta))
	w_glide = lerpf(w_glide, 1.0 if (gliding and not on_floor and not on_vine) else 0.0, 1.0 - exp(-9.0 * delta))
	w_vine = lerpf(w_vine, 1.0 if on_vine else 0.0, 1.0 - exp(-12.0 * delta))
	w_slide = lerpf(w_slide, 1.0 if sliding else 0.0, 1.0 - exp(-12.0 * delta))
	w_crouch = lerpf(w_crouch, _crouch_target, 1.0 - exp(-24.0 * delta))
	if on_floor and not sliding:
		# cycles per second: a walk is slow, a full run is a 0.5 s cycle
		phase += delta * lerpf(1.0, 2.0, sp) * w_run
	var idle_w := maxf(0.0, 1.0 - w_run - w_air - w_vine - w_slide)
	state = _state_name()
	var pose := _compose(sp, idle_w)
	for k in pose:
		var target: float = pose[k]
		var cur: float = _smooth.get(k, target)
		var step := (target - cur) * (1.0 - exp(-34.0 * delta))
		cur += clampf(step, -MAX_TURN * delta, MAX_TURN * delta)
		_smooth[k] = cur
		if k != "hips_lift" and k != "lean_y":
			set_angle(String(k), cur)
	_secondary(delta, sp)
	_face(delta)
	_hands()
	_turn(delta)
	_squash(delta, idle_w)
	_anchor(float(_smooth.get("hips_lift", 0.0)))
	queue_redraw()


func _state_name() -> String:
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
	return "idle"


func _compose(sp: float, idle_w: float) -> Dictionary:
	var breath := sin(t * 2.2)
	# ---- idle: breath, weight shift, loose arms; a glance now and then (head only)
	_look_timer -= get_process_delta_time()
	if _look_timer <= 0.0:
		_look_target = randf_range(-0.12, 0.12) if randf() < 0.6 else 0.0
		_look_timer = randf_range(1.5, 4.0)
	_look = lerpf(_look, _look_target, 0.03)
	var shift := sin(t * 0.7)
	var idle := {
		"torso": 0.03 + 0.012 * breath + 0.01 * shift, "head": -0.03 + _look - 0.01 * breath,
		"sleeve_n": 0.12 + 0.025 * breath, "forearm_n": -0.2, "sleeve_f": 0.02 - 0.02 * breath, "forearm_f": -0.18,
		"thigh_n": -0.05 + 0.03 * shift, "shin_n": 0.06, "thigh_f": 0.08 - 0.03 * shift, "shin_f": 0.08,
		"hips_lift": 0.0,
	}
	idle["boot_n"] = -(idle.thigh_n + idle.shin_n)
	idle["boot_f"] = -(idle.thigh_f + idle.shin_f)
	# ---- run / walk from the 8-key cycle (near leg phase = phase, far leg half a cycle later)
	var amp := 0.5 + 0.5 * sp                      # a walk uses half the swing
	var run := {}
	for pair in [["n", phase], ["f", phase + 0.5]]:
		var side: String = pair[0]
		var ph: float = pair[1]
		var thigh := cycle(K_THIGH, ph) * amp - 0.05
		var shin := cycle(K_SHIN, ph) * (0.6 + 0.4 * sp)
		run["thigh_" + side] = thigh
		run["shin_" + side] = shin
		run["boot_" + side] = -(thigh + shin) + cycle(K_FOOT, ph) * (0.5 + 0.5 * sp)
	# arms: opposite to the leg on the same side, a little late (follow-through); the elbows are bent and slack
	var arm_n := -cycle(K_THIGH, phase - 0.07) * (0.55 + 0.35 * sp)
	var arm_f := -cycle(K_THIGH, phase + 0.43) * (0.55 + 0.35 * sp)
	run["sleeve_n"] = arm_n + 0.1
	run["sleeve_f"] = arm_f + 0.05
	run["forearm_n"] = -(0.7 + 0.55 * sp) - 0.35 * maxf(0.0, -arm_n)
	run["forearm_f"] = -(0.7 + 0.55 * sp) - 0.35 * maxf(0.0, -arm_f)
	run["torso"] = 0.08 + 0.2 * sp + 0.035 * sin(phase * TAU * 2.0 + 0.6)
	run["head"] = -0.05 - 0.1 * sp - 0.03 * sin(phase * TAU * 2.0)
	run["hips_lift"] = (6.0 + 22.0 * sp) * (0.5 + 0.5 * cos(phase * TAU * 2.0 + 0.9))
	# ---- air: rising = lead knee up, arms wide; falling = arms up and back, legs forward (keyposes 2 and 3)
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf(vel.y / 800.0, 0.0, 1.0)
	var air := {
		"thigh_n": lerpf(-0.55, -1.15, rise) + 0.0, "shin_n": lerpf(0.7, 1.45, rise),
		"thigh_f": lerpf(-0.15, 0.2, rise) - 0.55 * fall, "shin_f": lerpf(0.6, 1.3, rise) - 0.4 * fall,
		"sleeve_n": lerpf(-1.55, -1.15, rise) + 1.0 * fall * 0.0, "forearm_n": lerpf(-0.2, -0.15, rise),
		"sleeve_f": lerpf(1.45, 1.1, rise), "forearm_f": lerpf(-0.15, -0.2, rise),
		"torso": lerpf(-0.05, 0.1, rise) - 0.22 * fall, "head": lerpf(0.0, -0.12, rise) + 0.1 * fall,
		"hips_lift": 0.0,
	}
	# falling (keypose 3): near arm up and back, far arm forward-up, legs thrown forward
	air["sleeve_n"] = lerpf(air.sleeve_n, 2.5, fall)
	air["sleeve_f"] = lerpf(air.sleeve_f, -2.55, fall)
	air["thigh_n"] = lerpf(air.thigh_n, -1.2, fall)
	air["shin_n"] = lerpf(air.shin_n, 0.25, fall)
	air["boot_n"] = -(air.thigh_n + air.shin_n) + 0.5
	air["boot_f"] = -(air.thigh_f + air.shin_f) + 0.6
	# ---- glide (keypose 4): body nearly flat, legs trailing, arms forward holding the cape
	var glide := {
		"thigh_n": 1.05 + 0.04 * sin(t * 3.0), "shin_n": 0.35, "thigh_f": 1.2 + 0.04 * sin(t * 3.0 + 1.0), "shin_f": 0.45,
		"sleeve_n": -2.25, "forearm_n": -0.25, "sleeve_f": -2.1, "forearm_f": -0.2,
		"torso": 1.05 + 0.03 * sin(t * 2.4), "head": -0.5, "hips_lift": 0.0,
	}
	glide["boot_n"] = -(glide.thigh_n + glide.shin_n) + 0.45
	glide["boot_f"] = -(glide.thigh_f + glide.shin_f) + 0.45
	# ---- vine (keypose 5): both hands up the vine, body hanging, legs trailing
	var vine := {
		"thigh_n": 0.55, "shin_n": 0.95, "thigh_f": 0.2, "shin_f": 0.6,
		"sleeve_n": -2.75, "forearm_n": -0.35, "sleeve_f": -2.55, "forearm_f": -0.3,
		"torso": 0.04, "head": 0.1, "hips_lift": 0.0,
	}
	vine["boot_n"] = -(vine.thigh_n + vine.shin_n) + 0.7
	vine["boot_f"] = -(vine.thigh_f + vine.shin_f) + 0.6
	# ---- slide (keypose 6): sitting back on the slope, legs out in front, hands behind
	var slide := {
		"thigh_n": -1.35, "shin_n": 0.3, "thigh_f": -1.22, "shin_f": 0.4,
		"sleeve_n": 0.55, "forearm_n": 0.35, "sleeve_f": 0.95, "forearm_f": 0.3,
		"torso": -0.5 + 0.04 * sin(t * 6.0), "head": 0.35, "hips_lift": 0.0,
	}
	slide["boot_n"] = -(slide.thigh_n + slide.shin_n) - 0.3
	slide["boot_f"] = -(slide.thigh_f + slide.shin_f) - 0.2
	# ---- crouch (anticipation and landing)
	var crouch := {
		"thigh_n": -1.0, "shin_n": 1.55, "thigh_f": -0.6, "shin_f": 1.25, "sleeve_n": 0.65, "forearm_n": -0.8,
		"sleeve_f": 0.35, "forearm_f": -0.6, "torso": 0.42, "head": -0.3, "hips_lift": 0.0,
	}
	crouch["boot_n"] = -(crouch.thigh_n + crouch.shin_n)
	crouch["boot_f"] = -(crouch.thigh_f + crouch.shin_f)
	var ground_w := 1.0 - w_air
	var p := {}
	for k in idle:
		var v: float = idle[k] * idle_w + float(run.get(k, idle[k])) * w_run + float(air.get(k, idle[k])) * w_air
		v = lerpf(v, float(glide.get(k, v)), w_glide)
		v = lerpf(v, float(vine.get(k, v)), w_vine)
		v = lerpf(v, float(slide.get(k, v)), w_slide)
		v = lerpf(v, float(crouch.get(k, v)), w_crouch * ground_w * (1.0 - w_slide) * (1.0 - w_vine))
		p[k] = v
	# inertia: lean into an acceleration, back when braking
	var lean_in := clampf(_acc.x * 0.00009, -0.2, 0.2) * ground_w
	p["torso"] = float(p["torso"]) + lean_in
	p["head"] = float(p["head"]) - lean_in * 0.5
	return p


## Secondary motion: springs lag the body: the scarf (4 chained pieces), hair, bag, hourglass, slack elbows and wrists.
func _secondary(delta: float, sp: float) -> void:
	var ax := _acc.x
	var vy := vel.y
	var fall := clampf(vy / 900.0, 0.0, 1.0)
	var rise := clampf(-vy / 900.0, 0.0, 1.0)
	# scarf trails back with speed (positive = back), lifts when falling, streams up in a glide, hangs on a vine
	var wind := 0.22 + 0.95 * sp + 1.1 * fall - 0.3 * rise
	wind = lerpf(wind, 1.9, w_glide)
	wind = lerpf(wind, 1.2, w_vine)
	wind = lerpf(wind, 1.7, w_slide)
	wind += clampf(ax * 0.0005, -0.5, 0.7)
	for i in 4:
		var n := "scarf_%d" % (i + 1)
		var flutter := (0.06 + 0.2 * sp + 0.12 * w_glide) * sin(t * (6.0 + 3.0 * sp) - i * 1.1)
		var target := wind / 4.0 * (0.8 + 0.12 * i) + flutter - (0.0 if i > 0 else 0.0)
		_spring(n, target, 70.0 - 9.0 * i, 6.5, delta)
		set_angle(n, _spr[n][0] + (0.0 if i > 0 else 0.0))
	var bounce := (0.05 + 0.08 * sp) * sin(phase * TAU * 2.0) * w_run
	_spring("hair_front", clampf(ax * 0.0004 - vy * 0.00012, -0.4, 0.4) + bounce, 90.0, 6.0, delta)
	_spring("hair_back", clampf(ax * 0.0003 - vy * 0.0001, -0.35, 0.35) - bounce * 0.7, 70.0, 5.0, delta)
	_spring("bag", clampf(0.06 + ax * 0.0005 - vy * 0.00015, -0.8, 0.8) + bounce * 1.5, 50.0, 3.6, delta)
	_spring("hourglass", clampf(0.03 + ax * 0.0006 - vy * 0.0002, -0.9, 0.9) + bounce * 1.2, 60.0, 3.2, delta)
	for n in ["hair_front", "hair_back", "bag", "hourglass"]:
		set_angle(n, _spr[n][0])
	# slack arms: the elbow and the wrist follow the swing with a lag and a little overshoot (no stiff arms)
	for side in ["n", "f"]:
		var fa: String = "forearm_" + side
		var target_f: float = _smooth.get(fa, 0.0)
		var slack := (1.0 - w_glide) * (1.0 - w_vine) * (1.0 - w_slide)
		_spring(fa, 0.0, 60.0, 7.0, delta)       # the spring itself is the extra lag on top of the pose
		set_angle(fa, target_f + _spr[fa][0] * slack)
		var ha: String = "hand_" + side
		_spring(ha, clampf(ax * 0.0003, -0.3, 0.3) + (0.25 * sp) * sin(phase * TAU + 1.5) * w_run, 80.0, 6.0, delta)
		set_angle(ha, _spr[ha][0] * slack)
	# the head rides on the neck with a small lag
	_spring("head", 0.0, 120.0, 9.0, delta)
	set_angle("head", float(_smooth.get("head", 0.0)) + _spr["head"][0] * 0.0)


func _spring(n: String, target: float, k: float, c: float, delta: float) -> void:
	var s: Array = _spr[n]
	var h := delta / 2.0
	for i in 2:
		s[1] += (-k * (s[0] - target) - c * s[1]) * h
		s[0] += s[1] * h
	s[0] = clampf(s[0], -2.2, 3.4)


## The face: blinks every 2-5 s; eyes, brows and mouth follow the state.
func _face(delta: float) -> void:
	_blink_t -= delta
	if _blink_t <= 0.0 and _blink_phase < 0.0:
		_blink_phase = 0.0
		_blink_t = randf_range(2.0, 5.0)
	var eye := "open"
	if _blink_phase >= 0.0:
		_blink_phase += delta
		if _blink_phase < 0.05:
			eye = "half"
		elif _blink_phase < 0.12:
			eye = "closed"
		elif _blink_phase < 0.17:
			eye = "half"
		else:
			_blink_phase = -1.0
	var mouth := "smile"
	var brow := "up"
	match state:
		"jump":
			mouth = "grin"
		"fall":
			eye = "wide"
			mouth = "oh"
		"land":
			eye = "closed" if _land_face > 0.0 else eye
			brow = "down"
		"anticipate":
			eye = "half"
			mouth = "firm"
			brow = "down"
		"glide":
			mouth = "grin"
		"vine":
			mouth = "smile"
		"slide":
			mouth = "grin"
			eye = "happy" if _blink_phase < 0.0 else eye
		"run":
			mouth = "grin" if absf(vel.x) > 380.0 else "smile"
		"turn":
			brow = "down"
	set_variant("eye", eye)
	set_variant("mouth", mouth)

	# a glance: the eye shifts a little with the head's look direction
	(bones["eye"] as Node2D).position.x = (base_pos["eye"] as Vector2).x + _look * 25.0


## Hands change with the action: loose fist while running, open falling, a grip on the vine.
func _hands() -> void:
	var n := "relaxed"
	var f := "relaxed"
	match state:
		"run":
			n = "fist"
			f = "fist"
		"walk":
			n = "relaxed"
			f = "relaxed"
		"anticipate", "land":
			n = "fist_tight"
			f = "fist"
		"jump":
			n = "spread"
			f = "spread"
		"fall":
			n = "spread"
			f = "palm"
		"glide":
			n = "fist_tight"
			f = "fist_tight"
		"vine":
			n = "vine"
			f = "vine"
		"slide":
			n = "ledge"
			f = "spread"
	set_variant("hand_n", n)
	set_variant("hand_f", f)


## A turn is a short soft turn of the whole body (0.16 s), never an instant flip.
func _turn(delta: float) -> void:
	if facing != _last_facing:
		_turn_from = _face_x
		_turn_t = 0.0
		_last_facing = facing
	if _turn_t < 1.0:
		_turn_t = minf(1.0, _turn_t + delta / 0.16)
	var e := smoothstep(0.0, 1.0, _turn_t)
	_face_x = lerpf(_turn_from, facing, e)


func _squash(delta: float, _idle_w: float) -> void:
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf(vel.y / 800.0, 0.0, 1.0)
	var target := -0.1 * rise - 0.06 * fall * (1.0 - w_glide) + 0.08 * w_crouch
	var h := delta / 2.0
	for i in 2:
		_sq_v += (-300.0 * (_sq - target) - 19.0 * _sq_v) * h
		_sq += _sq_v * h
	_sq = clampf(_sq, -0.12, 0.12)
	var sy := 1.0 - _sq
	var sx := 1.0 + _sq * 0.8
	# breathing in idle: the chest rises a little (torso picture only)
	var breath := 1.0 + 0.012 * sin(t * 2.2) * (1.0 - w_run)
	(sprites["torso"] as Sprite2D).scale.y = (scales["torso"] as Vector2).y * breath
	# the turn passes through a narrow profile (0.3) so it reads as turning, not as a pop
	var turn_narrow := lerpf(1.0, 0.3, sin(clampf(_turn_t, 0.0, 1.0) * PI)) if _turn_t < 1.0 else 1.0
	scale = Vector2(_face_x * sx * BODY_SCALE_USED() * turn_narrow, sy * BODY_SCALE_USED())


var _scale_base := 0.0


func set_base_scale(s: float) -> void:
	_scale_base = s


func BODY_SCALE_USED() -> float:
	return _scale_base if _scale_base > 0.0 else BODY_SCALE


## Pseudo-IK: the lowest sole rests on the ground; in a slide the seat does.
func _anchor(lift: float) -> void:
	var hips: Node2D = bones["hips"]
	var base: Vector2 = base_pos["hips"]
	hips.position = base
	if not on_floor and not sliding:
		return
	var low := -INF
	for n in ["boot_n", "boot_f"]:
		var pt := rig_point(n, Vector2(70.0, SOLE_Y))
		low = maxf(low, pt.y)
	if sliding:
		low = maxf(low, rig_point("hips", Vector2(95.0, 200.0)).y)
	hips.position.y = base.y - low - lift
