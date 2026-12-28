class_name GrandfatherRig
extends PartRig
## The young grandfather, SIDE VIEW (TASK_11): built from the four v6 profile sheets (tools/build_rig_grandfather.py).
##   head   ONE rigid picture with hair, headband and goggles (calm / up / down / goggles-over-the-eyes; a 3/4 head in the
##          middle of a turn). Only the ponytail and 4 strands move, each <= 6 deg, a little late.
##   cape   the hood is pinned to the neck; the cape (7 drape pictures: hanging .. blown) hangs from a fixed pin on the
##          torso, its angle <= 25 deg, it follows the body with a spring and never comes off the shoulder.
##   arms   sleeve + arm, a bare forearm cut at the wrist, a gloved hand (10 pictures) chosen by what he does.
## The same interface as ArsamRig (vel, on_floor, facing, gliding, on_vine, sliding, begin_jump(), landed(), set_base_scale())
## plus his tool: `work` (0..1) the hammer work, `work_swing`, `measure` (0..1) the brass tool.
## Angles: limbs hang down at rest, negative = forward (right), positive = backward; torso lean forward = positive.

signal anticipation_done

const RUN_MAX := 480.0
const ANTICIPATION := 0.09
const MAX_TURN := 14.0
const BODY_SCALE := 0.2
const TURN_TIME := 0.2
const CAPE_LIM := 0.436              ## rad (25 deg): the cape's swing about its pin
const HAIR_MAX := 0.105              ## rad (6 deg): ponytail and strands
const BOOT_W := 225.0
const BOOT_H := 278.0
const SOLE_X := 0.5
const CAPE_ORDER := ["hang", "c2", "c3", "wind1", "wind2", "wind3"]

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
var breath_mode := ""                ## TASK_40 row 1 under water: "reed" (in the lips), "puff" (holding his breath), "gasp" (out of air), "" otherwise
var act := "":                     ## TASK_35 row 6: an action made of this puppet's own joints (ActPose): take, place, reach, tap, cheer ...
	set(v):
		if v != act:
			act_t = 0.0
		act = v
var act_t := 0.0
var w_act := 0.0
var _act_hand := "relaxed"
var carry := false                  ## TASK_30 row 5: the time egg in his arm (idle, walk, run, jump and land with it)
var w_carry := 0.0
var egg_sp: Sprite2D
const EGG_SHARE := 0.18             ## the egg is this part of his own height
const BODY_TALL := 750.0            ## sole to crown, rig px
const EGG_AT := Vector2(110.0, -76.0)    ## on the torso: before the chest
const OUCH := 0.6
var ouch_t := 0.0                  ## > 0: just knocked (Q54: eyes shut, mouth open, the body jolts back, scarf / cloak shaken)


func ouch() -> void:
	if ouch_t > OUCH * 0.5:
		return
	ouch_t = OUCH
	_cape_i += 0.9
	_sq_v += 6.0


## the jolt added on top of whatever he was doing: back, arms flung, knees up, then home
func _jolt(p: Dictionary, arm: String) -> void:
	var k := sin(PI * clampf(1.0 - ouch_t / OUCH, 0.0, 1.0))
	var add := {"torso": -0.42, "head": -0.28, arm + "_n": -1.5, arm + "_f": 1.1, "forearm_n": -0.5, "forearm_f": -0.4,
		"thigh_n": -0.55, "shin_n": 0.7, "thigh_f": 0.25, "shin_f": 0.35}
	for key in add:
		if p.has(key):
			p[key] = float(p[key]) + float(add[key]) * k
var work := 0.0
var work_swing := 0.0
var measure := 0.0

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
var w_work := 0.0
var w_measure := 0.0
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
var _since_turn := 9.0
var _cape_i := 0.0
var _cape_pick := 0
var _head_off := {}
var _hair_base := {}
var _head_now := "calm"
var _blink_in := 2.5          ## seconds to the next blink
var _blink_t := -1.0          ## < 0: eyes open; else seconds into the blink


