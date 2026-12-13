class_name BlankRig
extends Node2D
## A PLACEHOLDER part rig (rule 27): a real bone tree (every joint is a Node2D at its pivot; turning it carries its
## children) with flat drawn shapes instead of painted parts. data/blank_rigs.json (tools/build_blank_rigs.py).
## NOT final art (rule 10): painted part sheets replace the shapes joint for joint. Faces right; origin = between the feet.
##   pose: idle, walk, run, jump, work, attack, special, hurt, down, happy

static var _db := {}

var who := ""
var height := 170.0
var kind := "person"
var bones := {}                 ## name -> Node2D
var base_pos := {}
var parts := {}
var pose := "idle"
var facing := 1.0
var _t := 0.0
var _phase := 0.0
var _blink := 2.0
var _lag := 0.0


static func db() -> Dictionary:
	if _db.is_empty():
		_db = JSON.parse_string(FileAccess.get_file_as_string("res://data/blank_rigs.json"))
	return _db


static func make(who_name: String) -> BlankRig:
	var r := BlankRig.new()
	r.build(who_name)
	return r


func build(who_name: String) -> bool:
	who = who_name
	var all := db()
	if not all.has(who):
		push_error("no placeholder rig " + who)
		return false
	var d: Dictionary = all[who]
	kind = String(d.kind)
	height = float(d.height)
	parts = d.parts
	var pending: Array = parts.keys()
	while not pending.is_empty():
		var progressed := false
		for n in pending.duplicate():
			var parent: Variant = parts[n].parent
			if parent == null or bones.has(parent):
				var b := Node2D.new()
				b.name = n
				b.position = Vector2(parts[n].at[0], parts[n].at[1])
				var shp := _shape(parts[n])
				b.add_child(shp)
				if parent == null:
					add_child(b)
				else:
					(bones[parent] as Node2D).add_child(b)
				bones[n] = b
				base_pos[n] = b.position
				pending.erase(n)
				progressed = true
		if not progressed:
			push_error("placeholder rig %s has a part with an unknown parent" % who)
			return false
	_t = randf() * 7.0
	return true


## one flat shape with a darker rim; absolute z so a child can sit behind its parent
func _shape(p: Dictionary) -> Polygon2D:
	var w := float(p.size[0])
	var h := float(p.size[1])
	var off := Vector2(p.off[0], p.off[1])
	var pts := PackedVector2Array()
	match String(p.shape):
		"ellipse":
			for i in 22:
				var a := TAU * float(i) / 22.0
				pts.append(off + Vector2(cos(a) * w * 0.5, sin(a) * h * 0.5))
		"capsule":
			var r := minf(w, h) * 0.5
			var hx := w * 0.5 - r
			var hy := h * 0.5 - r
			for i in 24:
				var a := TAU * float(i) / 24.0
				var c := Vector2(hx * signf(cos(a)), hy * signf(sin(a)))
				var q := off + c + Vector2(cos(a), sin(a)) * r
				if pts.is_empty() or q.distance_to(pts[pts.size() - 1]) > 0.5:      # (no doubled points: they break the fill)
					pts.append(q)
			if pts.size() > 1 and pts[0].distance_to(pts[pts.size() - 1]) <= 0.5:
				pts.remove_at(pts.size() - 1)
		_:
			pts = PackedVector2Array([off + Vector2(0, -h * 0.5), off + Vector2(w * 0.5, h * 0.5), off + Vector2(-w * 0.5, h * 0.35)])
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = Color(String(p.color))
	poly.z_index = int(p.z)
	poly.antialiased = true
	var line := Line2D.new()
	line.points = pts
	line.closed = true
	line.width = 2.5
	line.default_color = Color(String(p.color)).darkened(0.45)
	line.antialiased = true
	poly.add_child(line)
	return poly


func _rot(n: String, a: float) -> void:
	if bones.has(n):
		(bones[n] as Node2D).rotation = a


func angle_of(n: String) -> float:
	return (bones[n] as Node2D).rotation if bones.has(n) else 0.0


## speed: world px/s of the owner. Call every frame.
func tick(delta: float, speed := 0.0) -> void:
	_t += delta
	_lag = lerpf(_lag, clampf(speed, -600.0, 600.0), 1.0 - exp(-delta * 5.0))
	var k := clampf(absf(_lag) / 300.0, 0.0, 1.0)
	_phase += delta * (4.0 + absf(_lag) * 0.028)
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.8, 4.5)
	if bones.has("eye"):
		(bones["eye"] as Node2D).scale.y = 0.12 if (_blink < 0.0 or pose == "down") else 1.0
	scale.x = absf(scale.x) * facing
	if kind == "beast":
		_beast(delta, k)
	else:
		_person(delta, k)


