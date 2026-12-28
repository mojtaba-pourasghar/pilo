class_name PartRig
extends Node2D
## Generic cut-out rig (TASK_01): builds a bone tree from data/rig_<who>.json (made by tools/build_rig.py).
## Every painted part is a Sprite2D under its own joint node (Node2D) whose origin IS the part's pivot, so
## rotating a joint turns the part around its pivot and carries all its children - a real skeleton, not
## swapped pictures. Rig space = source pixels of the art, facing right, ground at y = 0 (up is negative);
## the owner scales / flips the rig node (scale.x = -1 faces left).
## Limbs hang down at rest: a NEGATIVE rotation swings the end forward (right), positive backward.

var who := ""
var data := {}
var bones := {}        ## name -> Node2D (joint)
var sprites := {}      ## name -> Sprite2D
var rest := {}         ## name -> rest rotation of the picture (rad)
var pivots := {}       ## name -> pivot (px)
var base_pos := {}     ## name -> joint position (px) in its parent
var show_pivots := false
var skins := {}        ## key -> {poly, rest, idx, wt, lower, joint}: a limb drawn as ONE bendable mesh (knee, elbow)
var skin_nodes: Array = []
var scales := {}       ## name -> picture scale (Vector2; the manifest gives a number or [sx, sy])
var variants := {}     ## name -> {variant name -> Sprite2D} for parts with swappable pictures
var current := {}      ## name -> current variant


func build(who_name: String) -> bool:
	for c in get_children():
		c.queue_free()
		remove_child(c)
	bones.clear()
	sprites.clear()
	rest.clear()
	pivots.clear()
	base_pos.clear()
	scales.clear()
	variants.clear()
	current.clear()
	who = who_name
	var path := "res://data/rig_%s.json" % who
	if not FileAccess.file_exists(path):
		push_error("no rig manifest " + path)
		return false
	data = JSON.parse_string(FileAccess.get_file_as_string(path))
	var parts: Dictionary = data.parts
	# parents first
	var order: Array = []
	var pending: Array = parts.keys()
	while not pending.is_empty():
		var progressed := false
		for n in pending.duplicate():
			var parent = parts[n].parent
			if parent == null or order.has(parent):
				order.append(n)
				pending.erase(n)
				progressed = true
		if not progressed:
			push_error("rig %s has a part with an unknown parent" % who)
			return false
	for n in order:
		var p: Dictionary = parts[n]
		var bone := Node2D.new()
		bone.name = n
		var sraw: Variant = p.get("scale", 1.0)
		var sc := Vector2(float(sraw[0]), float(sraw[1])) if sraw is Array else Vector2.ONE * float(sraw)
		scales[n] = sc
		var parent_pivot := Vector2.ZERO
		if p.parent != null:
			var pp: Dictionary = parts[p.parent]
			parent_pivot = Vector2(pp.pivot[0], pp.pivot[1])
			(bones[p.parent] as Node2D).add_child(bone)
			bone.position = (Vector2(p.at[0], p.at[1]) - parent_pivot) * (scales[p.parent] as Vector2)
		else:
			add_child(bone)
			bone.position = Vector2(p.at[0], p.at[1])
		rest[n] = float(p.rest_rot)
		pivots[n] = Vector2(p.pivot[0], p.pivot[1]) * sc          # in scaled pixels (the part's own frame)
		base_pos[n] = bone.position
		bone.rotation = rest[n]
		bones[n] = bone
		var tint: Variant = p.get("tint")
		var col := Color.WHITE if tint == null else Color(tint[0], tint[1], tint[2], tint[3])
		if p.has("variants"):
			variants[n] = {}
			for vn in p.variants:
				var v: Dictionary = p.variants[vn]
				var sp := _make_sprite(String(v.file), Vector2(v.pivot[0], v.pivot[1]) * sc, sc, int(p.z), col)
				sp.visible = vn == p.default
				bone.add_child(sp)
				variants[n][vn] = sp
			current[n] = p.default
			sprites[n] = variants[n][p.default]
			pivots[n] = Vector2(p.variants[p.default].pivot[0], p.variants[p.default].pivot[1]) * sc
		else:
			var sprite := _make_sprite(String(p.file), pivots[n], sc, int(p.z), col)
			bone.add_child(sprite)
			sprites[n] = sprite
	_build_skins()
	return true


