class_name ArsamRig
extends PartRig
## Arsam, SIDE VIEW (TASK_05): a profile cut-out rig. The head is ONE picture with its hair (headfull_v8: calm,
## looking up, looking down; 3/4 head for the turn); only four small curls move (<= 6 deg, delayed). The painted face
## is the base; eyelids (closed/half/wink) and the v7 mouths are put on top of it. The scarf knot is pinned to the neck,
## the chain is pinned to the knot (first piece +-25 deg, the rest +-35 deg, springs). Tunic, shorts, sleeves, bag + strap,
## hourglass and the 3/4 tunic of the turn from torso_v7;
## arms, legs, boots, neck and scarf (long chain + three-piece glide wing) from the v6 sheets; hands from v5.
## He always faces right (the direction of motion); turning is a short soft turn of the whole body,
## never a swap to a front picture.
##
## States: idle (breath, weight shift, glances, blinks), rest (after 5 s still: looks around, taps a foot), walk/run (8-key cycle: contact, down, passing,
## up for each leg, slack swinging arms with springs), anticipation, jump, fall, land, glide, vine, slide.
## Poses come from art_in/ch01/characters/arsam_keyposes_v2.png. The face is alive: random blinks every
## 2-5 s, eyes / mouth follow the state; hands change shape with the action (never one fixed fist).
## The owner feeds motion (vel, on_floor, facing, gliding, vine, sliding) and calls begin_jump() / landed().

signal anticipation_done

const RUN_MAX := 480.0
const ANTICIPATION := 0.09
const MAX_TURN := 14.0             ## rad/s: no joint ever turns faster
const SOLE_Y := 280.0              ## boot picture px (after the stub cut): the sole
const BODY_SCALE := 0.234          ## ~190 px tall on a 720p screen (the rest pose is ~811 rig units)
const TURN_TIME := 0.2             ## s: profile -> 3/4 -> opposite profile
const CURL_MAX := 0.105             ## rad (6 deg): the most a hair curl may turn
const SCARF_LIM_FIRST := 0.436     ## rad (25 deg): the first scarf piece, from the knot
const SCARF_LIM := 0.61            ## rad (35 deg): the other pieces
const SCARF_TURN_RATE := 9.0       ## rad/s: the fastest a scarf piece moves into / out of the turn pose
const SCARF_RATE := 1.1            ## rad/s: the fastest a scarf piece turns
const SCARF_HANG := [-0.33, -0.25, -0.1, 0.0]    ## the scarf hanging straight down (the middle of a turn)
const REST_AFTER := 5.0            ## s of standing still before the "rest" idle

var vel := Vector2.ZERO
var on_floor := true
var facing := 1.0
var gliding := false
var on_vine := false
var climbing := false           ## TASK_30: going up (or down) a vine hand over hand
var climb_phase := 0.0          ## 0..1: one reach with each hand
var mantle := 0.0               ## 1..0: pulling over the edge at the top
var w_climb := 0.0
var sliding := false
var swim := ""                      ## "" or a SwimPose kind (set by HeroView in water)
var swim_egg := false
var breath_mode := ""                ## TASK_40 row 1 under water: "reed" / "puff" (lips pressed: he has no cheek picture) / "gasp" / ""
const OUCH := 0.6
var ouch_t := 0.0                  ## > 0: just knocked (Q54: eyes shut, mouth open, the body jolts back, scarf / cloak shaken)


func ouch() -> void:
	if ouch_t > OUCH * 0.5:
		return
	ouch_t = OUCH
	for i in 4:
		var n := "scarf_%d" % (i + 1)
		if _spr.has(n):
			_spr[n][1] += 5.0 + 2.0 * i
	_sq_v += 6.0


## the jolt added on top of whatever he was doing: back, arms flung, knees up, then home
func _jolt(p: Dictionary, arm: String) -> void:
	var k := sin(PI * clampf(1.0 - ouch_t / OUCH, 0.0, 1.0))
	var add := {"torso": -0.42, "head": -0.28, arm + "_n": -1.5, arm + "_f": 1.1, "forearm_n": -0.5, "forearm_f": -0.4,
		"thigh_n": -0.55, "shin_n": 0.7, "thigh_f": 0.25, "shin_f": 0.35}
	for key in add:
		if p.has(key):
			p[key] = float(p[key]) + float(add[key]) * k

