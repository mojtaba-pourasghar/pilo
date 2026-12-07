class_name L1S
extends RefCounted
## Step 14 (docs/LEVEL_CH01_L1_SCENARIO_V3.md sections 4 and 5): the pieces the scenes of level 1 still missed. Every one of them has
## a way round, so nobody is ever shut in.
##   l1_lure        {x, y}               A6: the guard's secret - he cannot leave a light. Walk to the mushroom lamp: it lights, he
##                                       goes to it and stays there, the egg is free (bypass: bush and cloak, as before)
##   l1_snare       {x, y}               A4: a vine on the floor shivers, then grabs for a moment (bypass: jump over it)
##   l1_lightbridge {x, y, x1}           B2: a log nobody sees over a gully until a light arrow wakes the crystal at x (bypass: go
##                                       down and bounce out on the mushroom)
##   l1_pilogate    {x, y, lever_x}      B4: planks only Pilo can slip under; he pulls the lever (bypass: spring and branch above)

static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"l1_lure":
			n = Lure.new()
		"l1_snare":
			n = Snare.new()
		"l1_lightbridge":
			n = LightBridge.new()
		"l1_pilogate":
			n = PiloGate.new()
		_:
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return n


static func _glow(parent: Node, at: Vector2, size: float, col: Color) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = BowShot._soft_dot()
	g.material = BowShot._add()
	g.modulate = col
	g.scale = Vector2.ONE * (size / float(g.texture.get_width()))
	g.position = at
	parent.add_child(g)
	return g


# ------------------------------------------------------------------------------------------------ A6: the lure lamp
class Lure extends Node2D:
	var d: Dictionary
	var level: Node
	var lit := false
	var _sp: Sprite2D
	var _light: Sprite2D
	var _t := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("l1_lure")
		_sp = L1.sprite(self, "lure_off", 150.0)
		_light = L1S._glow(self, Vector2(0, -100), 380.0, Color(1.0, 0.8, 0.35, 0.18))

	func _process(delta: float) -> void:
		_t += delta
		var hero := L1.hero_of(self)
		if not lit:
			_light.modulate.a = 0.16 + 0.1 * sin(_t * 3.4)      # it beckons
			if hero != null and absf(hero.global_position.x - global_position.x) < 85.0 and absf(hero.global_position.y - global_position.y) < 140.0:
				light()
		else:
			_light.modulate.a = lerpf(_light.modulate.a, 0.75 + 0.08 * sin(_t * 5.0), 0.1)

	func light() -> void:
		if lit:
			return
		lit = true
		var h := _sp.texture.get_height() * _sp.scale.y
		_sp.texture = L1.tex("lure_on")
		_sp.scale = Vector2.ONE * (h / float(_sp.texture.get_height()))
		_sp.offset = Vector2(-_sp.texture.get_width() * 0.5, -float(_sp.texture.get_height()) + float(Props.bottom_pad(_sp.texture)))
		Snd.play("spring", -8.0)
		for g in get_tree().get_nodes_in_group("l1_guard"):
			if absf(g.global_position.x - global_position.x) < 600.0 and absf(g.global_position.y - global_position.y) < 200.0:
				g.lure(global_position.x)
		level.call("say_queued", Strings.t("l1_lured"), 3.5)


# ------------------------------------------------------------------------------------------------ A4: the grabbing vine
class Snare extends Node2D:
	var d: Dictionary
	var level: Node
	var state := "wait"             ## wait, warn, hold, rest
	var _t := 0.0
	var _arms: Array = []

	func _ready() -> void:
		z_index = 6
		var bed := Sprite2D.new()               # the cue beforehand: a dark, churned patch in the bright grass
		bed.texture = BowShot._soft_dot()
		bed.modulate = Color(0.1, 0.03, 0.12, 0.85)
		bed.scale = Vector2(230.0, 54.0) / float(bed.texture.get_width())
		bed.position = Vector2(0.0, 4.0)
		add_child(bed)
		for side in [-1.0, 1.0]:
			var s := Sprite2D.new()
			s.texture = L1.tex("snare_vine")
			s.centered = false
			s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height())
			var k := 185.0 / float(s.texture.get_height())
			s.scale = Vector2(k * -side, k)
			s.position = Vector2(66.0 * side, 6.0)
			s.modulate = Color(0.66, 0.4, 0.72)              # dusky violet: it must not melt into the green
			s.rotation = 1.22 * side           # low over the floor, curled up a little, pointing away from the middle
			add_child(s)
			_arms.append([s, side])

	func _process(delta: float) -> void:
		_t += delta
		var hero := L1.hero_of(self)
		if hero == null:
			return
		var on_it := absf(hero.global_position.x - global_position.x) < 62.0 and absf(hero.global_position.y - global_position.y) < 34.0 and hero.is_on_floor()
		var want := 1.22
		var shake := 0.0
		match state:
			"wait":
				shake = 0.03 * sin(_t * 2.0)
				if on_it:
					_go("warn")
			"warn":
				want = 0.95
				shake = 0.12 * sin(_t * 46.0)
				if _t > 0.42:
					if on_it:
						_go("hold")
						hero.hurt_t = 1.1                       # the control rests: no hurt, only held
						hero.velocity = Vector2.ZERO
						hero.bumped.emit()
						level.call("say_queued", Strings.t("l1_snared"), 3.0)
					else:
						_go("rest")
			"hold":
				want = -0.34
				if hero.hurt_t > 0.0:
					hero.velocity.x = 0.0
				if _t > 1.1:
					_go("rest")
			"rest":
				if _t > 2.5 and not on_it:
					_go("wait")
		for a in _arms:
			var s: Sprite2D = a[0]
			s.rotation = lerpf(s.rotation, want * float(a[1]) + shake, 1.0 - exp(-18.0 * delta))

	func _go(to: String) -> void:
		state = to
		_t = 0.0


