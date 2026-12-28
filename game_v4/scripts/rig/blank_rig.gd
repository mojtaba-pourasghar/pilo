class_name BlankRig
extends Node2D
## A PLACEHOLDER part rig (rule 27): a real bone tree (every joint is a Node2D at its pivot; turning it carries its
## children) with flat drawn shapes instead of painted parts. data/blank_rigs.json (tools/build_blank_rigs.py).
## NOT final art (rule 10): painted part sheets replace the shapes joint for joint. Faces right; origin = between the feet.
##   pose: idle, walk, run, jump, work, attack, special, hurt, down, happy

## Step 129 (Q174 row 7): no stick figures. Whoever is in PAINT wears painted parts instead of the flat shapes: the human helpers the
## heroes' own parts in other hair, clothes and colours (tools/build_helper_rigs.py: a PLACEHOLDER until their own sheets), with the
## heroes' own rig code (walk cycle, breath, jump, work); Verdlin its own art (data/rig_verdlin.json). The caller sees no difference.

const PAINT := {"leaf_man": "perin", "tamrel": "tamrel", "fenwyl": "fenwyl", "kimar": "kimar", "zago": "zago", "dravo": "dravo", "quorin": "quorin",
	"perin": "perin", "tasho": "tasho", "verdlin_elder": "verdlin"}
## Step 130 (Q177 row 3): every creature that has no sheet of its own yet wears the nearest painted one in another colour (until its own
## art comes): a cut-out rig ("rig"), or the two painted pictures of an ambient animal ("frames": resting / moving).
const CREATURE := {
	"nimbeak": {"frames": ["bird_sit", "bird_fly"], "mod": [0.72, 0.9, 1.15], "fly": true}, "smoke_crow": {"frames": ["bird_sit", "bird_fly"], "mod": [0.42, 0.38, 0.75], "fly": true},
	"dustwing": {"frames": ["butterfly_a", "butterfly_b"], "mod": [1.0, 0.92, 0.78], "fly": true}, "rootstomp": {"rig": "en02_barkshield_freed", "mod": [1.0, 0.95, 0.85]},
	"shardling": {"rig": "en02_barkshield_freed", "mod": [0.62, 0.95, 1.3]}, "brinelet": {"rig": "smoke_fish", "mod": [0.6, 1.1, 1.15]},
	"burrling": {"rig": "en06_spinroot_freed", "mod": [1.05, 0.95, 0.8]}, "root_beetle": {"rig": "en06_spinroot_murk", "mod": [0.85, 0.75, 0.95]},
	"capling": {"rig": "en01_murkling_freed", "mod": [0.95, 0.8, 0.62], "cap": true}, "antlet": {"rig": "antlerion_calm", "mod": [1.05, 0.98, 0.9]},
	"echo": {"rig": "en01_murkling_murk", "mod": [0.62, 0.85, 1.35, 0.85]}}
const TALL := {"grandfather": 778.0, "arsam": 750.0, "verdlin": 860.0}      ## crown to sole, rig px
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
var follows := false              ## step 132 (Q180): an animal that walks with the hero: its paws do not slide over the ground
var _cyc := 0.0
var _gait: Array = [0.0, 0.5, 0.0]
var paint: PartRig = null       ## the painted body (null: the flat shapes)
var _vel := 0.0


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
	if PAINT.has(who):
		_t = randf() * 7.0
		return _build_paint(String(PAINT[who]))
	if CREATURE.has(who):
		_t = randf() * 7.0
		return _build_creature(CREATURE[who])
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


func _build_paint(rig_name: String) -> bool:
	var base := rig_name
	if rig_name == "verdlin":
		paint = PartRig.new()
	else:
		base = String((JSON.parse_string(FileAccess.get_file_as_string("res://data/rig_%s.json" % rig_name)) as Dictionary).base)
		paint = ArsamRig.new() if base == "arsam" else GrandfatherRig.new()
	if not paint.build(rig_name):
		return false
	var k := height / float(TALL[base])
	if rig_name == "verdlin":
		paint.scale = Vector2.ONE * k
	else:
		paint.call("set_base_scale", k)
		paint.scale = Vector2.ONE * k
		paint.set("on_floor", true)
		paint.gait = true                                  # (their feet stay where they were put, like the heroes')
	for w in ["wing_c", "wing_l", "wing_r"]:
		if paint.bones.has(w):
			(paint.bones[w] as Node2D).visible = false
	add_child(paint)
	if who == "leaf_man":                                  # (until his own sheet: a helper's body in leaf green, crowned with leaves)
		paint.modulate = Color(0.66, 0.95, 0.52)
		var head := paint.bones.get("head") as Node2D
		if head != null:
			for i in 5:
				var lf := Sprite2D.new()
				lf.texture = load("res://art/v3/branches_leaves_v3/06.png")
				lf.scale = Vector2.ONE * (120.0 / lf.texture.get_width())
				lf.position = Vector2(-70 + i * 34, -150 - 18 * (2 - absi(i - 2)))
				lf.rotation = -2.3 + i * 0.36
				lf.z_index = 60
				head.add_child(lf)
	bones = paint.bones
	base_pos = paint.base_pos
	parts = paint.data.parts
	return true


