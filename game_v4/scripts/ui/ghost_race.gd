class_name GhostRace
extends CanvasLayer
## TASK_21 group 4: the ghost race window in the V4 kit (TASK_29), the owner's layout kept: the player's hero on the left card, a
## ghost (a pale copy of the puppet) on the right, the opponent's display name between them (from the fixed list - rule 4: no free
## chat or names), the start button and the close button. The race mode itself does not exist yet (comms/DECISION_QUEUE), so
## start says "soon".

signal closed

const SIZE := Vector2(1680, 944)
const NAMES := ["gr_n_1", "gr_n_2", "gr_n_3"]

var _s: Control


func _ready() -> void:
	layer = 42
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.backdrop(_s, SIZE, 0.75)
	V4.topbar(_s, self, _close)
	V4.frame(_s, Rect2(430, 180, 820, 640), "f_wide")
	for side in 2:
		var x := 545.0 if side == 0 else 1135.0
		V4.frame(_s, Rect2(x - 105, 250, 210, 380), "f_arch", 0.85)
		V4.glow(_s, Vector2(x, 560), 260.0, 0.45)
		var holder := Node2D.new()
		holder.position = Vector2(x, 584)
		_s.add_child(holder)
		var rig := ArsamRig.new()
		rig.call("set_base_scale", 0.34)
		rig.on_floor = true
		rig.facing = 1.0 if side == 0 else -1.0
		holder.add_child(rig)
		for part in ["wing_c", "wing_l", "wing_r"]:
			if rig.bones.has(part):
				(rig.bones[part] as Node2D).visible = false
		if side == 1:                                   # the other runner is only a ghost of light
			holder.modulate = Color(0.55, 0.85, 1.3, 0.6)
			var tw := holder.create_tween().set_loops()
			tw.tween_property(holder, "position:y", 570.0, 1.1).set_trans(Tween.TRANS_SINE)
			tw.tween_property(holder, "position:y", 584.0, 1.1).set_trans(Tween.TRANS_SINE)
	V4.plate(_s, Rect2(680, 362, 320, 76))
	UI.text(_s, Strings.t(NAMES[randi() % NAMES.size()]), Rect2(690, 372, 305, 56), 32, Color("fff3d0"), 6)
	var go := V4.button(_s, "b_pill_m", Vector2(776, 704), 270.0, "i_play", func(): UI.toast(_s, Strings.t("ui_soon")))
	V4.pulse(go)
	V4.button(_s, "f_close", Vector2(1000, 704), 118.0, "", _close)


func _close() -> void:
	closed.emit()
	queue_free()
