class_name NameEntry
extends CanvasLayer
## The hero's name, first launch (menu -> Play when no name is saved yet), in the V4 kit (TASK_29), the owner's layout kept: the arch frame with
## the hero, a plate with the chosen name, three round name buttons (a fixed list: no free typing, rule 4; default the first, "آرسام"),
## the gold check. Names come from strings_fa.json (name_opt_*). `done` is emitted after the check.

signal done

const SIZE := Vector2(1680, 944)
const C := [Vector2(838, 518), Vector2(990, 518), Vector2(1142, 518)]

var _sel := 0
var _plate: Label
var _ring: Control
var _labels: Array = []


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s := UI.stage(self, SIZE)
	s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.backdrop(s, SIZE, 0.75)
	V4.topbar(s, self, func(): queue_free())
	V4.frame(s, Rect2(470, 170, 760, 640), "f_wide")
	V4.frame(s, Rect2(495, 270, 215, 440), "f_arch", 0.85)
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
	V4.plate(s, Rect2(765, 344, 450, 86))
	_plate = UI.text(s, "", Rect2(765, 350, 450, 74), 44, Color("fff3d0"), 8)
	_ring = V4.chosen(s, C[0], 172.0)
	for i in 3:
		V4.button(s, ["b_teal", "b_blue", "b_purple"][i], C[i], 134.0, "", _pick.bind(i), "", 40, 0.2 * i)
		_labels.append(UI.text(s, Strings.raw(Profile.OPTIONS[i]), Rect2(C[i] - Vector2(60, 40), Vector2(120, 80)), 26, Color("fff3d0"), 6))
	var ok := V4.button(s, "b_green", Vector2(981, 676), 160.0, "g_check", _ok)
	V4.pulse(ok)
	_pick(0)


func _pick(i: int) -> void:
	_sel = i
	_plate.text = Strings.raw(Profile.OPTIONS[i])
	_ring.position = C[i] - _ring.size * 0.5


func _ok() -> void:
	Profile.set_name(Strings.raw(Profile.OPTIONS[_sel]))
	done.emit()
	queue_free()
