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


static func make(who_name: String) -> CreatureRig:
	var r := CreatureRig.new()
	r.build(who_name)
	r._t = randf() * 9.0
	r._blink = randf_range(0.5, 3.0)
	return r


func tick(delta: float) -> void:
	_t += delta
	_lag = lerpf(_lag, absf(speed), 1.0 - exp(-delta * 4.0))
	_step += delta * (3.0 + _lag * 0.09)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.2)
	if who == "smoke_fish":
		_fish()
	else:
		_puff()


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
