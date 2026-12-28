class_name V6Hud
extends CanvasLayer
## The HUD of a V6 level. Step 132 (Q180 row 3): for children: hearts, arrows, coins, the companion button and pause (hud_v4.gd) and here
## only what is needed at the moment: ONE line of words at the top, the ONE glowing mark on the thing to go to (or one arrow at the edge),
## the big round button of a human helper ("call" with his face; back with the hero's face) and the guide's painted hand. The technical
## signs (hourglass of W / P / Q, what is carried, the hub map, the goal's text) are drawn only when the owner's test menu asks for them.

static var technical := false             ## the owner's test menu (Dev builds)

var level: Node2D
var st: V6State
var guide: KidGuide
var switch_rect := Rect2()
var companion_rect := Rect2()
var fire_rect := Rect2()
var hint_t := 0.0
var line := {}                    ## the words on the screen: {"text", "icon", "t", "dur"}
var mark := ""                    ## "" | "mark" | "arrow": how the goal is shown in this frame (tests)
var mark_at := Vector2.INF        ## ... and where on the screen
var _pad: Pad
var _k := 1.0
var _view := Vector2.ZERO
var _faces := {}                  ## slot -> {"who", "box"}


func _ready() -> void:
	layer = 22
	_view = get_viewport().get_visible_rect().size
	_k = UI.fit(_view)
	switch_rect = Rect2(Vector2(_view.x * 0.5 - 74.0 * _k, _view.y - 178.0 * _k), Vector2(148, 148) * _k)
	guide = KidGuide.new()
	guide.level = level
	guide.st = st
	add_child(guide)
	_pad = Pad.new()
	_pad.hud = self
	add_child(_pad)


func map_rect() -> Rect2:
	if not technical or level == null or (level.data.get("hubmap", {}) as Dictionary).is_empty():
		return Rect2()
	return Rect2(Vector2(130 - 96, 410 - 70) * _k, Vector2(192, 140) * _k)


func calls() -> PartyCall:
	return st.party as PartyCall


# ------------------------------------------------------------------------------------------------ the buttons
func press_switch() -> bool:
	if st.party == null:
		return false
	if st.party.is_switched():
		st.party.switch_back("button")
		return true
	return st.party.switch_to_near()


## the companion button: one button for everything an animal can do here (scripts/v6/pal_work.gd)
func press_companion() -> bool:
	return calls() != null and calls().pal.press()


## a treasure door that lends its animal once
func trial_door() -> Node:
	return calls().pal.door() if calls() != null else null


func has_aux_button() -> bool:
	return AuxMate.of(level) != null or trial_door() != null


func press_aux() -> bool:
	var door := trial_door()
	if door != null and (AuxMate.of(level) == null or String(AuxMate.of(level).id) != String(door.call("trial_id"))):
		return bool(door.call("try_free"))
	var a := AuxMate.of(level)
	return a != null and a.use()


func press_hint() -> void:
	guide._more()


func switch_shown() -> bool:
	return st.party != null and (st.party.is_switched() or st.party.can_switch())


## a finger on one of these buttons is not a finger of the walking control
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and switch_shown() and switch_rect.grow(10.0 * _k).has_point(event.position):
		press_switch()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			press_switch()
		elif event.physical_keycode in [KEY_E, KEY_R]:
			press_companion()
		elif event.physical_keycode == KEY_H:
			press_hint()


# ------------------------------------------------------------------------------------------------ the words
func say_line(text: String, dur: float, icon: String) -> void:
	line = {"text": text, "icon": icon, "t": 0.0, "dur": dur}


## the words now on the screen ("" = none)
func words() -> String:
	return String(line.text) if not line.is_empty() else ""


