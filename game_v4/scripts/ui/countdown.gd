class_name Countdown
extends CanvasLayer
## TASK_27 row 2: 3 - 2 - 1 - go before a level the player starts (map, again, next, restart). The world waits; a tap does not skip.

const STEP := 0.72
const SETTLE := 0.8                  ## the world runs behind a veil first, so the camera is in its place when it stops

var _label: Label
var _ring: Node2D
var _gear: Sprite2D
var _t := -SETTLE
var _i := -1
var _veil: ColorRect


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	var view := get_viewport().get_visible_rect().size
	_veil = ColorRect.new()
	_veil.color = Color(0.05, 0.09, 0.2, 1.0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	_ring = Node2D.new()
	_ring.position = view * 0.5
	add_child(_ring)
	var glow := _sprite("orb", 560.0)
	glow.material = V4.additive()
	_gear = _sprite("g_ring", 330.0)
	_label = Label.new()
	_label.size = Vector2(520, 260)
	_label.position = view * 0.5 - _label.size * 0.5
	_label.pivot_offset = _label.size * 0.5
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 150)
	_label.add_theme_color_override("font_color", Color("ffe7a3"))
	GameFont.style(_label, "title")
	_label.add_theme_color_override("font_outline_color", Color("4a2c12"))
	add_child(_label)
	_ring.visible = false


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)               # the first frame of a level is long: it must not eat the "3"
	_veil.color.a = lerpf(0.28, 1.0, clampf(-_t / (SETTLE * 0.5), 0.0, 1.0))
	if _t < 0.0:
		return
	if _i < 0:
		get_tree().paused = true
		_ring.visible = true
	var i := int(_t / STEP)
	if i != _i:
		_i = i
		if i >= 4:
			get_tree().paused = false
			queue_free()
			return
		_label.text = [UI.fa(3), UI.fa(2), UI.fa(1), Strings.t("count_go")][i]
		Snd.play("dew", -6.0)
	var u := fmod(_t, STEP) / STEP
	_label.scale = Vector2.ONE * (1.0 + 0.45 * (1.0 - smoothstep(0.0, 0.3, u)))
	_label.modulate.a = smoothstep(0.0, 0.1, u) * (1.0 - 0.8 * smoothstep(0.8, 1.0, u))
	_gear.rotation = (float(_i) + ease(u, -2.0)) * TAU / 8.0          # the clockwork steps on with every count
	_gear.scale = Vector2.ONE * (330.0 / _gear.texture.get_width()) * (1.0 + 0.1 * (1.0 - smoothstep(0.0, 0.3, u)))


func _sprite(name: String, width: float) -> Sprite2D:
	var p := Sprite2D.new()
	p.texture = V4.tex(name)
	p.scale = Vector2.ONE * (width / p.texture.get_width())
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ring.add_child(p)
	return p
