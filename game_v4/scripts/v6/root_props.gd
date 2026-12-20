class_name V6Root
extends RefCounted
## TASK_47 (L4 «تونل ریشه‌ها») and the shared things L7 / L8 use too. PLACEHOLDER drawing (rule 10): CH01_L4_ASSETS_NEEDED.md.
##   Beat        OB42 the rhythm platform: data-driven (bpm, pattern) on ONE clock per level; a wedge can pin it out (Q143)
##   HelperZone  the staged acts of the OPTIONAL helpers (Kimar: 12 s dive + the paddle that breaks a current; Perin: 4 s glide)
##               with one FREE TRIAL each (V7 §sales); never needed to go on (H11)


## the level's one beat clock (seconds), so every rhythm platform, the drums and the arena keep the same time
static func clock() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


## the beat number now and the part of it gone (0..1); "slow" < 1 makes it slower (the deed of B: 0.8)
static func beat_of(bpm: float, slow := 1.0, phase := 0.0) -> Vector2:
	var b := clock() * bpm / 60.0 * slow + phase
	return Vector2(floorf(b), b - floorf(b))


## OB42: a root platform that comes OUT on some beats and goes IN on the others. "pattern": "10" (1 = out), "bpm", "phase"
## (in beats), "x0".."x1" at "y". It pulses and a wooden drum knocks half a beat before it changes (the telegraph). A wedge job
## ("wedge": its flag) pins it out for good (Q143, from L4). "slow_by": a deed name: with it the beat is 20 % slower (L4-B).
class Beat extends V6.Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var solid := true
	var flips := 0
	var _last := -1.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_beat")
		body = Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), 0.0), 22.0)
		body.set_meta("surface", "wood")
		col = body.get_child(0)

	func slow() -> float:
		return 0.8 if d.has("slow_by") and Deeds.has(String(d.slow_by)) else 1.0

	func pinned() -> bool:
		return d.has("wedge") and st().has(String(d.wedge))

	func now() -> Vector2:
		return V6Root.beat_of(float(d.get("bpm", 90.0)), slow(), float(d.get("phase", 0.0)))

	func out_at(b: float) -> bool:
		var p := String(d.get("pattern", "10"))
		return p[int(b) % p.length()] == "1"

	## true when it will change at the next beat (for the pulse and the knock)
	func changing() -> bool:
		var n := now()
		return out_at(n.x) != out_at(n.x + 1.0)

	func step(_delta: float) -> void:
		var n := now()
		var want := pinned() or out_at(n.x)
		if want != solid:
			solid = want
			flips += 1
			col.set_deferred("disabled", not solid)
		if n.x != _last:
			_last = n.x
			if bool(d.get("drum", false)) and near_actor(700.0, 500.0) and not pinned():
				Snd.play("wood_work", -10.0, 1.6 if out_at(n.x) else 1.1)      # the wooden drum on every beat (placeholder knock)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var n := now()
		var root := Color("4f7a3a")
		if solid:
			draw_rect(Rect2(0, 0, w, 22), root)
			draw_rect(Rect2(0, 0, w, 6), root.lightened(0.2))
			for i in int(w / 40.0):                             # the root's grain
				draw_line(Vector2(12 + i * 40, 8), Vector2(28 + i * 40, 16), root.darkened(0.3), 3.0)
		else:
			draw_rect(Rect2(0, 0, w, 22), Color(root.r, root.g, root.b, 0.22))
			draw_rect(Rect2(0, 0, w, 22), Color(root.r, root.g, root.b, 0.5), false, 2.0)
		if pinned():                                            # the wedge in its joint
			draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 - 10, 22), Vector2(w * 0.5 + 10, 22), Vector2(w * 0.5, 44)]), Color("8a5a2b"))
		elif changing() and n.y > 0.5:                          # the telegraph: the half beat before a change it pulses (amber, never white)
			var k := (n.y - 0.5) * 2.0
			draw_rect(Rect2(-4, -4, w + 8, 30), Color(1.0, 0.82, 0.48, 0.35 * k), false, 4.0)
		# the stub it grows from (rule 17): it comes out of the wall of roots at its left end
		draw_rect(Rect2(-18, -6, 20, 34), root.darkened(0.25))


