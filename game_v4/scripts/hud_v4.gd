class_name HudV4
extends Control
## The HUD of the approved design art_in/ui_v4/hud_v4.png (TASK_18). The pieces are cut from the design (tools/cut_hud.py ->
## art/ui/hud/*.png, positions in data/ui_hud.json, design size 1680x944); the game draws what changes: hearts, the progress
## fill and marker, the keys, the arrows (ammo), the numbers, the cooldown rings and the icon of the fire button.
##   top left   pause + 5 hearts          top centre  progress + the two time keys (blue, orange)   top right  coins, dew
##   bottom left  the companion button + the ammo bar     bottom right  fire (the bow / the hammer), jump, skill
## TASK_29: per hero - the old man has the hammer and the cloak and no arrow bar, Arsam the bow; the companion only when there
## is one; the hammer and bow pictures are the V4 icons.
## The fire / jump / skill / companion buttons are touch rects handled here BEFORE the finger control (a finger on a button
## never moves the hero; the other finger keeps moving him). No joystick. Texts only from strings_fa.json.

var level: Node2D
var hero: HeroBody
var k := 0.0:                         ## the progress 0..1 (the level sets it)
	set(v):
		k = v
var hud_dew: Label
var hud_coins: Label
var s := 1.0
var _tex := {}
var _lay := {}
var _rects := {}                      ## button name -> Rect2 (screen)
var _skill_cd := 0.0
var _comp_cd := 0.0
var _press := {}                      ## button name -> seconds of the press flash
var _empty_t := 0.0
var _fingers := {}                    ## touch index -> button name
const SKILL_CD := 8.0
const COMP_CD := 4.0          ## (the real cooldown is the stage's: read from the companion)
const BASE := {"heart": Vector2(158, 28), "key_blue": Vector2(708, 74), "key_orange": Vector2(708, 74), "arrow": Vector2(228, 770),
	"fire_icon_bow": Vector2(1414, 668), "progress_marker": Vector2(578, 26)}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := get_viewport_rect().size
	size = view
	var f := FileAccess.open("res://data/ui_hud.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	s = view.x / float(d.design[0])
	_lay = d.pieces
	for n in _lay:
		_tex[n] = load("res://art/ui/hud/%s.png" % n)
	# kept here: a picture loaded only inside _draw is freed before it reaches the screen (a white square)
	_tex["i_bow"] = V4.tex("i_bow")
	_tex["i_hammer"] = V4.tex("i_hammer")
	_tex["plate_s"] = V4.tex("plate_s")     # (the quiver's plate: white in level 2, where nothing else happened to hold it)
	_tex["quiver"] = load("res://art/ch01_items/pickups/arrows_bundle.png")
	for n in ["air_full", "air_low", "air_empty"]:
		_tex[n] = V4.tex(n)
	_tex["reed_mouth"] = load("res://art/l1/n/reed_mouth.png")
	for n in ["hud_frame", "hud_heart_full", "hud_heart_half", "hud_heart_empty", "hud_spark_gain", "hud_spark_crack"]:
		_tex[n] = V4.tex(n)
	_tex["i_hidden"] = V4.tex("i_hidden")
	_tex["i_seen"] = V4.tex("i_seen")
	_tex["cloak"] = load("res://art/rig3/grandfather/cape_3.png")
	for n in ["pause", "jump_btn", "skill_btn", "companion_btn", "fire_btn"]:
		_rects[n] = _rect(n).grow(6.0)
	if level != null and bool(level.data.get("l1", false)):          # TASK_35 row 5: the hint lamp (level 1; no penalty)
		_rects["hint_btn"] = _hint_rect().grow(6.0)
		_tex["lamp"] = Props.tex("props/items/p06")          # (the glowing time crystal of the kit)
		_rects["blade_btn"] = _blade_rect().grow(4.0)
		_tex["blade_icon"] = load("res://art/l1/uw/blade_icon.png")
		_blade_lbl = Label.new()
		_blade_lbl.text = Strings.t("hud_blade")
		_blade_lbl.add_theme_font_size_override("font_size", int(26.0 * s / 0.762))
		_blade_lbl.add_theme_color_override("font_color", Color("fff6dc"))
		_blade_lbl.add_theme_constant_override("outline_size", 6)
		_blade_lbl.add_theme_color_override("font_outline_color", Color("1a2a55"))
		GameFont.style(_blade_lbl, "title")
		var br := _blade_rect()
		_blade_lbl.position = Vector2(br.position.x, br.end.y - br.size.y * 0.2)
		_blade_lbl.size = Vector2(br.size.x, br.size.y * 0.3)
		_blade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_blade_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_blade_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_blade_lbl.visible = false
	hud_dew = _num_label("coin_frame" if false else "dew_frame")
	hud_coins = _num_label("coin_frame")
	hero = level.hero
	process_mode = Node.PROCESS_MODE_ALWAYS


## TASK_40 row 3: the «ببُر» (cut) button of the light blade: above the jump button, left of the skill (design units 1680 x 944)
func _blade_rect() -> Rect2:
	return Rect2(Vector2(1272.0, 418.0) * s, Vector2(150.0, 150.0) * s)


var _blade_lbl: Label
func _has_blade() -> bool:
	return hero != null and hero.blade


## the hint lamp: a round button under the pause button (design units 1680 x 944)
func _hint_rect() -> Rect2:
	return Rect2(Vector2(34.0, 166.0) * s, Vector2(104.0, 104.0) * s)


func _origin(n: String) -> Vector2:
	var p: Array = _lay[n]
	return (Vector2(p[0], p[1]) + BASE.get(n, Vector2.ZERO)) * s


func _rect(n: String) -> Rect2:
	var p: Array = _lay[n]
	return Rect2(_origin(n), Vector2(p[2], p[3]) * s)


## TASK_34 row 5: where the progress bar is on the screen (the goal chip sits under it, centred on it, never on it)
func progress_rect() -> Rect2:
	return _rect("progress_frame")


func _num_label(frame: String) -> Label:
	var r := _rect(frame)
	var l := Label.new()
	l.text = "۰"
	l.add_theme_font_size_override("font_size", int(34.0 * s / 0.762))
	l.add_theme_color_override("font_color", Color("fff6dc"))
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color("1a2a55"))
	GameFont.style(l, "title")
	l.position = r.position + Vector2(r.size.x * 0.34, r.size.y * 0.12)
	l.size = Vector2(r.size.x * 0.58, r.size.y * 0.76)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _blit(n: String, mod := Color.WHITE, at := Vector2.INF, scale := 1.0) -> void:
	var t: Texture2D = _tex[n]
	var r := _rect(n)
	if at != Vector2.INF:
		r.position = at
	var c := r.get_center()
	r.size *= scale
	r.position = c - r.size * 0.5
	draw_texture_rect(t, r, false, mod)