func _ready() -> void:
	if bones.is_empty():
		build("grandfather")
	_init_springs()
	if bones.has("torso"):
		egg_sp = Sprite2D.new()
		egg_sp.texture = L1.tex("egg_gold")
		egg_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if egg_sp.texture != null:
			egg_sp.scale = Vector2.ONE * (BODY_TALL * EGG_SHARE / egg_sp.texture.get_height())
		egg_sp.position = EGG_AT
		egg_sp.z_index = 45                  # before the chest, under the near arm and its hand
		egg_sp.visible = false
		(bones["torso"] as Node2D).add_child(egg_sp)


func _init_springs() -> void:
	gait_sole = Vector2(BOOT_W * SOLE_X, BOOT_H)
	_spr.clear()
	for n in ["cape", "pony", "strand_1", "strand_2", "strand_3", "strand_4", "arm_n", "arm_f", "head"]:
		_spr[n] = [0.0, 0.0]
	var f := FileAccess.open("res://data/rig_grandfather_head_offsets.json", FileAccess.READ)
	if f != null:
		_head_off = JSON.parse_string(f.get_as_text())
	for n in ["pony", "strand_1", "strand_2", "strand_3", "strand_4"]:
		_hair_base[n] = base_pos[n]


func set_base_scale(s: float) -> void:
	_scale_base = s


func BODY_SCALE_USED() -> float:
	return _scale_base if _scale_base > 0.0 else BODY_SCALE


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


func _process(delta: float) -> void:
	if bones.is_empty():
		return
	t += delta
	delta = minf(delta, 1.0 / 20.0)
	var sp_x := absf(vel.x)
	var sp := clampf(sp_x / RUN_MAX, 0.0, 1.0)
	var moving := smoothstep(4.0, 60.0, sp_x) if gait else smoothstep(15.0, 140.0, sp_x)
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
	w_run = lerpf(w_run, moving if (on_floor and not sliding) else 0.0, 1.0 - exp(-26.0 * delta) if gait and moving > w_run else 1.0 - exp(-13.0 * delta))
	w_air = lerpf(w_air, 0.0 if (on_floor or on_vine or sliding) else 1.0, 1.0 - exp(-16.0 * delta))
	w_glide = lerpf(w_glide, 1.0 if (gliding and not on_floor and not on_vine) else 0.0, 1.0 - exp(-9.0 * delta))
	w_vine = lerpf(w_vine, 1.0 if on_vine else 0.0, 1.0 - exp(-12.0 * delta))
	w_climb = lerpf(w_climb, 1.0 if climbing else 0.0, 1.0 - exp(-14.0 * delta))
	w_slide = lerpf(w_slide, 1.0 if sliding else 0.0, 1.0 - exp(-12.0 * delta))
	w_crouch = lerpf(w_crouch, _crouch_target, 1.0 - exp(-24.0 * delta))
	w_work = lerpf(w_work, work, 1.0 - exp(-14.0 * delta))
	w_measure = lerpf(w_measure, measure, 1.0 - exp(-12.0 * delta))
	w_carry = lerpf(w_carry, 1.0 if carry else 0.0, 1.0 - exp(-10.0 * delta))
	act_t = act_t + delta if act != "" else 0.0
	w_act = lerpf(w_act, 1.0 if (act != "" and ActPose.is_act(act)) else 0.0, 1.0 - exp(-14.0 * delta))
	if egg_sp != null:
		egg_sp.visible = carry and swim == ""
		egg_sp.position = ActPose.egg_at(act, act_t, EGG_AT) + Vector2(0.0, 5.0 * sin(phase * TAU * 2.0 - 0.8) * w_run)    # it rides a moment late (and goes down with the hands when set down)
	if on_floor and not sliding:
		phase += delta * (gait_rate(vel.x * facing, sp) if gait else (lerpf(1.0, 2.0, sp) if cadence < 0.0 else cadence) * w_run)
	if on_floor and not sliding and not on_vine and vel.length() < 15.0 and w_work < 0.1 and w_measure < 0.1:
		_still_t += delta
	else:
		_still_t = 0.0
	var idle_w := maxf(0.0, 1.0 - w_run - w_air - w_vine - w_slide)
	state = _state_name()
	var pose := _compose(sp, idle_w)
	if ouch_t > 0.0:
		ouch_t -= delta
		_jolt(pose, "arm")
	for k in pose:
		var target: float = pose[k]
		var cur: float = _smooth.get(k, target)
		var quick: bool = gait and w_run > 0.5 and (k.begins_with("thigh") or k.begins_with("shin") or k.begins_with("boot") or k == "lift")
		var most: float = 1e9 if quick and k == "lift" else (30.0 if quick else MAX_TURN) * delta
		cur += clampf((target - cur) * (1.0 - exp((-90.0 if quick else -34.0) * delta)), -most, most)
		_smooth[k] = cur
		if k != "lift":
			set_angle(String(k), cur)
	_secondary(delta, sp)
	_turn(delta)
	_look_pictures()
	_squash(delta)
	limit_joints()
	limit_boots()
	_anchor(float(_smooth.get("lift", 0.0)))
	update_skins()


