extends Control
## A soft glass arrow at the edge of the screen that points at the target (the time key, then the gate) when the player
## has not moved on for ~10 s (TASK_16 item D3).
var target: Node2D
var level: Node2D
var shown := false
var _t := 0.0


func _ready() -> void:
	size = get_viewport_rect().size
	modulate.a = 0.0


func _process(delta: float) -> void:
	_t += delta
	modulate.a = move_toward(modulate.a, 1.0 if shown else 0.0, delta * 2.5)
	queue_redraw()


func _draw() -> void:
	if target == null or not is_instance_valid(target) or level == null:
		return
	var view := get_viewport_rect().size
	var sp: Vector2 = get_viewport().get_canvas_transform() * target.global_position
	var c := view * 0.5
	var dir := (sp - c)
	if dir.length() < 1.0:
		return
	# the point on the screen edge (inset) toward the target
	var half := view * 0.5 - Vector2(70, 120)
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	var p := c + dir * minf(k, 1.0)
	var on_screen: bool = absf(sp.x - c.x) < half.x and absf(sp.y - c.y) < half.y
	if on_screen:
		p = sp + Vector2(0, -110.0 + sin(_t * 4.0) * 8.0)
		dir = Vector2(0, 1)
	var a := dir.angle()
	var bob := sin(_t * 4.0) * 6.0
	var pts := PackedVector2Array([Vector2(36, 0), Vector2(-14, -28), Vector2(-4, 0), Vector2(-14, 28)])
	var xf := Transform2D(a, p + Vector2.from_angle(a) * bob)
	var poly := PackedVector2Array()
	for q in pts:
		poly.append(xf * q)
	draw_colored_polygon(poly, Color(1.0, 0.92, 0.55, 0.8))
	poly.append(poly[0])
	draw_polyline(poly, Color(1, 1, 1, 0.9), 3.0)