# ------------------------------------------------------------------------------------------------ faces
## a round window with somebody's own rig in it: the head and the shoulders
func face(slot: String, who: String, c: Vector2, r: float, alpha := 1.0) -> void:
	var f: Dictionary = _faces.get(slot, {})
	if f.is_empty() or String(f.who) != who:
		if not f.is_empty():
			(f.box as Node).queue_free()
		if who == "":
			_faces.erase(slot)
			return
		var box := Disc.new()
		box.r = r
		add_child(box)
		box.show_in_window(_portrait(who))
		f = {"who": who, "box": box}
		_faces[slot] = f
	var b := f.box as Disc
	b.visible = alpha > 0.0
	b.position = c
	b.scale = Vector2.ONE * (r / b.r)
	b.modulate = Color(alpha, alpha, alpha)                  # (resting: darker, never see-through)


func hide_face(slot: String) -> void:
	if _faces.has(slot):
		(_faces[slot].box as Node2D).visible = false


func _portrait(who: String) -> Node2D:
	if who in ["pilo", "pilo_elder", "companion_fox"]:
		var f := FoxRig.new()
		f.build((JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json")) as Dictionary).stages[0].rig)
		if who == "pilo_elder" or (who == "pilo" and String(level.data.get("companion_id", "")) == "pilo_elder"):
			f.modulate = Companion.ELDER_TINT
		f.scale = Vector2.ONE * 0.1
		f.set_meta("tall", 78.0)
		f.anim("idle", 0.0)
		return f
	if who == "hero":
		var old := String(level.data.get("hero_id", "")) == "grandfather"
		var g: PartRig
		if old:
			var gr := GrandfatherRig.new()
			gr.build("grandfather_v6")
			gr.on_floor = true
			g = gr
		else:
			var ar := ArsamRig.new()
			ar.on_floor = true
			g = ar
		g.scale = Vector2.ONE * 0.2
		g.set_meta("tall", 165.0)
		return g
	var b := BlankRig.make("verdlin_elder" if who.begins_with("verdlin") else who)
	b.set_meta("tall", b.height)
	b.tick(0.05)
	return b


func _process(delta: float) -> void:
	if not line.is_empty():
		line.t = float(line.t) + delta
		if float(line.t) > float(line.dur):
			line = {}
	hint_t = 1.0 if guide.stage > 0 else 0.0
	if level.hud != null and companion_rect.size.x == 0.0:
		companion_rect = level.hud._rect("companion_btn")
		fire_rect = level.hud._rect("fire_btn")


## a round window: the figure stands in its own small viewport (its parts have layers of their own, so a clip would not hold them)
class Disc extends Node2D:
	const W := 192
	const ROUND := "shader_type canvas_item; varying vec4 m; void vertex(){ m = COLOR; } void fragment(){ vec4 c = texture(TEXTURE, UV); vec3 g = mix(vec3(0.2, 0.42, 0.66), vec3(0.1, 0.2, 0.42), UV.y); float d = distance(UV, vec2(0.5)); COLOR = vec4(mix(g, c.rgb / max(c.a, 0.001), c.a) * m.rgb, (1.0 - smoothstep(0.485, 0.5, d)) * m.a); }"
	var r := 40.0
	var _pic: Sprite2D

	func show_in_window(rig: Node2D) -> void:
		var vp := SubViewport.new()
		vp.size = Vector2i(W, W)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		vp.add_child(rig)
		var tall := float(rig.get_meta("tall", 60.0))          # (its height at the scale it has now)
		var person: bool = tall > 100.0
		var fox := rig is FoxRig                             # (his face, not the whole of him: a small round button)
		rig.scale *= W * (2.15 if person else (1.75 if fox else 0.95)) / tall
		if rig is ArsamRig or rig is GrandfatherRig:
			rig.call("set_base_scale", rig.scale.y)
		rig.position = Vector2(W * (-0.12 if fox else 0.47), W * (2.24 if person else (1.92 if fox else 0.95)))
		_pic = Sprite2D.new()
		_pic.texture = vp.get_texture()
		_pic.scale = Vector2.ONE * r * 2.0 / W
		var sh := Shader.new()
		sh.code = ROUND
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_pic.material = mat
		add_child(_pic)
		await get_tree().create_timer(0.5, true).timeout         # (a still picture is enough)
		if is_instance_valid(vp):
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


class Pad extends Control:
	var hud: V6Hud
	var _t := 0.0
	var _hand_a := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = hud._view

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		_buttons()

	## (also read by tests/hubmap_check.gd)
	func where(hm: Dictionary, me: Vector2) -> String:
		for sp in hm.get("spokes", []):
			var ar: Array = sp.get("area", [])
			if ar.size() == 4 and me.x > float(ar[0]) and me.x < float(ar[2]) and me.y > float(ar[1]) and me.y < float(ar[3]):
				return String(sp.dir)
		var hall: Array = hm.get("hall", [])
		return "hall" if hall.size() == 2 and me.x > float(hall[0]) and me.x < float(hall[1]) else ""

	func _text(at: Vector2, value: String, size: int, color := Color("fff6dc")) -> void:
		V6.text(self, at, value, size, color)

	## the faces in the buttons (they are rigs, not drawings)
	func _buttons() -> void:
		if hud.level.hero == null:
			return
		if hud.switch_shown() and not bool(hud.level.get("_finished")):
			var p: Dictionary = hud.st.party.active if hud.st.party.is_switched() else hud.st.party.near_post()
			var c := hud.switch_rect.get_center()
			hud.face("switch", "hero" if hud.st.party.is_switched() else String(p.d.who), c + Vector2(0, -8) * hud._k, hud.switch_rect.size.x * 0.36)
		else:
			hud.hide_face("switch")

	func _draw() -> void:
		var k := hud._k
		var level := hud.level
		var view := hud._view
		hud.mark = ""
		hud.mark_at = Vector2.INF
		if level.hero == null or bool(level.get("_finished")):
			return
		_goal(k, view, level)
		_switch(k)
		_line(k, view)
		if hud.guide.demo != "":
			_demo(k, view, hud.guide.demo)
		_vitals(k, level)
		if V6Hud.technical:
			_technical(k, view, level)

	## where to go: the one mark on the thing, or the one arrow at the edge
	func _goal(k: float, view: Vector2, level: Node2D) -> void:
		var g := hud.guide.target
		if g.is_empty():
			return
		var ct := get_viewport().get_canvas_transform()
		var at: Vector2 = ct * (g.at as Vector2)
		var big := hud.guide.stage > 0
		var room := Rect2(26 * k, 96 * k, view.x - 52 * k, view.y - 122 * k)
		if room.has_point(at):
			hud.mark = "mark"
			hud.mark_at = at
			if String(g.kind) in ["back", "wait"]:
				return                                        # (his own face is on the button / the animal is at it)
			var beat := 0.5 + 0.5 * sin(_t * 4.0)
			KitArt.glow(self, at, (64.0 + 14.0 * beat) * k * (1.5 if big else 1.0), Color(1.0, 0.82, 0.38, 0.55 + 0.25 * beat))
			KitArt.mid(self, "gold_drop", at + Vector2(0, 5.0 * sin(_t * 4.0)) * k, (56.0 if not big else 72.0) * k, Color.WHITE, PI)
			if big:
				GuideArt.arrow(self, at + Vector2(0, -(74.0 + 12.0 * sin(_t * 6.0)) * k), PI * 0.5, 76.0 * k, 1.0, _t)
			return
		hud.mark = "arrow"
		var c: Vector2 = level.get_viewport().get_canvas_transform() * (hud.st.actor().global_position + Vector2(0, -80))
		var v := at - c
		var edge := Rect2(70 * k, 190 * k, view.x - 140 * k, 130 * k)          # (over the round buttons at the bottom)
		var p := c + v
		if v.length() > 1.0:
			var f := 1.0
			if v.x != 0.0:
				f = minf(f, ((edge.end.x if v.x > 0.0 else edge.position.x) - c.x) / v.x)
			if v.y != 0.0:
				var fy := ((edge.end.y if v.y > 0.0 else edge.position.y) - c.y) / v.y
				f = minf(f, fy) if fy > 0.0 else f
			p = c + v * maxf(f, 0.0)
		p = p.clamp(edge.position, edge.end)
		hud.mark_at = p
		GuideArt.arrow(self, p + v.normalized() * 6.0 * sin(_t * 5.0) * k, snappedf(v.angle(), PI * 0.25), (92.0 if big else 66.0) * k, 1.0, _t)

	## the human helper: one big button that beats
	func _switch(k: float) -> void:
		if not hud.switch_shown():
			return
		var sw: bool = hud.st.party.is_switched()
		var c := hud.switch_rect.get_center()
		var ready: bool = not sw or hud.calls().finished(hud.calls().active)
		var beat := (0.5 + 0.5 * sin(_t * 5.0)) if ready else 0.0
		var rad := hud.switch_rect.size.x * (0.47 + 0.035 * beat)
		if ready:
			KitArt.glow(self, c, rad * (1.5 + 0.2 * beat), Color(1.0, 0.8, 0.35, 0.5 + 0.3 * beat))
		KitArt.mid(self, "ui/v4/g_ring", c + Vector2(0, -8) * k, rad * 2.0)
		var word := Strings.t("call_btn_back" if sw else "call_btn")
		var w := GameFont.font("title").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k)).x + 44 * k
		KitArt.plate(self, Rect2(c.x - w * 0.5, c.y + rad * 0.62, w, 46 * k), "ui/v4/b_pill_m", Color.WHITE, 0.3)
		_text(Vector2(c.x, c.y + rad * 0.62 + 32 * k), word, int(26 * k))

	## the one line of words, with its picture
	func _line(k: float, view: Vector2) -> void:
		if hud.line.is_empty():
			return
		var t := float(hud.line.t)
		var a := clampf(t * 5.0, 0.0, 1.0) * clampf((float(hud.line.dur) - t) * 3.0, 0.0, 1.0)
		var value := String(hud.line.text)
		var size := int(28 * k)
		var room := view.x * 0.46
		var w := GameFont.font("title").get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if w > room:
			size = int(size * room / w)
			w = room
		draw_set_transform(Vector2(0, (1.0 - a) * -30.0 * k))
		var r := Rect2(view.x * 0.5 - w * 0.5 - 26 * k, 108 * k, w + 92 * k, 56 * k)
		KitArt.plate(self, r.grow_individual(18 * k, 6 * k, 18 * k, 6 * k), "ui/v4/plate_wide", Color(1, 1, 1, a))
		KitArt.mid(self, String(hud.line.icon), Vector2(r.end.x - 30 * k, r.get_center().y), 46 * k, Color(1, 1, 1, a))
		var f := GameFont.font("title")
		var p := Vector2(r.position.x + 26 * k, r.get_center().y + size * 0.36)
		draw_string_outline(f, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0.16, 0.11, 0.07, a))
		draw_string(f, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1.0, 0.96, 0.86, a))
		draw_set_transform(Vector2.ZERO)

	## the painted hand shows the action: on the button it needs, or at the place
	func _demo(k: float, view: Vector2, kind: String) -> void:
		var g := hud.guide.target
		if g.is_empty():
			return
		var ct := get_viewport().get_canvas_transform()
		var foot: Vector2 = ct * (g.foot as Vector2)
		var u := fmod(_t, 1.4) / 1.4
		var m := smoothstep(0.0, 0.62, u)
		var fade := 1.0 - smoothstep(0.78, 1.0, u)
		var press := absf(sin(_t * 3.6))
		var btn := Rect2()
		match kind:
			"call", "back":
				btn = hud.switch_rect
			"pal":
				btn = hud.companion_rect
			"power", "strike", "shoot":
				btn = hud.fire_rect
		if btn.size.x > 0.0:
			var c := btn.get_center()
			KitArt.mid(self, "ui/v4/g_ring", c, btn.size.x * (1.25 + 0.12 * press), Color.WHITE, _t * 0.8)
			KitArt.mid(self, "ui/v4/g_hand_tap", c + Vector2(20, -70.0 + 26.0 * press) * k, 130 * k)
			return
		var rest := Vector2(view.x * 0.2, view.y * 0.7)
		if kind == "go":
			var a: Vector2 = ct * hud.st.actor().global_position
			var dir := signf(foot.x - a.x + 0.01)
			if absf(foot.x - a.x) < 150.0 * k and foot.y < a.y - 90.0 * k:      # it is above him: a flick up
				KitArt.mid(self, "ui/v4/g_hand_up", rest + Vector2(40, 40.0 - 150.0 * m) * k, 130 * k, Color(1, 1, 1, fade))
			else:
				KitArt.mid(self, "ui/v4/g_stick_base", rest + Vector2(0, 34) * k, 190 * k, Color(1, 1, 1, 0.9))
				KitArt.mid(self, "ui/v4/g_stick_knob", rest + Vector2(dir * 66.0 * m, -14) * k, 74 * k)
				KitArt.mid(self, "ui/v4/g_hand_right", rest + Vector2(dir * (-70.0 + 66.0 * m), 44) * k, 130 * k, Color(1, 1, 1, fade), 0.0, dir < 0.0)
		elif kind == "dive":
			KitArt.mid(self, "ui/v4/g_hand_up", rest + Vector2(40, -110.0 + 150.0 * m) * k, 130 * k, Color(1, 1, 1, fade))
		else:                                                    # hold: come here and stand still
			var at := foot.clamp(Vector2(120, 200) * k, view - Vector2(120, 160) * k)
			KitArt.mid(self, "ui/v4/g_ring", at + Vector2(0, -50) * k, (110.0 + 10.0 * press) * k, Color.WHITE, _t * 0.8)
			KitArt.progress(self, at + Vector2(0, -50) * k, 62 * k, u)
			KitArt.mid(self, "ui/v4/g_hold", at + Vector2(16, 10) * k, 96 * k)

	## his breath under water and whether he is seen: beside him, only while it matters
	func _vitals(k: float, level: Node2D) -> void:
		var a: HeroBody = hud.st.actor()
		if a == null:
			return
		var c: Vector2 = get_viewport().get_canvas_transform() * (a.global_position + Vector2(0, -180))
		if a == level.hero and a.swimming and a.breath < HeroBody.BREATH_MAX - 0.05:
			var share := a.breath / HeroBody.BREATH_MAX
			var beat := 1.0 + (0.12 * maxf(0.0, sin(_t * 9.0)) if share < 0.5 else 0.0)
			KitArt.mid(self, "ui/v4/air_full" if share > 0.5 else ("ui/v4/air_low" if share > 0.001 else "ui/v4/air_empty"), c, 62 * k * beat)
			KitArt.progress(self, c, 40 * k, share)
		elif a.unseen:
			KitArt.mid(self, "ui/v4/i_hidden", c, 40 * k)

	## the owner's test signs
	func _technical(k: float, view: Vector2, level: Node2D) -> void:
		var x := 24.0 * k
		for kind in hud.st.carry:
			if int(hud.st.carry[kind]) > 0:
				V6.tag(self, Vector2(x + 60 * k, 230 * k), "×" + UI.fa(int(hud.st.carry[kind])), int(22 * k))
				x += 116.0 * k
		var i := 0
		for id in Pieces.table():
			if String(Pieces.table()[id].made_in) == String(level.level_id):
				var c := Vector2(view.x - (60 + i * 46) * k, 200 * k)
				KitArt.knob(self, "b_orange" if Pieces.has(id) else "b_blue", c, 17 * k)
				i += 1
		var hm: Dictionary = level.data.get("hubmap", {})
		if hm.is_empty():
			return
		var mc := Vector2(130, 410) * k
		var dirs := {"left": Vector2(-62, 0), "right": Vector2(62, 0), "down": Vector2(0, 44), "up": Vector2(0, -44)}
		var now := where(hm, hud.st.actor().global_position)
		for sp in hm.get("spokes", []):
			var end: Vector2 = mc + (dirs.get(String(sp.dir), Vector2.ZERO) as Vector2) * k
			KitArt.span(self, "root_log", mc, end, 13.0 * k)
			KitArt.knob(self, "b_orange" if hud.st.has(String(sp.flag)) else "b_blue", end, (18 if now == String(sp.dir) else 13) * k)
		KitArt.knob(self, "b_green", mc, (24 if now == "hall" else 19) * k)
