class_name V6Hud
extends CanvasLayer
## TASK_44/45 HUD of a V6 level: the goal chip with a guide arrow, the ⇄ switch button (the helper's colour and role), Pilo's
## "stay / come" button, what is carried, and the hourglass of W / P / Q pieces. Placeholder look in the V4 colours.

var level: Node2D
var st: V6State
var switch_rect := Rect2()
var order_rect := Rect2()
var hint_rect := Rect2()
var aux_rect := Rect2()           ## TASK_46 (H10): the aux companion's own power button
var form_rect := Rect2()          ## TASK_46 (H4): ✦ Pilo's form
var hint_t := 0.0                 ## > 0: the arrow and marker of the goal are shown large
var _goal_seen := ""
var _idle := 0.0                  ## seconds on the same goal: after two minutes the hint comes by itself
var _pad: Pad
var _k := 1.0
var _faces := {}                  ## who -> {"rig", "at"}
var _view := Vector2.ZERO


func _ready() -> void:
	layer = 22
	_view = get_viewport().get_visible_rect().size
	_k = _view.y / 720.0
	switch_rect = Rect2(Vector2(_view.x - 470.0 * _k, _view.y - 262.0 * _k), Vector2(108, 108) * _k)
	order_rect = Rect2(Vector2(190.0 * _k, _view.y - 86.0 * _k), Vector2(124, 64) * _k)
	hint_rect = Rect2(Vector2(24.0, 164.0) * _k, Vector2(72, 72) * _k)
	aux_rect = Rect2(Vector2(_view.x - 600.0 * _k, _view.y - 214.0 * _k), Vector2(84, 84) * _k)
	form_rect = Rect2(Vector2(330.0 * _k, _view.y - 86.0 * _k), Vector2(72 if level.data.get("companions", []).is_empty() else 132, 64) * _k)
	_pad = Pad.new()
	_pad.hud = self
	add_child(_pad)


## the screen rectangle of the small hub map (empty where the level has none)
func map_rect() -> Rect2:
	if level == null or (level.data.get("hubmap", {}) as Dictionary).is_empty():
		return Rect2()
	return Rect2(Vector2(130 - 96, 410 - 70) * _k, Vector2(192, 140) * _k)


## step 129 (Q174): the "call" model of the level (null in a level that still has the posts)
func calls() -> PartyCall:
	return st.party as PartyCall


func has_order_button() -> bool:
	return calls() == null and String(level.data.get("companion_id", "")) == "companion_fox" and level.companion != null


func press_switch() -> bool:
	if st.party == null:
		return false
	if st.party.is_switched():
		st.party.switch_back("button")
		return true
	return st.party.switch_to_near()


func press_order() -> void:
	if not has_order_button():
		return
	level.companion.order_stay = not level.companion.order_stay
	Snd.play("dew", -6.0, 1.4 if level.companion.order_stay else 1.0)


## TASK_46: the aux button: the lent trial at a treasure door, else the aux companion's power
func trial_door() -> Node:
	for t in level.get_tree().get_nodes_in_group("v6_treasure"):
		if bool(t.call("offers_trial")):
			return t
	return null


func has_aux_button() -> bool:
	return AuxMate.of(level) != null or trial_door() != null


func press_aux() -> bool:
	var door := trial_door()
	if door != null and (AuxMate.of(level) == null or String(AuxMate.of(level).id) != String(door.call("trial_id"))):
		return bool(door.call("try_free"))
	var a := AuxMate.of(level)
	return a != null and a.use()


## TASK_46 (H4): ✦ shows while the companion has more than one form to choose
func has_form_button() -> bool:
	return calls() == null and level.companion != null and level.companion.has_method("form_count") and int(level.companion.call("form_count")) > 1


func press_form() -> void:
	if has_form_button():
		level.companion.call("next_form")


func press_hint() -> void:
	var g := st.goal()
	if g.is_empty():
		return
	_idle = 0.0
	hint_t = 6.0
	Snd.play("dew", -5.0, 0.8)
	level.say_queued(Strings.t(String(g.key) + "_hint"), 5.0, String(g.key) + "_hint")


## step 129: who the player brought: a face each under the lamp (lit while he is in the scene)
func _add_crew() -> void:
	var pc := calls()
	if pc == null or not _faces.is_empty():
		return
	var i := 0
	for who in pc.crew():
		var at := Vector2(_view.x - (64.0 + i * 82.0) * _k, 236.0 * _k)
		var rig := pc.make_rig(String(who))
		var tall := 66.0 if rig is FoxRig else (rig as BlankRig).height
		var window := Control.new()                     # a person shows head and chest; the fox fits whole
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.size = Vector2(56, 58) * _k
		window.position = at - Vector2(28, 30) * _k
		add_child(window)
		rig.scale = rig.scale * ((56.0 if rig is FoxRig else 158.0) * _k / tall)
		rig.position = Vector2(28, 56 if rig is FoxRig else 162) * _k
		window.add_child(rig)
		if rig is BlankRig:
			(rig as BlankRig).tick(0.05)
		else:
			(rig as FoxRig).anim("idle", 0.0)
		_faces[who] = {"rig": rig, "at": at}
		i += 1


