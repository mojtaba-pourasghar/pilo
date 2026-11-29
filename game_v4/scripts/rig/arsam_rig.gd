class_name ArsamRig
extends PartRig
## Arsam's motion (TASK_01 step 2): idle / walk-run / jump / fall / land / glide on the part rig.
## Nothing is a picture swap: every state is a set of joint angles blended by smoothed weights, plus
## springs for the secondary parts (scarf in three chained bands, hair, bag, necklace) and a
## squash & stretch spring on the whole body. The owner (HeroBody) only feeds motion:
##   vel (px/s, world), on_floor, facing (+1/-1), gliding, and calls begin_jump() / landed(speed).
## Principles (docs/art_prompts/ART_MOTION_SYSTEM.md): anticipation (begin_jump), squash & stretch,
## follow-through (springs), ease in/out (smoothed weights), inertia (lean from acceleration),
## blend >= 0.1 s between states, secondary motion always on (breath, sway).

signal anticipation_done          ## the crouch before a jump is over: launch now

const RUN_MAX := 480.0
const ANTICIPATION := 0.09
const MAX_TURN := 15.0             ## rad/s, the fastest any joint may turn
const SOLE := 184.0               ## boot pivot -> sole, source px

var vel := Vector2.ZERO
var on_floor := true
var facing := 1.0
var gliding := false

var t := 0.0
var phase := 0.0
var state := "idle"               ## for tests and the HUD of the test scene (derived, not an input)

# smoothed state weights
var w_run := 0.0
var w_air := 0.0
var w_glide := 0.0
var w_crouch := 0.0
var _crouch_target := 0.0
var _anticipating := 0.0
var _land_t := 0.0

var _prev_vel := Vector2.ZERO
var _acc := Vector2.ZERO          ## smoothed acceleration, rig frame (x forward)
var _lean_extra := 0.0

# squash & stretch (about the feet)
var _sq := 0.0                    ## > 0 squashed (short and wide), < 0 stretched
var _sq_v := 0.0

# secondary springs: name -> [angle, velocity]
var _spr := {}
var _smooth := {}                 ## final joint angles after blending
var _squeeze := 1.0               ## torso width (the painted torso is front-on; narrower while moving)
var _breath := 0.0


func _ready() -> void:
	if bones.is_empty():
		build("arsam")
	_init_springs()


func _init_springs() -> void:
	for n in ["scarf_a1", "scarf_a2", "scarf_a3", "scarf_b1", "scarf_b2", "scarf_b3", "hair_front", "hair_back", "bag", "necklace"]:
		_spr[n] = [0.0, 0.0]
	for n in ["wing_b", "wing_f"]:
		(sprites[n] as Sprite2D).modulate.a = 0.0
		(bones[n] as Node2D).scale = Vector2(0.2, 0.2)


## Builds (or rebuilds) the rig from its manifest.
func setup(who_name := "arsam") -> void:
	build(who_name)
	_init_springs()


## The crouch before a jump (anticipation). `anticipation_done` fires when the body should launch.
func begin_jump() -> void:
	_anticipating = ANTICIPATION
	_crouch_target = 1.0


## Touchdown: squash proportional to the fall speed and a short crouch.
func landed(fall_speed: float) -> void:
	var k := clampf(fall_speed / 900.0, 0.15, 1.0)
	_sq_v += 11.0 * k
	_land_t = 0.05 + 0.1 * k
	_crouch_target = 0.5 + 0.5 * k


