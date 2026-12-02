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
	return true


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


func set_angle(part: String, angle: float) -> void:
	if bones.has(part):
		(bones[part] as Node2D).rotation = rest[part] + angle


func angle_of(part: String) -> float:
	return (bones[part] as Node2D).rotation - float(rest[part])


## The boot never turns more than BOOT_LIM against the shin (its mouth must keep covering the end of the trouser leg).
const BOOT_LIM := 0.436            ## 25 deg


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