func _state_name() -> String:
	if w_work > 0.5 and on_floor:
		return "work"
	if w_measure > 0.5 and on_floor:
		return "measure"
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
	var dt := get_process_delta_time()
	_look_timer -= dt
	if _look_timer <= 0.0:
		_look_target = randf_range(-0.1, 0.1) if randf() < 0.6 else 0.0
		_look_timer = randf_range(1.5, 4.0)
	_look = lerpf(_look, _look_target, 0.05)
	var rest := smoothstep(5.0, 5.6, _still_t)
	var shift := sin(t * 0.7)
	var idle := {"torso": 0.02 + 0.012 * breath - 0.04 * rest, "head": -0.02 + _look - 0.01 * breath, "arm_n": 0.07 + 0.025 * breath, "forearm_n": -0.2,
		"arm_f": 0.0, "forearm_f": -0.18, "thigh_n": -0.05 + 0.03 * shift - 0.1 * rest, "shin_n": 0.05 + 0.06 * rest, "thigh_f": 0.06 - 0.03 * shift, "shin_f": 0.06,
		"lift": 0.0}
	idle["boot_n"] = -(idle.thigh_n + idle.shin_n)
	idle["boot_f"] = -(idle.thigh_f + idle.shin_f)
	var amp := 0.55 + 0.6 * sp
	var run := {}
	for pair in [["n", phase], ["f", phase + 0.5]]:
		var side: String = pair[0]
		var ph: float = pair[1]
		var thigh := ArsamRig.cycle(ArsamRig.K_THIGH, ph) * amp - 0.08 * sp
		var shin := ArsamRig.cycle(ArsamRig.K_SHIN, ph) * (0.55 + 0.45 * sp)
		run["thigh_" + side] = thigh
		run["shin_" + side] = shin
		run["boot_" + side] = -(thigh + shin) + ArsamRig.cycle(ArsamRig.K_FOOT, ph) * (0.5 + 0.5 * sp)
	# TASK_30: pumping arms (bent at the elbow, never thrown out straight), against the leg of the same side
	for pair in [["n", phase - 0.05], ["f", phase + 0.45]]:
		var side: String = pair[0]
		var swing := clampf(-ArsamRig.cycle(ArsamRig.K_THIGH, float(pair[1])) / 0.83, -1.0, 1.0)     # 1: the arm is in front
		run["arm_" + side] = swing * (0.4 + 0.6 * sp) + 0.08
		run["forearm_" + side] = -(0.4 + 0.75 * sp) - (0.2 + 0.4 * sp) * maxf(swing, 0.0)
	run["torso"] = 0.1 + 0.26 * sp + 0.045 * sin(phase * TAU * 2.0 + 0.6)
	run["head"] = -0.06 - 0.14 * sp
	run["lift"] = (8.0 + 40.0 * sp) * (0.5 + 0.5 * cos(phase * TAU * 2.0 + 0.9))
	if gait:
		run.merge(gait_legs(phase, sp), true)
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf((vel.y - 60.0) / 420.0, 0.0, 1.0)
	var apex := 1.0 - clampf(absf(vel.y) / 520.0, 0.0, 1.0)
	var launch := {"thigh_n": -0.75, "shin_n": 0.9, "thigh_f": 0.35, "shin_f": 0.55, "arm_n": -2.3, "forearm_n": -0.35, "arm_f": 1.1, "forearm_f": -0.25, "torso": 0.12, "head": -0.18}
	var tuck := {"thigh_n": -1.45, "shin_n": 1.75, "thigh_f": -0.85, "shin_f": 1.9, "arm_n": -1.35, "forearm_n": -0.25, "arm_f": 1.55, "forearm_f": -0.2, "torso": 0.16, "head": -0.1}
	var drop := {"thigh_n": -2.0, "shin_n": 1.05, "thigh_f": -1.55, "shin_f": 1.3, "arm_n": -2.7, "forearm_n": -0.35, "arm_f": 2.35, "forearm_f": -0.4, "torso": -0.5, "head": 0.2}
	var air := {"lift": 0.0}
	for k in launch:
		var v: float = lerpf(float(launch[k]), float(tuck[k]), clampf(1.0 - rise + apex * 0.6, 0.0, 1.0))
		air[k] = lerpf(v, float(drop[k]), fall)
	air["shin_n"] = float(air.shin_n) + 0.12 * sin(t * 9.0) * fall
	air["shin_f"] = float(air.shin_f) + 0.12 * sin(t * 9.0 + 1.3) * fall
	air["boot_n"] = -(float(air.thigh_n) + float(air.shin_n)) + 0.45
	air["boot_f"] = -(float(air.thigh_f) + float(air.shin_f)) + 0.55
	var glide := {"thigh_n": 0.7, "shin_n": 0.5, "thigh_f": 0.9, "shin_f": 0.6, "arm_n": -2.45, "forearm_n": -0.3, "arm_f": -2.7, "forearm_f": 0.2, "torso": 0.7, "head": -0.5, "lift": 0.0}
	glide["boot_n"] = -(glide.thigh_n + glide.shin_n) + 0.45
	glide["boot_f"] = -(glide.thigh_f + glide.shin_f) + 0.45
	var sw := sin(t * 2.6)
	var vine := {"thigh_n": -0.95 + 0.2 * sw, "shin_n": 1.35 - 0.15 * sw, "thigh_f": -0.35 + 0.18 * sw, "shin_f": 1.15, "arm_n": -2.95, "forearm_n": -0.1, "arm_f": -2.0, "forearm_f": -0.9,
		"torso": 0.25 + 0.06 * sw, "head": -0.1, "lift": 0.0}
	vine["boot_n"] = -(vine.thigh_n + vine.shin_n) + 0.6
	vine["boot_f"] = -(vine.thigh_f + vine.shin_f) + 0.6
	# climbing: the near hand reaches while the far knee comes up, then the other way round
	var up_n := 0.5 + 0.5 * cos(climb_phase * TAU)          # 1: the near hand is high
	var climb := {"arm_n": lerpf(-1.95, -2.8, up_n), "forearm_n": lerpf(-1.15, -0.15, up_n), "arm_f": lerpf(-2.8, -1.95, up_n), "forearm_f": lerpf(-0.15, -1.15, up_n),
		"thigh_n": lerpf(-1.4, -0.35, up_n), "shin_n": lerpf(2.0, 0.75, up_n), "thigh_f": lerpf(-0.35, -1.4, up_n), "shin_f": lerpf(0.75, 2.0, up_n),
		"torso": 0.07 + 0.07 * sin(climb_phase * TAU), "head": -0.2}
	climb["boot_n"] = -(climb.thigh_n + climb.shin_n) + 0.35
	climb["boot_f"] = -(climb.thigh_f + climb.shin_f) + 0.35
	# the top of the vine: both hands press down on the edge, one knee swings up onto it
	var over := {"arm_n": -0.75, "forearm_n": -0.7, "arm_f": -0.45, "forearm_f": -0.8, "thigh_n": -1.9, "shin_n": 1.9, "thigh_f": 0.15, "shin_f": 0.5, "torso": 0.55, "head": -0.35}
	over["boot_n"] = -(over.thigh_n + over.shin_n) + 0.4
	over["boot_f"] = -(over.thigh_f + over.shin_f) + 0.4
	# slide: sitting back (the torso 35 deg behind the vertical, no stretching), legs out in front along the slope, hands behind
	var slide := {"thigh_n": -1.4, "shin_n": 0.15, "thigh_f": -1.25, "shin_f": 0.3, "arm_n": 1.1, "forearm_n": 0.1, "arm_f": 1.35, "forearm_f": 0.2,
		"torso": -0.62 + 0.03 * sin(t * 6.0), "head": 0.2, "lift": 0.0}
	slide["boot_n"] = -(slide.thigh_n + slide.shin_n) - 0.55
	slide["boot_f"] = -(slide.thigh_f + slide.shin_f) - 0.45
	var crouch := {"thigh_n": -1.15, "shin_n": 1.85, "thigh_f": -0.75, "shin_f": 1.55, "arm_n": 0.85, "forearm_n": -0.6, "arm_f": 0.6, "forearm_f": -0.5, "torso": 0.5, "head": -0.3, "lift": 0.0}
	crouch["boot_n"] = -(crouch.thigh_n + crouch.shin_n)
	crouch["boot_f"] = -(crouch.thigh_f + crouch.shin_f)
	# work: the hammer arm raised and swinging, the body leaning into it, feet planted
	var wk := {"torso": 0.2, "arm_n": -2.0 + 0.3 * work_swing, "forearm_n": -0.5 + 0.9 * work_swing, "arm_f": -0.8, "forearm_f": -0.9, "head": 0.18,
		"thigh_n": -0.35, "shin_n": 0.4, "thigh_f": 0.25, "shin_f": 0.3, "lift": 0.0}
	wk["boot_n"] = -(wk.thigh_n + wk.shin_n)
	wk["boot_f"] = -(wk.thigh_f + wk.shin_f)
	# measure: the brass tool held out in front at the height of the chest, the other hand open under it
	var ms := {"torso": 0.14, "arm_n": -1.25, "forearm_n": -0.75, "arm_f": -0.7, "forearm_f": -1.2, "head": 0.1,
		"thigh_n": -0.12, "shin_n": 0.1, "thigh_f": 0.1, "shin_f": 0.1, "lift": 0.0}
	ms["boot_n"] = -(ms.thigh_n + ms.shin_n)
	ms["boot_f"] = -(ms.thigh_f + ms.shin_f)
	var ground_w := 1.0 - w_air
	var p := {}
	if swim != "":
		p = SwimPose.limbs(swim, t, swim_egg)
		p["lift"] = 0.0
		return p
	for k in idle:
		var v: float = idle[k] * idle_w + float(run.get(k, idle[k])) * w_run + float(air.get(k, idle[k])) * w_air
		v = lerpf(v, float(glide.get(k, v)), w_glide)
		v = lerpf(v, float(vine.get(k, v)), w_vine)
		v = lerpf(v, float(climb.get(k, v)), w_climb)
		v = lerpf(v, float(over.get(k, v)), smoothstep(0.0, 0.6, mantle))
		v = lerpf(v, float(slide.get(k, v)), w_slide)
		v = lerpf(v, float(crouch.get(k, v)), w_crouch * ground_w * (1.0 - w_slide) * (1.0 - w_vine))
		v = lerpf(v, float(wk.get(k, v)), w_work * ground_w)
		v = lerpf(v, float(ms.get(k, v)), w_measure * ground_w)
		p[k] = v
	# the egg: the near (right) hand lies over it, the far one under it; the legs keep their own cycle, the back stays more upright
	if w_carry > 0.001 and w_vine < 0.5:
		var bob := sin(phase * TAU * 2.0 - 0.4) * 0.05 * w_run
		var hold := {"arm_n": 0.12 + bob, "forearm_n": -1.5 - bob, "arm_f": 0.15 + bob, "forearm_f": -1.6}
		for k in hold:
			p[k] = lerpf(float(p[k]), float(hold[k]), w_carry)
		p["torso"] = float(p["torso"]) - 0.12 * w_carry * w_run
	if w_act > 0.001:                                  # TASK_35 row 6: the action poses, made of the same joints
		var ap := ActPose.limbs(act, act_t)
		_act_hand = String(ap.get("hand", "relaxed"))
		for k in ap:
			if k != "hand" and k != "egg" and p.has(k):
				p[k] = lerpf(float(p[k]), float(ap[k]), w_act * ground_w)
	p["torso"] = float(p["torso"]) + clampf(_acc.x * 0.00009, -0.2, 0.2) * ground_w
	# turn: no T-pose, whatever the run/idle blend was: the arms hang bent beside the body, a small step of the legs
	var tb := _turn_bump() * ground_w
	if tb > 0.0:
		var tp := {"arm_n": 0.18, "forearm_n": -0.5, "arm_f": 0.05, "forearm_f": -0.45, "torso": 0.05, "head": 0.0,
			"thigh_n": -0.14, "shin_n": 0.12, "thigh_f": 0.12, "shin_f": 0.1, "lift": 0.0}
		tp["boot_n"] = -(tp.thigh_n + tp.shin_n)
		tp["boot_f"] = -(tp.thigh_f + tp.shin_f)
		for k in tp:
			p[k] = lerpf(float(p[k]), float(tp[k]), tb)
	return p


