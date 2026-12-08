class_name ParentGate
extends CanvasLayer
## The simple parent gate before a purchase (CLAUDE.md rule 7), in the V4 kit (TASK_29), the owner's layout kept: a lock on top, a
## plate with the question (a two-step sum a parent solves quickly: a x b + c), 12 round keys (digits, erase, clear), a gold check and a
## close button. The design has no text; everything written comes from strings_fa.json. Right answer -> `confirmed`; X -> just closes.
## Usage: ParentGate.ask(host_node, func(): ...)  (payments/ads themselves are still "soon").

signal confirmed

const SIZE := Vector2(1680, 944)
const KEY_X := [658.0, 778.0, 898.0, 1020.0]
const KEY_Y := [438.0, 543.0, 650.0]
const KEY_R := 47.0

var _a := 7
var _b := 8
var _c := 9
var _typed := ""
var _q: Label
var _s: Control
var _busy := false


static func ask(host: Node, on_ok: Callable) -> ParentGate:
	var g := ParentGate.new()
	g.confirmed.connect(on_ok)
	host.add_child(g)
	return g


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_a = randi_range(6, 9)
	_b = randi_range(6, 9)
	_c = randi_range(2, 9)
	_s = UI.stage(self, SIZE)
	_s.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP
	V4.backdrop(_s, SIZE, 0.55)
	V4.frame(_s, Rect2(530, 220, 620, 640), "f_wide")
	V4.pulse(V4.pic(_s, "i_lock", Vector2(840, 196), 110.0), 0.06, 1.6)
	V4.plate(_s, Rect2(560, 286, 558, 88), "plate_wide")
	_q = UI.text(_s, "", Rect2(560, 288, 555, 82), 46, Color("fff3d0"), 8)
	_refresh()
	var labels := ["۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹", "۰", Strings.t("ui_erase"), Strings.t("ui_clear")]
	for i in 12:
		var c := Vector2(KEY_X[i % 4], KEY_Y[i / 4])
		V4.pic(_s, "b_blue", c, KEY_R * 2.35)
		var lbl := UI.text(_s, labels[i], Rect2(c - Vector2(KEY_R, KEY_R), Vector2(KEY_R, KEY_R) * 2.0), 44 if i < 10 else 30, Color.WHITE, 8)
		var flash := _flash(c, KEY_R)
		UI.hot(_s, Rect2(c - Vector2(KEY_R, KEY_R), Vector2(KEY_R, KEY_R) * 2.0), _key.bind(i, flash, lbl))
	V4.pic(_s, "b_pill_s", Vector2(715, 772), 240.0)
	V4.fit(_s, "g_check", Rect2(675, 736, 80, 72))
	V4.pic(_s, "f_close", Vector2(968, 772), 104.0)
	var ok := _flash(Vector2(715, 772), 0.0, Vector2(230, 100))
	UI.hot(_s, Rect2(600, 722, 230, 100), _check.bind(ok))
	var no := _flash(Vector2(968, 772), 0.0, Vector2(232, 100))
	UI.hot(_s, Rect2(852, 722, 232, 100), func():
		no.modulate.a = 0.4
		queue_free())


## A soft white press mark (a rounded panel, hidden until pressed).
func _flash(c: Vector2, r: float, size := Vector2.ZERO) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.35)
	var sz := size if size != Vector2.ZERO else Vector2(r, r) * 2.0
	sb.set_corner_radius_all(int(minf(sz.x, sz.y) * 0.5))
	p.add_theme_stylebox_override("panel", sb)
	p.position = c - sz * 0.5
	p.size = sz
	p.modulate.a = 0.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_s.add_child(p)
	return p


func _blink(p: Panel) -> void:
	p.modulate.a = 1.0
	p.create_tween().tween_property(p, "modulate:a", 0.0, 0.25)


func _refresh() -> void:
	_q.text = Strings.t("pg_question").replace("{a}", UI.fa(_a)).replace("{b}", UI.fa(_b)).replace("{c}", UI.fa(_c)).replace("{x}", UI.fa(int(_typed)) if _typed != "" else "؟")


func _key(i: int, flash: Panel, lbl: Label) -> void:
	if _busy:
		return
	_blink(flash)
	if i < 9:
		_typed += str(i + 1)
	elif i == 9:
		_typed += "0"
	elif i == 10:
		_typed = _typed.substr(0, _typed.length() - 1)
	else:
		_typed = ""
	_typed = _typed.substr(0, 3)
	_refresh()


func _check(flash: Panel) -> void:
	if _busy:
		return
	_blink(flash)
	if _typed != "" and int(_typed) == _a * _b + _c:
		_busy = true
		UI.toast(_s, Strings.t("pg_ok"))
		var tw := create_tween()
		tw.tween_interval(0.45)
		tw.tween_callback(func():
			confirmed.emit()
			queue_free())
	else:
		UI.toast(_s, Strings.t("pg_wrong"))
		_typed = ""
		_a = randi_range(6, 9)
		_b = randi_range(6, 9)
		_c = randi_range(2, 9)
		_refresh()
