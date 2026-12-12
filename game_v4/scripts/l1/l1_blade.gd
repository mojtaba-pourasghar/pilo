class_name L1Bl
extends RefCounted
## TASK_40 row 3 (B): the light blade. A hollow log lies on the hilltop with the blade glinting in its dark mouth; a small
## threatening fog keeper (the V5-6b smoke rig, small) hovers in front of the mouth and his body blocks it (rule 24): the blade
## cannot be taken while he is there. His secret: the ring of the bell mushroom down the slope scares him away (ring it by hand
## or with an arrow, from far off); the costly way is three light arrows (arrows are scarce). Freed, not killed (rule 4).
## Taken, the blade gives Arsam the «ببُر» button (HudV4) that swings it (HeroBody.slash).

const BLADE_GLOW := Color(1.0, 0.82, 0.42)
const BLADE_EDGE := Color(0.35, 0.85, 0.78)


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"l1_hollowlog":
			n = HollowLog.new()
		"l1_bladekeeper":
			n = BladeKeeper.new()
		"l1_bell":
			n = Bell.new()
		_:
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return n


static func keeper_here(tree: SceneTree) -> Node2D:
	for k in tree.get_nodes_in_group("l1_bladekeeper"):
		if not bool(k.get("gone")):
			return k
	return null