func _process(delta: float) -> void:
	_add_crew()
	for who in _faces:
		var here: bool = st.actor_id() == String(who)
		(_faces[who].rig as Node2D).modulate.a = 1.0 if here else 0.8
	hint_t = maxf(0.0, hint_t - delta)
	var g := st.goal()
	var key := String(g.get("key", ""))
	if key != _goal_seen:
		_goal_seen = key
		_idle = 0.0
		hint_t = 0.0
	_idle += delta
	if _idle > 120.0 and key != "":
		press_hint()


## a finger on one of these buttons is not a finger of the walking control
func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	var shown := st.party != null and (st.party.is_switched() or st.party.can_switch())
	if shown and switch_rect.has_point(event.position):
		press_switch()
		get_viewport().set_input_as_handled()
	elif hint_rect.has_point(event.position):
		press_hint()
		get_viewport().set_input_as_handled()
	elif has_order_button() and order_rect.has_point(event.position):
		press_order()
		get_viewport().set_input_as_handled()
	elif has_aux_button() and aux_rect.has_point(event.position):
		press_aux()
		get_viewport().set_input_as_handled()
	elif has_form_button() and form_rect.has_point(event.position):
		press_form()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			press_switch()
		elif event.physical_keycode == KEY_E:
			press_order()
		elif event.physical_keycode == KEY_H:
			press_hint()
		elif event.physical_keycode == KEY_R:
			press_aux()
		elif event.physical_keycode == KEY_F:
			press_form()