func _process(delta: float) -> void:
	if bones.is_empty():
		return
	t += delta
	delta = minf(delta, 1.0 / 20.0)
	var sp_x := absf(vel.x)
	var sp := clampf(sp_x / RUN_MAX, 0.0, 1.0)
	var moving := smoothstep(15.0, 140.0, sp_x)
	# acceleration in the rig frame (forward = +x), smoothed
	var a_world := (vel - _prev_vel) / maxf(delta, 0.0001)
	_prev_vel = vel
	_acc = _acc.lerp(a_world * Vector2(facing, 1.0), 1.0 - exp(-14.0 * delta))
	# crouch timers
	if _anticipating > 0.0:
		_anticipating -= delta
		if _anticipating <= 0.0:
			_crouch_target = 0.0
			anticipation_done.emit()
	elif _land_t > 0.0:
		_land_t -= delta
		if _land_t <= 0.0:
			_crouch_target = 0.0
	# weights: smoothed so every change is a blend of >= 0.1 s
	var rate := 1.0 - exp(-13.0 * delta)
	w_run = lerpf(w_run, moving if on_floor else 0.0, rate)
	w_air = lerpf(w_air, 0.0 if on_floor else 1.0, 1.0 - exp(-16.0 * delta))
	w_glide = lerpf(w_glide, 1.0 if (gliding and not on_floor) else 0.0, 1.0 - exp(-9.0 * delta))
	w_crouch = lerpf(w_crouch, _crouch_target, 1.0 - exp(-24.0 * delta))
	# gait phase: stride frequency grows with speed (a full cycle is 0.5 s at top speed)
	if on_floor:
		phase += delta * TAU * lerpf(1.1, 2.0, sp) * w_run
	var idle_w := maxf(0.0, 1.0 - w_run - w_air)
	state = _state_name(idle_w)
	var pose := _compose(delta, sp, idle_w)
	# final smoothing (ease), then apply
	for k in pose:
		var target: float = pose[k]
		var cur: float = _smooth.get(k, target)
		var follow := 1.0 - exp(-34.0 * delta)
		var step := (target - cur) * follow
		# slew limit: a joint never turns faster than MAX_TURN (a glide-to-land change cannot pop)
		cur += clampf(step, -MAX_TURN * delta, MAX_TURN * delta) if k != "hips_lift" else step
		_smooth[k] = cur
		if k != "hips_lift" and k != "squeeze":
			set_angle(String(k), cur)
	_squeeze = _smooth.get("squeeze", 1.0)
	_apply_squeeze()
	_secondary(delta, sp)
	_squash(delta)
	_anchor_feet(delta, float(_smooth.get("hips_lift", 0.0)))
	queue_redraw()


func _state_name(idle_w: float) -> String:
	if w_glide > 0.5:
		return "glide"
	if w_air > 0.5:
		return "jump" if vel.y < 0.0 else "fall"
	if _anticipating > 0.0:
		return "anticipate"
	if _land_t > 0.0:
		return "land"
	if w_run > 0.5:
		return "run" if absf(vel.x) > 300.0 else "walk"
	return "idle"