## Knee and elbow: the two limb pieces are ONE continuous picture on a mesh (Polygon2D) that is bent at the joint by the
## two bones with soft weights (+-band rig px): no two stiff cylinders. The pieces' own sprites stay (hidden): other code
## reads their pictures, and the boot / hand still hang from the lower bone.
func _build_skins() -> void:
	skins.clear()
	skin_nodes.clear()
	if not data.has("skins"):
		return
	for key in data.skins:
		var d: Dictionary = data.skins[key]
		var upper: String = d.upper
		var lower: String = d.lower
		var verts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for v in d.verts:
			verts.append(Vector2(v[0], v[1]))
			uvs.append(Vector2(v[2], v[3]))
		var tris: Array = []
		for t in d.tris:
			tris.append(PackedInt32Array([int(t[0]), int(t[1]), int(t[2])]))
		var poly := Polygon2D.new()
		poly.texture = load(String(d.file))
		poly.polygon = verts
		poly.uv = uvs
		poly.polygons = tris
		var tint: Variant = data.parts[upper].get("tint")
		poly.color = Color.WHITE if tint == null else Color(tint[0], tint[1], tint[2], tint[3])
		poly.z_index = maxi(int(data.parts[upper].z), int(data.parts[lower].z))
		poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		(bones[upper] as Node2D).add_child(poly)
		(sprites[upper] as Sprite2D).visible = false
		(sprites[lower] as Sprite2D).visible = false
		var joint := Vector2(d.joint[0], d.joint[1])
		var band := float(d.band)
		var wt := PackedFloat32Array()
		var idx := PackedInt32Array()
		for i in verts.size():
			var t := clampf((verts[i].y - joint.y + band) / (2.0 * band), 0.0, 1.0)
			var w := t * t * (3.0 - 2.0 * t)
			wt.append(w)
			if w > 0.0:
				idx.append(i)
		skins[key] = {"poly": poly, "rest": verts, "idx": idx, "wt": wt, "lower": bones[lower], "joint": joint}
		skin_nodes.append({"node": poly, "scale": Vector2(d.scale[0], d.scale[1])})


## Bends every skinned limb to the current joint angle (call once per frame after the angles are set).
func update_skins() -> void:
	for key in skins:
		var k: Dictionary = skins[key]
		var xf: Transform2D = (k.lower as Node2D).transform
		var rest: PackedVector2Array = k.rest
		var wt: PackedFloat32Array = k.wt
		var joint: Vector2 = k.joint
		var out := rest.duplicate()
		for i in k.idx:
			out[i] = rest[i].lerp(xf * (rest[i] - joint), wt[i])
		(k.poly as Polygon2D).polygon = out


func _make_sprite(file: String, pivot_px: Vector2, sc: Vector2, z: int, col: Color) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = load(file)
	sprite.scale = sc
	sprite.position = -pivot_px
	sprite.z_index = z
	sprite.modulate = col
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return sprite


## Swaps the picture of a part with variants (eye, mouth, brow, hand).
func set_variant(part: String, variant: String) -> void:
	if not variants.has(part) or current.get(part) == variant or not variants[part].has(variant):
		return
	(variants[part][current[part]] as Sprite2D).visible = false
	(variants[part][variant] as Sprite2D).visible = true
	current[part] = variant
	sprites[part] = variants[part][variant]