var t := 0.0
var phase := 0.0
var cadence := -1.0               ## step 129: strides a second set by the caller (a companion's feet do not slide); < 0: from the speed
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
var _face_x := 1.0                 ## the visible facing (flips in the middle of the turn)
var _turn_from := 1.0
var _turn_t := 1.0
var _last_facing := 1.0
var _land_face := 0.0
var _still_t := 0.0                ## s standing still (idle) -> rest
var _torso_lag := 0.0              ## the head follows the torso a little late
var _tap := 0.0
## the bow shot (bow_shot.gd drives these): w = how much the shooting pose is on (0..1), pull = how far the string
## is drawn (0..1), aim = elevation of the shot above the horizon (rad, + = up), kick = the recoil after the release
var bow_w := 0.0
var bow_pull := 0.0
var bow_aim := 0.0
var bow_kick := 0.0
var _since_turn := 9.0             ## s since the last turn ended (the scarf is still settling for a moment)
var _scarf_o := {}                 ## the scarf pieces' final angles
var _scarf_a := {}                 ## the scarf pieces' angles (rate limited)

# one run cycle, 8 keys per leg: contact, down, passing, up, toe-off, swing, swing-pass, reach
const K_THIGH := [-0.8, -0.48, 0.0, 0.46, 0.82, 0.22, -0.46, -0.84]
const K_SHIN := [0.2, 0.55, 0.14, 0.22, 1.0, 1.95, 1.45, 0.5]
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
	if sprites.has("torso34"):
		(sprites["torso34"] as Sprite2D).visible = false
		(sprites["head34"] as Sprite2D).visible = false
	for n in ["strap", "wing_l", "wing_r", "wing_tl", "scarf_1", "scarf_2", "scarf_3", "scarf_4", "curl_1", "curl_2", "curl_3", "curl_4", "bag", "hourglass", "forearm_n", "forearm_f", "hand_n", "hand_f", "head"]:
		_spr[n] = [0.0, 0.0]


## True while the soft turn runs (the pictures swap through the 3/4 view).
func is_turning() -> bool:
	return _turn_t < 1.0 or _since_turn < 0.3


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
	var moving := smoothstep(4.0, 60.0, sp_x) if gait else smoothstep(15.0, 140.0, sp_x)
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
	w_run = lerpf(w_run, moving if (on_floor and not sliding) else 0.0, 1.0 - exp(-26.0 * delta) if gait and moving > w_run else rate)
	w_air = lerpf(w_air, 0.0 if (on_floor or on_vine or sliding) else 1.0, 1.0 - exp(-16.0 * delta))
	w_glide = lerpf(w_glide, 1.0 if (gliding and not on_floor and not on_vine) else 0.0, 1.0 - exp(-9.0 * delta))
	w_vine = lerpf(w_vine, 1.0 if on_vine else 0.0, 1.0 - exp(-12.0 * delta))
	w_climb = lerpf(w_climb, 1.0 if climbing else 0.0, 1.0 - exp(-14.0 * delta))
	w_slide = lerpf(w_slide, 1.0 if sliding else 0.0, 1.0 - exp(-12.0 * delta))
	w_crouch = lerpf(w_crouch, _crouch_target, 1.0 - exp(-24.0 * delta))
	act_t = act_t + delta if act != "" else 0.0
	w_act = lerpf(w_act, 1.0 if (act != "" and ActPose.is_act(act)) else 0.0, 1.0 - exp(-14.0 * delta))
	if on_floor and not sliding:
		# cycles per second: a walk is slow, a full run is a 0.5 s cycle
		phase += delta * (gait_rate(vel.x * facing, sp) if gait else (lerpf(1.0, 2.0, sp) if cadence < 0.0 else cadence) * w_run)
	var idle_w := maxf(0.0, 1.0 - w_run - w_air - w_vine - w_slide)
	if on_floor and not sliding and not on_vine and sp_x < 15.0 and _anticipating <= 0.0 and _land_t <= 0.0:
		_still_t += delta
	else:
		_still_t = 0.0
	state = _state_name()
	var pose := _compose(sp, idle_w)
	if ouch_t > 0.0:
		ouch_t -= delta
		_jolt(pose, "sleeve")
	for k in pose:
		var target: float = pose[k]
		var cur: float = _smooth.get(k, target)
		var quick: bool = gait and w_run > 0.5 and (k.begins_with("thigh") or k.begins_with("shin") or k.begins_with("boot") or k == "hips_lift")
		var step := (target - cur) * (1.0 - exp((-90.0 if quick else -34.0) * delta))
		var most: float = 1e9 if quick and k == "hips_lift" else (30.0 if quick else MAX_TURN) * delta
		cur += clampf(step, -most, most)
		_smooth[k] = cur
		if k != "hips_lift" and k != "lean_y":
			set_angle(String(k), cur)
	_secondary(delta, sp)
	_face(delta)
	_hands()
	_turn(delta)
	_squash(delta, idle_w)
	limit_joints()
	limit_boots()
	_anchor(float(_smooth.get("hips_lift", 0.0)))
	# the elbow caps cover the crease of a deep bend: invisible below 60 deg, fully there from 80 deg
	for side in ["n", "f"]:
		if sprites.has("elbow_cap_" + side):
			(sprites["elbow_cap_" + side] as Sprite2D).modulate.a = smoothstep(deg_to_rad(60.0), deg_to_rad(80.0), -angle_of("forearm_" + side)) * (1.0 - 0.7 * clampf(bow_w, 0.0, 1.0))
	update_skins()
	queue_redraw()


