class_name ActPose
extends RefCounted
## TASK_35 row 6 (rule 19): every action of the hero (reach, grab, hold, place, pull, crouch, look up, tap the lock, cheer, think ...)
## is made with the hero's OWN puppet: the same head, scarf, hands and legs, only the joint angles change over time. No separate
## full-body picture of another style is shown any more.
## limbs(act, t) -> {joint: angle} in the grandfather's key names (arm_n ...; ArsamRig maps arm_ -> sleeve_ and lift -> hips_lift);
## plus "hand": the hand shape for both hands, and "egg": where the held egg is (a vector from the torso, rig px), if one is held.
## Angles: negative arm = raised forward, positive torso = leaning forward, negative head = looking up.

const ACTS := ["take", "take2", "place", "pull", "crouch", "look_up", "reach", "grab", "hold", "tap", "offer", "show", "moss", "point",
		"think", "idea", "laugh", "cheer", "joy", "creep", "pet", "down", "take_low", "slash"]
## how long the one-shot actions last, seconds (the callers wait about as long)
const LENGTH := {"slash": 0.32, "take": 0.95, "take_low": 0.95, "take2": 0.95, "place": 1.25}


static func is_act(a: String) -> bool:
	return a in ACTS


## the old whole-body clip names the level code still sets on the body (HeroBody.pose) -> the action of the puppet
const FROM_POSE := {"nest_place": "place", "ar_creep": "creep", "ar_offer": "offer", "ar_show": "show", "ar_moss": "moss", "ar_point": "point",
		"ar_tap": "tap", "ar_think": "think", "ar_idea": "idea", "ar_laugh": "laugh", "ar_cheer": "cheer"}


static func from_pose(p: String) -> String:
	var a: String = String(FROM_POSE.get(p, p))
	return a if is_act(a) else ""


## the legs of a bend: knees and hips down, both feet flat (the boot cancels the leg angles)
static func _legs(d: Dictionary, k: float) -> void:
	d["thigh_n"] = lerpf(-0.05, -1.05, k)
	d["shin_n"] = lerpf(0.05, 1.7, k)
	d["thigh_f"] = lerpf(0.06, -0.7, k)
	d["shin_f"] = lerpf(0.06, 1.45, k)
	d["boot_n"] = -(float(d.thigh_n) + float(d.shin_n))
	d["boot_f"] = -(float(d.thigh_f) + float(d.shin_f))


static func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var o := {}
	for key in a:
		if b.has(key) and typeof(a[key]) == TYPE_FLOAT:
			o[key] = lerpf(float(a[key]), float(b[key]), k)
		else:
			o[key] = a[key]
	for key in b:
		if not o.has(key):
			o[key] = b[key]
	return o


