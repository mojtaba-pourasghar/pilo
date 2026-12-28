class_name FoxRig
extends PartRig
## The companion fox (TASK_23B), three stages (data/companion_fox.json: fox_s1 cub, fox_s2 adolescent, fox_s3 crowned).
## Procedural animation of the cut-out rig: idle (breath, tail, ear flick, blink through the 5 eyes), walk, run, jump, fall,
## attack (a short lunge, ears back), hit (recoil, the tail never goes below the ground: it is only ever LIFTED),
## happy (a bounce, squinting eye, wagging tail). `anim(state, t)` sets every angle for time t (s); call it each frame.
## Angles: limbs hang down at rest; positive swings a limb's lower end backwards (to the left of a right-facing fox).

const EYES := ["open", "wink", "wide", "narrow", "sleepy"]
var state := "idle"
var _t := 0.0
var _blink := 0.0
var _blink_in := 2.0
const LEG := 312.0                    ## shoulder to sole, rig px
var stride: Array = [0.5, 0.5, 1.0]  ## step 132: PartRig.paw_gait of "go" (a walk / run whose paws do not slide)
var lift := 0.0                      ## px the whole fox is above its feet line (jump)


func _angle(n: String, a: float) -> void:
	if bones.has(n):
		set_angle(n, a)


func eye(v: String) -> void:
	if variants.has("eye"):
		set_variant("eye", v)


