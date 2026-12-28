class_name HeroView
extends Node2D
## Arsam's painted puppet (scripts/rig/arsam_rig.gd) on a HeroBody. The body keeps ALL the movement (physics, jumps,
## gliding, vines); this only reads it every frame and turns it into the rig's inputs:
##   idle / run / skid -> idle, walk, run      jump / fall -> jump, fall      glide -> glide (the scarf wing)
##   hang -> vine      slide -> slide          wall / wallrun -> the air poses
## Rig space: facing right, feet at the origin, the same as the body (origin between the feet).

var body: HeroBody
const HERO_SCALE := 0.2             ## the puppet is ~162 px tall in the world (the capsule is 150 tall, the head and hair rise above it)
const L1_SIZE := 1.28              ## Q49-1, TASK_30: with the camera zoom 1.22 either hero is ~29% of the screen height
const L1_ARSAM := 1.095             ## the child's rig is shorter than the grandfather's: brought to the same height
const CLIMB_STRIDE := 170.0        ## height gained in one full left-right cycle on a vine
const VINE_HANDS := 120.0           ## the vine's grip_point puts the hands this high above the feet

const GF_SCALE := 1.07             ## the grandfather is a little taller on the screen (~174 px): his face and goggles must be readable
const GF_TALL := 1.13              ## step 129: from level 2 on he is a head taller than the child (told apart at a glance)
var who := "arsam"                  ## "arsam" (the bow) or "grandfather" (the hammer): which puppet this body wears
var rig: PartRig
var bow: BowShot
var _vine_off := 0.0
var _side_off := 0.0
var _climb_phase := 0.0
var _light: Sprite2D
var _rim_mats: Array = []
var _level: Node
var pose_view: PoseView                 ## TASK_24: the whole-body poses of level 1 (scripts/l1/pose_view.gd)
var _swim_w := 0.0                      ## 0 on land .. 1 swimming (the turn into the water takes a quarter of a second)
var _swim_angle := 0.0
var _reed_sp: Sprite2D
var _swim_kind := ""
var _reed_belt := 1.0                   ## 0 the reed in his lips .. 1 in his belt (TASK_40 row 1)
var _egg_sp: Sprite2D                   ## the golden egg held to the chest while swimming
var _bubble_in := 1.0
var _drip := 0.0
var _air: AirGauge
var _dust: Array = []
var _last_step := 0


func _ready() -> void:
	rig = GrandfatherRig.new() if who == "grandfather" else ArsamRig.new()
	_level = body.get_parent()
	var big := L1_SIZE if _level != null and _level.get("data") != null and bool(_level.data.get("l1", false)) else 1.0
	if who == "grandfather" and big == 1.0:      # step 129 (Q174 row 5): from level 2 on he wears the red cape and scarf (level 1 is closed)
		rig.build("grandfather_v6")
	rig.call("set_base_scale", HERO_SCALE * ((GF_SCALE if big > 1.0 else GF_TALL) if who == "grandfather" else (L1_ARSAM if big > 1.0 else 1.0)) * big)
	rig.gait = big == 1.0      # step 131: from level 2 on his feet do not slide (level 1 is closed: rule 28)
	add_child(rig)
	# the hero's own light (Add): a soft warm pool around him, stronger in the dark
	_light = Sprite2D.new()
	_light.texture = BowShot._soft_dot()
	_light.material = BowShot._add()
	_light.modulate = Color(1.0, 0.68, 0.34, 0.0)      # (rule 18: an amber light, never a white halo)
	_light.scale = Vector2(3.0, 2.3)
	_light.position = Vector2(0.0, -70.0)
	_light.z_index = -1
	add_child(_light)
	pose_view = PoseView.new()
	pose_view.body = body
	pose_view.who = who
	pose_view.scale = Vector2.ONE * big
	add_child(pose_view)
	call_deferred("_late_rim")
	body.landed.connect(func(speed: float): rig.call("landed", speed))
	body.bumped.connect(func(): rig.call("ouch"))
	if who == "arsam":
		bow = BowShot.new()
		bow.rig = rig
		bow.body = body
		bow.level = body.get_parent()
		rig.add_child(bow)           # under the rig: it is mirrored with the body when he faces left
		body.shot_requested.connect(func(at: Vector2, target: Node2D):
			if not bow.fire(at, target):
				body.ammo += 1.0)                # (the shot did not leave: the arrow is back in the quiver)
	else:
		body.ranged = false          # the grandfather has no bow: a tap on a creature is a close strike


