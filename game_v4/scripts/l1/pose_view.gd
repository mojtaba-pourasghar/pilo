class_name PoseView
extends Node2D
## TASK_24: the whole-body painted poses of level 1 (art/l1/n, tools/pack_l1.py) shown instead of the part rig while the
## hero does something the rig has no clip for: crouching in a bush, spreading the cloak, climbing a vine, sliding,
## swimming, carrying the egg, building the nest, Arsam feeding / teaching Pilo. The body keeps all the movement; this only
## reads it. Each clip is a few frames of a painted sheet; the figure's anchor is a point of the picture put on the origin
## (the feet), so the pose never floats or sinks.
##   clip: [frames, fps (0 = by speed), loop, k (world px per picture px), ax, ay (anchor, fraction of the picture)]

const CLIPS := {
	# the grandfather
	"dome": [["v3_dome_0", "v3_dome_1", "v3_dome_2"], 1.0, true, 0.3, 0.5, 1.0],        # TASK_27: V3 cloak dome (hiding)
	"bush": [["gf_bush_0", "gf_bush_1"], 1.4, true, 0.62, 0.5, 1.0],
	"sneak": [["gf_sneak_0", "gf_sneak_1", "gf_sneak_2", "gf_sneak_3"], 0.0, true, 0.62, 0.5, 1.0],
	"cloak_spread": [["gf_cloak_2", "gf_cloak_3", "gf_cloak_4", "gf_cloak_5"], 9.0, false, 0.6, 0.5, 1.0],
	"cam": [["gf_cam_0", "gf_cam_1", "gf_cam_2", "gf_cam_1"], 2.5, true, 0.62, 0.5, 1.0],
	"cam_egg": [["gf_cloak_egg_0", "gf_cloak_egg_1"], 2.0, true, 0.62, 0.5, 1.0],
	"climb": [["gf_climb_0", "gf_climb_1", "gf_climb_2", "gf_climb_1"], 0.0, true, 0.6, 0.8, 0.92],
	"slide": [["gf_slide_0", "gf_slide_1", "gf_slide_2"], 7.0, true, 0.55, 0.5, 0.86],
	"float": [["gf_float_0", "gf_float_1"], 2.0, true, 0.62, 0.5, 0.62],
	"swim": [["gf_swimsurf_0", "gf_swimsurf_1", "gf_swimsurf_2", "gf_swimsurf_3", "gf_swimsurf_4", "gf_swimsurf_5"], 8.0, true, 0.62, 0.5, 0.62],
	"dive": [["gf_dive_0", "gf_dive_1"], 5.0, true, 0.6, 0.5, 0.5],
	"under": [["gf_under_0", "gf_under_1", "gf_under_2", "gf_under_3"], 6.0, true, 0.62, 0.5, 0.5],
	"surface": [["gf_surface_0", "gf_surface_1"], 2.0, true, 0.62, 0.5, 0.62],
	"leave_water": [["gf_out_0", "gf_out_1", "gf_out_2"], 5.0, false, 0.6, 0.5, 1.0],
	"egg_idle": [["gf_egg_idle_0", "gf_egg_idle_1"], 1.6, true, 0.66, 0.5, 1.0],
	"egg_run": [["gf_egg_run_0", "gf_egg_run_1", "gf_egg_run_2", "gf_egg_run_3", "gf_egg_run_4"], 0.0, true, 0.68, 0.5, 1.0],
	"egg_up": [["gf_egg_jump_0", "gf_egg_jump_1"], 6.0, false, 0.68, 0.5, 1.0],
	"egg_air": [["gf_egg_jump_2"], 1.0, true, 0.68, 0.5, 1.0],
	"egg_fall": [["gf_egg_jump_3"], 1.0, true, 0.68, 0.5, 1.0],
	"egg_swim": [["gf_egg_swim_0", "gf_egg_swim_1", "gf_egg_swim_2"], 5.0, true, 0.62, 0.5, 0.75],
	"egg_slide": [["gf_egg_slide"], 1.0, true, 0.6, 0.5, 0.9],
	"take": [["gf_take_0", "gf_take_1"], 2.2, false, 0.6, 0.35, 1.0],
	"nest_place": [["gf_nest_0", "gf_nest_1", "gf_nest_2"], 2.0, false, 0.6, 0.5, 1.0],
	"build": [["gf_build_0", "gf_build_1", "gf_build_2"], 3.0, true, 0.6, 0.5, 1.0],
	"joy": [["gf_joy_0", "gf_joy_1"], 2.5, true, 0.6, 0.5, 1.0],
	"look": [["gf_look"], 1.0, true, 0.62, 0.5, 1.0],
	"blown": [["gf_blown"], 1.0, true, 0.55, 0.45, 1.0],
	"seen": [["gf_seen_0", "gf_seen_1"], 6.0, true, 0.6, 0.5, 1.0],
	"tumble": [["gf_tumble"], 1.0, true, 0.6, 0.5, 1.0],
	# Arsam (care and teaching)
	"ar_creep": [["ar_creep_0", "ar_creep_1", "ar_creep_2", "ar_creep_3"], 3.0, true, 0.92, 0.5, 1.0],
	"ar_offer": [["ar_offer_0", "ar_offer_1", "ar_offer_2"], 2.0, true, 0.92, 0.5, 1.0],
	"ar_show": [["ar_show_0", "ar_show_1", "ar_show_2"], 2.0, true, 0.92, 0.5, 1.0],
	"ar_moss": [["ar_moss_0", "ar_moss_1", "ar_moss_2"], 2.2, true, 0.92, 0.5, 1.0],
	"ar_point": [["ar_point"], 1.0, true, 0.92, 0.5, 1.0],
	"ar_tap": [["ar_tap_0", "ar_tap_1"], 2.0, true, 0.92, 0.5, 1.0],
	"ar_think": [["ar_think_0", "ar_think_1"], 1.2, true, 0.92, 0.5, 1.0],
	"ar_idea": [["ar_idea"], 1.0, true, 0.92, 0.5, 1.0],
	"ar_laugh": [["ar_laugh_0", "ar_laugh_1"], 3.0, true, 0.92, 0.5, 1.0],
	"ar_cheer": [["ar_cheer_0", "ar_cheer_1"], 2.5, true, 0.92, 0.5, 1.0],
}