## Joint angles for the current blend of idle / run / air / glide, with crouch on top.
func _compose(delta: float, sp: float, idle_w: float) -> Dictionary:
	var p := {}
	_breath = sin(t * 2.2)
	var breath := _breath
	# ---- idle: breathing, weight shift, always a little alive
	var idle := {
		"torso": 0.02 * breath, "head": -0.02 * breath + 0.03 * sin(t * 0.9),
		"upper_f": 0.1 + 0.03 * breath, "fore_f": -0.32, "upper_b": -0.06 - 0.03 * breath, "fore_b": -0.22,
		"thigh_f": -0.04, "shin_f": 0.06, "thigh_b": 0.05, "shin_b": 0.04,
		"hand_f": 0.1 * sin(t * 1.7), "hand_b": -0.08 * sin(t * 1.5), "hips_lift": 0.0, "squeeze": 1.0,
	}
	idle["boot_f"] = -(idle.thigh_f + idle.shin_f)
	idle["boot_b"] = -(idle.thigh_b + idle.shin_b)
	# ---- run / walk
	var f := phase + 0.4
	var fb := f + PI
	var amp := 0.34 + 0.6 * sp                    # thigh swing
	var knee := 0.2 + 1.15 * sp
	var run := {}
	for pair in [["f", f], ["b", fb]]:
		var side: String = pair[0]
		var ph: float = pair[1]
		var thigh := -amp * sin(ph) - 0.08
		var swing := maxf(0.0, cos(ph))
		var shin := knee * pow(swing, 1.4) + 0.12 + 0.35 * maxf(0.0, -sin(ph)) * sp
		run["thigh_" + side] = thigh
		run["shin_" + side] = shin
		run["boot_" + side] = -(thigh + shin) + (0.5 * swing - 0.12) * (0.4 + sp)
	var aa := 0.3 + 0.42 * sp
	run["upper_f"] = aa * sin(f) * 1.0 + 0.1                       # near arm swings with the far leg
	run["upper_b"] = -aa * sin(f) - 0.05
	run["fore_f"] = -(0.8 + 0.5 * sp) - 0.25 * maxf(0.0, sin(f))
	run["fore_b"] = -(0.8 + 0.5 * sp) - 0.25 * maxf(0.0, -sin(f))
	run["hand_f"] = 0.15 * sin(f + 1.0)
	run["hand_b"] = 0.15 * sin(f + 3.0)
	run["torso"] = 0.1 + 0.22 * sp + 0.045 * sin(f * 1.0)
	run["head"] = -0.07 - 0.1 * sp - 0.03 * sin(f * 2.0)
	run["hips_lift"] = (8.0 + 24.0 * sp) * (0.5 + 0.5 * cos(2.0 * f))
	run["squeeze"] = 0.82
	# ---- air: rising = lead knee up, arms up; falling = limbs open, arms up and out
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf(vel.y / 800.0, 0.0, 1.0)
	var air := {
		"thigh_f": lerpf(-0.45, -1.05, rise) + 0.0 * fall, "shin_f": lerpf(0.55, 1.4, rise),
		"thigh_b": lerpf(0.25, 0.45, rise), "shin_b": lerpf(0.5, 1.15, rise),
		"upper_f": lerpf(-1.45, -2.45, rise), "fore_f": lerpf(-0.5, -0.25, rise),
		"upper_b": lerpf(-0.7, -1.7, rise) - 0.0, "fore_b": lerpf(-0.45, -0.3, rise),
		"torso": 0.12 - 0.1 * rise + 0.08 * fall, "head": -0.05, "hand_f": 0.0, "hand_b": 0.0,
		"hips_lift": 0.0, "squeeze": 0.9,
	}
	air["upper_f"] = lerpf(air.upper_f, -1.9, fall * 0.6)
	air["upper_b"] = lerpf(air.upper_b, 1.55, fall)
	air["boot_f"] = -(air.thigh_f + air.shin_f) + 0.55
	air["boot_b"] = -(air.thigh_b + air.shin_b) + 0.7
	# ---- glide: arms up in a V, body tilted forward, legs trailing, wings (the scarf) spread
	var glide := {
		"thigh_f": 0.12 + 0.06 * sin(t * 3.0), "shin_f": 0.55, "thigh_b": 0.32 + 0.06 * sin(t * 3.0 + 1.0), "shin_b": 0.7,
		"upper_f": -2.75 + 0.05 * sin(t * 4.0), "fore_f": -0.12, "upper_b": 2.6 + 0.05 * sin(t * 4.0 + 1.0), "fore_b": 0.1,
		"torso": 0.22 + 0.025 * sin(t * 2.4), "head": -0.12, "hand_f": 0.0, "hand_b": 0.0, "hips_lift": 0.0, "squeeze": 1.0,
	}
	glide["boot_f"] = -(glide.thigh_f + glide.shin_f) + 0.9
	glide["boot_b"] = -(glide.thigh_b + glide.shin_b) + 0.9
	# ---- crouch (anticipation before a jump / landing): knees bent, arms down and back, lean in
	var crouch := {
		"thigh_f": -0.95, "shin_f": 1.35, "thigh_b": -0.55, "shin_b": 1.15, "upper_f": 0.55, "fore_f": -0.7,
		"upper_b": 0.35, "fore_b": -0.5, "torso": 0.32, "head": -0.22, "hips_lift": 0.0, "squeeze": 0.92,
		"hand_f": 0.0, "hand_b": 0.0,
	}
	crouch["boot_f"] = -(crouch.thigh_f + crouch.shin_f)
	crouch["boot_b"] = -(crouch.thigh_b + crouch.shin_b)
	var ground_w := 1.0 - w_air
	var keys: Array = idle.keys()
	for k in keys:
		var v: float = idle[k] * idle_w + float(run.get(k, idle[k])) * w_run + float(air.get(k, idle[k])) * w_air
		# glide takes over from the air pose
		v = lerpf(v, float(glide.get(k, v)), w_glide)
		# crouch on the ground states only
		v = lerpf(v, float(crouch.get(k, v)), w_crouch * ground_w)
		p[k] = v
	# inertia: lean forward when accelerating, back when braking (also a little skid)
	var lean_in := clampf(_acc.x * 0.00009, -0.2, 0.2) * ground_w
	p["torso"] = float(p["torso"]) + lean_in
	p["head"] = float(p["head"]) - lean_in * 0.5
	p["thigh_f"] = float(p["thigh_f"]) - maxf(0.0, -lean_in) * 0.9
	return p


func _apply_squeeze() -> void:
	# the torso picture is front-on: narrow it while moving; keep arms and scarf on its shoulders
	var s: float = _squeeze
	var torso: Sprite2D = sprites["torso"]
	torso.scale.x = s
	var tp: Vector2 = pivots["torso"]
	for n in ["upper_b", "upper_f", "scarf_a1", "scarf_b1", "bag", "necklace", "wing_b", "wing_f"]:
		var at: Array = data.parts[n].at
		(bones[n] as Node2D).position.x = (float(at[0]) - tp.x) * s
	# the head and scarf stay on the neck line
	(bones["head"] as Node2D).position.x = (185.0 - tp.x) * s