func _late_rim() -> void:
	var zoom := 0.85
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam != null:
		zoom = cam.zoom.x
	if not Quality.low:
		_rim_mats = HeroLight.install_rim(rig, zoom, 1.0, 1.06) if who == "grandfather" else HeroLight.install_rim(rig, zoom)


func _process(_delta: float) -> void:
	if body == null or rig == null:
		return
	var posed := pose_view != null and pose_view.wanted() != "" and PoseView.CLIPS.has(pose_view.wanted())
	if posed:
		rig.visible = false
		return
	rig.visible = true
	var st := body.state
	rig.vel = body.velocity
	rig.facing = body.facing
	var on_vine: bool = st == "hang" or st == "climb" or body.climbing
	rig.on_vine = on_vine
	rig.sliding = st == "slide"
	rig.gliding = st == "glide"
	rig.on_floor = body.is_on_floor() and st != "wallrun"
	if who == "grandfather":
		# the work with the hammer: a work spot sets the "working" mark (it needs a held finger); a strike swings it once
		var g: GrandfatherRig = rig as GrandfatherRig
		var working := bool(body.get_meta("working", false))
		var striking := st == "strike"
		g.work = 1.0 if (working or striking) else 0.0
		g.carry = body.egg
		g.work_swing = sin(Time.get_ticks_msec() * 0.011) * 0.4 if working else (-0.9 + 1.4 * smoothstep(0.32, 0.0, body.strike_t) if striking else 0.0)
	rig.act = ActPose.from_pose(body.pose) if rig.get("act") != null else ""      # TASK_35 row 6: the hero's own puppet does the action
	if body.slash_t > 0.0 and rig.get("act") != null:
		rig.act = "slash"                                                      # TASK_40 row 3: the swing of the light blade
	if rig.get("act") != null and rig.act == "" and body.unseen and not body.cloak and body.is_on_floor():
		rig.act = "crouch"                                                      # TASK_36 row 4: hiding behind a bush = crouching (he can still walk on: no forced pose)
	var dark := 0.0
	if _level != null and _level.get("world") != null:
		dark = (_level.world as WorldLayers).darkness_at(body.global_position.x)
	_light.modulate.a = lerpf(_light.modulate.a, 0.08 + 0.2 * dark, 0.1)
	for m in _rim_mats:
		(m as ShaderMaterial).set_shader_parameter("strength", (0.3 if who == "grandfather" else 0.0) + dark * 0.6)
	# on a vine the hands must be ON the vine: the grip point is a fixed height above the body origin, so the puppet
	# slides along the body until its hand sits there (smoothly, no jump)
	var want := 0.0
	if on_vine:
		var up := rig.global_position.y - _hand_global_y()          # hand height above the rig origin (the offset moves both)
		want = up - VINE_HANDS * (L1_SIZE if _level != null and _level.get("data") != null and bool(_level.data.get("l1", false)) else 1.0)
	_vine_off = lerpf(_vine_off, want, 1.0 - exp(-10.0 * _delta))
	# TASK_30: climbing is hand over hand, in step with the height gained; the body hangs behind the stem so both hands are ON it
	if body.climbing:
		_climb_phase = fposmod(_climb_phase - body.velocity.y * _delta / CLIMB_STRIDE, 1.0)
	rig.climb_phase = _climb_phase
	rig.climbing = body.climbing
	rig.mantle = body.mantle_t / HeroBody.MANTLE_TIME
	var side := 0.0
	if body.climbing and rig.bones.has("hand_n"):
		var hands := ((rig.bones["hand_n"] as Node2D).global_position.x + (rig.bones["hand_f"] as Node2D).global_position.x) * 0.5
		side = clampf(body.global_position.x - (hands - rig.position.x), -90.0, 90.0)
	_side_off = lerpf(_side_off, side, 1.0 - exp(-12.0 * _delta))
	rig.position = Vector2(_side_off, _vine_off)
	_swim_view(_delta)
	_foot_dust()
	if bow != null and bow.active():
		rig.facing = body.facing