## TASK_37 row 2 (rule 20): the quiver beside the fire button - the arrow bundle of the V4 pickups on a brass plate and "×12"; every shot
## takes one; at 3 or fewer it blinks, at none it is dark red; after a pack it glows. (The old blue bar of 5 recharging arrows is gone.)
var _quiver_lbl: Label

func _draw_quiver() -> void:
	var n := int(hero.ammo)
	var fr := _rect("fire_btn")
	var plate := Rect2(fr.position + Vector2(-168.0, fr.size.y * 0.58) * Vector2(s, 1.0), Vector2(176.0, 70.0) * s)
	plate.position.x = fr.position.x - 172.0 * s
	var low := n <= 3
	var blink := 0.68 + 0.32 * sin(Time.get_ticks_msec() * 0.012) if low and n > 0 else 1.0
	var tint := Color(1, 1, 1) if n > 0 else Color(1.0, 0.55, 0.5)
	draw_texture_rect(_tex["plate_s"], plate, false, Color(1, 1, 1, 0.95))
	var fl: float = float(level.get("ammo_flash")) if level != null and level.get("ammo_flash") != null else 0.0
	if fl > 0.0:
		draw_texture_rect(BowShot._soft_dot(), plate.grow(18.0 * s), false, Color(1.0, 0.82, 0.35, fl * 0.6))
	var ic: Texture2D = _tex["quiver"]
	var isz := Vector2(ic.get_width(), ic.get_height()) * (92.0 * s / float(ic.get_height()))
	var ip := Vector2(plate.position.x - isz.x * 0.25, plate.get_center().y - isz.y * 0.55)       # the bundle at the outer end, away from the button
	draw_texture_rect(ic, Rect2(ip, isz), false, Color(tint.r, tint.g, tint.b, (0.35 if n == 0 else 1.0) * blink))
	if _quiver_lbl == null:
		_quiver_lbl = Label.new()
		_quiver_lbl.add_theme_font_size_override("font_size", int(40.0 * s))
		_quiver_lbl.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.03))
		_quiver_lbl.add_theme_constant_override("outline_size", int(8.0 * s))
		_quiver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_quiver_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_quiver_lbl)
	_quiver_lbl.text = "×" + UI.fa(n)
	_quiver_lbl.position = plate.position + Vector2(plate.size.x * 0.36, 0)
	_quiver_lbl.size = Vector2(plate.size.x * 0.6, plate.size.y)
	_quiver_lbl.add_theme_color_override("font_color", Color("ffe9a8") if n > 3 else (Color("ffb070") if n > 0 else Color("ff8a7a")))
	_quiver_lbl.modulate.a = blink