## 0 .. 1 .. 0 over a turn (the middle is the 3/4 view, where the pelvis is turned most).
func _turn_bump() -> float:
	return sin(PI * _turn_t) if _turn_t < 1.0 else 0.0


## Cross-fade between two neighbouring cape pictures: the lower one stays opaque, the upper one fades in over it
## (no instant switch). `pos` is a continuous index into CAPE_ORDER.
func _cape_blend(pos: float) -> void:
	var lo := clampi(int(floor(pos)), 0, CAPE_ORDER.size() - 1)
	var hi := mini(lo + 1, CAPE_ORDER.size() - 1)
	var f := clampf(pos - float(lo), 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)
	for i in CAPE_ORDER.size():
		var sp: Sprite2D = variants["cape"][CAPE_ORDER[i]]
		if i == lo:
			sp.visible = true
			sp.modulate.a = 1.0
		elif i == hi and f > 0.001:
			sp.visible = true
			sp.modulate.a = f
		else:
			sp.visible = false
	_cape_pick = lo


func _secondary(delta: float, sp: float) -> void:
	var fall := clampf(vel.y / 900.0, 0.0, 1.0)
	var rise := clampf(-vel.y / 900.0, 0.0, 1.0)
	var ax := _acc.x
	# ---- the cape: pinned at the shoulder; its picture follows the wind (hang .. blown), its swing is limited to 25 deg
	var wind := 0.05 + 0.8 * sp + 0.55 * fall - 0.15 * rise + 0.5 * w_glide + clampf(ax * 0.0004, -0.1, 0.25)
	wind = lerpf(wind, 0.15, w_crouch * (1.0 - w_air))
	wind = lerpf(wind, 0.5, w_slide)
	wind = clampf(wind, 0.0, 1.0)
	_cape_i = lerpf(_cape_i, wind, 1.0 - exp(-7.0 * delta))   # ~0.15 s to follow a change of wind
	_cape_blend(_cape_i * float(CAPE_ORDER.size() - 1))
	var target := -0.05 + wind * 0.2 + sin(t * (3.0 + 3.0 * sp)) * (0.03 + 0.05 * sp) + 0.1 * sin(phase * TAU * 2.0 - 1.3) * w_run
	_spring("cape", target, 40.0, 5.5, delta)
	set_angle("cape", clampf(_spr["cape"][0], -CAPE_LIM, CAPE_LIM))
	set_angle("hood", 0.0)
	# ---- ponytail and strands: <= 6 deg, a little late (the head itself is rigid)
	var bounce := (0.03 + 0.05 * sp) * sin(phase * TAU * 2.0 - 1.1) * w_run       # a beat behind the body
	var trail := 0.07 * sp * w_run                                                  # lifted behind him as he runs
	for n in ["pony", "strand_1", "strand_2", "strand_3", "strand_4"]:
		var i := ["pony", "strand_1", "strand_2", "strand_3", "strand_4"].find(n)
		var drive := clampf(ax * 0.00012 - vel.y * 0.00004, -HAIR_MAX, HAIR_MAX) * (1.0 + 0.15 * i) + bounce * (1.0 if i % 2 == 0 else -1.0) + (trail if i == 0 else 0.0)
		_spring(n, clampf(drive, -HAIR_MAX, HAIR_MAX), 200.0 - 20.0 * i, 15.0, delta)
		set_angle(n, clampf(_spr[n][0], -HAIR_MAX, HAIR_MAX))
	# ---- the arms follow with a little lag (a slack swing); the head rides on the neck a moment late
	for n in ["arm_n", "arm_f"]:
		var slack := (1.0 - w_glide) * (1.0 - w_vine) * (1.0 - w_work) * (1.0 - w_measure) * (1.0 - w_carry)
		_spring(n, 0.0, 70.0, 8.0, delta)
		set_angle(n, float(_smooth.get(n, 0.0)) + clampf(_spr[n][0], -0.4, 0.4) * slack)
	_spring("head", 0.0, 120.0, 10.0, delta)
	set_angle("head", float(_smooth.get("head", 0.0)) + clampf(_spr["head"][0], -0.2, 0.2))
	set_angle("forearm_n", float(_smooth.get("forearm_n", 0.0)))
	set_angle("hand_n", -0.2 * w_carry)        # the fingers lie over the egg
	set_angle("hand_f", 0.0)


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
		_since_turn = 0.0
	else:
		_since_turn += delta
	_face_x = _turn_from if _turn_t < 0.5 else facing