## Secondary motion: springs that lag the body (scarf, hair, bag, necklace) and the glide wings.
func _secondary(delta: float, sp: float) -> void:
	var ax := _acc.x
	var vy := vel.y
	var fall := clampf(vy / 900.0, 0.0, 1.0)
	var rise := clampf(-vy / 900.0, 0.0, 1.0)
	# scarf: trails backward with speed (positive = back), lifts when falling, spreads in a glide
	var wind := 0.22 + 1.05 * sp + 1.0 * fall - 0.35 * rise
	wind = lerpf(wind, 2.1, w_glide)
	wind += clampf(ax * 0.00055, -0.5, 0.7)
	for chain in ["a", "b"]:
		var seg_target := wind / 3.0
		for i in 3:
			var n := "scarf_%s%d" % [chain, i + 1]
			var flutter := (0.07 + 0.2 * sp + 0.12 * w_glide) * sin(t * (6.0 + 3.0 * sp) - i * 1.3 + (0.0 if chain == "a" else 1.7))
			var target := seg_target * (0.8 + 0.2 * i) + flutter
			_spring(n, target, 75.0 - 14.0 * i, 7.5, delta)
			set_angle(n, _spr[n][0])
	# hair, bag and necklace swing against the acceleration; bounce with the stride
	var bounce := (0.06 + 0.1 * sp) * sin(phase * 2.0) * w_run
	_spring("hair_front", clampf(ax * 0.0004 - vy * 0.00014, -0.5, 0.5) + bounce, 90.0, 6.0, delta)
	_spring("hair_back", clampf(ax * 0.0003 - vy * 0.0001, -0.4, 0.4) - bounce * 0.7, 70.0, 5.0, delta)
	_spring("bag", clampf(0.1 + ax * 0.00055 - vy * 0.00016, -0.9, 0.9) + bounce * 1.5, 55.0, 4.0, delta)
	_spring("necklace", clampf(0.04 + ax * 0.0006 - vy * 0.0002, -0.9, 0.9) + bounce * 1.2, 60.0, 3.6, delta)
	set_angle("hair_front", _spr["hair_front"][0])
	set_angle("hair_back", _spr["hair_back"][0])
	set_angle("bag", _spr["bag"][0])
	set_angle("necklace", _spr["necklace"][0])
	# wings: the spread scarf appears while gliding (pops open with overshoot)
	var open := w_glide
	for pair in [["wing_b", -1.0], ["wing_f", 1.0]]:
		var n: String = pair[0]
		var dir: float = pair[1]
		var b: Node2D = bones[n]
		var s := lerpf(0.2, 1.0, smoothstep(0.0, 1.0, open)) * (1.0 + 0.06 * sin(t * 9.0) * open)
		b.scale = Vector2(s, s)
		(sprites[n] as Sprite2D).modulate.a = clampf(open * 1.6, 0.0, 1.0)
		set_angle(n, -dir * (1.05 + 0.12 * sin(t * 7.0 + dir)) * open + dir * 0.0 + clampf(ax * 0.0003, -0.2, 0.2))


func _spring(n: String, target: float, k: float, c: float, delta: float) -> void:
	var s: Array = _spr[n]
	var steps := 2
	var h := delta / float(steps)
	for i in steps:
		s[1] += (-k * (s[0] - target) - c * s[1]) * h
		s[0] += s[1] * h
	s[0] = clampf(s[0], -2.2, 3.4)


## Squash & stretch about the feet: stretched going up / falling, squashed on touchdown.
func _squash(delta: float) -> void:
	var rise := clampf(-vel.y / 800.0, 0.0, 1.0)
	var fall := clampf(vel.y / 800.0, 0.0, 1.0)
	var target := -0.12 * rise - 0.07 * fall * (1.0 - w_glide) + 0.1 * w_crouch
	# spring toward the target (underdamped: a little overshoot reads as elasticity)
	var h := delta / 2.0
	for i in 2:
		_sq_v += (-300.0 * (_sq - target) - 19.0 * _sq_v) * h
		_sq += _sq_v * h
	_sq = clampf(_sq, -0.3, 0.3)
	var sy := 1.0 - _sq
	var sx := 1.0 + _sq * 0.85
	var base := _scale_base if _scale_base > 0.0 else 0.25
	scale = Vector2(facing * sx * base, sy * base)


var _scale_base := 0.0


## The owner sets the rig's overall size once; squash multiplies on top of it.
func set_base_scale(s: float) -> void:
	_scale_base = s


## Keep the planted foot on the ground (pseudo-IK): the hips follow the lowest sole, plus a lift in the
## flight phase of a run, so legs never sink into the ground nor float.
func _anchor_feet(_delta: float, lift: float) -> void:
	var hips: Node2D = bones["hips"]
	var base: Vector2 = base_pos["hips"]
	hips.position = base
	if not on_floor:
		hips.position.y = base.y + 0.0
		return
	var low := -INF
	for n in ["boot_f", "boot_b"]:
		var p := rig_point(n, Vector2(80.0, 52.0 + SOLE))
		low = maxf(low, p.y)
	hips.position.y = base.y - low - lift