## TASK_30 row 5: a small puff where a running foot comes down (twice in a cycle).
func _foot_dust() -> void:
	var step := int(floor((float(rig.get("phase")) - 0.09) * 2.0))
	if step == _last_step:
		return
	_last_step = step
	if not body.is_on_floor() or body.swimming or body.state == "slide" or absf(body.velocity.x) < 200.0 or _level == null:
		return
	if _dust.is_empty():
		for i in 2:
			var p := CPUParticles2D.new()
			p.texture = BowShot._soft_dot()
			p.emitting = false
			p.one_shot = true
			p.amount = 7
			p.lifetime = 0.42
			p.explosiveness = 0.9
			p.local_coords = false
			p.direction = Vector2(0, -1)
			p.spread = 65.0
			p.initial_velocity_min = 25.0
			p.initial_velocity_max = 90.0
			p.gravity = Vector2(0, 90)
			p.scale_amount_min = 9.0 / float(p.texture.get_width())
			p.scale_amount_max = 20.0 / float(p.texture.get_width())
			var fade := Gradient.new()
			fade.set_color(0, Color(0.93, 0.86, 0.68, 0.75))
			fade.set_color(1, Color(0.93, 0.86, 0.68, 0.0))
			p.color_ramp = fade
			p.z_index = 1
			add_child(p)
			_dust.append(p)
	var puff: CPUParticles2D = _dust[posmod(step, 2)]
	puff.global_position = body.global_position + Vector2(body.facing * 14.0, -4.0)
	puff.restart()
	puff.emitting = true


## The world y of the near hand (where the vine is held).
func _hand_global_y() -> float:
	if rig.bones.has("hand_n"):
		return (rig.bones["hand_n"] as Node2D).global_position.y
	var sz: Vector2 = Vector2((rig.sprites["arm_n"] as Sprite2D).texture.get_size())
	return rig.to_global(rig.rig_point("arm_n", Vector2(sz.x * 0.62, sz.y * 0.96))).y


