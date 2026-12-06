class_name Loadout
extends CanvasLayer
## TASK_21 group 4: the hero / companion choice, exactly art_in/ui_v4/loadout_v4.png (1680x944): the hero's card on the left (Arsam, the live
## puppet standing on the card; his name on the plate under it), four companion medallions (the fox Pilo is open, three are locked), the
## description plate, the big play button. Back = close, gear = settings, the plates on top show the real coins / diamonds. Text only from
## strings_fa.json. The three locked medallions stay locked (their companions come in later chapters); tapping one says so.

signal closed

const SIZE := Vector2(1680, 944)
const MEDAL := [Vector2(768, 348), Vector2(993, 348), Vector2(1210, 348), Vector2(1428, 348)]

var _s: Control
var _sel := 0


func _ready() -> void:
	layer = 42
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	UI.picture(_s, load("res://art/ui/g4/loadout_bg.png"), Rect2(Vector2.ZERO, SIZE))
	UI.topbar(_s)
	# the hero on his card (a live puppet; its feet at the card's floor)
	var holder := Node2D.new()
	holder.position = Vector2(398, 650)
	_s.add_child(holder)
	var rig := ArsamRig.new()
	rig.call("set_base_scale", 0.62)
	holder.add_child(rig)
	UI.text(_s, Profile.hero_name(), Rect2(225, 735, 350, 70), 40, Color("fff3d0"), 8)
	var desc := UI.text(_s, Strings.t("ld_fox_desc"), Rect2(700, 495, 790, 165), 32, Color("fff3d0"), 6)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sel := UI.ring(_s, MEDAL[0], 100.0, Color("ffe27a"), 6)
	var tw := sel.create_tween().set_loops()
	tw.tween_property(sel, "modulate:a", 0.45, 0.8)
	tw.tween_property(sel, "modulate:a", 1.0, 0.8)
	for i in 4:
		UI.hot(_s, Rect2(MEDAL[i] - Vector2(95, 95), Vector2(190, 190)), _pick.bind(i, desc, sel))
	UI.hot(_s, Rect2(55, 25, 120, 120), _close)
	UI.hot(_s, Rect2(1505, 20, 120, 120), func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	var play := UI.hot(_s, Rect2(815, 725, 480, 150), _play)
	play.button_down.connect(func(): play.modulate = Color(0.8, 0.8, 0.8))
	play.button_up.connect(func(): play.modulate = Color.WHITE)


func _pick(i: int, desc: Label, sel: Panel) -> void:
	if i == 0:
		_sel = 0
		desc.text = Strings.t("ld_fox_desc")
		sel.position = MEDAL[0] - Vector2(100, 100)
	else:
		UI.toast(_s, Strings.t("ld_locked"))
		desc.text = Strings.t("ld_locked_desc")


func _play() -> void:
	get_tree().change_scene_to_file(Flow.MAP)


func _close() -> void:
	closed.emit()
	queue_free()