## Step 131 (Q179): a gait whose feet stay where they were put. The sole of the standing leg goes back under the body exactly as fast as
## the body goes forward; both legs are bent to that by their two bones. `gait` is set by the owner (the heroes from level 2 on, the called
## companions); level 1 keeps its own cycle (rule 28).
var gait := false
var gait_sole := Vector2(150.0, 280.0)      ## the sole's resting point on the boot's picture (the same point _anchor() puts on the ground)


## [length of the leg, share of the cycle a foot is down, half of the way it goes back meanwhile, 0 walk .. 1 run]
func _gait_size(sp: float) -> Array:
	var leg := (base_pos["shin_n"] as Vector2).length() + (base_pos["boot_n"] as Vector2).length()
	var u := smoothstep(0.3, 0.85, sp)
	return [leg, lerpf(0.6, 0.27, u), leg * lerpf(0.4, 0.58, u) * lerpf(0.35, 1.0, clampf(sp / 0.27, 0.0, 1.0)), u]


## cycles a second at this speed (world px/s, + = the way he looks)
func gait_rate(v: float, sp: float) -> float:
	var g := _gait_size(sp)
	return v / maxf(global_transform.y.length(), 0.001) * float(g[1]) / (2.0 * float(g[2]))


## the angles of both legs at this moment of the cycle, and "lift": how high the lower foot is over the ground (rig px)
func gait_legs(ph0: float, sp: float) -> Dictionary:
	var g := _gait_size(sp)
	var leg: float = g[0]
	var d: float = g[1]
	var way: float = g[2]
	var u: float = g[3]
	var out := {"lift": INF}
	var drop := sqrt(leg * leg * 0.99 - way * way)                     # the hip over the ankles, at the foot's far ends
	drop += (leg * 0.985 - drop) * lerpf(0.4, 0.0, u) * (0.5 + 0.5 * cos((ph0 - d * 0.5) * TAU * 2.0))       # (a walk rises over the standing leg)
	drop += 14.0 * u * (0.5 - 0.5 * cos((ph0 - d * 0.5) * TAU * 2.0))                                       # (a run rises between the steps)
	for pair in [["n", ph0], ["f", ph0 + 0.5]]:
		var side: String = pair[0]
		var ph := fposmod(float(pair[1]), 1.0)
		var x := way * (1.0 - 2.0 * ph / d)
		var up := 0.0
		var foot := 0.0
		if ph >= d:                                                     # the swing: it leaves and arrives at the speed of the ground
			var s := (ph - d) / (1.0 - d)
			var m := -2.0 * way / d * (1.0 - d) * lerpf(1.0, 0.45, u)
			x = -way * (2.0 * s * s * s - 3.0 * s * s + 1.0) + m * (s * s * s - 2.0 * s * s + s) + way * (3.0 * s * s - 2.0 * s * s * s) + m * (s * s * s - s * s)
			up = leg * lerpf(0.12, 0.42, u) * lerpf(0.4, 1.0, clampf(sp / 0.27, 0.0, 1.0)) * sin(PI * pow(s, 0.8))
			foot = lerpf(0.25, 0.6, u) * sin(PI * minf(s * 1.6, 1.0)) - 0.2 * sin(PI * s) * s
		out.lift = minf(out.lift, up)
		var a := base_pos["shin_" + side] as Vector2
		var b := base_pos["boot_" + side] as Vector2
		var sole := gait_sole * (scales["boot_" + side] as Vector2) - (pivots["boot_" + side] as Vector2)
		var ang := foot
		var th := 0.0
		var sh := 0.0
		for i in 4:                                                     # (the boot may not turn more than BOOT_LIM on the shin: the ankle gives way)
			var to := Vector2(x + sole.x, drop + sole.y - up) - sole.rotated(ang)
			var r := clampf(to.length(), absf(a.length() - b.length()) + 4.0, (a.length() + b.length()) * 0.998)
			var bend := acos(clampf((r * r - a.length_squared() - b.length_squared()) / (2.0 * a.length() * b.length()), -1.0, 1.0))
			var da := atan2(-to.x, to.y) - atan2(b.length() * sin(bend), a.length() + b.length() * cos(bend))
			th = da - atan2(-a.x, a.y)
			sh = da + bend - atan2(-b.x, b.y) - th
			ang = clampf(foot, th + sh - BOOT_LIM, th + sh + BOOT_LIM)
		out["thigh_" + side] = th
		out["shin_" + side] = sh
		out["boot_" + side] = ang - th - sh
	return out