## TASK_27 row 8: the puppet lies down in the water (turned about its hips), its head above the surface when it swims there; bubbles from
## the mouth below, splashes at the surface, drops running off after getting out, and a small gauge of the breath left.
func _swim_view(delta: float) -> void:
	var swimming := body.swimming
	var kind := ""
	if swimming:
		var depth: float = body.global_position.y - 70.0 - body.surface_y
		if body.velocity.y > 300.0:
			kind = "dive"
		elif depth > 55.0:
			kind = "under"
		else:
			kind = "surface" if absf(body.velocity.x) > 50.0 else "tread"
	if kind != "" and _swim_kind == "":
		WaterFx.splash(_level, Vector2(body.global_position.x, body.surface_y), clampf(absf(body.velocity.y) / 700.0, 0.4, 1.0))
		_swim_angle = 0.0
	elif kind == "" and _swim_kind != "":
		WaterFx.splash(_level, body.global_position + Vector2(0, -20), 0.5)
		_drip = 2.0
	_swim_kind = kind
	rig.set("swim", kind)
	rig.set("swim_egg", body.egg)
	var under_now: bool = kind == "under" or kind == "dive"           # TASK_40 row 1: the face under water: the reed in his lips, his cheeks full, or gasping
	var bm := ""
	if under_now:
		if body.reed and body.reed_ok:
			bm = "reed"
		elif body.in_pocket != null:
			bm = ""
		elif body.breath <= 0.0:
			bm = "gasp"
		else:
			bm = "puff"
	rig.set("breath_mode", bm)
	_swim_w = move_toward(_swim_w, 1.0 if kind != "" else 0.0, delta * 4.0)
	if _drip > 0.0:
		_drip -= delta
		if randf() < delta * 14.0:
			WaterFx.drop(_level, body.global_position + Vector2(randf_range(-24, 24), randf_range(-120, -50)))
	_gauge(delta)
	if _egg_sp != null:
		_egg_sp.visible = kind != "" and body.egg
	if _swim_w <= 0.0:
		rig.rotation = 0.0
		_reed_view(body.facing if body.facing != 0.0 else 1.0, "")
		_blade_view()                                                          # (on dry land the swing is drawn too)
		return
	if kind != "":
		_swim_angle = lerpf(_swim_angle, SwimPose.body_angle(kind, body.velocity), 1.0 - exp(-7.0 * delta))
	var face := body.facing if body.facing != 0.0 else 1.0
	rig.rotation = face * _swim_angle * _swim_w
	var hips: Vector2 = rig.base_pos["hips"] * rig.scale
	var target := Vector2(0.0, -70.0)
	if kind == "surface" or kind == "tread":
		var line: float = body.surface_y - body.global_position.y
		target.y = line + (26.0 if kind == "surface" else 48.0) + sin(Time.get_ticks_msec() * 0.004) * 4.0
	var lying: Vector2 = target - hips.rotated(rig.rotation)
	rig.position = rig.position.lerp(lying, _swim_w)
	if kind == "":
		_reed_view(face, "")
		_blade_view()                                                          # (on land the swing is drawn too)
		return
	if body.egg:
		if _egg_sp == null:
			_egg_sp = L1.sprite(self, "egg_gold", 46.0)
			_egg_sp.z_index = 2
		_egg_sp.visible = true
		var chest: Vector2 = target + Vector2(0.0, -34.0).rotated(rig.rotation) + Vector2(face * 20.0, 14.0).rotated(rig.rotation * 0.2)
		_egg_sp.position = chest + Vector2(0, 22)
	_pearl_view()
	_blade_view()
	_bubble_in -= delta
	if _bubble_in <= 0.0 and (kind == "under" or kind == "dive"):
		_bubble_in = randf_range(1.4, 2.4) * (1.8 if body.reed else 1.0)
		var head2: Node2D = rig.bones["head"]
		WaterFx.breath(_level, head2.global_position + Vector2(face * 16.0, -6.0), body.surface_y)
	_reed_view(face, kind)


