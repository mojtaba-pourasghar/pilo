class_name L1O
extends RefCounted
## TASK_40 row 4 (B): the octopus of the pond's lair guards key 1 of the cage (rule 4: nobody is hurt, nothing is cut off).
##   l1_octo {x, y}   y = the floor of the pit; the key (l1_ckey slot 1) lies in the stone niche a little way to the left.
## He lurks (arms sway, eyes half shut). Whoever comes within his reach is seized by an arm that is held by THREE RINGS OF MIST; the air
## runs down fast while he holds (HeroBody.grip_drain). With the light blade (the «ببُر» button) the rings are cut as each one lights up
## (three timed cuts); each cut ring bursts into light. The third frees him: the octopus lets go in a cloud of ink and withdraws into his lair
## for a while (the arm is never cut). Without the blade, five light arrows at his eyes make him let go and withdraw the same way.

const OCT := "res://art/octo/%s.png"
const PERIOD := 2.4            ## the rings light up one after the other, 0.8 s each (the window is the middle 0.45 s)
const WIN := Vector2(0.15, 0.6)
const REACH := 300.0           ## how far from the lair his arm reaches the hero
const RETREAT := 30.0
const GRIP_DRAIN := 1.7


static func t(n: String) -> Texture2D:
	return load(OCT % n)


static func make(d: Dictionary, level: Node) -> Node2D:
	if String(d.type) != "l1_octo":
		return null
	var n := Octo.new()
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return n