## TASK_37 row 4 (V5-8 art): can they see him? Under the hearts, only while a watcher (a guard, the chaser, the smoke) is near or he hides:
## the green shut eye while he is unseen (bush, still cloak), the amber open eye otherwise. It swaps with a small squash.
var _eye_k := 0.0
var _eye_on := 0.0

func _draw_eye() -> void:
	if hero == null or level == null:
		return
	var near := hero.unseen
	if not near:
		for g in ["l1_guard", "l1_chaser", "l1_smoke"]:
			for n in get_tree().get_nodes_in_group(g):
				if n is Node2D and n.is_visible_in_tree() and absf((n as Node2D).global_position.x - hero.global_position.x) < 1100.0:
					near = true
					break
			if near:
				break
	var dt := get_process_delta_time()
	_eye_on = move_toward(_eye_on, 1.0 if near else 0.0, dt * 4.0)
	if _eye_on <= 0.01:
		return
	_eye_k = move_toward(_eye_k, 1.0 if hero.unseen else 0.0, dt * 6.0)
	var c := Vector2(232.0, 178.0) * s
	var side := 92.0 * s * (0.8 + 0.2 * _eye_on)
	var squash := 1.0 - 0.25 * sin(_eye_k * PI)                 # mid-swap: a blink
	var tex: Texture2D = _tex["i_hidden"] if _eye_k > 0.5 else _tex["i_seen"]
	var sz := Vector2(side, side * float(tex.get_height()) / float(tex.get_width()) * squash)
	draw_texture_rect(tex, Rect2(c - sz * 0.5, sz), false, Color(1, 1, 1, _eye_on))


## TASK_38 row 1 (V5-9 art): the hero's health in EVERY level: the brass pill with its gear and green glass (3 round slots) and a jewelled
## heart in each (full / half / empty). The heart just lost cracks (spark + swell + shake), a healed one sparkles, the last heart beats.
const HF_POS := Vector2(148.0, 24.0)                 ## design px (1680 x 944)
const HF_W := 392.0
const HF_SLOTS := [Vector2(346.0, 150.0), Vector2(544.0, 150.0), Vector2(741.0, 150.0)]   ## slot centres inside hud_frame.png
var _hp_prev := -1
var _hp_fx: Array = [0.0, 0.0, 0.0]                   ## per heart: > 0 a crack, < 0 a sparkle (seconds left, sign = kind)


func _draw_health() -> void:
	var ft: Texture2D = _tex["hud_frame"]
	var k := HF_W / float(ft.get_width()) * s             # screen px per source px
	var origin := HF_POS * s
	draw_texture_rect(ft, Rect2(origin, ft.get_size() * k), false)
	var hl: int = int(level.get("health")) if level != null and level.get("health") != null else 6
	if _hp_prev >= 0 and hl != _hp_prev:                  # a heart changed: note which one (the one whose half just went / came)
		for h in range(mini(hl, _hp_prev), maxi(hl, _hp_prev)):
			_hp_fx[clampi(h / 2, 0, 2)] = (0.7 if hl < _hp_prev else -0.7)
	_hp_prev = hl
	var t := Time.get_ticks_msec() / 1000.0
	for i in 3:
		var halves := clampi(hl - i * 2, 0, 2)
		var tex: Texture2D = _tex["hud_heart_full" if halves == 2 else ("hud_heart_half" if halves == 1 else "hud_heart_empty")]
		var c: Vector2 = origin + (HF_SLOTS[i] as Vector2) * k
		var fx: float = _hp_fx[i]
		var g := 1.0
		var off := Vector2.ZERO
		if fx > 0.0:                                      # cracked: a quick swell and a shake
			g = 1.0 + 0.22 * sin(fx / 0.7 * PI)
			off = Vector2(sin(fx * 70.0), 0.0) * 4.0 * s * (fx / 0.7)
		elif fx < 0.0:
			g = 1.0 + 0.18 * sin(-fx / 0.7 * PI)
		elif hl <= 2 and halves > 0:                      # the last heart beats
			g = 1.0 + 0.07 * maxf(0.0, sin(t * 7.0))
		var sz := tex.get_size() * (150.0 / 277.0) * k * g
		draw_texture_rect(tex, Rect2(c - sz * 0.5 + off, sz), false)
		if fx != 0.0:
			var sp: Texture2D = _tex["hud_spark_crack" if fx > 0.0 else "hud_spark_gain"]
			var ssz := sp.get_size() * (150.0 / 277.0) * k * (1.0 + (0.7 - absf(fx)) * 0.8)
			draw_texture_rect(sp, Rect2(c - ssz * 0.5, ssz), false, Color(1, 1, 1, clampf(absf(fx) / 0.7 * 1.4, 0.0, 1.0)))