static func limbs(act: String, t: float) -> Dictionary:
	var s := sin(t * 5.0)
	match act:
		"reach":     # an arm out in front at the height of the chest, the hand open, leaning a little into it
			return {"torso": 0.22, "head": 0.05, "arm_n": -1.3, "forearm_n": -0.2, "arm_f": 0.1, "forearm_f": -0.5,
					"thigh_n": -0.3, "shin_n": 0.3, "thigh_f": 0.15, "shin_f": 0.2, "boot_n": 0.0, "boot_f": -0.35, "hand": "spread"}
		"grab":      # the hand closes on it and draws back
			return {"torso": 0.2, "head": 0.08, "arm_n": -1.1, "forearm_n": -0.75, "arm_f": 0.1, "forearm_f": -0.5,
					"thigh_n": -0.3, "shin_n": 0.3, "thigh_f": 0.15, "shin_f": 0.2, "boot_n": 0.0, "boot_f": -0.35, "hand": "fist_tight"}
		"hold":      # both hands in front, palms up (the egg lies in them)
			return {"torso": 0.03, "head": 0.0, "arm_n": 0.12, "forearm_n": -1.5, "arm_f": 0.15, "forearm_f": -1.6, "hand": "palm"}
		"pull":      # both hands forward and the body leaning back, the feet planted
			return {"torso": -0.18, "head": 0.1, "arm_n": -1.0 + 0.1 * s, "forearm_n": -0.35, "arm_f": -0.9 - 0.1 * s, "forearm_f": -0.4,
					"thigh_n": -0.35, "shin_n": 0.4, "thigh_f": 0.25, "shin_f": 0.3, "boot_n": -0.05, "boot_f": -0.55, "hand": "fist_tight"}
		"crouch":    # deep bend, arms forward for balance
			var d := {"torso": 0.5, "head": -0.3, "arm_n": -0.4, "forearm_n": -0.5, "arm_f": -0.3, "forearm_f": -0.5, "hand": "relaxed"}
			_legs(d, 1.0)
			return d
		"look_up":
			return {"torso": -0.05, "head": -0.5, "arm_n": 0.1, "forearm_n": -0.3, "arm_f": 0.0, "forearm_f": -0.25, "hand": "relaxed"}
		"take":      # one hand: reach (0-.35), grab (.35-.6), draw to the belt pouch (.6-.95)
			var a := limbs("reach", t)
			var b := limbs("grab", t)
			var c := {"torso": 0.08, "head": 0.0, "arm_n": 0.28, "forearm_n": -1.1, "arm_f": 0.0, "forearm_f": -0.2,
					"thigh_n": -0.1, "shin_n": 0.1, "thigh_f": 0.1, "shin_f": 0.1, "boot_n": 0.0, "boot_f": -0.2, "hand": "fist_tight"}
			if t < 0.35:
				return _mix(limbs("idle_ref", t), a, smoothstep(0.0, 0.3, t))
			if t < 0.6:
				return _mix(a, b, smoothstep(0.35, 0.5, t))
			return _mix(b, c, smoothstep(0.6, 0.9, t))
		"take_low":  # TASK_37 row 3: one hand, low: bend the knees, reach down to it on the ground (0-.4), close (.4-.6), rise with it to the belt pouch
			var low := {"torso": 0.55, "head": 0.25, "arm_n": -0.55, "forearm_n": -0.1, "arm_f": 0.15, "forearm_f": -0.4, "hand": "spread"}
			_legs(low, 0.85)
			var shut := low.duplicate()
			shut["hand"] = "fist_tight"
			shut["forearm_n"] = -0.45
			var c := {"torso": 0.08, "head": 0.0, "arm_n": 0.28, "forearm_n": -1.1, "arm_f": 0.0, "forearm_f": -0.2,
					"thigh_n": -0.1, "shin_n": 0.1, "thigh_f": 0.1, "shin_f": 0.1, "boot_n": 0.0, "boot_f": -0.2, "hand": "fist_tight"}
			if t < 0.4:
				return _mix(limbs("idle_ref", t), low, smoothstep(0.0, 0.36, t))
			if t < 0.6:
				return _mix(low, shut, smoothstep(0.4, 0.5, t))
			return _mix(shut, c, smoothstep(0.6, 0.92, t))
		"take2":     # two hands: bend down, hands under it, rise with it into the hold
			var low := {"torso": 0.55, "head": -0.3, "arm_n": -0.5, "forearm_n": -0.45, "arm_f": -0.5, "forearm_f": -0.5, "hand": "palm"}
			_legs(low, 1.0)
			var up := limbs("hold", t)
			if t < 0.45:
				return _mix(limbs("idle_ref", t), low, smoothstep(0.0, 0.42, t))
			return _mix(low, up, smoothstep(0.5, 0.95, t))
		"place":     # bend and set it down with both hands (hands go forward-down), hold a moment, let go, come back
			var held := limbs("hold", t)
			var low := {"torso": 0.5, "head": -0.25, "arm_n": -0.55, "forearm_n": -0.2, "arm_f": -0.6, "forearm_f": -0.25, "hand": "palm"}
			_legs(low, 0.9)
			if t < 0.55:
				return _mix(held, low, smoothstep(0.0, 0.55, t))
			if t < 0.9:
				return low
			var rest := limbs("idle_ref", t)
			rest["hand"] = "relaxed"
			return _mix(low, rest, smoothstep(0.9, 1.25, t))
		"tap":       # crouched at the lock, the far hand on it
			var d := {"torso": 0.42, "head": -0.1, "arm_n": 0.3, "forearm_n": -0.7, "arm_f": -1.15 + 0.05 * s, "forearm_f": -0.2, "hand": "point"}
			_legs(d, 0.85)
			return d
		"offer":     # kneeling a little, both hands out with the gift
			var d := {"torso": 0.28, "head": 0.0, "arm_n": -0.95, "forearm_n": -0.5, "arm_f": -0.85, "forearm_f": -0.6, "hand": "palm"}
			_legs(d, 0.6)
			return d
		"show":      # one hand out, palm up, teaching
			var d := {"torso": 0.2, "head": 0.0, "arm_n": -1.15, "forearm_n": -0.25, "arm_f": 0.1, "forearm_f": -0.5, "hand": "palm"}
			_legs(d, 0.45)
			return d
		"moss":      # bending to set something down
			var d := limbs("place", 0.7)
			return d
		"pet":       # crouched, the near hand stroking in front of him
			var d := {"torso": 0.32, "head": -0.05, "arm_n": -0.85 + 0.14 * sin(t * 7.0), "forearm_n": -0.5, "arm_f": 0.1, "forearm_f": -0.5, "hand": "relaxed"}
			_legs(d, 0.55)
			return d
		"point":
			return {"torso": 0.1, "head": 0.05, "arm_n": -1.45, "forearm_n": -0.05, "arm_f": 0.1, "forearm_f": -0.45, "hand": "point"}
		"think":     # a hand to the chin, the head a little up
			return {"torso": 0.0, "head": -0.12, "arm_n": -1.7, "forearm_n": -2.1, "arm_f": 0.0, "forearm_f": -0.9, "hand": "relaxed"}
		"idea":      # a finger up
			return {"torso": -0.04, "head": -0.18, "arm_n": -2.6, "forearm_n": -0.1, "arm_f": 0.1, "forearm_f": -0.4, "hand": "point"}
		"laugh":     # the body shakes a little, a hand at the belly
			return {"torso": -0.1 + 0.04 * sin(t * 18.0), "head": -0.2 + 0.05 * sin(t * 18.0), "arm_n": -0.5, "forearm_n": -1.3, "arm_f": 0.1, "forearm_f": -0.9, "hand": "relaxed"}
		"cheer", "joy":   # both arms up, a little hop
			return {"torso": -0.08, "head": -0.2, "arm_n": -2.75 + 0.12 * s, "forearm_n": -0.15, "arm_f": -2.55 - 0.12 * s, "forearm_f": -0.2,
					"lift": 5.0 * absf(sin(t * 6.0)), "hand": "spread"}
		"creep":     # low and quiet
			var d := {"torso": 0.42, "head": -0.2, "arm_n": -0.4, "forearm_n": -0.6, "arm_f": -0.25, "forearm_f": -0.6, "hand": "relaxed"}
			_legs(d, 0.7)
			return d
		"down":      # TASK_37 row 1: defeated - down on his knees, the body bowed, the head hanging and swaying, the arms limp
			var d := {"torso": 0.62, "head": 0.35 + 0.08 * sin(t * 2.5), "arm_n": 0.25, "forearm_n": -0.15, "arm_f": 0.3, "forearm_f": -0.1, "hand": "relaxed"}
			_legs(d, 1.0)
			return d
		"slash":     # TASK_40 row 3: the light blade: the near arm up overhead (0-.08), one swing forward and down (.08-.22), held a moment
			var up := {"torso": -0.06, "head": -0.1, "arm_n": -2.7, "forearm_n": -0.45, "arm_f": 0.25, "forearm_f": -0.6,
					"thigh_n": -0.25, "shin_n": 0.25, "thigh_f": 0.15, "shin_f": 0.15, "boot_n": 0.0, "boot_f": -0.25, "hand": "fist_tight"}
			var down := {"torso": 0.3, "head": 0.08, "arm_n": -0.55, "forearm_n": -0.05, "arm_f": 0.35, "forearm_f": -0.7,
					"thigh_n": -0.6, "shin_n": 0.55, "thigh_f": 0.35, "shin_f": 0.2, "boot_n": 0.05, "boot_f": -0.5, "hand": "fist_tight"}
			if t < 0.08:
				return _mix(limbs("idle_ref", t), up, smoothstep(0.0, 0.08, t))
			return _mix(up, down, smoothstep(0.08, 0.22, t))
		"idle_ref":  # the standing start the sequences blend from
			return {"torso": 0.02, "head": 0.0, "arm_n": 0.07, "forearm_n": -0.2, "arm_f": 0.0, "forearm_f": -0.18,
					"thigh_n": -0.05, "shin_n": 0.05, "thigh_f": 0.06, "shin_f": 0.06, "boot_n": 0.0, "boot_f": -0.12, "hand": "relaxed"}
	return {}


## where the held egg sits, from the torso (rig px): lowered and forward while it is being set down, up in the arms otherwise
static func egg_at(act: String, t: float, rest: Vector2) -> Vector2:
	if act == "place":
		var k := smoothstep(0.0, 0.55, t)
		var back := smoothstep(1.0, 1.25, t)
		return rest + Vector2(70.0, 130.0) * k * (1.0 - back)
	if act == "take2":
		var k := 1.0 - smoothstep(0.5, 0.95, t)
		return rest + Vector2(70.0, 130.0) * k
	return rest