## TASK_40 row 2: the pearl of light glows in his front hand (on land and in the water)
var _pearl_sp: Sprite2D
var _pearl_gl: Sprite2D
## TASK_40 row 3: the light blade in his near hand while it swings (handle in the fist, the edge along the forearm), and an arc of light
## behind its tip that fades (gold with a teal edge: never white, rule 18).
var _blade_sp: Sprite2D
var _blade_arc: Line2D
var _blade_tips: Array = []
func _blade_view() -> void:
	if body.slash_t <= 0.0 or not rig.bones.has("hand_n"):
		if _blade_sp != null:
			_blade_sp.visible = false
			_blade_tips.clear()
			_blade_arc.clear_points()
		return
	if _blade_sp == null:
		_blade_sp = Sprite2D.new()
		_blade_sp.texture = load("res://art/l1/uw/blade.png")
		_blade_sp.centered = false
		_blade_sp.scale = Vector2.ONE * (110.0 / float(_blade_sp.texture.get_width()))
		_blade_sp.offset = Vector2(-60.0, -_blade_sp.texture.get_height() * 0.5)        # (the grip, past the pommel, sits in the fist)
		_blade_sp.top_level = true
		_blade_sp.z_index = 31
		add_child(_blade_sp)
		_blade_arc = Line2D.new()
		_blade_arc.top_level = true
		_blade_arc.z_index = 30
		_blade_arc.material = BowShot._add()
		_blade_arc.width = 26.0
		var wc := Curve.new()
		wc.add_point(Vector2(0, 0.1))
		wc.add_point(Vector2(1, 1))
		_blade_arc.width_curve = wc
		var gr := Gradient.new()
		gr.set_color(0, Color(L1Bl.BLADE_EDGE.r, L1Bl.BLADE_EDGE.g, L1Bl.BLADE_EDGE.b, 0.0))
		gr.set_color(1, Color(L1Bl.BLADE_GLOW.r, L1Bl.BLADE_GLOW.g, L1Bl.BLADE_GLOW.b, 0.6))
		_blade_arc.gradient = gr
		add_child(_blade_arc)
	var hand: Node2D = rig.bones["hand_n"]
	# the blade is a CHILD of the hand bone (it can never lag a frame behind the fist); its edge runs along the forearm (the arm art hangs down: +y)
	if _blade_sp.get_parent() != hand:
		_blade_sp.reparent(hand, false)
		_blade_sp.top_level = false
		_blade_sp.position = Vector2.ZERO
		_blade_sp.rotation = PI * 0.5
		_blade_sp.scale = Vector2.ONE * (110.0 / float(_blade_sp.texture.get_width())) / maxf(absf(hand.global_scale.x), 0.01)
		_blade_sp.z_index = 3
	_blade_sp.visible = true
	var tip: Vector2 = _blade_sp.global_transform * Vector2(_blade_sp.texture.get_width() * 0.72 + _blade_sp.offset.x, 0.0)
	_blade_tips.append(tip)
	if _blade_tips.size() > 14:
		_blade_tips.pop_front()
	_blade_arc.clear_points()
	for q in _blade_tips:
		_blade_arc.add_point(q)
	_blade_arc.modulate.a = clampf(body.slash_t / 0.2, 0.0, 1.0)


func _pearl_view() -> void:
	if not body.pearl:
		if _pearl_sp != null:
			_pearl_sp.visible = false
			_pearl_gl.visible = false
		return
	if _pearl_sp == null:
		_pearl_gl = Sprite2D.new()
		_pearl_gl.texture = BowShot._soft_dot()
		_pearl_gl.material = BowShot._add()
		_pearl_gl.modulate = Color(1.0, 0.85, 0.5, 0.75)
		_pearl_gl.scale = Vector2(1.9, 1.9)
		_pearl_gl.top_level = true
		_pearl_gl.z_index = 29
		add_child(_pearl_gl)
		_pearl_sp = Sprite2D.new()
		_pearl_sp.texture = load("res://art/l1/uw/pearl.png")
		_pearl_sp.scale = Vector2.ONE * (30.0 / float(_pearl_sp.texture.get_height()))
		_pearl_sp.top_level = true
		_pearl_sp.z_index = 31
		add_child(_pearl_sp)
	_pearl_sp.visible = true
	_pearl_gl.visible = true
	var hand: Node2D = rig.bones["hand_f"] if rig.bones.has("hand_f") else rig.bones["head"]
	var at: Vector2 = hand.global_position + Vector2(0, -6)
	_pearl_sp.global_position = at
	_pearl_gl.global_position = at
	_pearl_gl.modulate.a = 0.6 + 0.15 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)