## a soft round dark (the inside of the hollow) as a radial gradient: no hard edge
static func _hole_tex() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.06, 0.04, 0.03, 1.0))
	g.add_point(0.55, Color(0.1, 0.07, 0.04, 0.92))
	g.set_color(g.get_point_count() - 1, Color(0.2, 0.13, 0.07, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## ------------------------------------------------------------------------------------------- the hollow log with the blade
class HollowLog extends Node2D:
	var d: Dictionary
	var level: Node
	var taken := false
	var _log: Sprite2D
	var _hole: Sprite2D
	var _blade: Sprite2D
	var _glow: Sprite2D
	var _hero: HeroBody
	var _t := 0.0
	var _told := 0.0
	const H := 170.0
	## the cut face of log_side (art px of 296 x 199): its centre and radius
	const FACE := Vector2(80.0, 118.0)
	const FACE_R := 64.0

	func _ready() -> void:
		z_index = -1                                   # it lies a step back on the hilltop: he walks in front of it (it is no wall)
		add_to_group("l1_hollowlog")
		_log = L1.sprite(self, "log_side", H)
		var k := H / float(_log.texture.get_height())
		var w := float(_log.texture.get_width())
		var face := Vector2(-w * 0.5 + FACE.x, -float(_log.texture.get_height()) + float(Props.bottom_pad(_log.texture)) + FACE.y) * k
		_hole = Sprite2D.new()
		_hole.texture = L1Bl._hole_tex()
		_hole.scale = Vector2.ONE * (FACE_R * 1.6 * k / 128.0)
		_hole.position = face
		_hole.z_index = 1
		add_child(_hole)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(BLADE_GLOW.r, BLADE_GLOW.g, BLADE_GLOW.b, 0.4)
		_glow.scale = Vector2(1.5, 0.8)
		_glow.position = face + Vector2(-4, 6)
		_glow.z_index = 2
		add_child(_glow)
		_blade = Sprite2D.new()
		_blade.texture = L1K.uw("blade")
		_blade.scale = Vector2.ONE * (96.0 / float(_blade.texture.get_width()))
		_blade.rotation = 0.18
		_blade.position = face + Vector2(-6, 14)            # it lies on the floor of the hollow, its tip glinting at the mouth
		_blade.z_index = 3
		add_child(_blade)
		if bool(level.get("l1").get("blade", false)):
			taken = true
			_blade.visible = false
			_glow.visible = false

	func mouth() -> Vector2:
		return _hole.global_position

	func _process(delta: float) -> void:
		_t += delta
		_told = maxf(0.0, _told - delta)
		if taken:
			return
		_glow.modulate.a = 0.3 + 0.15 * sin(_t * 3.0)
		_blade.modulate = Color(1, 1, 1).lerp(Color(1.15, 1.08, 0.95), 0.5 + 0.5 * sin(_t * 3.0))
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		var by := absf(_hero.global_position.x - mouth().x) < 95.0 and absf(_hero.global_position.y - global_position.y) < 80.0
		if not by or not _hero.is_on_floor():
			return
		if L1Bl.keeper_here(get_tree()) != null:
			if _told <= 0.0:
				_told = 4.0
				level.call("_banner", Strings.t("b_line_blade_guarded"))
			return
		_take()

	func _take() -> void:
		taken = true
		level.get("l1")["blade"] = true
		_hero.blade = true
		_hero.pose = "take_low"
		Snd.play("blade", -4.0, 1.0)
		var tw := create_tween()
		tw.tween_property(_blade, "position", _blade.position + Vector2(-40, -20), 0.4)
		tw.parallel().tween_property(_blade, "modulate:a", 0.0, 0.4)
		tw.parallel().tween_property(_glow, "modulate:a", 0.0, 0.4)
		level.call("on_puzzle_step", "blade")
		await get_tree().create_timer(0.95).timeout
		if is_instance_valid(_hero) and _hero.pose == "take_low":
			_hero.pose = ""


## ------------------------------------------------------------------------------------------- the small fog keeper of the blade
class BladeKeeper extends Node2D:
	var d: Dictionary
	var level: Node
	var beast: FogBeast
	var stages := 3
	var gone := false
	var _hero: HeroBody
	var _t := 0.0
	var _cd := 1.6
	var _hurt := 0.0
	var _bar: Control
	var _fill: TextureRect
	var _home := Vector2.ZERO
	const SCALE := 0.7
	const BAR_W := 110.0
	const RANGE := 470.0
	const CHEST := Vector2(0, -95)

	func _enter_tree() -> void:
		add_to_group("strikeable")

	func _ready() -> void:
		z_index = 3
		add_to_group("l1_bladekeeper")
		_home = position
		if bool(level.get("l1").get("blade_keeper_gone", false)) or bool(level.get("l1").get("blade", false)):
			gone = true
			remove_from_group("strikeable")
			visible = false
			return
		beast = FogBeast.new()
		beast.scale = Vector2(-SCALE, SCALE)         # (drawn facing right; he faces the hero coming from the left)
		beast.mood = "idle"
		add_child(beast)
		_bar = Control.new()
		_bar.z_index = 30
		_bar.position = Vector2(-BAR_W * 0.5, -250.0)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bar)
		var fr := TextureRect.new()
		fr.texture = V4.tex("f_bar")
		fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fr.size = Vector2(BAR_W, 28)
		_bar.add_child(fr)
		_fill = TextureRect.new()
		_fill.texture = V4.tex("f_bar_fill")
		_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fill.position = Vector2(BAR_W * 0.12, 7)
		_fill.size = Vector2(BAR_W * 0.76, 14)
		_fill.modulate = Color(0.8, 0.45, 1.0)
		_bar.add_child(_fill)
		for i in 2:
			var nt := ColorRect.new()
			nt.color = Color(0.16, 0.08, 0.2, 0.9)
			nt.size = Vector2(3, 14)
			nt.position = Vector2(BAR_W * 0.12 + BAR_W * 0.76 * float(i + 1) / 3.0 - 1.5, 7)
			_bar.add_child(nt)

	func hit_center() -> Vector2:
		return global_position + CHEST

	func _process(delta: float) -> void:
		if gone:
			return
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		beast.tick(delta)
		position.y = _home.y + sin(_t * 1.6) * 6.0                    # he hovers, never quite still
		_hurt = maxf(0.0, _hurt - delta)
		_fill.size.x = BAR_W * 0.76 * float(stages) / 3.0
		var dx := _hero.global_position.x - global_position.x
		var near := absf(dx) < RANGE and absf(_hero.global_position.y - global_position.y) < 260.0
		beast.mood = "alert" if absf(dx) < RANGE + 250.0 else "idle"
		_bar.visible = absf(dx) < RANGE + 400.0
		if not near or _hurt > 0.0:
			beast.wind = 0.0
			_cd = maxf(_cd, 0.9)
			return
		_cd -= delta
		if _cd < 0.55:
			beast.wind = clampf((0.55 - _cd) / 0.55, 0.0, 1.0)      # the tell: eyes wide, mouth set
		if _cd <= 0.0:
			beast.wind = 0.0
			beast.roar = 0.6
			var from := global_position + Vector2(-34.0, -120.0)
			var to := _hero.global_position + Vector2(0, -70)
			var tf := clampf(from.distance_to(to) / 560.0, 0.55, 1.3)
			Enemy.fire_bolt(level, _hero, "keeper", from, Enemy.lob(from, to, tf, 600.0), 600.0, 0.3, 1)
			_cd = randf_range(2.4, 3.0)

	## a light arrow: one stage of three (the costly way: arrows are scarce)
	func hit(_by: Node = null) -> void:
		if gone:
			return
		stages -= 1
		_hurt = 0.9
		beast.roar = 1.0
		Snd.play("beast_roar", -6.0, 1.5)
		var tw := create_tween()
		tw.tween_property(self, "position:x", position.x + 28.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		beast.modulate = Color(1.8, 1.6, 1.15)
		create_tween().tween_property(beast, "modulate", Color.WHITE, 0.5)
		if stages <= 0:
			_leave("arrows")
		else:
			level.call("_banner", Strings.t("b_line_bladekeeper_hit").replace("{n}", UI.fa(3 - stages)))

	## the bell: he shudders, covers himself and drifts off over the hill into the mist; or the third arrow: he turns to light
	func scare() -> void:
		if gone:
			return
		_leave("bell")

	func _leave(how: String) -> void:
		gone = true
		remove_from_group("strikeable")
		level.get("l1")["blade_keeper_gone"] = true
		_bar.visible = false
		beast.wind = 0.0
		beast.roar = 1.0
		beast.mood = "alert"
		level.call("_banner", Strings.t("b_line_bladekeeper_bell" if how == "bell" else "b_line_bladekeeper_free"))
		Snd.play("beast_roar", -5.0, 1.35)
		var tw := create_tween()
		if how == "bell":
			tw.tween_property(beast, "scale", Vector2(-SCALE * 0.9, SCALE * 1.08), 0.15)        # a shudder ...
			tw.tween_property(beast, "scale", Vector2(-SCALE * 1.05, SCALE * 0.92), 0.15)
			tw.tween_property(beast, "scale", Vector2(-SCALE, SCALE), 0.15)
			tw.tween_callback(func() -> void: beast.scale.x = SCALE)                            # ... he turns away ...
			tw.tween_property(self, "position", position + Vector2(520.0, -260.0), 2.2).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(beast, "modulate:a", 0.0, 2.2).set_delay(0.6)       # ... and is gone into the mist
		else:
			beast.modulate = Color(2.0, 1.8, 1.2)
			tw.tween_property(beast, "modulate:a", 0.0, 1.4)
			tw.parallel().tween_property(beast, "position:y", -90.0, 1.4)
		tw.tween_callback(func() -> void: visible = false)


## ------------------------------------------------------------------------------------------- the bell mushroom
## A big mushroom whose cap carries a bronze bell on a cord at its rim. Ring it by hand (beside it) or with an arrow (from far):
## the ring rolls out in soft gold rings and every blade keeper within reach of the sound flees.
class Bell extends Node2D:
	var d: Dictionary
	var level: Node
	var _mush: Sprite2D
	var _bell: Node2D
	var _bsp: Sprite2D
	var _cord: Line2D
	var _swing := 0.0
	var _vel := 0.0
	var _t := 0.0
	var _lit := 0.0
	var _hand := 0.0
	var _rung := 0
	var _tx_still: Texture2D = load("res://art/rig/en07_stumpguard/bell.png")
	var _tx_lit: Texture2D = load("res://art/rig/en07_stumpguard/bell_lit.png")
	const MUSH_H := 230.0
	const HOOK := Vector2(58.0, -150.0)          ## where the cord hangs from the cap's rim (relative to the stem's foot)
	const CORD := 40.0
	const REACH := 1100.0

	func _enter_tree() -> void:
		add_to_group("strikeable")

	func _ready() -> void:
		z_index = 2
		add_to_group("l1_bell")
		_mush = L1.sprite(self, "mush_red_on", MUSH_H)
		_mush.modulate = Color(0.95, 0.85, 0.75)
		_cord = Line2D.new()
		_cord.width = 3.0
		_cord.default_color = Color(0.36, 0.25, 0.14)
		_cord.z_index = 1
		add_child(_cord)
		_bell = Node2D.new()
		_bell.position = HOOK
		_bell.z_index = 2
		add_child(_bell)
		_bsp = Sprite2D.new()
		_bsp.texture = _tx_still
		_bsp.centered = false
		var k := 70.0 / float(_bsp.texture.get_height())
		_bsp.scale = Vector2(k, k)
		_bsp.offset = Vector2(-_bsp.texture.get_width() * 0.5, 0.0)         # (its leafy top is the hanging point)
		_bsp.position = Vector2(0, CORD)
		_bell.add_child(_bsp)

	func by_hand() -> bool:
		return true

	func hit_center() -> Vector2:
		return global_position + HOOK + Vector2(0, CORD + 34.0)

	func hit(_by: Node = null) -> void:
		_vel += 7.0 * (1.0 if randf() < 0.5 else -1.0)
		_lit = 1.0
		_hand = 0.3
		_rung += 1
		Snd.play("bell_ring", -3.0, 1.0)
		for i in 3:
			_ring_wave(i * 0.22)
		var any := false
		for k in get_tree().get_nodes_in_group("l1_bladekeeper"):
			if not bool(k.get("gone")) and (k as Node2D).global_position.distance_to(global_position) < REACH:
				k.call("scare")
				any = true
		if not any and _rung == 1:
			level.call("_banner", Strings.t("b_line_bell_far"))
		level.get("l1")["bell_rung"] = true

	func _ring_wave(delay: float) -> void:
		var r := Line2D.new()
		r.width = 5.0
		r.default_color = Color(1.0, 0.8, 0.4, 0.0)
		r.material = BowShot._add()
		r.z_index = 6
		for i in 33:
			var a := TAU * float(i) / 32.0
			r.add_point(Vector2(cos(a), sin(a)) * 30.0)
		r.position = hit_center() - global_position
		add_child(r)
		var tw := r.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(r, "default_color:a", 0.55, 0.05)
		tw.tween_property(r, "scale", Vector2(7.0, 7.0), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(r, "default_color:a", 0.0, 1.1)
		tw.parallel().tween_property(r, "width", 1.5, 1.1)
		tw.tween_callback(r.queue_free)

	func _process(delta: float) -> void:
		_t += delta
		_lit = maxf(0.0, _lit - delta * 0.7)
		_hand = maxf(0.0, _hand - delta)
		# the bell is a pendulum on its cord (a breath of wind keeps it rocking a little; a strike swings it hard)
		var acc := -14.0 * sin(_swing) - 1.6 * _vel + 0.25 * sin(_t * 1.3)
		_vel += acc * delta
		_swing += _vel * delta
		_bell.rotation = _swing
		var want := _tx_lit if _lit > 0.3 else _tx_still
		if _bsp.texture != want:
			_bsp.texture = want
		var k := 70.0 / float(_bsp.texture.get_height())
		_bsp.scale = Vector2(k, k)
		_bsp.offset = Vector2(-_bsp.texture.get_width() * 0.5, 0.0)
		_cord.clear_points()
		_cord.add_point(HOOK + Vector2(0, -6))
		_cord.add_point(HOOK + Vector2(-sin(_swing), cos(_swing)) * CORD)
		_mush.scale.y = absf(_mush.scale.x) * (1.0 - 0.04 * sin(_hand / 0.3 * PI))
