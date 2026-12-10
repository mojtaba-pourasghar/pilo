class_name CreatureRig
extends PartRig
## TASK_27 rows 9 and 15: the living V3 creatures (data/rig_<who>.json from tools/build_rig_creatures.py). Every part moves: breath,
## steps, blinking, smoke plumes / tail and fins with a delayed second motion. The owner sets `mood` and `speed` and calls tick().
##   mood: idle, walk, alert, happy (puffs, fish)

var mood := "idle"
var speed := 0.0                 ## world px/s of the owner (drives the steps and the strokes)
var _t := 0.0
var _step := 0.0
var _blink := 2.0
var _lag := 0.0                  ## smoothed speed: plumes and tail trail behind
var menace := false              ## TASK_37 row 5: a frowning face (slanted amber eyes, dark brow, smoke-toothed mouth) and smoky arms
var roar := 0.0                  ## 0..1: the mouth opens wide (the owner sets it on a roar; it falls back by itself)
var _face: Node2D
var _arms: Array = []
var _shadow: Sprite2D


static func make(who_name: String) -> CreatureRig:
	var r := CreatureRig.new()
	r.build(who_name)
	r._t = randf() * 9.0
	r._blink = randf_range(0.5, 3.0)
	return r


func tick(delta: float) -> void:
	_t += delta
	roar = maxf(0.0, roar - delta * 0.9)
	_lag = lerpf(_lag, absf(speed), 1.0 - exp(-delta * 4.0))
	_step += delta * (3.0 + _lag * 0.09)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.2)
	if who == "smoke_fish":
		_fish()
	else:
		_puff()
	if menace:
		_menace_tick()


func _eye(base: String) -> String:
	if mood == "alert":
		return "alert"
	if mood == "happy":
		return "happy"
	if _blink < 0.0:
		return "half" if variants[base].has("half") else "happy"
	return "open"


func _puff() -> void:
	var k := clampf(_lag / 60.0, 0.0, 1.0)
	var breath := sin(_t * 2.6) * 0.022
	var bounce := absf(sin(_step)) * k
	var body := bones["body"] as Node2D
	body.position = base_pos["body"] + Vector2(0, -bounce * 22.0 + sin(_t * 2.6) * 3.0)
	body.rotation = float(rest["body"]) + sin(_step) * 0.05 * k + sin(_t * 1.1) * 0.015 + k * 0.05
	body.scale = Vector2(1.0 - breath - bounce * 0.03, 1.0 + breath + bounce * 0.05)
	for side in ["l", "r"]:
		var ph := _step + (0.0 if side == "l" else PI)
		var f := bones["foot_" + side] as Node2D
		f.position = base_pos["foot_" + side] + Vector2(cos(ph) * 26.0, -maxf(0.0, sin(ph)) * 24.0) * k
		f.rotation = sin(ph) * 0.18 * k
		set_variant("eye_" + side, _eye("eye_" + side))
		var e := bones["eye_" + side] as Node2D
		e.scale = Vector2.ONE * (1.22 if mood == "alert" else 1.0)
	var i := 0
	while bones.has("wisp_%d" % i):
		var w := bones["wisp_%d" % i] as Node2D
		w.rotation = sin(_t * 1.7 + i * 1.9) * 0.2 - k * 0.35
		var s := 1.0 + sin(_t * 2.2 + i * 2.3) * 0.07
		w.scale = Vector2(2.0 - s, s)
		i += 1


func _fish() -> void:
	var f := _t * (5.0 + _lag * 0.04)
	var body := bones["body"] as Node2D
	body.rotation = float(rest["body"]) + sin(f - 0.9) * 0.045
	body.scale = Vector2(1.0 + sin(f * 2.0) * 0.015, 1.0 - sin(f * 2.0) * 0.015)
	set_angle("tail", sin(f) * 0.34)
	(bones["tail"] as Node2D).scale = Vector2(1.0 - absf(cos(f)) * 0.14, 1.0)
	set_angle("dorsal", sin(f - 1.4) * 0.16)
	set_angle("belly", sin(f - 2.1) * 0.28)
	set_angle("fin", sin(f * 1.3) * 0.4)
	set_variant("eye", _eye("eye"))


## TASK_37 row 5 (until the owner's new V5 monster sheet comes): the round, friendly eyes are hidden behind a frowning face drawn on
## the body (placeholder art in code, rule 10), the puff turns darker, two long smoke arms reach out and a soft shadow lies under it.
## A freed creature hides every bone but "released", so the frown goes with it (freed = friendly again).
func set_menace(on: bool, darken := Color(0.6, 0.48, 0.78)) -> void:
	menace = on
	if not bones.has("body") or not bones.has("eye_l"):
		return
	if on and _face == null:
		var body := bones["body"] as Node2D
		_face = MenaceFace.new()
		_face.rig = self
		_face.eyes = [base_pos["eye_l"], base_pos["eye_r"]]
		_face.z_index = 6
		body.add_child(_face)
		var wt: Texture2D = load("res://art/rig3/murkling/wisp_0.png")
		for k in 2:                                    # 0: the front arm (reaching forward), 1: the back arm
			var arm := Sprite2D.new()
			arm.texture = wt
			arm.centered = false
			arm.offset = Vector2(-92.0, -350.0)          # the arm grows from its root (the plume's bottom)
			arm.position = Vector2(118.0, -120.0) if k == 0 else Vector2(-96.0, -132.0)
			arm.scale = Vector2(0.5, 0.62)
			arm.z_index = 5 if k == 0 else 1
			arm.modulate = darken * Color(0.85, 0.8, 0.9)
			body.add_child(arm)
			_arms.append(arm)
		_shadow = Sprite2D.new()
		_shadow.texture = BowShot._soft_dot()
		_shadow.modulate = Color(0.05, 0.02, 0.08, 0.45)
		_shadow.scale = Vector2(9.0, 1.6)
		_shadow.position = Vector2(40.0, -6.0)
		_shadow.z_index = -1
		add_child(_shadow)
	for n in sprites:
		if n.begins_with("eye_"):
			continue
		(sprites[n] as Sprite2D).modulate = darken if on else Color.WHITE
	for n in ["eye_l", "eye_r"]:
		(bones[n] as Node2D).visible = not on
	if on and bones.has("released"):
		(bones["released"] as Node2D).visible = false     # the freed (smiling) picture belongs to the end, not to the menace
	if _face != null:
		_face.visible = on
		for a in _arms:
			(a as Sprite2D).visible = on
		_shadow.visible = on


