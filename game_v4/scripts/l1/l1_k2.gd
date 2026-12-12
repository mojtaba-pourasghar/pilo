class_name L1K2
extends RefCounted
## TASK_40 row 5 (B): key 2 of Pilo's cage lies in ONE of three new spaces (the seed, rule 3); a carved stone on the main path shows which.
##   l1_carve  {x, y}                 the stone: the carved symbol of the right space glows gold (the other two are dim)
##   l1_portal {x, y, idx, to:[x,y], back}  an arch: stand a moment inside it and a dark dip carries him to the space (idx 0 canopy / 1 log / 2 falls)
##   l1_alcove {x, y, idx}            the end of a space: the key (level.key_spot == idx) or, in the two others, a reward and a clue
##   l1_fall   {x, y, w, h, on, off}  a curtain of water pouring in turns: while it pours it shoves back (no harm), then it stops: a time to pass
## The symbols (the same carvings as the mirrors): 0 drop = the falls, 1 leaf = the canopy, 2 gear = the hollow log.

const SYM_OF := [1, 2, 0]                        ## space idx -> symbol
const X0 := [21000.0, 26000.0, 31000.0]                 ## where the three spaces lie (far right of the main path, reached by the arches)


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"l1_carve":
			n = Carve.new()
		"l1_portal":
			n = Portal.new()
		"l1_alcove":
			n = Alcove.new()
		"l1_fall":
			n = Fall.new()
		_:
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return n


## ------------------------------------------------------------------------------------------------- the carved stone
class Carve extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _marks: Array = []
	var _told := false

	func _ready() -> void:
		add_to_group("l1_carve")
		z_index = -1
		var st := L1.sprite(self, "stone_b", 230.0)
		st.modulate = Color(0.62, 0.62, 0.7)
		for i in 3:
			var c := Sprite2D.new()
			c.texture = L1K.sym_tex(int(L1K2.SYM_OF[i]))
			c.scale = Vector2.ONE * 58.0 / float(c.texture.get_height())
			c.position = Vector2(-80.0 + 80.0 * float(i), -135.0)
			c.z_index = 1
			add_child(c)
			_marks.append(c)

	func _process(delta: float) -> void:
		_t += delta
		var right: int = int(level.get("key_spot"))
		for i in _marks.size():
			var c: Sprite2D = _marks[i]
			c.modulate = Color(1.0, 0.86, 0.5, 0.8 + 0.2 * sin(_t * 3.0)) if i == right else Color(0.5, 0.5, 0.58, 0.45)
		if not _told:
			var h := L1.hero_of(self)
			if h != null and absf(h.global_position.x - global_position.x) < 260.0:
				_told = true
				level.call("_banner", Strings.t("b_line_carve"))


## ------------------------------------------------------------------------------------------------- an arch to a space
class Portal extends Area2D:
	var d: Dictionary
	var level: Node
	var idx := 0
	var _hero: HeroBody
	var _stay := 0.0
	var _busy := false
	var _t := 0.0
	var _told := false
	var _glow: Sprite2D
	const NEED := 0.55

	func _ready() -> void:
		idx = int(d.get("idx", 0))
		add_to_group("l1_portal")
		z_index = -1
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(170, 200)
		sh.shape = r
		sh.position = Vector2(0, -100)
		add_child(sh)
		var arch := Sprite2D.new()
		arch.texture = L1K.uw("cave")
		var k := 250.0 / float(arch.texture.get_width())
		arch.scale = Vector2(k, k)
		arch.position = Vector2(0, -float(arch.texture.get_height()) * k * 0.5 + 6.0)
		arch.modulate = Color(0.85, 0.86, 0.95)
		add_child(arch)
		var sym := Sprite2D.new()
		sym.texture = L1K.sym_tex(int(L1K2.SYM_OF[idx]))
		sym.scale = Vector2.ONE * 46.0 / float(sym.texture.get_height())
		sym.position = Vector2(0, -float(arch.texture.get_height()) * k * 0.52)
		sym.modulate = Color(1.0, 0.86, 0.5)
		add_child(sym)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.82, 0.45, 0.25)
		_glow.scale = Vector2(2.4, 3.0)
		_glow.position = Vector2(0, -100)
		add_child(_glow)

	func _process(delta: float) -> void:
		_t += delta
		_glow.modulate.a = 0.2 + 0.08 * sin(_t * 2.4) + (0.25 * clampf(_stay / NEED, 0.0, 1.0))
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if _busy:
			return
		var inside := overlaps_body(_hero)
		if inside and not _told:
			_told = true
			var key := "b_line_portal_back" if bool(d.get("back", false)) else ("b_line_portal_right" if idx == int(level.get("key_spot")) else "b_line_portal_wrong")
			level.call("_banner", Strings.t(key))
		if inside and _hero.is_on_floor() and absf(_hero.velocity.x) < 90.0:
			_stay += delta
			if _stay >= NEED:
				_go()
		else:
			_stay = maxf(0.0, _stay - delta * 2.0)

	func _go() -> void:
		_busy = true
		var to := Vector2(float(d.to[0]), float(d.to[1]))
		var layer := CanvasLayer.new()
		layer.layer = 90
		var cr := ColorRect.new()
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		cr.color = Color(0.01, 0.02, 0.04, 0.0)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(cr)
		level.add_child(layer)
		var tw := create_tween()
		tw.tween_property(cr, "color:a", 1.0, 0.8)
		tw.tween_callback(func() -> void:
			_hero.global_position = to
			_hero.velocity = Vector2.ZERO
			level.cam.call("snap")
			var l1: Dictionary = level.get("l1")
			if bool(d.get("back", false)):
				l1["k2_at"] = -1
				l1.erase("cp_override")
			else:
				l1["k2_at"] = idx
				l1["cp_override"] = to)
		tw.tween_interval(0.25)
		tw.tween_property(cr, "color:a", 0.0, 0.9)
		tw.tween_callback(func() -> void:
			if bool(d.get("back", false)):
				level.call("_banner", Strings.t("b_line_space_out"))
			else:
				level.call("say_queued", Strings.t("b_line_space_in" if idx == int(level.get("key_spot")) else "b_line_space_in_wrong"), 5.0)
			layer.queue_free()
			_busy = false
			_stay = -1.0)                       # (he has to step away and come again)


