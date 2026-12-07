class_name ZoneMouth
extends Node2D
## A real passage between two environments (TASK_16 C, TASK_20): a painted GATE (art/env_gates/<gate>_{left,right,lintel}.png,
## cut from art_in/ch01/env/transition_gates_v1.png by tools/cut_gates.py) stands in FRONT of the screen at every zone border,
## with a dark mass of rock/roots behind it. The painted world behind changes only while this mass and the darkening
## (WorldLayers dip, ~±240 px around the border) cover it; the sky/far layers are shared by all environments.
## Gates: tree (a hollow trunk) and roots (a twisted-root tunnel) lead INTO the cave (envB), rune stone and rock+mushrooms lead
## OUT of it into the open. Old world uses tree/stone, new world roots/rock.
## bx: the border x; gy: the ground of the main way there; gate: tree|roots|stone|rock

var bx := 0.0
var gy := 0.0
var gate := "tree"
var dark := false                        ## into a dark place (colder rock behind the gate)
var slot := 175.0                        ## half width of the opening (the painted pillars stand beside it)
const GATE_H := 433.0


func _ready() -> void:
	z_index = 25
	var rock: Texture2D = load("res://art/ground/%s_rock.png" % ("new" if gate in ["roots", "rock"] else "old"))
	var top := gy - GATE_H + 30.0
	var bot := gy + 8.0                   # the mass ends at the floor: below it the painted ground stays (no black blocks)
	var half := slot + 170.0
	var tint := Color(0.3, 0.33, 0.36) if dark else Color(0.42, 0.45, 0.38)
	# the mass behind the pillars: from the lintel down, with a long fade upward so it reads as a shadowed hillside, not a slab
	var outer := PackedVector2Array([Vector2(bx - half, top), Vector2(bx + half, top), Vector2(bx + half, bot), Vector2(bx - half, bot)])
	var arch := PackedVector2Array([Vector2(bx - slot, bot + 10.0), Vector2(bx - slot, top + 150.0)])
	for i in 11:
		var a := PI + PI * float(i) / 10.0
		arch.append(Vector2(bx + cos(a) * slot, top + 150.0 + sin(a) * 150.0))
	arch.append(Vector2(bx + slot, top + 150.0))
	arch.append(Vector2(bx + slot, bot + 10.0))
	for p in Geometry2D.clip_polygons(outer, arch):
		var poly := Polygon2D.new()
		poly.polygon = p
		poly.texture = rock
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var uv := PackedVector2Array()
		for q in p:
			uv.append(q / 1.4)
		poly.uv = uv
		poly.color = tint
		add_child(poly)
	# its sides melt away too: from a high road no straight edge shows against the sky
	var shade := Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5)
	var xs := [bx - half - 220.0, bx - half + 130.0, bx + half - 130.0, bx + half + 220.0]
	for i in 3:
		var al := 0.85 if i > 0 else 0.0
		var ar := 0.85 if i < 2 else 0.0
		var fade := Polygon2D.new()
		fade.polygon = PackedVector2Array([Vector2(xs[i], top - 650.0), Vector2(xs[i + 1], top - 650.0), Vector2(xs[i + 1], top + 2.0), Vector2(xs[i], top + 2.0)])
		fade.vertex_colors = PackedColorArray([Color(shade, 0.0), Color(shade, 0.0), Color(shade, ar), Color(shade, al)])
		add_child(fade)
	# the painted gate: two pillars (their inner edges on the opening) and the lintel across them
	var left := _piece("%s_left" % gate)
	var right := _piece("%s_right" % gate)
	var lintel := _piece("%s_lintel" % gate)
	var pillar_top := gy - GATE_H + 15.0
	left.position = Vector2(bx - slot - left.texture.get_width() + 22.0, pillar_top)
	right.position = Vector2(bx + slot - 22.0, pillar_top)
	lintel.position = Vector2(bx - lintel.texture.get_width() * 0.5, pillar_top - 6.0)


func _piece(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://art/env_gates/%s.png" % n)
	s.centered = false
	add_child(s)
	return s