func _menace_tick() -> void:
	if _face == null:
		return
	var reach := 1.0 if mood == "alert" else 0.45
	for k in _arms.size():
		var arm := _arms[k] as Sprite2D
		var base := 2.05 if k == 0 else -2.15
		var sway := sin(_t * 1.9 + k * 2.4) * 0.22 + sin(_t * 3.7 + k) * 0.06
		arm.rotation = base + sway - (0.35 * reach if k == 0 else -0.2 * reach) - roar * (0.3 if k == 0 else -0.3)
		var s := 1.0 + sin(_t * 2.6 + k * 1.3) * 0.08
		arm.scale = Vector2(0.5 * (2.0 - s), 0.62 * s * (0.85 + 0.3 * reach))
	_face.queue_redraw()


class MenaceFace extends Node2D:
	var rig: CreatureRig
	var eyes: Array = []

	func _poly(pts: PackedVector2Array, col: Color) -> void:
		draw_colored_polygon(pts, col)
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, col, 1.6, true)           # a soft edge (no jagged pixels)

	func _draw() -> void:
		var t: float = rig._t
		var alert: bool = rig.mood == "alert"
		var glow := 0.75 + 0.25 * sin(t * 4.2) + (0.2 if alert else 0.0)
		var amber := Color(1.0, 0.66 + 0.08 * glow, 0.16)
		var dark := Color(0.07, 0.02, 0.11)
		var mid: Vector2 = (eyes[0] + eyes[1]) * 0.5
		for i in 2:
			var e: Vector2 = eyes[i]
			var sx := 1.0 if i == 0 else -1.0             # +x local = toward the other eye (the inner corner)
			var narrow := 0.75 if alert else 1.0
			draw_circle(e, 31.0, Color(dark, 0.92))     # a dark hollow where the friendly round eye was
			draw_circle(e + Vector2(0, 2), 24.0, Color(1.0, 0.5, 0.1, 0.28 * glow))
			var eye := PackedVector2Array()
			for p in [Vector2(-25, -12), Vector2(-10, -15), Vector2(8, -6), Vector2(23, 7), Vector2(6, 11), Vector2(-15, 4)]:
				eye.append(e + Vector2(p.x * sx, p.y * narrow))
			_poly(eye, amber)
			var px := e + Vector2(3.0 * sx, 0.0)
			_poly(PackedVector2Array([px + Vector2(0, -9 * narrow), px + Vector2(3, 0), px + Vector2(0, 8 * narrow), px + Vector2(-3, 0)]), dark)
			var brow := PackedVector2Array()
			for p in [Vector2(-36, -34), Vector2(-4, -26), Vector2(32, -2), Vector2(30, 9), Vector2(-2, -9), Vector2(-34, -19)]:
				brow.append(e + Vector2(p.x * sx, p.y))
			_poly(brow, dark)
		# the mouth: a wide frowning slit; it opens on a roar, smoke teeth (pale lilac, never white) hang from its edge
		var o := clampf(rig.roar + (0.22 if alert else 0.06) + 0.04 * sin(t * 2.3), 0.0, 1.0)
		var m := mid + Vector2(0.0, 62.0)
		var top := [Vector2(-48, 4), Vector2(-24, -5), Vector2(0, -3), Vector2(24, -5), Vector2(48, 4)]
		var mouth := PackedVector2Array()
		for p in top:
			mouth.append(m + p)
		for p in [Vector2(38, 9 + 22 * o), Vector2(0, 13 + 34 * o), Vector2(-38, 9 + 22 * o)]:
			mouth.append(m + p)
		_poly(mouth, dark)
		draw_circle(m + Vector2(0, 8 + 16 * o), 8.0 + 12.0 * o, Color(0.55, 0.12, 0.42, 0.35 * o))
		var tooth := Color(0.7, 0.58, 0.84)
		for tx in [-32.0, -12.0, 10.0, 30.0]:
			var y0 := -3.0 if absf(tx) < 20.0 else 0.0
			var hgt := 9.0 + 6.0 * o
			_poly(PackedVector2Array([m + Vector2(tx - 6, y0), m + Vector2(tx + 6, y0), m + Vector2(tx + 0.5, y0 + hgt)]), tooth)
		for tx in [-20.0, 20.0]:
			var yb := 9.0 + 26.0 * o
			_poly(PackedVector2Array([m + Vector2(tx - 5, yb), m + Vector2(tx + 5, yb), m + Vector2(tx, yb - 6 - 5 * o)]), tooth)
