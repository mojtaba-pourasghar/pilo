class_name L1K2
extends RefCounted
## TASK_40 row 5 (B): key 2 of Pilo's cage lies in ONE of three new spaces (the seed, rule 3); a carved stone on the main path shows which.
##   l1_carve  {x, y}                 the stone: the carved symbol of the right space glows gold (the other two are dim)
##   l1_portal {x, y, idx, to:[x,y], back}  an arch: stand a moment inside it and a dark dip carries him to the space (idx 0 canopy / 1 log / 2 falls)
##   l1_alcove {x, y, idx}            the end of a space: the key (level.key_spot == idx) or, in the two others, a reward and a clue
##   l1_fall   {x, y, w, h, on, off}  a curtain of water pouring in turns: while it pours it shoves back (no harm), then it stops: a time to pass
## The symbols (the same carvings as the mirrors): 0 drop = the falls, 1 leaf = the canopy, 2 gear = the hollow log.

const SYM_OF := [1, 2, 0]                        ## space idx -> symbol
const ALC_X := [11050.0, 12450.0, 13850.0]             ## where each stretch ends (its alcove)
const X0 := [9880.0, 11280.0, 12680.0]                  ## where the three stretches of the raised path begin (their arches)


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
		var st := L1.sprite(self, "tablet_rock", 230.0)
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