class Pad extends Control:
	var hud: V6Hud
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = hud._view

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	## (also read by tests/hubmap_check.gd)
	func where(hm: Dictionary, me: Vector2) -> String:
		for sp in hm.get("spokes", []):
			var ar: Array = sp.get("area", [])
			if ar.size() == 4 and me.x > float(ar[0]) and me.x < float(ar[2]) and me.y > float(ar[1]) and me.y < float(ar[3]):
				return String(sp.dir)
		var hall: Array = hm.get("hall", [])
		return "hall" if hall.size() == 2 and me.x > float(hall[0]) and me.x < float(hall[1]) else ""

	func _found(hm: Dictionary) -> int:
		var n := 0
		for sp in hm.get("spokes", []):
			if hud.st.has(String(sp.flag)):
				n += 1
		return n

	func _text(at: Vector2, value: String, size: int, color := Color("fff6dc")) -> void:
		V6.text(self, at, value, size, color)

	func _draw() -> void:
		var k := hud._k
		var st := hud.st
		var level := hud.level
		var view := hud._view
		# the goal chip (rule 19): what to do now, under the progress bar, and an arrow toward it when it is out of sight
		var g := st.goal()
		if not g.is_empty():
			var ask := hud.calls().prompt() if hud.calls() != null else ""      # step 129: «… را صدا بزن» / «سوییچ کن روی …»
			var value := ask if ask != "" else Strings.t(String(g.key))
			if ask == "" and hud.calls() != null and hud.calls().is_switched() and value.contains("صدا بزن؛ "):
				value = value.get_slice("صدا بزن؛ ", 1)          # (he is here already: only what is to be done)
			var w := GameFont.font("title").get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, int((24 if ask == "" else 32) * k)).x + 40 * k
			var r := Rect2((view.x - w) * 0.5, 124 * k, w, (40 if ask == "" else 52) * k)
			if ask != "":                                    # (the call: a golden plate that breathes)
				var gr := (8.0 + 3.0 * sin(_t * 5.0)) * k
				KitArt.plate(self, r.grow_individual(40 * k, 14 * k + gr, 40 * k, 14 * k + gr), "ui/v4/b_pill_m", Color.WHITE, 0.3)
			else:
				KitArt.plate(self, r.grow_individual(24 * k, 10 * k, 24 * k, 10 * k))
			_text(r.get_center() + Vector2(0, (8 if ask == "" else 11) * k), value, int((24 if ask == "" else 32) * k))
			if level.cam != null:
				var at: Vector2 = level.get_viewport().get_canvas_transform() * Vector2(float(g.x), float(g.get("y", st.actor().global_position.y)) - 90.0)
				if at.x < 0.0 or at.x > view.x:
					var side := 1.0 if at.x > view.x else -1.0
					GuideArt.arrow(self, Vector2(view.x * 0.5 + side * (w * 0.5 + 56 * k), r.get_center().y), 0.0 if side > 0.0 else PI, 56.0 * k, 1.0, _t)
		# the lamp: a hint for the goal of now
		var hc := hud.hint_rect.get_center()
		var hr := hud.hint_rect.size.x * 0.5
		KitArt.knob(self, "b_orange" if hud.hint_t > 0.0 else "b_blue", hc, hr, "ch01_items/hidden_garden/lantern", Color.WHITE, 1.25)
		KitArt.mid(self, "spark", hc + Vector2(12, -18) * k, (15.0 + 5.0 * sin(_t * 3.0)) * k)
		if hud.hint_t > 0.0 and not g.is_empty() and level.cam != null:
			var at6: Vector2 = level.get_viewport().get_canvas_transform() * Vector2(float(g.x), float(g.get("y", st.actor().global_position.y)))
			if at6.x > 0.0 and at6.x < view.x:
				GuideArt.arrow(self, Vector2(at6.x, clampf(at6.y - (270.0 + 14.0 * sin(_t * 6.0)) * k, 190.0 * k, view.y - 250.0 * k)), PI * 0.5, 64.0 * k, 1.0, _t)
		for who in hud._faces:                                    # step 129: the companions of this part (their sign only: nobody follows)
			var at7: Vector2 = hud._faces[who].at
			var on: bool = st.actor_id() == String(who)
			KitArt.knob(self, "b_orange" if on else "b_blue", at7, 37 * k)
		# what is carried
		var x := 24.0 * k
		for kind in st.carry:
			var n := int(st.carry[kind])
			if n <= 0:
				continue
			var r := Rect2(x, 250 * k, 108 * k, 44 * k)
			KitArt.plate(self, r.grow(6 * k), "ui/v4/plate_s")
			KitArt.mid(self, {"stone": "boulder", "wedge": "ch01_items/hazards/plank_chunk", "rope": "v3/vines_v3/12"}.get(String(kind), "ch01_items/hazards/plank_chunk"), r.position + Vector2(30, 22) * k, 32 * k)
			_text(r.position + Vector2(76, 31) * k, "×" + UI.fa(n), int(26 * k))
			x += 116.0 * k
		# the hourglass: the works and pieces this level holds (gold = done)
		var mine: Array = []
		for id in Pieces.table():
			if String(Pieces.table()[id].made_in) == String(level.level_id):
				mine.append(id)
		if not mine.is_empty():
			var o := Vector2(view.x - 190 * k, 150 * k)
			KitArt.mid(self, "ui/v4/i_hero", o + Vector2(12, 16) * k, 46 * k)
			var i := 0
			for id in mine:
				var c := o + Vector2(50 + i * 46, 16) * k
				if Pieces.has(id):
					KitArt.mid(self, "ui/v4/g_check", c, 42 * k)
				else:
					KitArt.knob(self, "b_blue", c, 17 * k)
					_text(c + Vector2(0, 7) * k, "؟", int(18 * k))
				i += 1
		# the switch button: only where it can be used, or while the helper works
		if st.party != null and (st.party.is_switched() or st.party.can_switch()):
			var p: Dictionary = st.party.active if st.party.is_switched() else st.party.near_post()
			var c := hud.switch_rect.get_center()
			var rad := hud.switch_rect.size.x * 0.5
			if hud.calls() != null and (not hud.calls().is_switched() or hud.calls().finished(hud.calls().active)):
				KitArt.mid(self, "ring", c, rad * 3.0 + 10 * k * sin(_t * 5.0), Color.WHITE, _t * 0.8)
			KitArt.knob(self, "b_green" if not st.party.is_switched() else "b_orange", c, rad)
			for s in [-1.0, 1.0]:                        # ⇄
				KitArt.mid(self, "arrow_right", c + Vector2(float(s) * 10, -10 + float(s) * 13) * k, 30 * k, Color.WHITE, 0.0 if s > 0.0 else PI)
			var pc := hud.calls()
			if pc != null:                                   # step 129: the button says what it does, the tag to whom
				var to_hero := pc.is_switched()
				_text(c + Vector2(0, 34 * k), Strings.t("call_btn_back" if to_hero else "call_btn"), int(18 * k))
				V6.tag(self, Vector2(c.x, c.y - rad - 14 * k), pc.hero_name() if to_hero else Strings.t(String(p.h.name)), int(22 * k), Color("ffe9a8"))
			else:
				_text(c + Vector2(0, 34 * k), Strings.t("role_" + String(p.h.roles[0])), int(20 * k))
				V6.tag(self, Vector2(c.x, c.y - rad - 14 * k), Strings.t(String(p.h.name)), int(22 * k), Color("ffe9a8"))
			if st.party.is_switched() and pc == null:
				KitArt.progress(self, c, rad + 10 * k, clampf(st.party.work_left / st.party.work_total, 0.0, 1.0))
		if hud.has_order_button():
			var r := hud.order_rect
			var stay: bool = level.companion.order_stay
			KitArt.plate(self, r.grow(8 * k), "ui/v4/plate_wide" if not stay else "ui/v4/b_pill_m", Color.WHITE, 0.3)
			_text(r.get_center() + Vector2(0, 9 * k), Strings.t("order_come" if stay else "order_stay"), int(28 * k))
		# TASK_46 (H10): the aux companion's power (its colour, a cooldown ring); at a treasure door: the free trial
		if hud.has_aux_button():
			var c2 := hud.aux_rect.get_center()
			var rad2 := hud.aux_rect.size.x * 0.5
			var mate := AuxMate.of(level)
			var door := hud.trial_door()
			KitArt.knob(self, "b_teal" if door != null else "b_purple", c2, rad2, "ui/v4/i_star")
			if mate != null and mate.cool > 0.0:
				KitArt.progress(self, c2, rad2 + 9 * k, 1.0 - mate.cool / maxf(0.1, mate.cooldown()))
			var label := Strings.t("aux_try") if door != null and (mate == null or String(mate.id) != String(door.call("trial_id"))) else Strings.t(String(mate.def.power.name))
			V6.tag(self, Vector2(c2.x, c2.y - rad2 - 12 * k), label, int(20 * k), Color("ffe9a8"))
		# TASK_47: the small map of a hub / loop level ("hubmap" in the level's data): the hall in the middle, a spoke for each way
		# out (west / down / up ...), gold where its find is made, and a ring where the hero is now (placeholder, no design yet)
		var hm: Dictionary = level.data.get("hubmap", {})
		if not hm.is_empty():
			var mc := Vector2(130 * k, 410 * k)      # (left, under the hint bulb: never over the speech line or the right-hand buttons)
			KitArt.fill(self, "ui/v4/f_wide", Rect2(mc - Vector2(110, 86) * k, Vector2(220, 172) * k))
			var me: Vector2 = st.actor().global_position
			var dirs := {"left": Vector2(-62, 0), "right": Vector2(62, 0), "down": Vector2(0, 44), "up": Vector2(0, -44)}
			var in_spoke := false
			for sp in hm.get("spokes", []):
				var end: Vector2 = mc + (dirs.get(String(sp.dir), Vector2.ZERO) as Vector2) * k
				var got: bool = st.has(String(sp.flag))
				KitArt.span(self, "root_log", mc, end, 13.0 * k, Color(1.2, 1.05, 0.7) if got else Color(0.55, 0.55, 0.6))
				KitArt.knob(self, "b_orange" if got else "b_blue", end, 14 * k)
				var ar: Array = sp.get("area", [])
				if ar.size() == 4 and me.x > float(ar[0]) and me.x < float(ar[2]) and me.y > float(ar[1]) and me.y < float(ar[3]):
					in_spoke = true
					KitArt.mid(self, "ring", end, (54 + sin(_t * 5.0) * 4.0) * k, Color.WHITE, _t)
			var hall: Array = hm.get("hall", [])
			var in_hall: bool = hall.size() == 2 and me.x > float(hall[0]) and me.x < float(hall[1]) and not in_spoke
			KitArt.knob(self, "b_green", mc, 20 * k)
			if hm.has("door_flag"):
				_text(mc + Vector2(0, 7) * k, "✓" if st.has(String(hm.door_flag)) else UI.fa(_found(hm)), int(18 * k))
			if in_hall:
				KitArt.mid(self, "ring", mc, (70 + sin(_t * 5.0) * 4.0) * k, Color.WHITE, _t)
		# TASK_46 (H4): ✦ the form of Pilo (and which one now)
		if hud.has_form_button():
			var r2 := hud.form_rect
			KitArt.plate(self, r2.grow(8 * k))
			if (level.companion.get("others") as Array).is_empty():
				_text(r2.get_center() + Vector2(0, 10 * k), "✦" + UI.fa(int(level.companion.get("form"))), int(28 * k))
			else:                                          # TASK_49: which companion walks with him now
				var who := String(level.companion.get("kind_id"))
				var tag := Strings.t("form_verdlin") if who.begins_with("verdlin") else Strings.t("form_pilo") + UI.fa(int(level.companion.call("current_form")))
				_text(r2.get_center() + Vector2(0, 8 * k), "✦ " + tag, int(19 * k))