## Step 132 (Q180 row 2): the same for a leg of ONE piece (the animals): [swing, share of the cycle on the ground, cycles a second] so that
## a paw that is down goes back under the body as fast as the body goes on. `leg`: its length in world px, `v`: px/s.
static func paw_gait(v: float, leg: float) -> Array:
	var sp := absf(v)
	var u := smoothstep(120.0, 380.0, sp)
	var amp := lerpf(0.42, 0.95, u) * lerpf(0.45, 1.0, clampf(sp / 90.0, 0.0, 1.0))
	var duty := lerpf(0.55, 0.3, u)
	return [amp, duty, sp * duty / maxf(2.0 * leg * sin(amp), 0.5)]


## the leg's angle at `ph` (cycles): down from in front to behind at an even speed over the ground, then forward again
static func paw_angle(ph: float, amp: float, duty: float) -> float:
	var u := fposmod(ph, 1.0)
	if u < duty:
		return asin(clampf(-1.0 + 2.0 * u / duty, -1.0, 1.0) * sin(amp))
	return lerpf(amp, -amp, smoothstep(0.0, 1.0, (u - duty) / (1.0 - duty)))


func set_angle(part: String, angle: float) -> void:
	if bones.has(part):
		(bones[part] as Node2D).rotation = rest[part] + angle


func angle_of(part: String) -> float:
	return (bones[part] as Node2D).rotation - float(rest[part])


## The boot never turns more than BOOT_LIM against the shin (its mouth must keep covering the end of the trouser leg).
const BOOT_LIM := 0.436            ## 25 deg


## Natural ranges of the knee (0 .. 130 deg, bending backwards only) and of the elbow (0 .. 140 deg, bending forward only).
const KNEE_MAX := 2.27
const ELBOW_MAX := 2.44


func limit_joints() -> void:
	for side in ["n", "f"]:
		if bones.has("shin_" + side):
			set_angle("shin_" + side, clampf(angle_of("shin_" + side), 0.0, KNEE_MAX))
		if bones.has("forearm_" + side):
			set_angle("forearm_" + side, clampf(angle_of("forearm_" + side), -ELBOW_MAX, 0.0))


func limit_boots() -> void:
	for n in ["boot_n", "boot_f"]:
		if bones.has(n):
			set_angle(n, clampf(angle_of(n), -BOOT_LIM, BOOT_LIM))


var _img_cache := {}


func _opaque_rows(part: String) -> Array:
	## [first opaque row, last opaque row, x of the middle of the last rows] of the part's current picture (picture px)
	var sp: Sprite2D = sprites[part]
	if not _img_cache.has(sp):
		var im: Image = sp.texture.get_image()
		var w := im.get_width()
		var h := im.get_height()
		var first := -1
		var last := -1
		for y in h:
			for x in w:
				if im.get_pixel(x, y).a > 0.6:
					if first < 0:
						first = y
					last = y
					break
		var xs := []
		for x in w:
			if im.get_pixel(x, maxi(last - 3, 0)).a > 0.6:
				xs.append(x)
		var cx := float(xs[0] + xs[-1]) * 0.5 if xs.size() > 0 else w * 0.5
		var xl := float(xs[0]) if xs.size() > 0 else 0.0
		var xr := float(xs[-1]) if xs.size() > 0 else float(w)
		_img_cache[sp] = [first, last, cx, xl, xr, im]
	return _img_cache[sp]