## The OPTIONAL helpers' own acts in a part (V7 catalog; H11: never needed to go on). Present when bought, or lent ONCE for the
## free trial (the HUD's aux button at the zone, like a treasure door). "helper":
##   kimar  "x0".."x1", "y" (the water line): his dive gives 12 s more air while swimming in the zone, and his paddle breaks the
##          zone's "current" (px/s pushing west) that otherwise slows the swimmer
##   perin  "x0".."x1": in the air over the zone her glider holds him up for 4 s and carries him forward (to far ledges)
class HelperZone extends V6.Base:
	var lent := false
	var _offer := false
	var _in := false
	var glide_t := 0.0
	var glides := 0
	var dives := 0
	var rig: BlankRig

	func _ready() -> void:
		z_index = 6
		add_to_group("v6_treasure")                             # (the HUD's aux button asks it for the free trial, like a door)
		add_to_group("v6_helper_zone")
		rig = BlankRig.make(String(Inventory.helper_def(hid()).get("rig", hid())))
		rig.scale = Vector2.ONE * 0.8
		rig.visible = false
		add_child(rig)

	func hid() -> String:
		return String(d.helper)

	func trial_id() -> String:
		return hid()

	func present() -> bool:
		return lent or Inventory.owns_helper(hid())

	func inside(a: HeroBody) -> bool:
		return a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1)

	func offers_trial() -> bool:
		return _offer

	func try_free() -> bool:
		if not _offer or not Inventory.use_helper_trial(hid()):
			return false
		_offer = false
		lent = true
		Snd.play("switch_role", -4.0)
		level.say_queued(Strings.t("helper_trial_on") % Strings.t("helper_" + hid()), 3.2, "helper_trial_on")
		return true

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null or st().actor_id() != "hero":
			return
		var near := absf(a.global_position.x - float(d.x0)) < 320.0 and absf(a.global_position.y - float(d.get("y", a.global_position.y))) < 500.0
		_offer = not present() and not Inventory.helper_trial_used(hid()) and near
		var was := _in
		_in = inside(a)
		match hid():
			"kimar":
				if _in and a.swimming:
					if present():
						if not was or a.air_k < 2.5:            # the dive: 12 s more air (8 s -> 20 s), counted once each time in
							if a.air_k < 2.5:
								dives += 1
							a.air_k = (HeroBody.BREATH_MAX + float(d.get("dive", 12.0))) / HeroBody.BREATH_MAX
					else:
						a.drift_x = -float(d.get("current", 0.0))         # the current pushes him back (no paddle)
				elif was and not _in:
					a.air_k = 1.0
			"perin":
				if present() and _in and not a.is_on_floor() and not a.swimming:
					if glide_t < float(d.get("glide", 4.0)) and a.velocity.y > -50.0:
						if glide_t <= 0.0:
							glides += 1
						glide_t += delta
						a.fall_cap = float(d.get("fall", 90.0))
						a.push_x = signf(float(d.get("dir", 1.0))) * float(d.get("speed", 460.0))
				elif a.is_on_floor():
					glide_t = 0.0
		# the helper itself, beside him while he is in its zone (placeholder blank rig)
		rig.visible = present() and (_in or near)
		if rig.visible:
			rig.global_position = rig.global_position.lerp(a.global_position + Vector2(-80.0 * a.facing, -30.0), 1.0 - exp(-delta * 5.0))
			rig.facing = a.facing
			rig.pose = "special" if (_in and (a.swimming or glide_t > 0.0)) else "idle"
			rig.tick(delta, a.velocity.x)

	func labels() -> Array:
		if level == null or not _offer:
			return []
		var a: HeroBody = st().actor()
		return [[a.global_position - global_position + Vector2(0, -260), Strings.t("treasure_trial") % Strings.t("helper_" + hid()), 22, Color("9fe6c8")]]

	func _draw() -> void:
		if hid() == "kimar" and float(d.get("current", 0.0)) > 0.0 and not present():
			var w := float(d.x1) - float(d.x0)               # the current: streaks drifting west through the tunnel
			for i in int(w / 120.0):
				var x := fmod(w - i * 120.0 - _t * float(d.current), w)
				draw_line(Vector2(x, 40 + (i % 3) * 50), Vector2(x + 50, 40 + (i % 3) * 50), Color(0.55, 0.8, 0.85, 0.35), 3.0)