func _state_name() -> String:
	if bow_w > 0.5 and not on_vine:
		return "shoot"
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
	return "rest" if _still_t > REST_AFTER else "idle"


## The menu (TASK_29): sitting on a ledge, legs over the edge, swinging a little; the seat is SEAT_Y rig px above `position`.
const SEAT_Y := 450.0
var act := "":                     ## TASK_35 row 6: an action made of this puppet's own joints (ActPose)
	set(v):
		if v != act:
			act_t = 0.0
		act = v
var act_t := 0.0
var w_act := 0.0
var _act_hand := "relaxed"
var seated := false


func _sit_pose() -> Dictionary:
	var breath := sin(t * 2.2)
	var swing := sin(t * 1.5)
	var swing2 := sin(t * 1.5 + 2.1)
	_look_timer -= get_process_delta_time()
	if _look_timer <= 0.0:
		_look_target = randf_range(-0.14, 0.08)
		_look_timer = randf_range(1.8, 4.2)
	_look = lerpf(_look, _look_target, 0.04)
	var p := {
		"torso": -0.07 + 0.014 * breath, "head": -0.08 + _look - 0.012 * breath,
		"sleeve_n": -0.28 + 0.025 * breath, "forearm_n": -0.75,
		"sleeve_f": 0.5 - 0.02 * breath, "forearm_f": -0.12,
		"thigh_n": -1.48, "shin_n": 1.36 + 0.16 * swing,
		"thigh_f": -1.34, "shin_f": 1.22 + 0.16 * swing2,
		"hips_lift": 0.0, "lean_y": 0.0,
	}
	p["boot_n"] = -(p.thigh_n + p.shin_n) * 0.4 + 0.2
	p["boot_f"] = -(p.thigh_f + p.shin_f) * 0.4 + 0.2
	return p