var _art: Node2D = null         ## a creature in borrowed painted parts: everything under one node (its feet at 0, 0)
var _frames: Array = []
var _made: PartRig = null
var _fly := false


func _build_creature(d: Dictionary) -> bool:
	_art = Node2D.new()
	add_child(_art)
	_fly = bool(d.get("fly", false))
	var m: Array = d.mod
	_art.modulate = Color(m[0], m[1], m[2], m[3] if m.size() > 3 else 1.0)
	if d.has("frames"):
		for n in d.frames:
			var t: Texture2D = load("res://art/ch01_items/ambient/%s.png" % n)
			var s := Sprite2D.new()
			s.texture = t
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			s.centered = false
			s.offset = Vector2(-t.get_width() * 0.5, -t.get_height())
			s.scale = Vector2.ONE * (height * 1.15 / maxf(t.get_height(), t.get_width() * 0.8))
			s.visible = _frames.is_empty() != (who == "smoke_crow")
			_art.add_child(s)
			_frames.append(s)
		return true
	_made = PartRig.new()
	if not _made.build(String(d.rig)):
		return false
	_art.add_child(_made)
	var box := Rect2()                                      # (the picture's own size: scaled to this creature's height, its feet on the ground)
	for n in _made.sprites:
		var s := _made.sprites[n] as Sprite2D
		var x := Transform2D.IDENTITY
		var node: Node2D = s
		while node != _made:
			x = node.transform * x
			node = node.get_parent()
		var r := x * s.get_rect()
		box = r if box.size == Vector2.ZERO else box.merge(r)
	var k := height * 1.2 / box.size.y
	_made.scale = Vector2.ONE * k
	_made.position = Vector2(-box.get_center().x, -box.end.y) * k
	if d.get("cap", false):
		V6Mush.attach_cap(_made, Color(0.8, 0.35, 0.25))
	bones = _made.bones
	base_pos = _made.base_pos
	return true


func _drive_creature(delta: float, k: float) -> void:
	scale.x = absf(scale.x) * facing
	var br := sin(_t * 2.4)
	var hop := -absf(sin(_phase * 0.9)) * 5.0 * k
	var lean := 0.05 * k
	var busy := pose in ["work", "attack", "special"]
	if pose == "happy":
		hop = -absf(sin(_t * 7.0)) * 12.0
	elif pose in ["hurt", "down"]:
		lean = 0.35
	elif busy:
		lean = 0.12 * sin(_t * 9.0)
	_art.position.y = hop
	_art.rotation = lean
	_art.scale = Vector2(1.0 - br * 0.012, 1.0 + br * 0.018)         # breath
	if not _frames.is_empty():
		var moving := k > 0.08 or busy or pose == "jump" or who == "smoke_crow"      # (the smoke crows hang on their wings: nothing hangs in the air unsupported)
		var on := 1 if moving and (who != "dustwing" or fmod(_t, 0.24) < 0.12) else 0
		if who == "dustwing" and not moving:
			on = 1 if fmod(_t, 1.6) < 0.16 else 0
		for i in _frames.size():
			(_frames[i] as Sprite2D).visible = i == on
		if moving:                                              # the beat of the wings
			_art.scale = Vector2(1.0, 1.0 + 0.16 * sin(_t * 22.0))
		return
	var f := _phase
	for n in _made.bones:
		var s := String(n)
		var a := 0.0
		if s.begins_with("leg") or s.begins_with("foot"):
			a = 0.55 * k * sin(f + (0.0 if s.ends_with("near") != s.contains("_b_") else PI))
			if follows and pose != "jump":
				a = paw(0.0 if s.ends_with("near") != s.contains("_b_") else 0.5)
		elif s.begins_with("wing"):
			a = (0.12 + 0.35 * k) * sin(_t * (5.0 + 12.0 * k)) * (1.0 if s.ends_with("near") else -1.0)
		elif s in ["tail", "tuft", "dorsal", "belly", "fin"]:
			a = (0.1 + 0.14 * k) * sin(_t * (2.3 + 5.0 * k) - 0.8)
		elif s in ["head", "neck"]:
			a = 0.03 * br + (0.12 * sin(_t * 9.0) if busy else 0.0)
		else:
			continue
		_made.set_angle(s, a)
	if _made.bones.has("eye"):
		(_made.bones["eye"] as Node2D).scale.y = 0.12 if (_blink < 0.0 or pose == "down") else 1.0


