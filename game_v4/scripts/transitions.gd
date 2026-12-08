class_name ZoneMouth
extends Node2D
## A real passage between two environments (TASK_16 C, TASK_20): a painted GATE (art/env_gates/<gate>_{left,right,lintel}.png,
## cut from art_in/ch01/env/transition_gates_v1.png by tools/cut_gates.py) stands in FRONT of the screen at every zone border,
## with a soft shade behind it. The painted world behind cross-fades while the gate passes, under a light dusk
## (WorldLayers dip, ~±240 px around the border); the sky/far layers are shared by all environments.
## Gates: tree (a hollow trunk) and roots (a twisted-root tunnel) lead INTO the cave (envB), rune stone and rock+mushrooms lead
## OUT of it into the open. Old world uses tree/stone, new world roots/rock.
## bx: the border x; gy: the ground of the main way there; gate: tree|roots|stone|rock

var bx := 0.0
var gy := 0.0
var gate := "tree"
var dark := false                        ## into a dark place (colder rock behind the gate)
var slot := 140.0                        ## half width of the opening (the painted pillars stand beside it)
const GATE_H := 433.0


func _ready() -> void:
	z_index = 25
	# TASK_30: no slab and no straight edge — only a soft shade behind the arch, so the gate sits in the world it stands in
	var tint := Color(0.04, 0.05, 0.09) if dark else Color(0.07, 0.1, 0.07)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(tint, 0.62), Color(tint, 0.4), Color(tint, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var shade := Sprite2D.new()
	shade.texture = t
	shade.position = Vector2(bx, gy - GATE_H * 0.5)
	shade.scale = Vector2((slot + 330.0) * 2.0, GATE_H * 1.9) / 256.0
	add_child(shade)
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