## TASK_38 row 5 (V5-10 art): the brass porthole of breath under the hearts, only while his head is under water (or the air is not full again):
## full bubbles / low (orange, it throbs) / empty (dark); with the reed in his mouth it stays full and the small reed shows under it.
var _air_a := 0.0


## the screen rectangle of the air gauge and its row of bubbles while it shows (the words keep off it), else an empty one
func air_rect() -> Rect2:
	if _air_a <= 0.05:
		return Rect2()
	var c := Vector2(392.0, 190.0) * s
	return Rect2(c - Vector2(60.0, 60.0) * s, Vector2(60.0 + 62.0 + 8.0 * 19.0 + 20.0, 120.0) * s)


func _draw_air() -> void:
	if hero == null:
		return
	# TASK_40 row 1 (rule 26): only IN the water (and while the air is not full again just after it)
	var under: bool = hero.swimming and hero.global_position.y - 70.0 - hero.surface_y > 30.0
	var want := 1.0 if (under or (hero.swimming and hero.breath < HeroBody.BREATH_MAX - 0.05)) else 0.0
	_air_a = move_toward(_air_a, want, get_process_delta_time() * 4.0)
	if _air_a <= 0.01:
		return
	var share := hero.breath / HeroBody.BREATH_MAX
	var breathing: bool = hero.reed_ok or hero.in_pocket != null
	var name := "air_full" if share > 0.5 else ("air_low" if share > 0.001 else "air_empty")
	var tex: Texture2D = _tex[name]
	var t := Time.get_ticks_msec() / 1000.0
	var k := 1.0
	var off := Vector2.ZERO
	if share <= 0.5 and not breathing:                 # half gone: amber, it throbs and shakes (faster when empty)
		k = 1.0 + 0.07 * maxf(0.0, sin(t * (7.0 if share > 0.001 else 11.0)))
		off = Vector2(sin(t * 47.0), sin(t * 31.0) * 0.5) * (2.0 if share > 0.25 else 3.5) * s
	var sz := Vector2(96.0, 96.0 * float(tex.get_height()) / float(tex.get_width())) * s * k
	var c := Vector2(392.0, 190.0) * s + off
	var col := Color(1, 1, 1, _air_a)
	if share <= 0.001 and not breathing:
		col = Color(1.0, 0.75, 0.75, _air_a)
	draw_texture_rect(tex, Rect2(c - sz * 0.5, sz), false, col)
	# the eight bubbles of air in an arc beside the porthole: one goes for every eighth of the breath that is used
	var bt: Texture2D = _tex.get("air_bubble", null)
	var left := ceili(share * 8.0 - 0.001)
	for i in 8:
		var bp := c + Vector2(sz.x * 0.62 + float(i) * 19.0 * s, sin(float(i) * 0.9 + t * 2.0) * 2.0 * s)
		var on := i < left
		var r := (8.5 if on else 6.0) * s
		var bc := Color(0.55, 0.85, 0.95, 0.95 * _air_a) if on else Color(0.25, 0.3, 0.36, 0.55 * _air_a)
		if on and share <= 0.5 and not breathing:
			bc = Color(1.0, 0.72, 0.3, 0.95 * _air_a)
		if bt != null:
			draw_texture_rect(bt, Rect2(bp - Vector2(r, r), Vector2(r, r) * 2.0), false, bc)
		else:
			draw_circle(bp, r, bc)
			draw_arc(bp, r, 0.0, TAU, 16, Color(0.85, 0.66, 0.3, _air_a), 1.6 * s)
			if on:
				draw_circle(bp + Vector2(-r * 0.35, -r * 0.35), r * 0.28, Color(0.7, 0.92, 0.98, 0.7 * _air_a))
	if hero.reed and hero.reed_ok:
		var rt: Texture2D = _tex["reed_mouth"]
		var rs := Vector2(70.0, 70.0 * float(rt.get_height()) / float(rt.get_width())) * s
		draw_texture_rect(rt, Rect2(c + Vector2(-rs.x * 0.5, sz.y * 0.5 + 2.0 * s), rs), false, Color(1, 1, 1, _air_a))