func _compose(sp: float, idle_w: float) -> Dictionary:
	if seated:
		return _sit_pose()
	if swim != "":
		var sw := SwimPose.limbs(swim, t, false)
		for side in ["n", "f"]:                      # this puppet's upper arm is called "sleeve"
			sw["sleeve_" + side] = sw["arm_" + side]
			sw.erase("arm_" + side)
		sw["hips_lift"] = 0.0
		sw["lean_y"] = 0.0
		return sw
	var breath := sin(t * 2.2)
	var dt := get_process_delta_time()
	# ---- idle: breath, weight shift, loose arms; a glance now and then (head only)
	var resting := smoothstep(REST_AFTER, REST_AFTER + 0.6, _still_t)
	_look_timer -= dt
	if _look_timer <= 0.0:
		var span := lerpf(0.12, 0.24, resting)
		_look_target = randf_range(-span, span) if randf() < 0.6 + 0.3 * resting else 0.0
		_look_timer = randf_range(1.5, 4.0) * lerpf(1.0, 0.6, resting)
	_look = lerpf(_look, _look_target, 0.05)
	var shift := sin(t * 0.7)
	# rest (after 5 s still): weight on the back leg, hip out, one foot taps now and then
	var tap_on := resting * maxf(0.0, sin(t * 0.9))
	_tap = maxf(0.0, sin(t * 11.0)) * smoothstep(0.55, 0.85, tap_on)
	var idle := {
		"torso": 0.03 + 0.012 * breath + 0.012 * shift - 0.05 * resting, "head": -0.03 + _look - 0.012 * breath,
		"sleeve_n": 0.1 + 0.03 * breath + 0.06 * resting, "forearm_n": -0.22 - 0.25 * resting,
		"sleeve_f": 0.04 - 0.025 * breath + 0.1 * resting, "forearm_f": -0.18 - 0.2 * resting,
		"thigh_n": -0.06 + 0.035 * shift - 0.12 * resting, "shin_n": 0.07 + 0.08 * resting,
		"thigh_f": 0.08 - 0.035 * shift + 0.06 * resting, "shin_f": 0.08,
		"hips_lift": 0.0,
	}
	idle["boot_n"] = -(idle.thigh_n + idle.shin_n) - 0.28 * _tap
	idle["boot_f"] = -(idle.thigh_f + idle.shin_f)
	# ---- run / walk from the 8-key cycle (near leg phase = phase, far leg half a cycle later)
	var amp := 0.55 + 0.6 * sp                     # a walk uses half the swing, a full run a long stride
	var run := {}
	for pair in [["n", phase], ["f", phase + 0.5]]:
		var side: String = pair[0]
		var ph: float = pair[1]
		var thigh := cycle(K_THIGH, ph) * amp - 0.08 * sp
		var shin := cycle(K_SHIN, ph) * (0.55 + 0.45 * sp)
		run["thigh_" + side] = thigh
		run["shin_" + side] = shin
		run["boot_" + side] = -(thigh + shin) + cycle(K_FOOT, ph) * (0.5 + 0.5 * sp)
	# arms: opposite to the leg on the same side, a little late (follow-through). The forward arm bends at the
	# elbow (fist up front), the back arm swings out loose and nearly straight, away from the body (keypose 1).
	for pair in [["n", phase - 0.07], ["f", phase + 0.43]]:
		var side: String = pair[0]
		var arm := -cycle(K_THIGH, float(pair[1])) * (0.6 + 0.75 * sp)
		var fwd := clampf(-arm / 0.9, 0.0, 1.0)
		run["sleeve_" + side] = arm + 0.12 + 0.12 * sp
		run["forearm_" + side] = -(0.3 + 0.2 * sp) - (0.5 + 0.85 * sp) * fwd
	run["torso"] = 0.1 + 0.24 * sp + 0.035 * sin(phase * TAU * 2.0 + 0.6)      # 15-20 deg forward at full speed
	run["head"] = -0.06 - 0.14 * sp - 0.03 * sin(phase * TAU * 2.0)
	run["hips_lift"] = (6.0 + 30.0 * sp) * (0.5 + 0.5 * cos(phase * TAU * 2.0 + 0.9))
	if gait:
		var legs := gait_legs(phase, sp)
		for k in legs:
			run["hips_lift" if k == "lift" else k] = legs[k]
	# ---- air. Launch (fast rise): body stretched, arms thrown up-forward. Apex: both knees tucked up, arms wide
	# (keypose 2). Fall: leaning back, arms up and open, legs apart and loose, scarf up (keypose 3).
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf((vel.y - 60.0) / 420.0, 0.0, 1.0)
	var apex := 1.0 - clampf(absf(vel.y) / 520.0, 0.0, 1.0)
	var launch := {
		"thigh_n": -0.75, "shin_n": 0.9, "thigh_f": 0.35, "shin_f": 0.55,
		"sleeve_n": -2.3, "forearm_n": -0.35, "sleeve_f": 1.1, "forearm_f": -0.25,
		"torso": 0.12, "head": -0.18,
	}
	var tuck := {
		"thigh_n": -1.45, "shin_n": 1.75, "thigh_f": -0.85, "shin_f": 1.9,
		"sleeve_n": -1.35, "forearm_n": -0.25, "sleeve_f": 1.55, "forearm_f": -0.2,
		"torso": 0.16, "head": -0.1,
	}
	var drop := {
		"thigh_n": -2.0, "shin_n": 1.05, "thigh_f": -1.55, "shin_f": 1.3,
		"sleeve_n": -2.7, "forearm_n": -0.35, "sleeve_f": 2.35, "forearm_f": -0.4,
		"torso": -0.55, "head": 0.22,
	}
	var air := {"hips_lift": 0.0}
	for k in launch:
		var v: float = lerpf(float(launch[k]), float(tuck[k]), clampf(1.0 - rise + apex * 0.6, 0.0, 1.0))
		air[k] = lerpf(v, float(drop[k]), fall)
	# loose shins while falling
	air["shin_n"] = float(air.shin_n) + 0.12 * sin(t * 9.0) * fall
	air["shin_f"] = float(air.shin_f) + 0.12 * sin(t * 9.0 + 1.3) * fall
	air["boot_n"] = -(float(air.thigh_n) + float(air.shin_n)) + 0.45
	air["boot_f"] = -(float(air.thigh_f) + float(air.shin_f)) + 0.55
	# ---- glide (keypose 4): body tilted forward, legs trailing, both arms up holding the scarf wing
	var glide := {
		"thigh_n": 0.75 + 0.05 * sin(t * 3.0), "shin_n": 0.55, "thigh_f": 0.95 + 0.05 * sin(t * 3.0 + 1.0), "shin_f": 0.7,
		"sleeve_n": -2.45, "forearm_n": -0.35, "sleeve_f": -2.95, "forearm_f": 0.2,
		"torso": 0.85 + 0.03 * sin(t * 2.4), "head": -0.55, "hips_lift": 0.0,
	}
	glide["boot_n"] = -(glide.thigh_n + glide.shin_n) + 0.45
	glide["boot_f"] = -(glide.thigh_f + glide.shin_f) + 0.45
	# ---- vine (keypose 5): near hand high on the vine, far hand below it, legs hanging and swinging
	var sw := sin(t * 2.6)
	var vine := {
		"thigh_n": -0.95 + 0.2 * sw, "shin_n": 1.35 - 0.15 * sw, "thigh_f": -0.35 + 0.18 * sw, "shin_f": 1.15,
		"sleeve_n": -2.95, "forearm_n": -0.1, "sleeve_f": -2.0, "forearm_f": -0.9,
		"torso": 0.3 + 0.06 * sw, "head": -0.1, "hips_lift": 0.0,
	}
	vine["boot_n"] = -(vine.thigh_n + vine.shin_n) + 0.6
	vine["boot_f"] = -(vine.thigh_f + vine.shin_f) + 0.6
	# climbing: the near hand reaches while the far knee comes up, then the other way round
	var up_n := 0.5 + 0.5 * cos(climb_phase * TAU)          # 1: the near hand is high
	var climb := {"sleeve_n": lerpf(-1.95, -2.8, up_n), "forearm_n": lerpf(-1.15, -0.15, up_n), "sleeve_f": lerpf(-2.8, -1.95, up_n), "forearm_f": lerpf(-0.15, -1.15, up_n),
		"thigh_n": lerpf(-1.4, -0.35, up_n), "shin_n": lerpf(2.0, 0.75, up_n), "thigh_f": lerpf(-0.35, -1.4, up_n), "shin_f": lerpf(0.75, 2.0, up_n),
		"torso": 0.07 + 0.07 * sin(climb_phase * TAU), "head": -0.2}
	climb["boot_n"] = -(climb.thigh_n + climb.shin_n) + 0.35
	climb["boot_f"] = -(climb.thigh_f + climb.shin_f) + 0.35
	# the top of the vine: both hands press down on the edge, one knee swings up onto it
	var over := {"sleeve_n": -0.75, "forearm_n": -0.7, "sleeve_f": -0.45, "forearm_f": -0.8, "thigh_n": -1.9, "shin_n": 1.9, "thigh_f": 0.15, "shin_f": 0.5, "torso": 0.55, "head": -0.35}
	over["boot_n"] = -(over.thigh_n + over.shin_n) + 0.4
	over["boot_f"] = -(over.thigh_f + over.shin_f) + 0.4
	# ---- slide (keypose 6): sitting back, legs straight out in front, far hand behind on the ground, near arm out
	var slide := {
		"thigh_n": -1.55, "shin_n": 0.18, "thigh_f": -1.45, "shin_f": 0.3,       # along the ground (the owner tilts the rig to the slope)
		"sleeve_n": 0.95, "forearm_n": 0.1, "sleeve_f": 1.25, "forearm_f": 0.2,
		"torso": -0.62 + 0.04 * sin(t * 6.0), "head": 0.12, "hips_lift": 0.0,
	}
	slide["boot_n"] = -(slide.thigh_n + slide.shin_n) - 0.55
	slide["boot_f"] = -(slide.thigh_f + slide.shin_f) - 0.45
	# ---- crouch (anticipation and landing): deep knees, arms back, chest forward
	var crouch := {
		"thigh_n": -1.15, "shin_n": 1.85, "thigh_f": -0.75, "shin_f": 1.55, "sleeve_n": 0.85, "forearm_n": -0.6,
		"sleeve_f": 0.6, "forearm_f": -0.5, "torso": 0.5, "head": -0.32, "hips_lift": 0.0,
	}
	crouch["boot_n"] = -(crouch.thigh_n + crouch.shin_n)
	crouch["boot_f"] = -(crouch.thigh_f + crouch.shin_f)
	# ---- bow (the far arm holds the bow out toward the target, the near arm draws the string back to the cheek)
	var bw := {
		"sleeve_f": -1.45 - bow_aim, "forearm_f": -0.04,
		"sleeve_n": lerpf(-0.9, 1.35, bow_pull) + 0.5 * bow_kick, "forearm_n": lerpf(-0.9, -2.85, bow_pull) + 0.9 * bow_kick,
		"torso": lerpf(0.02, -0.1, bow_pull) + 0.16 * bow_kick - 0.25 * bow_aim * 0.3,
		"head": lerpf(0.0, 0.1, bow_pull) - 0.1 * bow_aim,
	}
	var ground_w := 1.0 - w_air
	var p := {}
	for k in idle:
		var v: float = idle[k] * idle_w + float(run.get(k, idle[k])) * w_run + float(air.get(k, idle[k])) * w_air
		v = lerpf(v, float(glide.get(k, v)), w_glide)
		v = lerpf(v, float(vine.get(k, v)), w_vine)
		v = lerpf(v, float(climb.get(k, v)), w_climb)
		v = lerpf(v, float(over.get(k, v)), smoothstep(0.0, 0.6, mantle))
		v = lerpf(v, float(slide.get(k, v)), w_slide)
		v = lerpf(v, float(crouch.get(k, v)), w_crouch * ground_w * (1.0 - w_slide) * (1.0 - w_vine))
		if bow_w > 0.001 and bw.has(k):
			v = lerpf(v, float(bw[k]), bow_w)
		p[k] = v
	if w_act > 0.001:                                  # TASK_35 row 6: the action poses, made of the same joints
		var ap := ActPose.limbs(act, act_t)
		_act_hand = String(ap.get("hand", "relaxed"))
		for k0 in ap:
			var k: String = k0
			if k == "hand" or k == "egg":
				continue
			if k.begins_with("arm_"):
				k = "sleeve_" + k.substr(4)
			elif k == "lift":
				k = "hips_lift"
			if p.has(k):
				p[k] = lerpf(float(p[k]), float(ap[k0]), w_act * ground_w)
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
	# The scarf chain is pinned to the knot (a fixed point of the neck). Its first piece may turn +-25 deg from the knot,
	# the others +-35 deg each, driven by springs: it streams back with speed, lifts when falling, hangs on a vine; it
	# can never come away from the neck. a = 0 is the rest direction (down and a little back).
	var wind := 0.1 + 0.05 * sin(t * 1.3) + 1.6 * sp + 2.4 * fall - 0.5 * rise
	wind = lerpf(wind, 1.5, w_vine)
	wind = lerpf(wind, 2.0, w_slide)
	wind = lerpf(wind, 0.0, w_crouch * (1.0 - w_air))      # landing: the scarf gathers and drops
	wind += clampf(ax * 0.0006, -0.4, 0.6)
	var turn_k := sin(clampf(_turn_t, 0.0, 1.0) * PI) if _turn_t < 1.0 else 0.0
	var hang_w := smoothstep(0.55, 0.95, turn_k)            # in the middle of a turn the scarf hangs straight down
	for i in 4:
		var n := "scarf_%d" % (i + 1)
		# a travelling wave: each piece later than the one before, bigger at the tail; the chain lags (springs)
		var flutter := (0.04 + 0.11 * sp + 0.08 * fall) * sin(t * (4.0 + 3.0 * sp) - i * 1.25) * (0.7 + 0.25 * i)
		var target := wind * 0.3 + flutter + (-0.1 if i == 0 else 0.0)
		_spring(n, target, 48.0 - 7.0 * i, 5.0 - 0.5 * i, delta)
		var lim := SCARF_LIM_FIRST if i == 0 else SCARF_LIM
		var want := clampf(_spr[n][0], -lim, lim)
		var cur: float = _scarf_a.get(n, want)
		cur += clampf(want - cur, -SCARF_RATE * delta, SCARF_RATE * delta)     # soft: no piece whips
		_scarf_a[n] = cur
		var tgt := lerpf(cur, SCARF_HANG[i], hang_w)
		var out: float = _scarf_o.get(n, tgt)
		out += clampf(tgt - out, -SCARF_TURN_RATE * delta, SCARF_TURN_RATE * delta)     # even into the hanging pose: no snap
		_scarf_o[n] = out
		set_angle(n, out)
		(sprites[n] as Sprite2D).modulate.a = 1.0 - smoothstep(0.25, 0.7, w_glide)
	_wing(delta)
	var bounce := (0.05 + 0.08 * sp) * sin(phase * TAU * 2.0) * w_run
	# four small curls on the hair line: the only moving hair (<= 6 deg, 2-3 frames late, a little different each)
	for i in 4:
		var cn := "curl_%d" % (i + 1)
		var drive := clampf(ax * 0.00012 - vy * 0.00004, -CURL_MAX, CURL_MAX) * (1.0 + 0.2 * i) + bounce * 0.5 * (1.0 if i % 2 == 0 else -1.0)
		_spring(cn, clampf(drive, -CURL_MAX, CURL_MAX), 220.0 - 25.0 * i, 16.0, delta)
	# the strap swings a little from the shoulder, the bag swings on the strap (later and more)
	_spring("strap", clampf(ax * 0.00015 - vy * 0.00005, -0.12, 0.12) + bounce * 0.3, 70.0, 6.0, delta)
	set_angle("strap", _spr["strap"][0])
	_spring("bag", clampf(0.04 + ax * 0.0005 - vy * 0.00015, -0.8, 0.8) + bounce * 1.6, 45.0, 3.4, delta)
	_spring("hourglass", clampf(0.03 + ax * 0.0006 - vy * 0.0002, -0.9, 0.9) + bounce * 1.2, 60.0, 3.2, delta)
	for n in ["bag", "hourglass"]:
		set_angle(n, _spr[n][0])
	for i in 4:
		set_angle("curl_%d" % (i + 1), clampf(_spr["curl_%d" % (i + 1)][0], -CURL_MAX, CURL_MAX))
	# slack arms: the elbow and the wrist follow the swing with a lag and a little overshoot (no stiff arms)
	for side in ["n", "f"]:
		var fa: String = "forearm_" + side
		var target_f: float = _smooth.get(fa, 0.0)
		var slack := (1.0 - w_glide) * (1.0 - w_vine) * (1.0 - w_slide) * (1.0 - bow_w)
		_spring(fa, 0.0, 60.0, 7.0, delta)       # the spring itself is the extra lag on top of the pose
		set_angle(fa, target_f + _spr[fa][0] * slack)
		var ha: String = "hand_" + side
		_spring(ha, clampf(ax * 0.0003, -0.3, 0.3) + (0.25 * sp) * sin(phase * TAU + 1.5) * w_run, 80.0, 6.0, delta)
		set_angle(ha, _spr[ha][0] * slack)
	# the head rides on the neck with a small lag: it follows the torso's turn a moment later
	var torso_a := float(_smooth.get("torso", 0.0))
	_torso_lag = lerpf(_torso_lag, torso_a, 1.0 - exp(-9.0 * delta))
	_spring("head", clampf(_torso_lag - torso_a, -0.25, 0.25), 140.0, 10.0, delta)
	set_angle("head", float(_smooth.get("head", 0.0)) + _spr["head"][0])