## How the boot (side "n"/"f") fits the shin: [distance between the shin's ankle joint and the boot's pivot (rig px),
## how far the end of the trouser leg reaches below the edge of the boot mouth (rig px)].
func boot_fit(side: String) -> Vector3:
	var shin := "shin_" + side
	var boot := "boot_" + side
	var at := Vector2(float(data.parts[boot].at[0]), float(data.parts[boot].at[1]))
	var bp := Vector2(float(data.parts[boot].pivot[0]), float(data.parts[boot].pivot[1]))
	var dist := rig_point(shin, at).distance_to(rig_point(boot, bp))
	var sh := _opaque_rows(shin)
	var bt := _opaque_rows(boot)
	var end_pt := Vector2(float(sh[2]), float(sh[1]))
	var g: Vector2 = (bones[shin] as Node2D).to_global(end_pt * (scales[shin] as Vector2) - pivots[shin])
	var q: Vector2 = ((bones[boot] as Node2D).to_local(g) + pivots[boot]) / (scales[boot] as Vector2)   # boot picture px
	var depth_px: float = (q.y - float(bt[0])) * (scales[boot] as Vector2).y
	# the two corners of the trouser leg's end must lie inside the boot's silhouette (how far outside, rig px)
	var out_px := 0.0
	var bim: Image = bt[5]
	for cx in [float(sh[3]), float(sh[4])]:
		var gp: Vector2 = (bones[shin] as Node2D).to_global(Vector2(cx, float(sh[1]) - 3.0) * (scales[shin] as Vector2) - pivots[shin])
		var qq: Vector2 = ((bones[boot] as Node2D).to_local(gp) + pivots[boot]) / (scales[boot] as Vector2)
		var row := clampi(int(qq.y), 0, bim.get_height() - 1)
		var x0 := -1
		var x1 := -1
		for x in bim.get_width():
			if bim.get_pixel(x, row).a > 0.6:
				if x0 < 0:
					x0 = x
				x1 = x
		if x0 >= 0:
			out_px = maxf(out_px, maxf(float(x0) - qq.x, qq.x - float(x1)) * (scales[boot] as Vector2).x)
	return Vector3(dist, depth_px, out_px)


## Quality of the bent meshes: [share of folded triangles, the largest edge stretch, the strongest edge squeeze] over all skinned
## limbs against the straight pose (a hinge between two boxes would show up as folds or as extreme stretch/squeeze).
func skin_stats() -> Vector3:
	var folds := 0.0
	var total := 0.0
	var hi := 1.0
	var lo := 1.0
	for key in skins:
		var k: Dictionary = skins[key]
		var rest: PackedVector2Array = k.rest
		var cur: PackedVector2Array = (k.poly as Polygon2D).polygon
		for t in (k.poly as Polygon2D).polygons:
			var a: int = t[0]
			var b: int = t[1]
			var c: int = t[2]
			total += 1.0
			var a0 := (rest[b] - rest[a]).cross(rest[c] - rest[a])
			var a1 := (cur[b] - cur[a]).cross(cur[c] - cur[a])
			if a0 * a1 < 0.0:
				folds += 1.0
			for e in [[a, b], [b, c], [c, a]]:
				var l0 := rest[e[0]].distance_to(rest[e[1]])
				if l0 > 2.0:
					var r := cur[e[0]].distance_to(cur[e[1]]) / l0
					hi = maxf(hi, r)
					lo = minf(lo, r)
	return Vector3(folds / maxf(total, 1.0), hi, lo)


## Lowest point (rig space) of a point given in a part's own picture pixels.
func rig_point(part: String, local_px: Vector2) -> Vector2:
	## local_px is in the part's UNscaled picture pixels
	var sc: Vector2 = scales[part]
	return to_local((bones[part] as Node2D).to_global(local_px * sc - pivots[part]))


func _draw() -> void:
	if not show_pivots:
		return
	for n in bones:
		var p := to_local((bones[n] as Node2D).global_position)
		draw_circle(p, 9.0, Color(1, 0.2, 0.2, 0.9))