func _process(delta: float) -> void:
	for i in 3:
		var v: float = _hp_fx[i]
		_hp_fx[i] = maxf(0.0, v - delta) if v > 0.0 else minf(0.0, v + delta)
	_skill_cd = maxf(0.0, _skill_cd - delta)
	_comp_cd = maxf(0.0, _comp_cd - delta)
	_empty_t = maxf(0.0, _empty_t - delta)
	for n in _press.keys():
		_press[n] = maxf(0.0, float(_press[n]) - delta)
	queue_redraw()


func _draw() -> void:
	var dark := Color(0.5, 0.5, 0.55, 0.8)
	_blit("pause", Color.WHITE, Vector2.INF, 1.0 - 0.06 * float(_press.get("pause", 0.0)) * 4.0)
	_draw_health()
	if _simple():                             # step 132 (Q180 row 3د): hearts, arrows, coins, the companion button, pause
		hud_dew.visible = false
		_blit("coin_frame")
		_draw_companion()
		if hero != null and hero.ranged and not (called() != null and called().is_switched()):
			_draw_quiver()
		elif _quiver_lbl != null:
			_quiver_lbl.text = ""
		_draw_actions()
		return
	_draw_eye()
	_draw_air()
	# the progress: a gold fill and the marker
	var pr := _rect("progress_frame")
	_blit("progress_frame")
	var inner := Rect2(pr.position + Vector2(18.0, 11.0) * s, Vector2(pr.size.x - 36.0 * s, pr.size.y - 22.0 * s))
	var fill := Rect2(inner.position, Vector2(inner.size.x * clampf(k, 0.0, 1.0), inner.size.y))
	if fill.size.x > 1.0:
		draw_rect(fill, Color("e8b830"))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.4)), Color(1, 0.95, 0.6, 0.55))
	var mk := _rect("progress_marker")
	mk.position = Vector2(fill.end.x - mk.size.x * 0.5, pr.get_center().y - mk.size.y * 0.5)
	draw_texture_rect(_tex["progress_marker"], mk, false)
	var is_l1: bool = level != null and bool(level.data.get("l1", false))
	if not is_l1:                                  # level 1 has no time key: its goal marker stands there
		# the two time keys
		_blit("keys_pill")
		var kp := _rect("keys_pill")      # the top and bottom rims of the pill (cut away with the grey background): drawn
		draw_line(kp.position + Vector2(kp.size.x * 0.12, 4.0 * s), kp.position + Vector2(kp.size.x * 0.88, 4.0 * s), Color(0.95, 0.74, 0.2), 4.0 * s)
		draw_line(kp.position + Vector2(kp.size.x * 0.12, kp.size.y - 4.0 * s), kp.position + Vector2(kp.size.x * 0.88, kp.size.y - 4.0 * s), Color(0.85, 0.55, 0.12), 4.0 * s)
		var has: bool = level.has_key
		draw_texture_rect(_tex["key_blue"], _rect("key_blue"), false, Color.WHITE if has else Color(0.45, 0.5, 0.65, 0.55))
		draw_texture_rect(_tex["key_orange"], _rect("key_orange"), false, Color(0.45, 0.5, 0.65, 0.55))
	_blit("coin_frame")
	_blit("dew_frame")
	# bottom left: the companion button (only when there is one) with its cooldown, the ammo bar
	if _has_companion():
		var cm: Color = Color.WHITE if level.companion != null else dark
		_blit("companion_btn", cm, Vector2.INF, 1.0 - 0.08 * float(_press.get("companion_btn", 0.0)) * 4.0)
		# TASK_26: the fox's painted round face (art_in/ui_v4/companion_portrait_fox_v1.png) replaces the green leaf portrait inside the gold ring
		var ff: Texture2D = Props.ap("fox_face")
		if ff != null:
			if String(level.companion.get("kind_id")).begins_with("verdlin"):              # (TASK_49: a leaf-green face until Verdlin's portrait is painted)
				cm = cm * Color(0.45, 0.72, 0.35)
			if level.companion.get("kind_id") == "pilo_elder":                 # (Q132 3: the old world's cub, dark like it is in the world)
				cm = cm * Companion.ELDER_TINT.lightened(0.12)
			var cr := _rect("companion_btn")
			var pk := 1.0 - 0.08 * float(_press.get("companion_btn", 0.0)) * 4.0
			var cc := cr.get_center() + Vector2(-cr.size.x * 0.03, cr.size.y * 0.0)
			var rr := cr.size.x * 0.335 * pk
			draw_texture_rect(ff, Rect2(cc - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, cm)
		var ccd: float = float(level.companion.get("cooldown")) if level.companion != null else 0.0
		_ring("companion_btn", ccd / maxf(_comp_cd, 0.01) if ccd > 0.0 else 0.0)
	if hero != null and hero.ranged:               # the arrows belong to the bow (the grandfather has none: no quiver)
		_draw_quiver()
	_draw_actions()
	if _rects.has("hint_btn"):
		_draw_lamp()
	if _rects.has("blade_btn"):
		_draw_blade()


## step 132: the levels children play with one companion button and nothing technical on the screen
func _simple() -> bool:
	return called() != null


func _hud6() -> V6Hud:
	return level.v6.get_meta("hud") if _simple() and level.v6.has_meta("hud") else null


## the ONE companion button: the face of the animal whose work is here (else the one beside him); it glows when there is work
func _draw_companion() -> void:
	var h6 := _hud6()
	if h6 == null:
		return
	var pal := called().pal
	var who := pal.face()
	var r := _rect("companion_btn")
	if who == "":
		h6.hide_face("pal")
		return
	var away: bool = called().is_switched()
	var press := 1.0 - 0.08 * float(_press.get("companion_btn", 0.0)) * 4.0
	var t := Time.get_ticks_msec() / 1000.0
	if pal.glows():
		var beat := 0.5 + 0.5 * sin(t * 5.0)
		KitArt.glow(self, r.get_center(), r.size.x * (0.78 + 0.12 * beat), Color(1.0, 0.8, 0.35, 0.6 + 0.3 * beat))
		press *= 1.0 + 0.07 * beat
	_blit("companion_btn", Color.WHITE if not away else Color(0.55, 0.55, 0.6), Vector2.INF, press)
	h6.face("pal", who, r.get_center() + Vector2(-r.size.x * 0.03, 0.0), r.size.x * 0.375 * press, 1.0 if not away else 0.55)
	var left := 0.0
	var aux := AuxMate.of(level)
	if aux != null and aux.id == who:
		left = aux.cool / maxf(0.1, aux.cooldown())
	elif pal.pal(who) != null and not pal.glows() and _comp_cd > 0.0:
		left = float(pal.pal(who).cooldown) / maxf(_comp_cd, 0.01)
	if left > 0.0:
		KitArt.progress(self, r.get_center(), r.size.x * 0.46, 1.0 - clampf(left, 0.0, 1.0))


## bottom right: fire, jump, skill
func _draw_actions() -> void:
	var fire_scale := 1.0 - 0.08 * float(_press.get("fire_btn", 0.0)) * 4.0
	_blit("fire_btn", Color.WHITE, Vector2.INF, fire_scale)
	var fr := _rect("fire_btn")
	var weapon: Texture2D = _tex["i_bow" if hero != null and hero.ranged else "i_hammer"]
	var side := fr.size.x * 0.74 * fire_scale
	var wsize := weapon.get_size() * (side / maxf(weapon.get_width(), weapon.get_height()))
	var pc := called()
	if pc != null and pc.is_switched():
		_draw_power(pc, fr, fire_scale)
	else:
		draw_texture_rect(weapon, Rect2(fr.get_center() - wsize * 0.5, wsize), false,
			Color.WHITE if hero == null or not hero.ranged or hero.ammo >= 1.0 else Color(1, 1, 1, 0.45))
	_blit("jump_btn", Color.WHITE, Vector2.INF, 1.0 - 0.08 * float(_press.get("jump_btn", 0.0)) * 4.0)
	if not _has_skill():
		return
	_blit("skill_btn", Color.WHITE if _skill_cd <= 0.0 else Color(0.8, 0.8, 0.85), Vector2.INF, 1.0 - 0.08 * float(_press.get("skill_btn", 0.0)) * 4.0)
	if level != null and bool(level.data.get("cloak", false)):      # TASK_30 row 7: his skill is the cloak - the cloak itself, no figure
		var sr := _rect("skill_btn")
		var cloak: Texture2D = _tex["cloak"]
		var hole: float = sr.size.x * 0.34
		draw_circle(sr.get_center(), hole, Color(0.36, 0.1, 0.55))               # over the sparkle painted on the button
		var csize: Vector2 = Vector2(cloak.get_width() * 1.3, cloak.get_height()) * (hole * 1.75 / cloak.get_height())
		draw_texture_rect(cloak, Rect2(sr.get_center() - csize * 0.5, csize), false)
		draw_circle(sr.get_center() + Vector2(0.0, -csize.y * 0.46), hole * 0.14, Color(1.0, 0.8, 0.35))   # the clasp
	_ring("skill_btn", _skill_cd / SKILL_CD)


## step 132: the third button only where he has a third power (the cloak)
func _has_skill() -> bool:
	return not _simple() or bool(level.data.get("cloak", false))


## TASK_40 row 3: the «ببُر» button (the blade icon of the V5 kit with its own brass ring); it shows once he has the blade
func _draw_blade() -> void:
	var on := _has_blade()
	if _blade_lbl != null and _blade_lbl.get_parent() == null:
		add_child(_blade_lbl)
	if _blade_lbl != null:
		_blade_lbl.visible = on
	if not on:
		return
	var r := _blade_rect()
	var press := 1.0 - 0.08 * float(_press.get("blade_btn", 0.0)) * 4.0
	var busy: bool = hero.slash_t > 0.0
	var ic: Texture2D = _tex["blade_icon"]
	var side := r.size.x * press
	var sz := ic.get_size() * (side / maxf(ic.get_width(), ic.get_height()))
	var c := r.get_center() + Vector2(0, -r.size.y * 0.06)
	draw_texture_rect(ic, Rect2(c - sz * 0.5, sz), false, Color(1, 1, 1) if not busy else Color(1.1, 1.05, 0.9))


## The hint lamp (TASK_35 row 5): a dark glass disc with a gold rim and the lantern of the kit; it glows while a cue is on
func _draw_lamp() -> void:
	var r := _hint_rect()
	var c := r.get_center()
	var press := 1.0 - 0.08 * float(_press.get("hint_btn", 0.0)) * 4.0
	var rad := r.size.x * 0.5 * press
	var on: bool = level.get("hints") != null and int(level.hints.stage) > 0
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006) if on else 0.0
	if on:                                                                  # the V4 brass cog ring (g_ring), a soft amber halo while a cue is on
		var hs := Vector2(rad, rad) * (3.2 + 0.4 * glow)
		draw_texture_rect(BowShot._soft_dot(), Rect2(c - hs * 0.5, hs), false, Color(1.0, 0.74, 0.25, 0.35 + 0.3 * glow))
	var rs := Vector2(rad, rad) * 2.3
	draw_texture_rect(GuideArt.tex("g_ring"), Rect2(c - rs * 0.5, rs), false, Color.WHITE)
	var lamp: Texture2D = _tex.get("lamp")
	if lamp != null:
		var hgt := rad * 1.2
		var sz := Vector2(lamp.get_width(), lamp.get_height()) * (hgt / float(lamp.get_height()))
		draw_texture_rect(lamp, Rect2(c - sz * 0.5, sz), false)