## ------------------------------------------------------------------------------------------------- the foot of a way
## GEP-41: no teleport. The way is a real raised path (a loop that climbs from the main path and comes back down further on); this arch
## stands at its foot with its symbol and says whether the key is up there.
class Portal extends Area2D:
	var d: Dictionary
	var level: Node
	var idx := 0
	var _hero: HeroBody
	var _t := 0.0
	var _told := false
	var _glow: Sprite2D

	func _ready() -> void:
		idx = int(d.get("idx", 0))
		add_to_group("l1_portal")
		z_index = -1
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(300, 220)
		sh.shape = r
		sh.position = Vector2(0, -110)
		add_child(sh)
		var arch := Sprite2D.new()
		arch.texture = L1K.uw("cave")
		var k := 250.0 / float(arch.texture.get_width())
		arch.scale = Vector2(k, k)
		arch.position = Vector2(0, -float(arch.texture.get_height()) * k * 0.5 + 6.0)
		arch.modulate = Color(0.85, 0.86, 0.95)
		add_child(arch)
		if not bool(d.get("entry", false)):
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
		var entry := bool(d.get("entry", false))
		var right := idx == int(level.get("key_spot"))
		_glow.modulate.a = (0.3 + 0.12 * sin(_t * 2.4)) if (right or entry) else 0.06
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if not _told and overlaps_body(_hero):
			_told = true
			level.call("_banner", Strings.t("b_line_entry" if entry else ("b_line_portal_right" if right else "b_line_portal_wrong")))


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
		var st := L1.sprite(self, "tablet_rock", 130.0)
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
## TASK_41 row 1: the home screen's water column, but it keeps its body down to the foot (the home piece fades out below the middle, which let
## the curtain end in the air): full from the lip to the pool, only the sides are soft.
const FALL_WATER := """shader_type canvas_item;
uniform float speed = 0.55;
void fragment() {
	float x = mix(0.17, 0.83, UV.x);
	float a = fract(UV.y * 0.8 - TIME * speed);
	float b = fract(a + 0.5);
	vec4 ca = texture(TEXTURE, vec2(x, 0.05 + a * 0.8));
	vec4 cb = texture(TEXTURE, vec2(x, 0.05 + b * 0.8));
	vec4 c = mix(cb, ca, 1.0 - abs(a * 2.0 - 1.0));
	c.a = min(1.0, c.a * 1.5) * smoothstep(0.0, 0.24, UV.x) * smoothstep(1.0, 0.76, UV.x) * smoothstep(0.0, 0.06, UV.y);
	COLOR = c;
}
"""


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
		# TASK_41 row 1 / rule 17: the water pours from the LIP of a real cliff that stands on the ground (a painted mossy cliff behind the
		# hero, its top at the top of the curtain) and ends in a pool at its foot (mist, ripples): it neither starts nor ends in the air
		_cliff = L1.sprite(self, "cliff_b" if int(d.get("variant", 0)) == 1 else "cliff_a", _h + 26.0, int(d.get("variant", 0)) == 1)
		if _cliff != null:
			_cliff.scale *= Vector2(maxf(1.0, (_w + 120.0) / (float(_cliff.texture.get_width()) * absf(_cliff.scale.x))), 1.0)
			_cliff.z_as_relative = false
			_cliff.z_index = -1
		# the water itself is the home screen's painted column (art fall_a, scrolling, soft at the sides and the ends), not drawn bars
		_col = TextureRect.new()
		_col.texture = V4.tex("fall_a")
		_col.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_col.size = Vector2(_w, _h - 8.0)
		_col.position = Vector2(-_w * 0.5, -_h + 4.0)
		_col.material = V4.shader(FALL_WATER)
		_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_col.modulate.a = 0.0
		add_child(_col)
		# TASK_41 row 3: the roar grows as he comes near and the far roar fills the space; it pours only in turns, so does the roar (resting: a drip)
		_near = Snd.loop("waterfall_loop_near")
		_far = Snd.loop("waterfall_loop_far")
		_drip = Snd.loop("waterfall_mist_drip")
		for p in [_near, _far, _drip]:
			if p != null:
				add_child(p)
				p.play()

	var _col: TextureRect
	var _cliff: Sprite2D
	var _near: AudioStreamPlayer
	var _far: AudioStreamPlayer
	var _drip: AudioStreamPlayer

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
		_sound(delta)
		var want := 0.95 if _on else (0.3 if _warning else 0.0)
		_col.modulate.a = lerpf(_col.modulate.a, want, 1.0 - exp(-delta * 9.0))
		queue_redraw()

	var _warning := false
	var _vol := {"near": -80.0, "far": -80.0, "drip": -80.0}

	## the loudness by distance: near -4 dB at the curtain falling to silence at ~1400 px; the far roar is steady within 1600 px and fades by 3200;
	## while it rests the roar eases away (a 0.35 s swell either way) and only the drip of the mist stays
	func volumes(dist: float, pouring: bool, warning: bool) -> Dictionary:
		var near_db := lerpf(-4.0, -42.0, smoothstep(120.0, 1400.0, dist))
		var far_db := lerpf(-13.0, -60.0, smoothstep(1600.0, 3200.0, dist))
		var drip_db := lerpf(-15.0, -50.0, smoothstep(100.0, 900.0, dist))
		return {"near": near_db if pouring else (near_db - 22.0 if warning else -80.0),
			"far": far_db - (0.0 if pouring else 7.0), "drip": drip_db if not pouring else -80.0}

	func _sound(delta: float) -> void:
		if _near == null:
			return
		if _hero == null:
			return
		var v := volumes(absf(_hero.global_position.x - global_position.x), _on, _warning)
		for k in ["near", "far", "drip"]:
			var pl: AudioStreamPlayer = {"near": _near, "far": _far, "drip": _drip}[k]
			if pl == null:
				continue
			_vol[k] = lerpf(float(_vol[k]), float(v[k]), 1.0 - exp(-delta * 6.0))
			pl.volume_db = float(_vol[k])

	## the pool at the foot: a darker-teal pool with ripples, and mist puffs rising while it pours (never white: a blue-green haze)
	func _draw_pool() -> void:
		var k := 1.0 if _on else (0.45 if _warning else 0.25)
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, _w * 0.5, Color(0.16, 0.45, 0.5, 0.28))
		draw_circle(Vector2.ZERO, _w * 0.36, Color(0.3, 0.66, 0.68, 0.3))
		for i in 3:
			var ph := fposmod(_t * 0.9 + float(i) / 3.0, 1.0)
			draw_arc(Vector2.ZERO, _w * (0.14 + 0.46 * ph), 0.0, TAU, 40, Color(0.62, 0.86, 0.86, 0.5 * (1.0 - ph) * k), 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if k > 0.3:
			for i in 7:
				var f := fposmod(_t * 0.35 + float(i) * 0.143, 1.0)
				var x := sin(float(i) * 2.3 + _t * 0.5) * _w * 0.32
				draw_circle(Vector2(x, -10.0 - f * 120.0), 26.0 + 22.0 * f, Color(0.55, 0.8, 0.82, 0.22 * (1.0 - f) * k))

	func _draw() -> void:
		var a := 0.0
		if _on:
			a = 0.62
		elif _warning:
			a = 0.18 + 0.12 * sin(_t * 30.0)                 # (a trickle and a shiver: it is about to pour)
		_draw_pool()
		if a <= 0.0:
			# a thin dripping edge while it rests: the place is known
			for i in 5:
				var x := -_w * 0.5 + _w * float(i) / 4.0
				var y := fposmod(_t * 160.0 + float(i) * 97.0, _h)
				draw_circle(Vector2(x, -_h + y), 3.0, Color(0.55, 0.85, 0.9, 0.55))
			return
