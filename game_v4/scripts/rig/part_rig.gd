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


func build(who_name: String) -> bool:
	for c in get_children():
		c.queue_free()
		remove_child(c)
	bones.clear()
	sprites.clear()
	rest.clear()
	pivots.clear()
	base_pos.clear()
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
		var parent_pivot := Vector2.ZERO
		if p.parent != null:
			var pp: Dictionary = parts[p.parent]
			parent_pivot = Vector2(pp.pivot[0], pp.pivot[1])
			(bones[p.parent] as Node2D).add_child(bone)
			bone.position = Vector2(p.at[0], p.at[1]) - parent_pivot
		else:
			add_child(bone)
			bone.position = Vector2(p.at[0], p.at[1])
		rest[n] = float(p.rest_rot)
		pivots[n] = Vector2(p.pivot[0], p.pivot[1])
		base_pos[n] = bone.position
		bone.rotation = rest[n]
		bones[n] = bone
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture = load(String(p.file))
		sprite.position = -pivots[n]
		sprite.z_index = int(p.z)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bone.add_child(sprite)
		sprites[n] = sprite
	return true


func set_angle(part: String, angle: float) -> void:
	if bones.has(part):
		(bones[part] as Node2D).rotation = rest[part] + angle


func angle_of(part: String) -> float:
	return (bones[part] as Node2D).rotation - float(rest[part])


## Lowest point (rig space) of a point given in a part's own picture pixels.
func rig_point(part: String, local_px: Vector2) -> Vector2:
	return to_local((bones[part] as Node2D).to_global(local_px - pivots[part]))


func _draw() -> void:
	if not show_pivots:
		return
	for n in bones:
		var p := to_local((bones[n] as Node2D).global_position)
		draw_circle(p, 9.0, Color(1, 0.2, 0.2, 0.9))