## One clean light arrow (gold shaft, blue fletching, gold head) pointing up-right; `full` 0..1 = how much is loaded.
func _arrow_icon(c: Vector2, len: float, full: float) -> void:
	var tx: Texture2D = _tex["arrow"]                                       # the kit's arrow icon (art/ui/hud/arrow.png), dimmed while it is not loaded
	var sz := Vector2(tx.get_width(), tx.get_height()) * (len / float(tx.get_height()))
	draw_texture_rect(tx, Rect2(c - sz * 0.5, sz), false, Color(1, 1, 1, 0.25 + 0.75 * full))


func _ring(n: String, frac: float) -> void:
	if frac <= 0.0:
		return
	var r := _rect(n)
	draw_circle(r.get_center(), r.size.x * 0.42, Color(0, 0, 0, 0.35))
	draw_arc(r.get_center(), r.size.x * 0.46, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 40, Color(1, 0.9, 0.5, 0.9), 5.0)


## step 129 (Q174): the companion called into the scene (null: the hero plays, or the level has no calls)
func called() -> PartyCall:
	var v6: Variant = level.get("v6") if level != null else null
	if v6 == null:
		return null
	var pc := (v6 as V6State).party as PartyCall
	return pc


func _has_companion() -> bool:
	if called() != null:
		return called().pal.face() != ""
	return level.companion != null


