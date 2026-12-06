class_name NameEntry
extends CanvasLayer
## The hero's name, first launch (menu -> Play when no name is saved yet), exactly art_in/ui_v4/name_entry_v4.png: the arch frame with
## the hero, a plate with the chosen name, three round name buttons (a fixed list: no free typing, rule 4; default the first, "آرسام"),
## the gold check. Names come from strings_fa.json (name_opt_*). `done` is emitted after the check.

signal done

const SIZE := Vector2(1680, 944)
const C := [Vector2(838, 518), Vector2(990, 518), Vector2(1142, 518)]

var _sel := 0
var _plate: Label
var _ring: Panel
var _labels: Array = []


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s := UI.stage(self, SIZE)
	s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	UI.picture(s, load("res://art/ui/g2/name_entry_bg.png"), Rect2(Vector2.ZERO, SIZE))
	UI.topbar(s)
	# the hero in the arch frame (his part rig, standing)
	var holder := Node2D.new()
	holder.position = Vector2(600, 672)
	holder.scale = Vector2(0.38, 0.38)
	s.add_child(holder)
	var rig := PartRig.new()
	holder.add_child(rig)
	rig.build("arsam")
	for w in ["wing_c", "wing_l", "wing_r"]:
		if rig.bones.has(w):
			(rig.bones[w] as Node2D).visible = false      # no glider in the portrait
	_plate = UI.text(s, "", Rect2(765, 350, 450, 74), 44, Color("fff3d0"), 8)
	for i in 3:
		_labels.append(UI.text(s, Strings.raw(Profile.OPTIONS[i]), Rect2(C[i] - Vector2(60, 40), Vector2(120, 80)), 26, Color("fff3d0"), 6))
		UI.hot(s, Rect2(C[i] - Vector2(64, 64), Vector2(128, 128)), _pick.bind(i))
	_ring = UI.ring(s, C[0], 66.0)
	UI.hot(s, Rect2(908, 600, 146, 146), _ok)
	_pick(0)


func _pick(i: int) -> void:
	_sel = i
	_plate.text = Strings.raw(Profile.OPTIONS[i])
	_ring.position = C[i] - Vector2(66, 66)


func _ok() -> void:
	Profile.set_name(Strings.raw(Profile.OPTIONS[_sel]))
	done.emit()
	queue_free()
