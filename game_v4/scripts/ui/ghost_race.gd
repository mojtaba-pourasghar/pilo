class_name GhostRace
extends CanvasLayer
## TASK_21 group 4: the ghost race window, exactly art_in/ui_v4/ghost_race_v4.png (1680x944): the player's hero on the left plinth, the painted
## ghost on the right, the opponent's display name on the plate between them (from the fixed list - rule 4: no free chat or names), the
## gold lightning button (start) and the blue X (close). The race mode itself does not exist yet (the ghost of another player's best run needs
## the server; offline it would be a made-up ghost - comms/DECISION_QUEUE), so the lightning button says "soon".

signal closed

const SIZE := Vector2(1680, 944)
const NAMES := ["gr_n_1", "gr_n_2", "gr_n_3"]

var _s: Control


func _ready() -> void:
	layer = 42
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	UI.picture(_s, load("res://art/ui/g4/ghost_bg.png"), Rect2(Vector2.ZERO, SIZE))
	UI.topbar(_s)
	var holder := Node2D.new()
	holder.position = Vector2(545, 575)
	_s.add_child(holder)
	var rig := ArsamRig.new()
	rig.call("set_base_scale", 0.36)
	holder.add_child(rig)
	UI.text(_s, Strings.t(NAMES[randi() % NAMES.size()]), Rect2(690, 372, 305, 56), 32, Color("fff3d0"), 6)
	UI.hot(_s, Rect2(55, 25, 120, 120), _close)
	UI.hot(_s, Rect2(1505, 20, 120, 120), func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	UI.hot(_s, Rect2(650, 610, 250, 110), func(): UI.toast(_s, Strings.t("ui_soon")))
	UI.hot(_s, Rect2(945, 620, 105, 105), _close)


func _close() -> void:
	closed.emit()
	queue_free()