## his power on the fire button: the hammer of Tamrel, the sling of Quorin, the spark of Pilo
func _draw_power(pc: PartyCall, r: Rect2, k: float) -> void:
	var c := r.get_center()
	var who := pc.actor_id()
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	draw_circle(c, r.size.x * 0.36 * k, Color(String(pc.active.h.color)).darkened(0.25))
	draw_arc(c, r.size.x * 0.36 * k, 0, TAU, 40, Color(1.0, 0.85, 0.45, 0.6 + 0.4 * glow), 5.0)
	if who == "pilo":
		var ff: Texture2D = Props.ap("fox_face")
		var rr := r.size.x * 0.28 * k
		draw_texture_rect(ff, Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, Companion.ELDER_TINT.lightened(0.12) if String(level.companion.get("kind_id")) == "pilo_elder" else Color.WHITE)
		return
	var ic: Texture2D = _tex["i_bow" if who == "quorin" else "i_hammer"]
	var side := r.size.x * 0.56 * k
	var sz := ic.get_size() * (side / maxf(ic.get_width(), ic.get_height()))
	draw_texture_rect(ic, Rect2(c - sz * 0.5, sz), false)


# ---------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	if get_tree().paused or level == null or level.get("_finished"):
		return
	var pos := Vector2.ZERO
	var idx := -1
	var down := false
	var up := false
	if event is InputEventScreenTouch:
		pos = event.position
		idx = event.index
		down = event.pressed
		up = not event.pressed
	# (the mouse is NOT read here: project.godot emulates a touch from the mouse, so a click arrives as a touch; reading both made one click
	#  act twice - the second half closed the pause window that the first half had just opened: TASK_31 row 2)
	else:
		return
	if down:
		for n in _rects:
			if n == "companion_btn" and not _has_companion():
				continue
			if n == "skill_btn" and not _has_skill():
				continue
			if n == "blade_btn" and not _has_blade():
				continue
			if (_rects[n] as Rect2).has_point(pos):
				_fingers[idx] = n
				_press[n] = 0.25
				_trigger(n)
				get_viewport().set_input_as_handled()
				return
	elif up and _fingers.has(idx):
		_fingers.erase(idx)
		get_viewport().set_input_as_handled()