## ------------------------------------------------------------------------------------------------- the end of a space
class Alcove extends Node2D:
	var d: Dictionary
	var level: Node
	var idx := 0
	var _told := false
	var _t := 0.0

	func _ready() -> void:
		idx = int(d.get("idx", 0))
		add_to_group("l1_alcove")
		z_index = -1
		var st := L1.sprite(self, "stone_b", 120.0)
		st.modulate = Color(0.7, 0.7, 0.78)
		st.position = Vector2(0, 0)
		if idx != int(level.get("key_spot")):                                   # not here: a small reward (coins, arrows)
			var chest := Props.make({"type": "chest", "x": position.x - 60.0, "y": position.y, "drops": 7}, level)
			level.add_child(chest)
			var pk := Props.make({"type": "pickup", "kind": "arrows", "n": 3, "x": position.x + 70.0, "y": position.y - 30.0}, level)
			level.add_child(pk)

	func _process(delta: float) -> void:
		_t += delta
		if idx == int(level.get("key_spot")):
			if not _told and bool(level.get("l1").get("key2", false)):      # the key is in his hand: the way out is the arch at the end
				_told = true
				level.call("_banner", Strings.t("b_line_space_key_got"))
			return
		if _told:
			return
		var h := L1.hero_of(self)
		if h != null and absf(h.global_position.x - global_position.x) < 140.0:
			_told = true
			level.call("_banner", Strings.t("b_line_decoy"))


## ------------------------------------------------------------------------------------------------- the falls: a curtain pouring in turns
class Fall extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _on := false
	var _w := 260.0
	var _h := 520.0
	var _hero: HeroBody
	var _snd := 0.0
	const PUSH := 900.0

	func pouring() -> bool:
		return _on

	## seconds until the next pour begins (0 while it pours): the bot (and a player's eye) waits for a long enough rest
	func time_to_pour() -> float:
		if _on:
			return 0.0
		return _cycle() - fmod(_t, _cycle())

	func _ready() -> void:
		add_to_group("l1_fall")
		_w = float(d.get("w", 260.0))
		_h = float(d.get("h", 520.0))
		z_index = 9
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(_w, _h)
		sh.shape = r
		sh.position = Vector2(0, -_h * 0.5)
		add_child(sh)
		_t = float(d.get("phase", 0.0))

	func _cycle() -> float:
		return float(d.get("on", 2.6)) + float(d.get("off", 3.0))

	func _process(delta: float) -> void:
		_t += delta
		var ph := fmod(_t, _cycle())
		var warn := float(d.get("warn", 0.7))
		var was := _on
		_on = ph < float(d.get("on", 2.6))
		_warning = ph >= _cycle() - warn
		if _on != was:
			Snd.play("splash", -9.0, 0.8)
		if _hero == null:
			_hero = L1.hero_of(self)
		elif _on and overlaps_body(_hero):
			_hero.velocity.x = -PUSH * signf(float(d.get("dir", 1.0)))          # it shoves him back (no harm, nothing breaks)
			_hero.velocity.y = maxf(_hero.velocity.y, 120.0)
		queue_redraw()

	var _warning := false

	func _draw() -> void:
		var a := 0.0
		if _on:
			a = 0.62
		elif _warning:
			a = 0.18 + 0.12 * sin(_t * 30.0)                 # (a trickle and a shiver: it is about to pour)
		if a <= 0.0:
			# a thin dripping edge while it rests: the place is known
			for i in 5:
				var x := -_w * 0.5 + _w * float(i) / 4.0
				var y := fposmod(_t * 160.0 + float(i) * 97.0, _h)
				draw_circle(Vector2(x, -_h + y), 3.0, Color(0.55, 0.85, 0.9, 0.55))
			return
		var cols := 16
		for i in cols:
			var x := -_w * 0.5 + _w * (float(i) + 0.5) / float(cols)
			var off := fposmod(_t * (900.0 + 60.0 * float(i % 3)) + float(i) * 53.0, 140.0)
			var y := -_h
			while y < 0.0:
				var y1 := minf(y + 90.0, 0.0)
				draw_line(Vector2(x, y + off - 140.0 * 0.0), Vector2(x, minf(y1 + off, 0.0)), Color(0.55, 0.86, 0.95, a * 0.8), _w / float(cols) * 0.5)
				y += 140.0
		draw_rect(Rect2(-_w * 0.5, -_h, _w, _h), Color(0.35, 0.65, 0.8, a * 0.12))