# ------------------------------------------------------------------------------------------------ B2: the hidden log bridge
class LightBridge extends L1B.Target:
	var _log: Sprite2D
	var _hint: Sprite2D
	var _crystal: Sprite2D
	var _glow: Sprite2D
	var _t := 0.0

	func _ready() -> void:
		z_index = 2
		hit_y = -110.0
		var len := float(d.x1) - global_position.x
		_log = Sprite2D.new()
		_log.texture = L1.tex("log_bark")
		_log.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_log.centered = false
		var k := (len + 90.0) / float(_log.texture.get_width())
		_log.scale = Vector2(k, minf(k, 0.8))
		_log.offset = Vector2(0, -_log.texture.get_height() * 0.14)
		_log.position = Vector2(-45.0, 0.0)
		_log.modulate = Color(0.7, 1.0, 0.9, 0.13)           # barely there: a shape in the mist
		add_child(_log)
		_glow = L1S._glow(self, Vector2(0, -110), 190.0, Color(0.55, 1.0, 0.8, 0.5))
		_crystal = Sprite2D.new()
		_crystal.texture = L1.tex("glow_b")
		_crystal.scale = Vector2.ONE * (84.0 / float(_crystal.texture.get_height()))
		_crystal.position = Vector2(0, -110)
		add_child(_crystal)

	func _process(delta: float) -> void:
		_t += delta
		if done:
			_glow.modulate.a = 0.28 + 0.05 * sin(_t * 2.0)
			return
		_glow.scale = Vector2.ONE * (190.0 / float(_glow.texture.get_width())) * (1.0 + 0.18 * sin(_t * 3.2))
		_crystal.position.y = -110.0 + sin(_t * 1.8) * 8.0
		_log.modulate.a = 0.1 + 0.07 * maxf(0.0, sin(_t * 1.6))

	func _on_hit() -> void:
		remove_from_group("strikeable")
		var tw := create_tween()
		tw.tween_property(_log, "modulate", Color(0.82, 0.86, 0.9, 1.0), 0.7)
		Props.one_way_body(self, Vector2(-40.0, 0), Vector2(float(d.x1) - global_position.x + 40.0, 0))
		Snd.play("dew", -2.0)
		level.call("say_queued", Strings.t("l1_bridge_lit"), 3.0)


# ------------------------------------------------------------------------------------------------ B4: the gate only Pilo passes
class PiloGate extends Node2D:
	var d: Dictionary
	var level: Node
	var open := false
	var _gate: Sprite2D
	var _lever: Sprite2D
	var _body: StaticBody2D
	var _near_t := 0.0
	var _sent := false
	var _told := false

	func _ready() -> void:
		z_index = 3
		_gate = L1.sprite(self, "wood_gate", 330.0)
		_gate.modulate = Color(0.84, 0.86, 0.95)
		_lever = L1.sprite(self, "lever_off", 120.0)
		_lever.position.x = float(d.lever_x) - global_position.x
		_body = StaticBody2D.new()
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(70, 340)
		c.shape = r
		c.position = Vector2(0, -170)
		_body.add_child(c)
		add_child(_body)

	func _process(delta: float) -> void:
		if open or _sent:
			return
		var hero := L1.hero_of(self)
		if hero == null:
			return
		var near := absf(hero.global_position.x - global_position.x) < 260.0 and absf(hero.global_position.y - global_position.y) < 300.0 and hero.global_position.x < global_position.x      # (hopping at the planks counts too)
		if not near:
			_near_t = 0.0
			return
		var pilo: L1B.Pilo = level.pilo
		if not _told:
			_told = true
			level.call("say_queued", Strings.t("l1_pilo_gap" if pilo != null else "l1_gate_over"), 3.5)
		if pilo == null:
			return
		_near_t += delta
		if _near_t > 0.9:                                   # a moment of courage first
			_sent = true
			pilo.send_to(float(d.lever_x) - 30.0, global_position.y, pull)

	func pull() -> void:
		open = true
		_lever.texture = L1.tex("lever_on")
		_lever.offset = Vector2(-_lever.texture.get_width() * 0.5, -float(_lever.texture.get_height()) + float(Props.bottom_pad(_lever.texture)))
		Snd.play("spring", -6.0)
		_body.queue_free()
		var tw := create_tween()
		tw.tween_property(_gate, "position:y", -300.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)      # drawn up
		tw.parallel().tween_property(_gate, "modulate:a", 0.0, 0.9).set_delay(0.3)
