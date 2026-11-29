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