var body: HeroBody
var who := "grandfather"
var clip := ""
var _sp: Sprite2D
var _t := 0.0
var _spread_t := 0.0
var _last_clip := ""
var _egg_glow: Sprite2D
var _hurt_mod := Color.WHITE


func _ready() -> void:
	_sp = Sprite2D.new()
	_sp.centered = false
	_sp.visible = false
	add_child(_sp)
	_egg_glow = Sprite2D.new()
	_egg_glow.texture = BowShot._soft_dot()
	_egg_glow.material = BowShot._add()
	_egg_glow.modulate = Color(1.0, 0.82, 0.35, 0.0)
	_egg_glow.scale = Vector2(1.5, 1.5)
	_egg_glow.z_index = -1
	add_child(_egg_glow)


## The clip the hero's situation asks for ("" = the part rig).
func wanted() -> String:
	var b := body
	if b.pose != "":
		return b.pose
	if who != "grandfather":
		return ""
	# TASK_27: climbing, sneaking, sliding and hiding are V3 (part rig / cloak dome); the old whole-body clips stay only for the egg and the water
	if b.cloak or (b.unseen and not b.swimming):
		return "dome"
	if b.swimming:
		if b.egg:
			return "egg_swim"
		var depth: float = b.global_position.y - 70.0 - b.surface_y
		if b.velocity.y > 220.0:
			return "dive"
		if depth > 120.0:
			return "under"
		return "swim" if absf(b.velocity.x) > 40.0 else "float"
	var st := b.state
	if st == "hang":
		return ""
	if b.egg:
		match st:
			"idle":
				return "egg_idle"
			"run", "skid":
				return "egg_run"
			"slide":
				return "egg_slide"
			"jump", "wall", "wallrun":
				return "egg_up" if b.velocity.y < -150.0 else "egg_air"
			"fall", "glide":
				return "egg_fall"
		return "egg_idle"
	return ""


func _process(delta: float) -> void:
	if body == null:
		return
	var want := wanted()
	if want != clip:
		clip = want
		_t = 0.0
	_t += delta
	var on := clip != "" and CLIPS.has(clip)
	_sp.visible = on
	_egg_glow.modulate.a = lerpf(_egg_glow.modulate.a, 0.5 + 0.12 * sin(Time.get_ticks_msec() * 0.004) if (body.egg and who == "grandfather") else 0.0, 0.15)
	_egg_glow.position = Vector2(body.facing * 12.0, -90.0) if not on else Vector2(body.facing * 18.0, -100.0)
	if not on:
		return
	var c: Array = CLIPS[clip]
	var frames: Array = c[0]
	var fps: float = float(c[1])
	var f := 0
	if fps <= 0.0:
		var sp := absf(body.velocity.y) if clip == "climb" else absf(body.velocity.x)
		fps = clampf(sp / 36.0, 3.0, 14.0) if clip != "climb" else clampf(sp / 30.0, 0.0, 9.0)
		_spread_t += delta * fps
		f = int(_spread_t) % frames.size()
	elif bool(c[2]):
		f = int(_t * fps) % frames.size()
	else:
		f = mini(int(_t * fps), frames.size() - 1)
	if clip == "dome":
		f = 0
		if body.get_parent() != null and body.get_parent().get("world") != null:
			var denv := String((body.get_parent() as Node).call("zone_env", body.global_position.x))
			f = 1 if (denv == "l1_grey" or denv == "l1_cage" or denv == "l1_trunk") else (2 if (denv == "l1_night" or denv == "l1_dusk") else 0)
	var tex := L1.tex(String(frames[f]))
	if tex == null:
		_sp.visible = false
		return
	_sp.texture = tex
	var k: float = float(c[3])
	var face := body.facing if body.facing != 0.0 else 1.0
	_sp.scale = Vector2(k * face, k)
	_sp.offset = Vector2(-float(c[4]) * tex.get_width(), -float(c[5]) * tex.get_height())
	_sp.position = Vector2.ZERO
	_sp.rotation = 0.0
	match clip:
		"slide", "egg_slide":
			if body.is_on_floor():
				var n := body.get_floor_normal()
				_sp.rotation = n.angle() + PI * 0.5
		"swim", "float", "surface", "egg_swim":
			_sp.position = Vector2(0.0, clampf(body.surface_y - body.global_position.y, -140.0, 10.0))
		"dive", "under":
			_sp.position = Vector2(0.0, -70.0)
	# a figure in the dark / in the cloak is tinted by the world a little (the camouflage takes the grey of the grey forest)
	_sp.modulate = _hurt_mod
	if (clip == "cam" or clip == "cam_egg") and body.get_parent() != null and body.get_parent().get("world") != null:
		var env := String((body.get_parent() as Node).call("zone_env", body.global_position.x))
		if env == "l1_grey" or env == "l1_cage":
			_sp.modulate = Color(0.72, 0.78, 0.74)
