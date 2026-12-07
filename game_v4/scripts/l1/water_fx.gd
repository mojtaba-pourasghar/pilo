class_name WaterFx
extends RefCounted
## TASK_27 row 8: the small things water does - a splash with spreading rings, drops running off a swimmer who got out, and the
## bubbles of the breath rising to the surface. Everything is drawn from soft round dots (no painted boxes).


static func _dot(parent: Node, at: Vector2, size: float, col: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = BowShot._soft_dot()
	s.scale = Vector2.ONE * (size / 64.0)          # the dot fades out toward its edge: drawn twice its seen size
	s.modulate = col
	s.z_index = 20
	parent.add_child(s)
	s.global_position = at
	return s


static func splash(level: Node, at: Vector2, k: float) -> void:
	if level == null or not level.is_inside_tree():
		return
	for i in int(14 * k) + 6:
		var d := _dot(level, at + Vector2(randf_range(-26, 26), 0), randf_range(6.0, 13.0), Color(0.86, 0.97, 1.0, 0.95))
		var to := at + Vector2(randf_range(-90, 90) * k, 6.0)
		var up := randf_range(40.0, 130.0) * k
		var from := d.global_position
		var tw := d.create_tween()
		tw.tween_method(func(u: float): d.global_position = from.lerp(to, u) + Vector2(0, -sin(u * PI) * up), 0.0, 1.0, randf_range(0.4, 0.7))
		tw.parallel().tween_property(d, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
		tw.tween_callback(d.queue_free)
	for j in 2:
		var ring := Ring.new()
		ring.z_index = 8
		ring.delay = j * 0.18
		ring.reach = 120.0 * k + j * 20.0
		level.add_child(ring)
		ring.global_position = at
	Snd.play("dew", -10.0)


static func drop(level: Node, at: Vector2) -> void:
	if level == null:
		return
	var d := _dot(level, at, 7.0, Color(0.8, 0.95, 1.0, 0.9))
	var tw := d.create_tween()
	tw.tween_property(d, "global_position:y", at.y + randf_range(60.0, 120.0), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(d, "modulate:a", 0.0, 0.12)
	tw.tween_callback(d.queue_free)


static func breath(level: Node, at: Vector2, surface_y: float) -> void:
	if level == null:
		return
	for i in 4:
		var b := Bubble.new()
		b.z_index = 9
		b.r = randf_range(3.0, 6.5)
		b.top = surface_y + 6.0
		b.delay = i * 0.12
		level.add_child(b)
		b.global_position = at + Vector2(randf_range(-6, 6), randf_range(-4, 4))


class Bubble extends Node2D:
	var r := 5.0
	var top := 0.0
	var delay := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		visible = _t > delay
		if not visible:
			return
		position.y -= (55.0 + r * 6.0) * delta
		position.x += sin(_t * 7.0 + r) * 14.0 * delta
		if global_position.y < top or _t > 6.0:
			queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, r, Color(0.8, 0.96, 1.0, 0.30))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 16, Color(0.95, 1.0, 1.0, 0.85), 1.3, true)
		draw_circle(Vector2(-r * 0.35, -r * 0.35), r * 0.24, Color(1, 1, 1, 0.9))


class Ring extends Node2D:
	var reach := 100.0
	var delay := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > delay + 0.8:
			queue_free()

	func _draw() -> void:
		var u := (_t - delay) / 0.8
		if u < 0.0 or u > 1.0:
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))          # a ring lying on the water
		draw_arc(Vector2.ZERO, 14.0 + reach * sqrt(u), 0.0, TAU, 40, Color(0.92, 1.0, 1.0, 0.75 * (1.0 - u)), 5.0 * (1.0 - u) + 2.0, true)