func _person(_delta: float, k: float) -> void:
	var br := sin(_t * 2.3)
	var f := _phase
	var lean := 0.0
	var drop := 0.0
	var arm := {"n": [0.08 + br * 0.03, -0.25], "f": [-0.08 - br * 0.03, -0.2]}
	var leg := {"n": [0.0, 0.0], "f": [0.0, 0.0]}
	var head := br * 0.02
	var tool := 0.2
	if k > 0.05:
		for s in ["n", "f"]:
			var ph := f + (0.0 if s == "n" else PI)
			leg[s] = [sin(ph) * 0.75 * k, maxf(0.0, -cos(ph)) * 1.1 * k]
			arm[s] = [-sin(ph) * 0.6 * k, -0.35 - 0.4 * k]
		lean = 0.14 * k
		drop = -absf(sin(f)) * 5.0 * k
	match pose:
		"jump":
			leg = {"n": [-0.7, 1.2], "f": [0.2, 0.7]}
			arm = {"n": [-1.6, -0.4], "f": [0.9, -0.3]}
		"work":
			var hit := absf(sin(_t * 6.0))
			arm = {"n": [-2.2 + hit * 1.7, -0.6], "f": [-1.0 + hit * 0.5, -0.9]}
			lean = 0.22
			drop = 6.0
			leg = {"n": [-0.45, 0.7], "f": [0.25, 0.45]}
			tool = -0.6 + hit
		"attack":
			var sw := fmod(_t * 3.2, 1.0)
			var a := lerpf(-2.6, 0.6, smoothstep(0.35, 0.6, sw))
			arm = {"n": [a, -0.3], "f": [-0.6, -0.7]}
			lean = lerpf(-0.12, 0.28, smoothstep(0.35, 0.6, sw))
			tool = a * 0.35
		"special":
			arm = {"n": [-2.8 + sin(_t * 14.0) * 0.12, -0.2], "f": [-2.5, -0.3]}
			lean = -0.1
		"hurt":
			lean = -0.35
			head = -0.3
			arm = {"n": [1.1, -0.4], "f": [1.4, -0.5]}
		"down":
			drop = 30.0
			lean = 0.55
			head = 0.45 + br * 0.03
			leg = {"n": [-1.5, 2.3], "f": [-0.6, 2.0]}
			arm = {"n": [0.3, -0.2], "f": [0.1, -0.1]}
		"happy":
			arm = {"n": [-2.6 + sin(_t * 8.0) * 0.3, -0.4], "f": [-2.2, -0.4]}
			drop = -absf(sin(_t * 6.0)) * 10.0
	(bones["hips"] as Node2D).position = base_pos["hips"] + Vector2(0, drop + br * 1.2 * (1.0 - k))
	_rot("torso", lean + br * 0.012)
	_rot("head", head - lean * 0.6)
	for s in ["n", "f"]:
		_rot("upperarm_" + s, arm[s][0])
		_rot("forearm_" + s, arm[s][1])
		_rot("thigh_" + s, leg[s][0])
		_rot("shin_" + s, leg[s][1])
		_rot("foot_" + s, -(leg[s][0] + leg[s][1]) * 0.6 if pose != "down" else 0.0)
	_rot("tool", tool)
	_rot("tail_a", k * 0.55 + sin(_t * 2.1 - 0.6) * (0.08 + 0.12 * k))
	_rot("tail_b", k * 0.35 + sin(_t * 2.1 - 1.5) * (0.12 + 0.2 * k))


func _beast(_delta: float, k: float) -> void:
	var br := sin(_t * 2.4)
	var f := _phase
	var legs := {"leg_f_near": 0.0, "leg_b_far": 0.0, "leg_f_far": 0.0, "leg_b_near": 0.0}
	if k > 0.05:
		legs = {"leg_f_near": 0.7 * k * sin(f), "leg_b_far": 0.7 * k * sin(f + 0.15), "leg_f_far": -0.7 * k * sin(f), "leg_b_near": -0.7 * k * sin(f + 0.15)}
	var head := br * 0.03
	var drop := 0.0
	var body := 0.0
	var tail := br * 0.12
	match pose:
		"attack", "special":
			head = -0.25 + sin(_t * 10.0) * 0.1
			body = 0.16
			tail = 0.5
		"hurt", "down":
			head = 0.4
			drop = 16.0
			body = 0.05
			tail = -0.4
			for n in legs:
				legs[n] = 1.2
		"happy":
			drop = -absf(sin(_t * 7.0)) * 12.0
			tail = sin(_t * 9.0) * 0.4
		"work":
			head = 0.3 + absf(sin(_t * 7.0)) * 0.25
	(bones["body"] as Node2D).position = base_pos["body"] + Vector2(0, drop + br * 1.3)
	_rot("body", body)
	_rot("head", head)
	_rot("neck", head * 0.4)
	for n in legs:
		_rot(n, legs[n])
	_rot("tail_a", tail + k * 0.3 * sin(f * 0.5))
	_rot("tail_b", br * 0.18 + k * 0.25 * sin(f * 0.5 - 1.0))
	_rot("ear_n", maxf(0.0, sin(_t * 1.3)) * 0.18)
	_rot("ear_f", -maxf(0.0, sin(_t * 1.1 + 1.0)) * 0.15)


## the same call the fox companion uses (scripts/companion.gd): state names of FoxRig
func anim(st: String, _time: float, delta := 0.016) -> void:
	var map := {"idle": "idle", "walk": "walk", "run": "run", "jump": "jump", "fall": "jump", "attack": "attack", "hit": "hurt", "happy": "happy"}
	pose = String(map.get(st, "idle"))
	var sp := 0.0
	if st == "walk":
		sp = 180.0
	elif st == "run":
		sp = 380.0
	facing = -1.0 if scale.x < 0.0 else 1.0   # (the owner flips it)
	tick(delta, sp)
