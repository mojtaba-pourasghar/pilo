class_name SwimPose
extends RefCounted
## TASK_27 row 8: swimming for the part rigs (both humans share the bone names). The limbs are posed here; HeroView turns the whole
## puppet by body_angle() about its hips (0 = upright, PI/2 = flat with the head forward).
##   kind: "surface" (breast stroke, head up), "tread" (upright, legs cycling), "under" (long stroke), "dive" (head first)


static func body_angle(kind: String, vel: Vector2) -> float:
	match kind:
		"surface":
			return 1.36
		"tread":
			return 0.14
		"dive":
			return 2.45
		"under":
			# the body points where it goes: flat when level, head down when sinking fast, nose up when rising
			var flat := absf(vel.x)
			if flat < 30.0 and absf(vel.y) < 110.0:
				return 0.55
			return clampf(atan2(maxf(flat, 60.0), -vel.y), 0.35, 2.5)
	return 0.0


static func limbs(kind: String, t: float, carrying: bool) -> Dictionary:
	var p := {}
	match kind:
		"surface", "under":
			var f := t * (7.0 if kind == "surface" else 5.6)                # about 1.1 strokes a second
			var pull := 0.5 - 0.5 * cos(f)                                  # 0 arms ahead .. 1 arms back
			var kick := 0.5 - 0.5 * cos(f - 1.9)                            # frog kick, after the pull
			for side in ["n", "f"]:
				var lag := 0.0 if side == "n" else 0.35
				p["arm_" + side] = -2.95 + 1.85 * (0.5 - 0.5 * cos(f - lag))
				p["forearm_" + side] = -0.15 - 0.9 * sin(f - lag) * float(sin(f - lag) > 0.0)
				p["thigh_" + side] = 0.12 - 0.95 * kick + (0.1 if side == "f" else 0.0)
				p["shin_" + side] = 0.1 + 1.45 * kick
				p["boot_" + side] = 0.5 - 0.5 * kick
			p["torso"] = 0.06 * sin(f)
			p["head"] = (-0.95 if kind == "surface" else -0.55) + 0.07 * sin(f - 0.6) + 0.1 * pull
		"dive":
			var f2 := t * 9.0
			for side in ["n", "f"]:
				var ph := f2 + (0.0 if side == "n" else PI)
				p["arm_" + side] = -3.05
				p["forearm_" + side] = -0.08
				p["thigh_" + side] = 0.32 * sin(ph)
				p["shin_" + side] = 0.25 + 0.3 * maxf(0.0, sin(ph + 0.8))
				p["boot_" + side] = 0.6
			p["torso"] = 0.0
			p["head"] = -0.25
		_:
			var f3 := t * 4.2
			for side in ["n", "f"]:
				var ph := f3 + (0.0 if side == "n" else PI)
				p["thigh_" + side] = -0.55 + 0.4 * sin(ph)
				p["shin_" + side] = 0.9 + 0.45 * cos(ph)
				p["boot_" + side] = 0.2
				p["arm_" + side] = -1.05 + 0.35 * sin(ph * 0.5 + (0.0 if side == "n" else 1.0))
				p["forearm_" + side] = -0.85 + 0.25 * cos(ph)
			p["torso"] = 0.05 * sin(f3 * 0.5)
			p["head"] = -0.12
	if carrying:                               # the egg is held to the chest with both hands; the legs do the swimming
		for side in ["n", "f"]:
			p["arm_" + side] = -1.0 if kind != "dive" else -1.4
			p["forearm_" + side] = -1.35
	return p