static func spr(parent: Node, name: String, h: float, pos: Vector2, pivot_top := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = t(name)
	var k := h / float(s.texture.get_height())
	s.scale = Vector2(k, k)
	s.position = pos
	if pivot_top:
		s.centered = false
		s.offset = Vector2(-s.texture.get_width() * 0.5, 0.0)
	parent.add_child(s)
	return s


## ------------------------------------------------------------------------------------------------- a ring of mist round the seizing arm
class Ring extends Node2D:
	var octo: Node2D
	var idx := 0
	var cut := false
	var _sp: Sprite2D

	func _ready() -> void:
		_sp = L1O.spr(self, "ring_%d" % idx, 170.0, Vector2.ZERO)
		_sp.modulate = Color(0.9, 0.75, 1.0, 0.95)
		add_to_group("l1_bladeable")

	func blade_center() -> Vector2:
		return global_position

	func active() -> bool:
		return octo.call("ring_active", idx)

	func blade_hit(_h: Node) -> bool:
		if cut:
			return false
		if not active():
			octo.call("miss")
			return false
		cut = true
		remove_from_group("l1_bladeable")
		octo.call("ring_cut", self)
		return true

	func _process(_delta: float) -> void:
		if cut:
			return
		var on := active()
		var k := 1.0 + (0.12 if on else 0.0)
		_sp.scale = Vector2.ONE * (170.0 / float(_sp.texture.get_height())) * k
		_sp.modulate = Color(1.6, 1.25, 0.7, 1.0) if on else Color(0.8, 0.6, 1.0, 0.9)           # (gold while it can be cut, violet while it holds)


## ------------------------------------------------------------------------------------------------- the octopus
class Octo extends Node2D:
	var d: Dictionary
	var level: Node
	var state := "lurk"            ## lurk | wind | held | gone
	var cuts := 0
	var arrows := 0
	var _hero: HeroBody
	var _t := 0.0
	var _st := 0.0
	var _ht := 0.0
	var _hold_at := Vector2.ZERO
	var _told := 0.0
	var _arms: Array = []
	var _arm_base: Array = []
	var _grab: Sprite2D
	var _eyes: Array = []
	var _face: Sprite2D
	var _beak: Sprite2D
	var _body: Node2D
	var _rings: Array = []
	var _niche: Sprite2D
	const BODY_K := 0.62
	const EYE_C := Vector2(0.0, -135.0)
	const GRIP_FROM := Vector2(-8.0, -95.0)

	func _enter_tree() -> void:
		add_to_group("strikeable")

	func _ready() -> void:
		z_index = 9
		add_to_group("l1_octo")
		_niche = Sprite2D.new()
		_niche.texture = L1K.uw("niche")
		_niche.scale = Vector2.ONE * (220.0 / float(_niche.texture.get_height()))
		_niche.position = Vector2(-230.0, -110.0)
		_niche.z_index = -1
		add_child(_niche)
		_body = Node2D.new()
		_body.scale = Vector2(BODY_K, BODY_K)
		add_child(_body)
		var m := L1O.spr(_body, "mantle", 330.0, Vector2(36.0, -215.0))
		m.z_index = 0
		for i in 3:                                                              # the lazy arms on the floor (behind the face)
			var nm: String = ["arm_long", "arm_curl", "arm_straight"][i]
			var a := L1O.spr(_body, nm, [190.0, 150.0, 200.0][i], Vector2([-70.0, 90.0, 20.0][i], 0.0), true)
			a.z_index = 1
			a.scale.y *= -1.0                                                    # (hanging from the body onto the floor: top is the base)
			a.position.y = -[40.0, 30.0, 20.0][i]
			a.rotation = [0.5, -0.4, 0.0][i]
			_arms.append(a)
			_arm_base.append(a.rotation)
		_face = L1O.spr(_body, "face", 240.0, Vector2(-10.0, -120.0))
		_face.z_index = 2
		_beak = L1O.spr(_body, "beak_closed", 60.0, Vector2(-8.0, -82.0))
		_beak.z_index = 3
		for sx in [-1.0, 1.0]:
			var e := L1O.spr(_body, "eye_half", 64.0, Vector2(sx * 74.0 - 10.0, -205.0))
			e.z_index = 3
			e.scale.x *= sx
			_eyes.append(e)
		_grab = L1O.spr(self, "arm_straight", 100.0, GRIP_FROM, true)
		_grab.z_index = 30
		_grab.visible = false
		if bool(level.get("l1").get("octo_done", false)):
			_set_gone()

	func hit_center() -> Vector2:
		return global_position + EYE_C

	func _set_gone() -> void:
		state = "gone"
		_st = 0.0
		visible = false
		remove_from_group("strikeable")

	## ring i can be cut now (its 0.45 s window of the 0.8 s slot)
	func ring_active(i: int) -> bool:
		var p := fmod(_ht, L1O.PERIOD) - 0.8 * float(i)
		return state == "held" and p >= L1O.WIN.x and p <= L1O.WIN.y

	## a hand on the key (or a swimmer too near): the arm comes
	func provoke() -> void:
		if state == "lurk":
			state = "wind"
			_st = 0.0

	func miss() -> void:
		if _told <= 0.0:
			_told = 3.0
			level.call("_banner", Strings.t("b_line_octo_miss"))

	func ring_cut(r: Node2D) -> void:
		cuts += 1
		Snd.play("bell_ring", -6.0, 1.9)
		Snd.play("blade", -3.0, 1.2)
		var b := Sprite2D.new()                                                 # a burst of gold-teal light where the ring was
		b.texture = BowShot._soft_dot()
		b.material = BowShot._add()
		b.modulate = Color(1.0, 0.82, 0.4, 0.9)
		b.global_position = r.global_position
		b.z_index = 12
		level.add_child(b)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(5.5, 5.5), 0.35)
		tw.parallel().tween_property(b, "modulate:a", 0.0, 0.35)
		tw.tween_callback(b.queue_free)
		r.visible = false
		if cuts >= 3:
			_release("blade")
		else:
			level.call("_banner", Strings.t("b_line_octo_cut").replace("{n}", UI.fa(cuts)))

	## a light arrow at the eyes (also the way out without the blade: five of them)
	func hit(_by: Node = null) -> void:
		if state == "gone":
			return
		arrows += 1
		_eyes_flash()
		Snd.play("beast_roar", -9.0, 1.7)
		if arrows >= 5:
			arrows = 0
			if state == "held":
				_release("arrows")
			else:
				_retreat()
		else:
			level.call("_banner", Strings.t("b_line_octo_arrow").replace("{n}", UI.fa(arrows)))

	func _eyes_flash() -> void:
		for e in _eyes:
			(e as Sprite2D).modulate = Color(2.0, 1.6, 1.3)
			create_tween().tween_property(e, "modulate", Color.WHITE, 0.4)

	func _grab_hero() -> void:
		state = "held"
		_ht = 0.0
		cuts = 0
		_hold_at = _hero.global_position
		_grab.visible = true
		_hero.grip_drain = L1O.GRIP_DRAIN
		Snd.play("beast_roar", -4.0, 0.6)
		level.call("_banner", Strings.t("b_line_octo_grab" if _hero.blade else "b_line_octo_grab_noblade"))
		var dir := (_hero.global_position + Vector2(0, -70) - (global_position + GRIP_FROM)).normalized()
		for r in _rings:
			if is_instance_valid(r):
				r.queue_free()
		_rings.clear()
		if _hero.blade:
			for i in 3:
				var r := Ring.new()
				r.octo = self
				r.idx = i
				level.add_child(r)
				r.z_index = 40
				_rings.append(r)

	func _release(how: String) -> void:
		_let_go()
		level.get("l1")["octo_freed"] = true
		level.call("_banner", Strings.t("b_line_octo_free" if how == "blade" else "b_line_octo_free_arrows"))
		_ink(_hero.global_position + Vector2(0, -80))
		_retreat()

	func _let_go() -> void:
		if _hero != null:
			_hero.grip_drain = 0.0
		_grab.visible = false
		for r in _rings:
			if is_instance_valid(r):
				r.queue_free()
		_rings.clear()

	func _ink(at: Vector2) -> void:
		for i in 2:
			var s := Sprite2D.new()
			s.texture = L1O.t("ink_big")
			s.global_position = at + Vector2(randf_range(-40, 40), randf_range(-30, 30))
			s.scale = Vector2.ONE * 0.5
			s.z_index = 13
			s.modulate.a = 0.95
			level.add_child(s)
			var tw := s.create_tween()
			tw.tween_property(s, "scale", Vector2.ONE * 1.5, 1.6)
			tw.parallel().tween_property(s, "modulate:a", 0.0, 2.2)
			tw.tween_callback(s.queue_free)

	func _retreat() -> void:
		state = "gone"
		_st = 0.0
		remove_from_group("strikeable")
		_ink(global_position + Vector2(0, -150))
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.8)
		tw.tween_callback(func() -> void: visible = false)

	func _process(delta: float) -> void:
		_t += delta
		_told = maxf(0.0, _told - delta)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		for i in _arms.size():                                                  # the arms never lie still
			(_arms[i] as Sprite2D).rotation = float(_arm_base[i]) + sin(_t * (1.1 + 0.3 * i) + float(i)) * 0.18
		_body.scale = Vector2(BODY_K, BODY_K * (1.0 + sin(_t * 1.6) * 0.025))
		var lid := 0.0
		match state:
			"lurk":
				_set_eyes("eye_half" if int(_t * 0.5) % 5 != 0 else "eye_closed")
				var keyed := not bool(level.get("l1").get("key1", false))
				var dx := _hero.global_position.x - global_position.x
				if keyed and _hero.swimming and absf(dx) < L1O.REACH and absf(_hero.global_position.y - global_position.y) < 260.0 and _hero.global_position.y > global_position.y - 330.0:
					state = "wind"
					_st = 0.0
					_set_eyes("eye_angry")
					if _told <= 0.0:
						_told = 4.0
						level.call("_banner", Strings.t("b_line_octo_wind"))
			"wind":
				_st += delta
				_set_eyes("eye_wide" if _st < 0.5 else "eye_angry")
				_beak.texture = L1O.t("beak_half")
				if _st >= 0.9:
					_beak.texture = L1O.t("beak_open")
					if _hero.swimming:
						_grab_hero()
					else:
						state = "lurk"
				elif absf(_hero.global_position.x - global_position.x) > L1O.REACH + 160.0:
					state = "lurk"
			"held":
				_ht += delta
				_set_eyes("eye_angry")
				_hold()
				if level.get("_defeated") or level.get("_rescuing") or not _hero.swimming:
					_let_go()
					state = "lurk"
					_beak.texture = L1O.t("beak_closed")
			"gone":
				_st += delta
				if _st >= L1O.RETREAT and not bool(level.get("l1").get("key1", false)):
					state = "lurk"
					visible = true
					arrows = 0
					modulate.a = 0.0
					add_to_group("strikeable")
					create_tween().tween_property(self, "modulate:a", 1.0, 1.0)
		if state != "wind" and state != "held":
			_beak.texture = L1O.t("beak_closed")

	func _set_eyes(n: String) -> void:
		for e in _eyes:
			if (e as Sprite2D).texture != L1O.t(n):
				(e as Sprite2D).texture = L1O.t(n)

	## the arm holds the hero where he was seized (a little drawn toward the lair), the rings wrap round it, the air runs down
	func _hold() -> void:
		var tgt := _hold_at.lerp(global_position + Vector2(-60, -120), 0.08)
		_hero.global_position = _hero.global_position.lerp(tgt, 0.12)
		_hero.velocity = Vector2.ZERO
		var from := global_position + GRIP_FROM
		var chest := _hero.global_position + Vector2(0, -70)
		var v := chest - from
		_grab.visible = true
		_grab.position = GRIP_FROM
		_grab.rotation = v.angle() - PI * 0.5
		_grab.scale = Vector2(0.55, maxf(v.length(), 60.0) / float(_grab.texture.get_height()))
		var dir := v.normalized()
		for i in _rings.size():
			var r: Node2D = _rings[i]
			if is_instance_valid(r):
				r.global_position = chest - dir * (40.0 + 38.0 * float(i)) + Vector2(0, sin(_t * 3.0 + i) * 4.0)
