class_name HeroView
extends Node2D
## Arsam's painted puppet (scripts/rig/arsam_rig.gd) on a HeroBody. The body keeps ALL the movement (physics, jumps,
## gliding, vines); this only reads it every frame and turns it into the rig's inputs:
##   idle / run / skid -> idle, walk, run      jump / fall -> jump, fall      glide -> glide (the scarf wing)
##   hang -> vine      slide -> slide          wall / wallrun -> the air poses
## Rig space: facing right, feet at the origin, the same as the body (origin between the feet).

var body: HeroBody
const HERO_SCALE := 0.2             ## the puppet is ~162 px tall in the world (the capsule is 150 tall, the head and hair rise above it)
const L1_SIZE := 1.12              ## Q49-1: level 1 shows the hero bigger (with the camera zoom ~30% of the screen)
const VINE_HANDS := 120.0           ## the vine's grip_point puts the hands this high above the feet

const GF_SCALE := 1.07             ## the grandfather is a little taller on the screen (~174 px): his face and goggles must be readable
var who := "arsam"                  ## "arsam" (the bow) or "grandfather" (the hammer): which puppet this body wears
var rig: PartRig
var bow: BowShot
var _vine_off := 0.0
var _light: Sprite2D
var _rim_mats: Array = []
var _level: Node
var _hurt_sp: Sprite2D                ## TASK_26: Arsam's "ouch" frames (art_in/ch01/characters/hero_hurt_v1.png); the grandfather has none yet (blink only)
const HURT_H := 165.0
const HURT_STEPS := [0.0, 0.14, 0.32, 0.48]        ## seconds since the hit at which frame 0..3 start
const HURT_END := 0.7
var _hurt_tex: Array = []
var pose_view: PoseView                 ## TASK_24: the whole-body poses of level 1 (scripts/l1/pose_view.gd)


func _ready() -> void:
	rig = GrandfatherRig.new() if who == "grandfather" else ArsamRig.new()
	_level = body.get_parent()
	var big := L1_SIZE if _level != null and _level.get("data") != null and bool(_level.data.get("l1", false)) else 1.0
	rig.call("set_base_scale", HERO_SCALE * (GF_SCALE if who == "grandfather" else 1.0) * big)
	add_child(rig)
	# the hero's own light (Add): a soft warm pool around him, stronger in the dark
	_light = Sprite2D.new()
	_light.texture = BowShot._soft_dot()
	_light.material = BowShot._add()
	_light.modulate = Color(1.0, 0.86, 0.6, 0.0)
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
	if who == "arsam":
		bow = BowShot.new()
		bow.rig = rig
		bow.body = body
		bow.level = body.get_parent()
		rig.add_child(bow)           # under the rig: it is mirrored with the body when he faces left
		body.shot_requested.connect(func(at: Vector2, target: Node2D):
			if not bow.fire(at, target):
				body.ammo = minf(HeroBody.AMMO_MAX, body.ammo + 1.0))
	else:
		body.ranged = false          # the grandfather has no bow: a tap on a creature is a close strike


func _late_rim() -> void:
	var zoom := 0.85
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam != null:
		zoom = cam.zoom.x
	if not Quality.low:
		_rim_mats = HeroLight.install_rim(rig, zoom, 1.12, 1.28) if who == "grandfather" else HeroLight.install_rim(rig, zoom)


func _update_hurt() -> void:
	if who != "arsam":
		return
	if _hurt_tex.is_empty():
		for k in 4:
			_hurt_tex.append(Props.ap("hurt_%d" % k))
	var el: float = 1.5 - body.invuln                        # seconds since the hit (the safety lasts 1.5 s)
	var on: bool = body.invuln > 0.0 and el < HURT_END and _hurt_tex[0] != null
	if _hurt_sp == null:
		_hurt_sp = Sprite2D.new()
		_hurt_sp.centered = false
		_hurt_sp.visible = false
		add_child(_hurt_sp)
	_hurt_sp.visible = on
	rig.visible = not on
	if not on:
		return
	var k := 0
	for i in HURT_STEPS.size():
		if el >= float(HURT_STEPS[i]):
			k = i
	var t: Texture2D = _hurt_tex[k]
	var sc := HURT_H / float(t.get_height())
	var f := float(body.facing) if body.facing != 0 else 1.0
	_hurt_sp.texture = t
	_hurt_sp.scale = Vector2(sc * f, sc)
	_hurt_sp.position = Vector2(-t.get_width() * sc * 0.5 * f, -t.get_height() * sc + 6.0)


func _process(_delta: float) -> void:
	if body == null or rig == null:
		return
	_update_hurt()
	var posed := pose_view != null and pose_view.wanted() != "" and PoseView.CLIPS.has(pose_view.wanted())
	if posed:
		rig.visible = false
		if _hurt_sp != null:
			_hurt_sp.visible = false
		return
	elif not (_hurt_sp != null and _hurt_sp.visible):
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
		g.work_swing = sin(Time.get_ticks_msec() * 0.011) * 0.4 if working else (-0.9 + 1.4 * smoothstep(0.32, 0.0, body.strike_t) if striking else 0.0)
	var dark := 0.0
	if _level != null and _level.get("world") != null:
		dark = (_level.world as WorldLayers).darkness_at(body.global_position.x)
	_light.modulate.a = lerpf(_light.modulate.a, 0.10 + 0.34 * dark, 0.1)
	for m in _rim_mats:
		(m as ShaderMaterial).set_shader_parameter("strength", (0.3 if who == "grandfather" else 0.0) + dark * 0.9)
	# on a vine the hands must be ON the vine: the grip point is a fixed height above the body origin, so the puppet
	# slides along the body until its hand sits there (smoothly, no jump)
	var want := 0.0
	if on_vine:
		var up := rig.global_position.y - _hand_global_y()          # hand height above the rig origin (the offset moves both)
		want = up - VINE_HANDS * (L1_SIZE if _level != null and _level.get("data") != null and bool(_level.data.get("l1", false)) else 1.0)
	_vine_off = lerpf(_vine_off, want, 1.0 - exp(-10.0 * _delta))
	rig.position.y = _vine_off
	if bow != null and bow.active():
		rig.facing = body.facing


## The world y of the near hand (where the vine is held).
func _hand_global_y() -> float:
	if rig.bones.has("hand_n"):
		return (rig.bones["hand_n"] as Node2D).global_position.y
	var sz: Vector2 = Vector2((rig.sprites["arm_n"] as Sprite2D).texture.get_size())
	return rig.to_global(rig.rig_point("arm_n", Vector2(sz.x * 0.62, sz.y * 0.96))).y