func _trigger(n: String) -> void:
	var ctl: TouchControl = level.control
	match n:
		"fire_btn":
			ctl.fire = true
		"jump_btn":
			ctl.jump_power = 1.0
			ctl.jump_dir = 0.0
		"skill_btn":
			use_skill()
		"companion_btn":
			call_companion()
		"blade_btn":
			if hero != null:
				hero.slash()
		"hint_btn":
			if level.get("hints") != null:
				level.hints.request()
		"pause":
			var pm := PauseMenu.new()
			pm.level_id = String(level.level_id)
			level.add_child(pm)


## The skill (for now a simple call): a ring of light around the hero; Tikkit (if there is one) shows the way and a
## hidden thing nearby makes it glow. 8 s to recharge.
func use_skill() -> bool:
	if hero == null:
		return false
	if bool(level.data.get("cloak", false)):
		# level 1, the old part: the skill button spreads / folds the cloak (hides him from the guards when he stands still)
		if level.get("v6") != null and level.v6.actor() != hero:
			return false
		hero.cloak = not hero.cloak and hero.is_on_floor()
		if hero.cloak and level.get("v6") == null:
			level.l1["cloak_t"] = 0.0
		return true
	if _skill_cd > 0.0:
		return false
	_skill_cd = SKILL_CD
	var ring := Sprite2D.new()
	ring.texture = BowShot._soft_dot()
	ring.material = BowShot._add()
	ring.modulate = Color(1, 0.9, 0.5, 0.8)
	ring.scale = Vector2(0.5, 0.5)
	ring.global_position = hero.global_position + Vector2(0, -70)
	ring.z_index = 30
	level.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(5.0, 5.0), 0.6)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.6)
	tw.tween_callback(ring.queue_free)
	return true


## The companion button: the fox runs at the nearest creature / cage and frees it (Companion.command_attack). Without one
## in reach nothing happens (the cooldown is not spent).
func call_companion() -> bool:
	if not _has_companion():
		return false
	if _simple():
		var did: bool = _hud6() != null and _hud6().press_companion()
		if level.companion != null:
			_comp_cd = maxf(float(level.companion.get("cooldown")), 0.01)
		return did
	if level.companion.call("command_attack"):
		_comp_cd = float(level.companion.get("cooldown"))
		return true
	return false
