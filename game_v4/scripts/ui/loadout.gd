class_name Loadout
extends CanvasLayer
## TASK_21 group 4: the hero / companion choice, in the V4 kit (TASK_29), the owner's layout kept: the hero's card on the left (the
## live puppet; his name on the plate under it), four companion medallions (the fox Pilo is open, three are locked), the
## description frame, the big play button. Back = close, gear = settings. Text only from strings_fa.json.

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
	V4.backdrop(_s, SIZE, 0.85)
	V4.topbar(_s, self, _close)
	V4.frame(_s, Rect2(205, 130, 390, 590), "f_arch")
	V4.glow(_s, Vector2(398, 470), 480.0, 0.35)
	# the hero on his card (a live puppet; its feet at the card's floor)
	var holder := Node2D.new()
	holder.position = Vector2(398, 650)
	_s.add_child(holder)
	var rig := ArsamRig.new()
	rig.call("set_base_scale", 0.52)
	rig.on_floor = true
	holder.add_child(rig)
	for p in ["wing_c", "wing_l", "wing_r"]:
		if rig.bones.has(p):
			(rig.bones[p] as Node2D).visible = false
	V4.plate(_s, Rect2(220, 730, 360, 82))
	UI.text(_s, Profile.hero_name(), Rect2(225, 730, 350, 82), 40, Color("fff3d0"), 8)
	V4.frame(_s, Rect2(680, 478, 830, 200), "f_wide", 0.72)
	var desc := UI.text(_s, Strings.t("ld_fox_desc"), Rect2(722, 502, 746, 152), 32, Color("fff3d0"), 6)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sel := V4.chosen(_s, MEDAL[0], 252.0)
	for i in 4:
		var medal := V4.button(_s, "b_orange" if i == 0 else "b_blue", MEDAL[i], 196.0, "", _pick.bind(i, desc, sel), "", 40, 0.2 * i)
		if i == 0:
			var face: Texture2D = Props.ap("fox_face")
			var f := UI.picture(medal, face, Rect2(medal.size * 0.5 - Vector2(66, 66), Vector2(132, 132)))
			f.pivot_offset = Vector2(66, 66)
			V4.pulse(f, 0.06, 1.8)
		else:
			medal.modulate = Color(0.7, 0.72, 0.82)
			V4.fit(medal, "i_lock", Rect2(medal.size * 0.5 - Vector2(46, 50), Vector2(92, 100)))
	var play := V4.button(_s, "b_pill_l", Vector2(1055, 800), 440.0, "i_play", _play, Strings.t("menu_play"), 56)
	V4.pulse(play, 0.035)


func _pick(i: int, desc: Label, sel: Control) -> void:
	if i == 0:
		_sel = 0
		desc.text = Strings.t("ld_fox_desc")
		sel.position = MEDAL[0] - sel.size * 0.5
	else:
		UI.toast(_s, Strings.t("ld_locked"))
		desc.text = Strings.t("ld_locked_desc")


func _play() -> void:
	get_tree().change_scene_to_file(Flow.MAP)


func _close() -> void:
	closed.emit()
	queue_free()
