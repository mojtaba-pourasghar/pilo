class_name Seat
extends RefCounted
## TASK_28 A1: seats a painted thing into the ground by its VISIBLE foot (the lowest opaque pixels of its picture, wherever the
## transparent margin, the slope or the lean put them) and gives it a soft contact shadow of the width of that foot.

const FOOT := 12.0               ## the foot = what lies within this of the lowest point (wider than the check looks)
const DEEPEST := 22.0            ## never pushed in more than this

static var _profiles := {}


## columns of the picture: [x, lowest opaque row + 1] every 3 px
static func profile(t: Texture2D) -> PackedVector2Array:
	var id := t.get_instance_id()
	if not _profiles.has(id):
		var out := PackedVector2Array()
		var im := t.get_image()
		if im != null:
			if im.is_compressed():
				im.decompress()
			for x in range(0, im.get_width(), 3):
				for y in range(im.get_height() - 1, -1, -1):
					if im.get_pixel(x, y).a > 0.07:
						out.append(Vector2(x, y + 1))
						break
		_profiles[id] = out
	return _profiles[id]


static func body_sprite(n: Node) -> Sprite2D:
	for c in n.get_children():
		if c is Sprite2D and c.texture != null and c.visible and not c.centered \
				and not (c.material is CanvasItemMaterial and c.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD):
			return c
	return null


## call after `n` is in the tree. surface_y: the walking line of a branch it stands on, or INF for the ground.
static func seat(level: Node, n: Node2D, branch_y := INF) -> void:
	var sp := body_sprite(n)
	if sp == null:
		return
	var rise := 0.0 if branch_y != INF else Scenery.surface_rise(true)
	var pts: PackedVector2Array = PackedVector2Array()
	var xf := sp.global_transform
	for p in profile(sp.texture):
		pts.append(xf * (sp.offset + p))
	if pts.is_empty():
		return
	var low := -INF
	for p in pts:
		low = maxf(low, p.y)
	var gap := -INF
	var x0 := INF
	var x1 := -INF
	for p in pts:
		if p.y < low - FOOT:
			continue
		x0 = minf(x0, p.x)
		x1 = maxf(x1, p.x)
		var walk: float = branch_y
		if walk == INF:
			walk = level.call("snap_y", p.x, n.global_position.y)
			if absf(walk - n.global_position.y) >= 69.0:
				continue
		gap = maxf(gap, (walk - rise) - p.y)
	if gap == -INF:
		return
	# on a slope a thing is bedded a little deeper: its round uphill edge must not show daylight under it
	var tilt := 0.0
	if branch_y == INF:
		tilt = minf(absf(float(level.call("snap_y", x1, n.global_position.y)) - float(level.call("snap_y", x0, n.global_position.y))) * 0.3, 10.0)
	var down := clampf(gap + 1.0 + tilt, 0.0, DEEPEST)  # the air under the highest part of the foot is closed
	var deepest_in := low - ((branch_y if branch_y != INF else float(level.call("snap_y", (x0 + x1) * 0.5, n.global_position.y))) - rise)
	if deepest_in + down < 4.0:
		down = clampf(4.0 - deepest_in, 0.0, DEEPEST)   # and the foot is really IN the ground
	n.position.y += down
	add_shadow(n, Vector2((x0 + x1) * 0.5 - n.global_position.x, low - n.global_position.y + down - 3.0), x1 - x0)


static func add_shadow(n: Node2D, at: Vector2, width: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "contact_shadow"
	s.texture = BowShot._soft_dot()
	var w := clampf(width * 1.3, 46.0, 280.0)
	s.scale = Vector2(w, clampf(w * 0.16, 12.0, 30.0)) / float(s.texture.get_width())
	s.position = at
	s.modulate = Color(0.02, 0.06, 0.04, 0.5)
	s.show_behind_parent = true
	n.add_child(s)
	n.move_child(s, 0)
	return s


## the shadow under a walking body (hero, creature): it stays on the floor and fades as the body leaves it
class Walker extends Sprite2D:
	var level: Node
	var body: Node2D
	var width := 70.0

	func _ready() -> void:
		name = "contact_shadow"
		texture = BowShot._soft_dot()
		z_index = 1
		scale = Vector2(width, width * 0.2) / float(texture.get_width())
		modulate = Color(0.02, 0.06, 0.04, 0.0)

	func _process(_delta: float) -> void:
		if not is_instance_valid(body):
			queue_free()
			return
		var p := body.global_position
		var floor_y: float = p.y if body is CharacterBody2D and (body as CharacterBody2D).is_on_floor() else float(level.call("floor_below", p.x, p.y - 12.0))
		var high := floor_y - p.y
		visible = body.visible and floor_y < INF and high < 220.0
		if visible:
			global_position = Vector2(p.x, floor_y - 2.0)
			modulate.a = 0.45 * clampf(1.0 - high / 220.0, 0.0, 1.0)