## Which pictures show: the head (calm / up / down / goggles / 3/4 in a turn), the hands by what he does.
func _look_pictures() -> void:
	var head := "calm"
	var mid := _turn_t > 0.22 and _turn_t < 0.78
	if mid:
		head = "tq"
	else:
		match state:
			"jump":
				head = "up" if vel.y < -120.0 else "calm"
			"fall", "land":
				head = "down"
			"work", "anticipate":
				head = "gog"
	if ouch_t > 0.15:
		head = "calm"
	_head_now = head
	set_variant("head", head)
	# blinking: the lids are made from the head's own skin and exist only for the calm head (every 2-5 s; half - closed - half)
	var dt := get_process_delta_time()
	if _blink_t < 0.0:
		_blink_in -= dt
		if _blink_in <= 0.0:
			_blink_t = 0.0
	else:
		_blink_t += dt
		if _blink_t > 0.2:
			_blink_t = -1.0
			_blink_in = randf_range(2.0, 5.0)
	var lid := "open"
	if _blink_t >= 0.0:
		lid = "half" if (_blink_t < 0.05 or _blink_t > 0.15) else "closed"
	if head != "calm":
		lid = "open"
	if ouch_t > 0.15:
		lid = "closed"
	set_variant("eye", lid)
	if variants.has("mouth"):
		var bm_mouth: String = {"reed": "reed", "puff": "puff", "gasp": "oh"}.get(breath_mode, "smile")
		set_variant("mouth", "shout" if ouch_t > 0.15 else bm_mouth)
	# the ponytail and strands sit differently on each head picture; in the 3/4 head the ponytail is part of the picture
	var off: Dictionary = _head_off.get(head, {"x": 0, "y": 0})
	# TASK_39 row 4: the hair offsets belong to head pictures that differ (the v6 sheets); when every state shows the SAME picture (the rig3 head) the
	# ponytail and strands stay where they are on it, or they come away from the head in a jump, a fall or at work
	if variants.has("head") and (variants["head"] as Dictionary).has(head) and (variants["head"] as Dictionary).has("calm"):
		if ((variants["head"][head] as Sprite2D).texture == (variants["head"]["calm"] as Sprite2D).texture):
			off = {"x": 0, "y": 0}
	for n in _hair_base:
		var b := bones[n] as Node2D
		b.position = (_hair_base[n] as Vector2) + Vector2(float(off.x), float(off.y)) * (scales["head"] as Vector2)
		b.visible = head != "tq"
	var hn := "relaxed"
	var hf := "relaxed"
	match state:
		"run":
			hn = "fist"
			hf = "fist"
		"anticipate", "land":
			hn = "fist_tight"
			hf = "fist"
		"jump":
			hn = "spread"
			hf = "spread"
		"fall":
			hn = "spread"
			hf = "palm"
		"glide":
			hn = "fist_tight"
			hf = "fist_tight"
		"vine":
			hn = "vine"
			hf = "vine"
		"slide":
			hn = "palm"
			hf = "palm"
		"work":
			hn = "hammer"
			hf = "fist"
		"measure":
			hn = "tool"
			hf = "palm"
	if carry and not on_vine:
		hn = "palm"
		hf = "palm"
	if w_act > 0.5 and swim == "":
		hn = _act_hand
		hf = "palm" if _act_hand == "palm" else ("relaxed" if _act_hand in ["point", "fist_tight"] else _act_hand)
		if act == "take" or act == "grab":
			hf = "relaxed"
	if swim != "":
		hn = "tool" if swim_egg else ("spread" if swim == "tread" else "palm")
		hf = hn
	set_variant("hand_n", hn)
	set_variant("hand_f", hf)