## TASK_38 row 5 + TASK_39 row 3: the breathing reed. On land it is tucked in his belt behind the back (never in the air). In the water it sits in his
## lips (its lower end at the mouth) and runs straight up: its tip stands out of the water when the head is no deeper than the reed is long
## (HeroBody.REED_LEN); deeper than that it hangs short of the surface and the air runs out.
func _reed_view(face: float, kind: String) -> void:
	if not body.reed:
		if _reed_sp != null:
			_reed_sp.visible = false
		return
	if _reed_sp == null:
		_reed_sp = Sprite2D.new()
		_reed_sp.texture = load("res://art/l1/n/reed_mouth.png")
		_reed_sp.centered = false
		_reed_sp.offset = Vector2(0.0, -float(_reed_sp.texture.get_height()) * 0.5)      # (the left end of the picture is the mouth end)
		_reed_sp.z_index = 30
		_reed_sp.top_level = true
		add_child(_reed_sp)
	_reed_sp.visible = true
	var tw := float(_reed_sp.texture.get_width())
	# TASK_40 row 1: on land, and in the deep water where it no longer reaches the air, it is in the belt behind his back; his hand takes it out of
	# the lips (and puts it back) in a quarter of a second, so it never jumps
	var to_belt := kind == "" or body.reed_out
	_reed_belt = move_toward(_reed_belt, 1.0 if to_belt else 0.0, get_process_delta_time() * 4.0)
	var hips: Node2D = rig.bones["hips"]
	var b_pos: Vector2 = hips.global_position + Vector2(-face * 8.0, -10.0)
	var b_rot := -2.2 if face > 0.0 else -0.94
	var b_scale := Vector2(95.0 / tw, 0.22)
	var head: Node2D = rig.bones["head"]
	if kind != "":                                       # in the water the belt lies along his spine (hips toward the shoulders), never sticking up
		var spine: Vector2 = head.global_position - hips.global_position
		b_rot = spine.angle()
		b_pos = hips.global_position + spine.normalized() * 6.0 + spine.orthogonal().normalized() * (-6.0 * face)
		b_scale = Vector2(minf(90.0, spine.length() * 0.8) / tw, 0.2)
	var mouth: Vector2 = head.global_position + Vector2(face * 18.0, 12.0)
	var to_air: float = mouth.y - body.surface_y         # how far the mouth is below the surface
	var length := clampf(to_air + 18.0, 46.0, HeroBody.REED_LEN)
	var m_rot := -PI * 0.5 + 0.09 * face
	var m_scale := Vector2(length / tw, 0.26)
	var e := _reed_belt * _reed_belt * (3.0 - 2.0 * _reed_belt)
	if e > 0.0 and e < 1.0:                              # (on its way: an arc past his hand at the chest)
		var hand: Vector2 = (rig.bones["hand_f"] as Node2D).global_position if rig.bones.has("hand_f") else (mouth + b_pos) * 0.5
		var mid := hand + Vector2(0, -10)
		var a := mouth.lerp(mid, e)
		var b := mid.lerp(b_pos, e)
		_reed_sp.global_position = a.lerp(b, e)
	else:
		_reed_sp.global_position = mouth.lerp(b_pos, e)
	_reed_sp.rotation = lerp_angle(m_rot, b_rot, e)
	_reed_sp.scale = m_scale.lerp(b_scale, e)


func _gauge(delta: float) -> void:
	return                                  # (TASK_38: the breath is the brass gauge of the HUD now)
	if _air == null:
		if body.breath >= HeroBody.BREATH_MAX - 0.01:
			return
		_air = AirGauge.new()
		_air.z_index = 20
		add_child(_air)
	_air.share = body.breath / HeroBody.BREATH_MAX
	_air.position = Vector2(0.0, -178.0)
	_air.modulate.a = move_toward(_air.modulate.a, 1.0 if _air.share < 0.999 else 0.0, delta * 3.0)
	_air.queue_redraw()


## Eight little air bubbles over the head: one pops for every eighth of the breath that is gone.
class AirGauge extends Node2D:
	var share := 1.0

	func _draw() -> void:
		var n := int(ceil(share * 8.0))
		var low := share < 0.3
		for i in 8:
			var p := Vector2((i - 3.5) * 13.0, sin(i * 1.7) * 2.0)
			var on := i < n
			var col := Color(1.0, 0.55, 0.4) if low else Color(0.75, 0.95, 1.0)
			draw_circle(p, 5.2, Color(col.r, col.g, col.b, 0.85 if on else 0.18))
			if on:
				draw_circle(p + Vector2(-1.6, -1.8), 1.7, Color(1, 1, 1, 0.9))
