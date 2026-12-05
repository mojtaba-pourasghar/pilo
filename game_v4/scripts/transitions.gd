class_name ZoneMouth
extends Node2D
## A real passage between two environments (TASK_16 item C): a dark rock wall with a slot (a cave mouth / a tunnel / a
## gate between the places) stands in FRONT of the screen at every zone border; the painted world behind changes only while
## this wall and a short darkening (WorldLayers) cover it. The path runs through the slot (the slot is as tall as the
## hero plus 230 px and goes down to the lower ways too).
## d: x (the border), y (the ground of the main way there), w (half width of the wall), slot (half width of the slot)

var bx := 0.0
var gy := 0.0
var half := 340.0
var slot := 135.0
var dark := false                        ## the way into a dark place (a cave): the lip is mossy rock, else a green arch


func _ready() -> void:
	z_index = 25
	var rock: Texture2D = load("res://art/ground/%s_rock.png" % ("new" if dark else "old"))
	var top := gy - 1700.0
	var bot := gy + 900.0
	var outer := PackedVector2Array([Vector2(bx - half, top), Vector2(bx + half, top), Vector2(bx + half, bot), Vector2(bx - half, bot)])
	# the slot: a rounded arch, 420 px tall over the ground
	var arch := PackedVector2Array()
	arch.append(Vector2(bx - slot, bot + 10.0))
	var arch_h := 430.0
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		arch.append(Vector2(bx + cos(a) * slot, gy - arch_h * 0.55 + sin(a) * arch_h * 0.55 - 0.0))
	arch.append(Vector2(bx + slot, bot + 10.0))
	var parts := Geometry2D.clip_polygons(outer, arch)
	for p in parts:
		var poly := Polygon2D.new()
		poly.polygon = p
		poly.texture = rock
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var uv := PackedVector2Array()
		for q in p:
			uv.append(q / 1.4)
		poly.uv = uv
		poly.color = Color(0.36, 0.4, 0.42) if dark else Color(0.55, 0.58, 0.5)
		add_child(poly)
	# the rim of the slot: moss on the lintel, a dark inner shadow
	var rim := Line2D.new()
	rim.points = arch.slice(1, arch.size() - 1)
	rim.width = 26.0
	rim.default_color = Color(0.1, 0.16, 0.12, 0.85) if dark else Color(0.26, 0.42, 0.18, 0.95)
	rim.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(rim)
	var moss := Line2D.new()
	moss.points = arch.slice(1, arch.size() - 1)
	moss.width = 10.0
	moss.default_color = Color(0.36, 0.55, 0.22, 0.9)
	add_child(moss)
	# vines hanging from the lintel
	for k in 5:
		var vx := bx - slot * 0.8 + slot * 1.6 * float(k) / 4.0
		var vy := gy - arch_h * (0.55 + 0.45 * sqrt(maxf(0.0, 1.0 - pow((vx - bx) / slot, 2.0))) * 0.9)
		var v := Line2D.new()
		v.points = PackedVector2Array([Vector2(vx, vy), Vector2(vx + 6.0, vy + 60.0 + 30.0 * float(k % 3)), Vector2(vx - 4.0, vy + 120.0 + 40.0 * float(k % 2))])
		v.width = 7.0
		v.default_color = Color(0.2, 0.4, 0.2, 0.9)
		add_child(v)