func anim(st: String, t: float, delta := 0.016) -> void:
	state = st
	_t = t
	var s := sin(t * TAU)
	var legs := {"leg_f_near": 0.0, "leg_b_near": 0.0, "leg_f_far": 0.0, "leg_b_far": 0.0}
	var tail := 0.0
	var head := 0.0
	var neck := 0.0
	var ear := 0.0
	var body := 0.0
	var wing := 0.0
	var eye_n := "open"
	var dy := 0.0
	var tail_wave := 0.0
	match st:
		"idle":
			var b := sin(t * TAU * 0.6)
			body = 0.012 * b
			neck = 0.02 * b
			head = -0.03 * b
			tail = 0.10 + 0.07 * sin(t * TAU * 0.5)
			tail_wave = 0.06 * sin(t * TAU * 0.5 - 1.0)
			ear = 0.10 * maxf(0.0, sin(t * TAU * 0.23 + 1.0)) * 2.0
			wing = 0.06 * b
			dy = -1.5 * b
		"sit":                               # on its haunches, the fore legs straight, the tail on the ground, waiting
			var br := sin(t * TAU * 0.5)
			body = -0.50
			legs = {"leg_f_near": 0.36, "leg_f_far": 0.28, "leg_b_near": -0.95, "leg_b_far": -0.82}
			neck = 0.10
			head = 0.38 + 0.03 * br
			tail = 0.30 + 0.03 * br
			tail_wave = 0.08 * sin(t * TAU * 0.35)
			ear = 0.08 * maxf(0.0, sin(t * TAU * 0.23))
			dy = 62.0 - 2.0 * br
		"walk", "run":
			var k := 1.0 if st == "walk" else 1.6
			var f := t * TAU * (1.0 if st == "walk" else 1.5)
			legs["leg_f_near"] = 0.5 * k * sin(f)
			legs["leg_b_far"] = 0.5 * k * sin(f + 0.12)
			legs["leg_f_far"] = -0.5 * k * sin(f)
			legs["leg_b_near"] = -0.5 * k * sin(f + 0.12)
			body = 0.02 * sin(f * 2.0) * k
			head = -0.05 * sin(f * 2.0 + 0.6) * k
			neck = 0.03 * sin(f * 2.0 + 0.3)
			dy = -3.0 * k * absf(sin(f))
			tail = 0.18 + 0.05 * k
			tail_wave = 0.14 * sin(f - 0.9)
			ear = 0.1 * k
			wing = 0.25 * sin(f * 2.0)
		"go":                                # step 132 (Q180): t = the cycle; the paws go back exactly as fast as the ground
			var am := float(stride[0])
			var run := smoothstep(0.42, 0.95, am)
			for q in [["leg_f_near", 0.0], ["leg_b_far", 0.08 * run], ["leg_f_far", 0.5 - 0.3 * run], ["leg_b_near", 0.5 + 0.08 * run]]:
				legs[q[0]] = PartRig.paw_angle(t + float(q[1]), am, float(stride[1]))
			dy = LEG * (1.0 - cos(am * 0.62)) - 14.0 * run * absf(sin(t * TAU))
			body = 0.07 * run * sin(t * TAU + 0.5)
			head = -0.06 * run * sin(t * TAU + 1.1)
			neck = 0.04 * sin(t * TAU + 0.6)
			tail = 0.18 + 0.14 * run
			tail_wave = 0.14 * sin(t * TAU - 0.9)
			ear = 0.1 + 0.2 * run
			wing = 0.25 * sin(t * TAU)
		"swim":                              # the head and the back out of the water, the legs paddle
			var sw := sin(t * TAU * 1.3)
			legs = {"leg_f_near": -0.5 + 0.55 * sw, "leg_f_far": -0.5 - 0.55 * sw, "leg_b_near": 0.5 - 0.45 * sw, "leg_b_far": 0.5 + 0.45 * sw}
			body = -0.10 + 0.03 * sw
			head = -0.10
			tail = 0.55 + 0.1 * sw
			tail_wave = 0.2 * sin(t * TAU * 1.3 - 0.9)
			ear = 0.3
		"climb":                             # up a vine: the paws take hold in turn
			var cl := sin(t * TAU)
			legs = {"leg_f_near": -0.75 + 0.35 * cl, "leg_f_far": -0.75 - 0.35 * cl, "leg_b_near": 0.35 - 0.3 * cl, "leg_b_far": 0.35 + 0.3 * cl}
			head = -0.2
			tail = 0.5 + 0.06 * cl
			ear = 0.2
		"jump":
			legs = {"leg_f_near": -0.9, "leg_f_far": -0.7, "leg_b_near": 0.9, "leg_b_far": 0.7}
			body = -0.08
			head = -0.12
			tail = 0.35
			ear = 0.2
			wing = -0.5 + 0.2 * s
			dy = -30.0
			eye_n = "wide"
		"fall":
			legs = {"leg_f_near": 0.35, "leg_f_far": 0.5, "leg_b_near": -0.35, "leg_b_far": -0.2}
			body = 0.07
			head = 0.1
			tail = 0.45
			ear = 0.45
			wing = 0.5 + 0.2 * s
			dy = -16.0
			eye_n = "wide"
		"attack":
			var u := clampf(fmod(t, 1.0) / 0.5, 0.0, 1.0)
			var lunge := sin(u * PI)
			legs = {"leg_f_near": -0.8 * lunge, "leg_f_far": -0.55 * lunge, "leg_b_near": 0.7 * lunge, "leg_b_far": 0.5 * lunge}
			body = -0.14 * lunge
			head = 0.18 * lunge
			neck = -0.1 * lunge
			tail = 0.3 + 0.2 * lunge
			ear = 0.55
			dy = -6.0 * lunge
			eye_n = "narrow"
		"hit":
			var u2 := clampf(fmod(t, 1.0) / 0.6, 0.0, 1.0)
			var rec := exp(-u2 * 4.0) * (1.0 - u2)
			body = 0.14 * rec
			head = 0.35 * rec
			neck = 0.1 * rec
			legs = {"leg_f_near": 0.25 * rec, "leg_f_far": 0.25 * rec, "leg_b_near": -0.2 * rec, "leg_b_far": -0.2 * rec}
			tail = 0.12 + 0.25 * rec            # only lifted: never under the ground
			ear = 0.5 * rec
			wing = -0.3 * rec
			dy = -2.0 * rec
			eye_n = "wink" if u2 < 0.5 else "sleepy"
		"happy":
			var j := absf(sin(t * TAU * 1.3))
			dy = -18.0 * j
			legs = {"leg_f_near": -0.4 * j, "leg_f_far": -0.3 * j, "leg_b_near": 0.4 * j, "leg_b_far": 0.3 * j}
			body = -0.05 * j
			head = -0.12
			tail = 0.3 + 0.18 * sin(t * TAU * 3.0)
			tail_wave = 0.2 * sin(t * TAU * 3.0 - 1.0)
			ear = 0.05
			wing = 0.35 * sin(t * TAU * 2.6)
			eye_n = "wink"
	_angle("body", body)
	_angle("neck", neck)
	_angle("head", head)
	for n in legs:
		_angle(n, legs[n])
	_angle("tail_1", tail)
	_angle("tail_2", tail_wave)
	_angle("tail_3", tail_wave * 1.2)
	_angle("ear_near", -ear)
	_angle("ear_far", -ear * 0.8)
	_angle("wing_near", wing)
	_angle("wing_far", -wing)
	# the five eyes: blinking in idle/walk (open -> sleepy -> wink -> open), the state's own eye otherwise
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 0.16
		_blink_in = randf_range(2.0, 4.5)
	_blink = maxf(0.0, _blink - delta)
	eye(("sleepy" if _blink > 0.08 else "wink") if (_blink > 0.0 and eye_n == "open") else eye_n)
	lift = -dy
	if bones.has("body"):
		(bones["body"] as Node2D).position.y = float(base_pos["body"].y) + dy
	if bones.has("wing_far"):
		(bones["wing_far"] as Node2D).position.y = float(base_pos["wing_far"].y) + dy