func _squash(delta: float) -> void:
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf(vel.y / 800.0, 0.0, 1.0)
	var target := -0.1 * rise - 0.06 * fall * (1.0 - w_glide) + 0.08 * w_crouch
	var h := delta / 2.0
	for i in 2:
		_sq_v += (-300.0 * (_sq - target) - 19.0 * _sq_v) * h
		_sq += _sq_v * h
	_sq = clampf(_sq, -0.12, 0.12)
	var pelvis := 1.0 - 0.14 * _turn_bump()     # the pelvis turns: the figure narrows to ~86% at the middle of a turn, never flat
	scale = Vector2(_face_x * (1.0 + _sq * 0.8) * BODY_SCALE_USED() * pelvis, (1.0 - _sq) * BODY_SCALE_USED())


## The lowest sole rests on the ground (in a slide, the seat).
func _anchor(lift: float) -> void:
	var hips: Node2D = bones["hips"]
	var base: Vector2 = base_pos["hips"]
	hips.position = base
	if not on_floor and not sliding:
		return
	var low := -INF
	for n in ["boot_n", "boot_f"]:
		low = maxf(low, rig_point(n, Vector2(BOOT_W * SOLE_X, BOOT_H)).y)
	if sliding:
		low = maxf(low, rig_point("hips", Vector2(100.0, 250.0)).y)
	hips.position.y = base.y - low - lift