## the pose names of this class, as the inputs of the heroes' rigs
func _drive_paint(delta: float, speed: float) -> void:
	if kind == "beast":
		_golem(delta, clampf(absf(_lag) / 300.0, 0.0, 1.0))
		return
	var air := pose == "jump"
	paint.set("facing", facing)
	paint.set("on_floor", not air)
	paint.set("vel", Vector2(speed, -300.0) if air else Vector2(speed, 0.0))
	var old_man := paint is GrandfatherRig
	var a := ""
	match pose:
		"work":
			a = "" if old_man else "tap"
		"attack":
			a = "" if old_man else ("slash" if fmod(_t, 0.62) < 0.36 else "")
		"special":
			a = "show"
		"hurt", "down":
			a = "down"
		"happy":
			a = "cheer"
	paint.set("act", a)
	if old_man:
		var on := pose == "work" or pose == "attack"
		paint.set("work", 1.0 if on else 0.0)
		paint.set("work_swing", (sin(_t * 11.0) * 0.4 if pose == "work" else -0.9 + 1.4 * smoothstep(0.1, 0.45, fmod(_t, 0.62))) if on else 0.0)


## Verdlin, the moss golem: heavy steps, the arms swing against them, the vine tail trails, the eye blinks
func _golem(delta: float, k: float) -> void:
	paint.scale.x = absf(paint.scale.x) * facing
	var br := sin(_t * 2.0)
	var f := _phase * 0.8
	var step := sin(f) * 0.42 * k
	var arm := -sin(f) * 0.5 * k
	var lean := 0.05 * k
	var hop := -absf(sin(f)) * 16.0 * k
	var near := arm + br * 0.03
	var far := -arm - br * 0.03
	match pose:
		"jump":
			step = 0.5
			near = -1.1
			far = -0.9
		"work", "special":
			near = -1.5 + 0.35 * sin(_t * 7.0)
			far = -1.3 - 0.35 * sin(_t * 7.0)
			lean = 0.12
		"attack":
			near = lerpf(-2.4, 0.3, smoothstep(0.1, 0.4, fmod(_t, 0.62)))
			lean = 0.16
		"hurt", "down":
			lean = 0.3
			hop = 34.0
		"happy":
			near = -2.4
			far = -2.2
			hop = -absf(sin(_t * 6.0)) * 40.0
	var foot_n := step - lean
	var foot_f := -step - lean
	if follows and pose != "jump":
		foot_n = paw(0.0) - lean
		foot_f = paw(0.5) - lean
	var torso := paint.bones["torso"] as Node2D
	torso.position = (paint.base_pos["torso"] as Vector2) + Vector2(0, hop + br * 3.0)
	(paint.bones["vine_tail"] as Node2D).position = (paint.base_pos["vine_tail"] as Vector2) + Vector2(0, hop)
	paint.set_angle("torso", lean + br * 0.01)
	paint.set_angle("head", -lean * 0.7 + br * 0.03)
	paint.set_angle("arm_near", near)
	paint.set_angle("arm_far", far)
	paint.set_angle("foot_near", foot_n)
	paint.set_angle("foot_far", foot_f)
	paint.set_angle("vine_tail", 0.1 * sin(_t * 1.7) - 0.25 * k)
	paint.set_variant("eye", "closed" if _blink < 0.0 or pose == "down" else "open")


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
	if paint != null:
		return paint.angle_of(n) if bones.has(n) else 0.0
	return (bones[n] as Node2D).rotation if bones.has(n) else 0.0


## speed: world px/s of the owner. Call every frame.
func tick(delta: float, speed := 0.0) -> void:
	_t += delta
	_lag = lerpf(_lag, clampf(speed, -600.0, 600.0), 1.0 - exp(-delta * 5.0))
	var k := clampf(absf(_lag) / 300.0, 0.0, 1.0)
	_phase += delta * (4.0 + absf(_lag) * 0.028)
	if follows:
		_gait = PartRig.paw_gait(speed if pose != "jump" else 0.0, leg_len())
		_cyc = fposmod(_cyc + float(_gait[2]) * delta, 1.0)
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.8, 4.5)
	if paint != null:
		_drive_paint(delta, speed)
		return
	if _art != null:
		_drive_creature(delta, k)
		return
	if bones.has("eye"):
		(bones["eye"] as Node2D).scale.y = 0.12 if (_blink < 0.0 or pose == "down") else 1.0
	scale.x = absf(scale.x) * facing
	if kind == "beast":
		_beast(delta, k)
	else:
		_person(delta, k)


## step 132: how long a leg of an animal is, on the screen's scale of the world
func leg_len() -> float:
	var r: PartRig = paint if paint != null else _made
	if r == null:
		return 20.0
	for n in ["foot_near", "leg_f_near"]:
		if r.bones.has(n):
			var p: Dictionary = r.data.parts[n]
			return (float(p.size[1]) - float(p.pivot[1])) * float(p.get("scale", 1.0)) * absf(r.global_transform.y.length())
	return 20.0


## the angle of a one-piece leg now ("off": where it is in the cycle)
func paw(off: float) -> float:
	return PartRig.paw_angle(_cyc + off, float(_gait[0]), float(_gait[1])) if absf(_lag) > 14.0 else 0.0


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
	facing = -1.0 if scale.x < 0.0 and paint == null else 1.0   # (the owner flips it: painted bodies turn with him)
	tick(delta, sp)