## Glide: the scarf opens as a three-piece wing over the back (keypose 4, Q55 art), held level whatever the body's tilt;
## it unfolds as the glide starts; a wave runs from the middle out to the pointed tail (a soft chain of springs).
func _wing(delta: float) -> void:
	var open := smoothstep(0.2, 0.85, w_glide)
	for n in ["wing_c", "wing_l", "wing_r", "wing_tl"]:
		(sprites[n] as Sprite2D).modulate.a = open
	var bob := sin(t * 3.2)
	var lift := clampf(vel.y * 0.0004, -0.2, 0.2)
	set_angle("wing_c", -float(_smooth.get("torso", 0.0)) - 0.08 + 0.04 * bob)
	_spring("wing_l", (1.0 - open) * -1.3 + 0.11 * sin(t * 6.4 - 1.0) - lift, 90.0, 7.0, delta)
	_spring("wing_r", (1.0 - open) * 1.3 + 0.08 * sin(t * 6.4 - 1.6) + lift, 90.0, 7.0, delta)
	set_angle("wing_l", _spr["wing_l"][0])
	set_angle("wing_r", _spr["wing_r"][0])
	# the tail streams behind (the rest angle) and whips after the wing end
	_spring("wing_tl", 0.28 * sin(t * 9.0 - 2.2) - _spr["wing_l"][0], 120.0, 8.0, delta)
	set_angle("wing_tl", _spr["wing_tl"][0])
	var ripple := 0.05 * sin(t * 11.0) * open
	(sprites["wing_c"] as Sprite2D).scale.y = (scales["wing_c"] as Vector2).y * (1.0 + ripple)
	for n in ["wing_l", "wing_r"]:
		(sprites[n] as Sprite2D).scale.y = (scales[n] as Vector2).y * (1.0 - ripple * 0.7)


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
	match state:
		"jump":
			mouth = "grin"
		"fall":
			eye = "wide"
			mouth = "oh"
		"land":
			eye = "closed" if _land_face > 0.0 else eye
		"anticipate":
			eye = "half"
			mouth = "firm"
		"glide":
			mouth = "grin"
		"vine":
			mouth = "smile"
		"slide":
			mouth = "grin"
			eye = "wink" if _blink_phase < 0.0 else eye
		"run":
			mouth = "grin" if absf(vel.x) > 380.0 else "smile"
		"turn":
			mouth = "smile"
	match breath_mode:
		"reed", "puff":
			mouth = "firm"
		"gasp":
			mouth = "oh"
			eye = "wide"
	if ouch_t > 0.15:
		eye = "closed"
		mouth = "oh"
	# the head picture: calm profile, looking up while rising, looking down while falling / landing. Each picture has
	# its own eyelids, brows and (calm, up) mouths drawn over its painted face; only the set of the shown head is visible.
	var hv := "calm"
	match state:
		"jump":
			hv = "up" if vel.y < -120.0 else "calm"
		"fall", "land":
			hv = "down"
	set_variant("head", hv)
	var suffix: String = {"calm": "", "up": "_up", "down": "_dn"}[hv]
	var brow := "normal"
	match state:
		"fall":
			brow = "up"          # surprised
		"anticipate", "land":
			brow = "down"        # effort
		"jump", "glide":
			brow = "up"
		"turn":
			brow = "normal"
	if ouch_t > 0.15:
		brow = "down"
	for h in ["", "_up", "_dn"]:
		var on: bool = h == suffix
		for n in ["eye", "brow", "mouth"]:
			var part: String = n + h
			if bones.has(part):
				(bones[part] as Node2D).visible = on
		if on:
			set_variant("eye" + h, eye)
			set_variant("brow" + h, brow)
			if bones.has("mouth" + h):
				set_variant("mouth" + h, mouth)
	for n in ["curl_1", "curl_2", "curl_3", "curl_4"]:
		(bones[n] as Node2D).visible = hv == "calm"


## Hands change with the action: loose fist while running, open falling, a grip on the vine.
func _hands() -> void:
	var n := "relaxed"
	var f := "relaxed"
	match state:
		"run":
			n = "fist"
			f = "fist"
		"walk", "rest":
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
			n = "spread"
			f = "palm"
	if w_act > 0.5 and swim == "":
		n = _act_hand
		f = "palm" if _act_hand == "palm" else ("relaxed" if _act_hand in ["point", "fist_tight"] else _act_hand)
	if swim != "":
		n = "spread" if swim == "tread" else "palm"
		f = n
	if bow_w > 0.35:
		f = "bow"
		n = "string" if bow_kick < 0.2 else "spread"
	set_variant("hand_n", n)
	set_variant("hand_f", f)


## A turn is a short soft turn of the whole body (0.16 s), never an instant flip.
func _turn(delta: float) -> void:
	if facing != _last_facing:
		_turn_from = _face_x
		_turn_t = 0.0
		_last_facing = facing
	if _turn_t < 1.0:
		_turn_t = minf(1.0, _turn_t + delta / TURN_TIME)
		_since_turn = 0.0
	else:
		_since_turn += delta
	# profile -> 3/4 (head and tunic pictures from torso_v7) -> the opposite profile; never squeezed
	_face_x = _turn_from if _turn_t < 0.5 else facing
	var mid := _turn_t > 0.22 and _turn_t < 0.78
	(sprites["torso"] as Sprite2D).visible = not mid
	(sprites["torso34"] as Sprite2D).visible = mid
	(bones["head"] as Node2D).visible = not mid
	(sprites["head34"] as Sprite2D).visible = mid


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

	# the turn passes through a narrow profile (0.55) so it reads as turning, not as a pop
	scale = Vector2(_face_x * sx * BODY_SCALE_USED(), sy * BODY_SCALE_USED())
	# the tunic is one cylinder: running bends and stretches it (+-8%) with the stride and the lean
	var torso_spr := sprites["torso"] as Sprite2D
	var st := 0.06 * cos(phase * TAU * 2.0) * w_run
	torso_spr.scale = (scales["torso"] as Vector2) * Vector2(1.0 - st * 0.5, breath * (1.0 + st))
	torso_spr.skew = -(0.08 + 0.06 * sin(phase * TAU * 2.0 + 0.6)) * w_run * clampf(absf(vel.x) / RUN_MAX, 0.0, 1.0)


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
	if seated or (not on_floor and not sliding):
		return
	var low := -INF
	for n in ["boot_n", "boot_f"]:
		var pt := rig_point(n, Vector2(150.0, SOLE_Y))
		low = maxf(low, pt.y)
	if sliding:
		low = maxf(low, rig_point("hips", Vector2(108.0, 150.0)).y)
	hips.position.y = base.y - low - lift
