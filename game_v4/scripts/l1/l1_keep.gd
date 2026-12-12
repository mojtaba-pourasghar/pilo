class_name L1K
extends RefCounted
## TASK_38 rows 9-10 + TASK_40 row 6 (rules 20 and 24): the end of level B. The cage keeper «آینه‌ترس» stands IN FRONT of the cage and his
## body is a wall; his secret is that he fears reflected light. Three brass mirrors on the cave floor each catch a shaft of light from a crack
## in the roof; turned to the right tilt (by hand beside it, or an arrow) a mirror throws the light onto his chest. The order of the mirrors is
## carved on a stone tablet (seed). The right mirror in the right turn = one of his three stages of strength; the wrong one in a wrong turn
## = he shields, roars and spits a smoke bolt, the mirror creaks back. At the third he turns into light and the way to the cage is open.
## The cage has TWO locks (V5-15 plate): key 1 (under water) and key 2 (seed); with less than both it does not open.
##   l1_keeper  {x, y}                      the cage keeper (the painted smoke beast V5-6b, bigger, blocking)
##   l1_mirror  {x, y, sym, src: [dx, dy]}  a mirror on a post; sym 0 drop / 1 leaf / 2 gear; the light comes from (x+dx, y+dy)
##   l1_tablet  {x, y}                      the carved order of the mirrors (three symbols, 1-2-3 dots under them)
##   l1_ckey    {x, y, slot}                a key of the cage (slot 1 / 2)

const SYMS := ["i_dew", "leaf_a", "i_gear"]     ## drop (V4 icon), leaf (the painted leaf of level 1), gear (V4 icon)
const BEAM := Color(1.0, 0.74, 0.3)           ## Q99: the light is gold ...
const BEAM_EDGE := Color(0.25, 0.8, 0.72)     ## ... with a teal edge (never the pink of the sheet, never white: rule 18)


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"l1_keeper":
			n = Keeper.new()
		"l1_mirror":
			n = Mirror.new()
		"l1_tablet":
			n = Tablet.new()
		"l1_ckey":
			n = CKey.new()
		_:
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return n


## the seeded order of the three symbols (the same for the tablet and the mirrors): level.l1.mirror_order = [sym, sym, sym]
static func order(level: Node) -> Array:
	if not level.l1.has("mirror_order"):
		var rng := RandomNumberGenerator.new()
		var s := OS.get_environment("KEY_SEED")
		if s != "":
			rng.seed = int(s) * 7919 + 3
		else:
			rng.randomize()
		var o := [0, 1, 2]
		for i in range(2, 0, -1):
			var j := rng.randi() % (i + 1)
			var tmp = o[i]
			o[i] = o[j]
			o[j] = tmp
		level.l1["mirror_order"] = o
		level.l1["mirror_next"] = 0
	return level.l1["mirror_order"]


static func ui(n: String) -> Texture2D:
	return V4.tex(n)


## the carved symbol i (0 drop / 1 leaf / 2 gear)
static func sym_tex(i: int) -> Texture2D:
	return L1.tex("leaf_a") if i == 1 else V4.tex(SYMS[i])


static func uw(n: String) -> Texture2D:
	var p := "res://art/l1/uw/%s.png" % n
	return load(p) if ResourceLoader.exists(p) else null


## a soft beam of light from a to b: a wide faint teal halo and a gold core (additive), with motes that drift along it
class Beam extends Node2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var power := 1.0                   ## 0..1 (fades in/out)
	var _halo: Line2D
	var _core: Line2D
	var _t := randf() * 5.0
	var _motes: Array = []

	func _ready() -> void:
		z_index = 7
		var add := BowShot._add()
		_halo = _line(58.0, BEAM_EDGE, 0.26, add)
		_core = _line(14.0, BEAM, 0.6, add)
		for i in 6:
			var m := Sprite2D.new()
			m.texture = BowShot._soft_dot()
			m.material = add
			m.modulate = Color(1.0, 0.92, 0.6, 0.0)
			m.scale = Vector2.ONE * randf_range(0.08, 0.16)
			m.set_meta("k", randf())
			add_child(m)
			_motes.append(m)

	func _line(w: float, c: Color, al: float, mat: Material) -> Line2D:
		var l := Line2D.new()
		l.width = w
		l.texture = _soft_band()
		l.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		l.default_color = Color(c.r, c.g, c.b, al)
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.material = mat
		l.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
		add_child(l)
		return l

	static var _band: GradientTexture2D
	static func _soft_band() -> Texture2D:
		if _band == null:
			var g := Gradient.new()
			g.set_color(0, Color(1, 1, 1, 0))
			g.add_point(0.5, Color(1, 1, 1, 1))
			g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
			_band = GradientTexture2D.new()
			_band.gradient = g
			_band.fill_from = Vector2(0, 0)
			_band.fill_to = Vector2(0, 1)
			_band.width = 4
			_band.height = 64
		return _band

	func _process(delta: float) -> void:
		_t += delta
		var fl := 0.9 + 0.1 * sin(_t * 7.0) * sin(_t * 2.3)
		for l in [_halo, _core]:
			(l as Line2D).points = PackedVector2Array([a, b])
		_halo.modulate.a = power * fl
		_core.modulate.a = power * fl
		for m in _motes:
			var sp: Sprite2D = m
			var k: float = fmod(float(sp.get_meta("k")) + _t * 0.18, 1.0)
			sp.position = a.lerp(b, k) + Vector2(sin(_t * 1.3 + k * 9.0), cos(_t * 1.1 + k * 7.0)) * 8.0
			sp.modulate.a = power * 0.8 * sin(k * PI)


## ------------------------------------------------------------------------------------------------ the cage keeper
class Keeper extends Node2D:
	var d: Dictionary
	var level: Node
	var beast: FogBeast
	var stages := 3
	var freed := false
	var _wall: StaticBody2D
	var _hero: HeroBody
	var _t := 0.0
	var _cd := 2.5                      ## seconds to the next attack
	var _next := 0                      ## 0 bolt, 1 roar + shock wave
	var _wind := 0.0
	var _hurt := 0.0
	var _bar: Control
	var _fill: TextureRect
	var _bar_w := 150.0
	var _arrow_told := false
	var _home := Vector2.ZERO
	const SCALE := 1.25
	const CHEST := Vector2(0, -170)

	func _ready() -> void:
		z_index = 3
		add_to_group("l1_keeper")
		_home = position
		beast = FogBeast.new()
		beast.scale = Vector2(-SCALE, SCALE)            # (the beast is drawn facing right; the hero comes from the left)
		beast.mood = "idle"
		add_child(beast)
		_wall = StaticBody2D.new()                     # his body is a wall in front of the cage (rule 24): nobody walks through him
		_wall.collision_layer = 1
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(120, 420)
		s.shape = r
		s.position = Vector2(0, -210)
		_wall.add_child(s)
		add_child(_wall)
		_build_bar()

	func chest() -> Vector2:
		return global_position + CHEST

	func _build_bar() -> void:
		_bar = Control.new()
		_bar.z_index = 30
		_bar.position = Vector2(-_bar_w * 0.5, -380.0)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bar)
		var fr := TextureRect.new()
		fr.texture = V4.tex("f_bar")
		fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fr.size = Vector2(_bar_w, 34)
		_bar.add_child(fr)
		_fill = TextureRect.new()
		_fill.texture = V4.tex("f_bar_fill")
		_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fill.position = Vector2(_bar_w * 0.12, 8)
		_fill.size = Vector2(_bar_w * 0.76, 18)
		_fill.modulate = Color(0.8, 0.45, 1.0)
		_bar.add_child(_fill)
		for i in 2:                                     # the three stages: two notches
			var nt := ColorRect.new()
			nt.color = Color(0.16, 0.08, 0.2, 0.9)
			nt.size = Vector2(3, 18)
			nt.position = Vector2(_bar_w * 0.12 + _bar_w * 0.76 * float(i + 1) / 3.0 - 1.5, 8)
			_bar.add_child(nt)

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		beast.tick(delta)
		if freed:
			return
		_hurt = maxf(0.0, _hurt - delta)
		_fill.size.x = _bar_w * 0.76 * float(stages) / 3.0
		var dx := _hero.global_position.x - global_position.x
		var near: bool = absf(dx) < 1500.0 and _hero.global_position.x > 13900.0 and not bool(level.get("_rescuing"))
		beast.mood = "alert" if near else "idle"
		if not near or _hurt > 0.0:
			beast.wind = 0.0
			return
		_cd -= delta
		if _cd < 0.55:
			beast.wind = clampf((0.55 - _cd) / 0.55, 0.0, 1.0)          # (the tell: eyes wide, mouth set, 0.55 s before)
		if _cd <= 0.0:
			beast.wind = 0.0
			if _next == 0:
				_bolt()
			else:
				_shock()
			_next = 1 - _next
			_cd = randf_range(2.8, 3.6)

	func _bolt() -> void:
		var from := global_position + Vector2(-60.0, -230.0)
		var to := _hero.global_position + Vector2(0, -70)
		var tf := clampf(from.distance_to(to) / 620.0, 0.7, 1.7)
		Enemy.fire_bolt(level, _hero, "keeper", from, Enemy.lob(from, to, tf, 600.0), 600.0, 0.36, 1)
		beast.roar = 0.5

	## the roar: the ground shakes and a ring of smoke rolls along it toward him (jump over it)
	func _shock() -> void:
		beast.roar = 1.0
		Snd.play("beast_roar", -4.0, 0.9)
		if level.get("cam") != null:
			level.cam.call("shake", 5.0)
		if absf(_hero.global_position.y - global_position.y) > 200.0:
			return                                       # (he is down on the cave floor: the wave runs along the ledge only)
		var w := Wave.new()
		w.level = level
		w.hero = _hero
		w.dir = signf(_hero.global_position.x - global_position.x)
		w.global_position = global_position + Vector2(w.dir * 90.0, 0)
		level.add_child(w)

	## a reflected beam reaches his chest: the right mirror in its turn -> one stage; otherwise he shields and strikes back
	func beam_hit(sym: int) -> bool:
		if freed:
			return true
		var ord: Array = L1K.order(level)
		var nxt := int(level.l1.get("mirror_next", 0))
		if nxt >= ord.size() or int(ord[nxt]) != sym:
			_shield()
			return false
		level.l1["mirror_next"] = nxt + 1
		stages -= 1
		_hurt = 1.1
		beast.roar = 1.0
		Snd.play("beast_roar", -3.0, 1.3)
		Snd.play("dew", -4.0, 0.8)
		var tw := create_tween()                         # he flinches from the light and steps back toward the cage
		tw.tween_property(self, "position:x", position.x + 45.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var fl := create_tween()
		beast.modulate = Color(2.0, 1.8, 1.2)
		fl.tween_property(beast, "modulate", Color.WHITE, 0.6)
		if stages <= 0:
			_free()
		else:
			level.call("_banner", Strings.t("b_line_keeper_hit").replace("{n}", UI.fa(3 - stages)))
		return true

	func _shield() -> void:
		beast.roar = 1.0
		_hurt = 0.4
		var p := Sprite2D.new()                           # a dark puff of smoke over his chest takes the light
		p.texture = L1.tex("smoke_puff_a")
		if p.texture != null:
			p.scale = Vector2.ONE * 220.0 / float(p.texture.get_width())
		p.modulate = Color(0.45, 0.3, 0.6, 0.0)
		p.position = CHEST
		p.z_index = 4
		add_child(p)
		var tw := p.create_tween()
		tw.tween_property(p, "modulate:a", 0.85, 0.15)
		tw.tween_interval(0.5)
		tw.tween_property(p, "modulate:a", 0.0, 0.6)
		tw.tween_callback(p.queue_free)
		level.call("_banner", Strings.t("b_line_keeper_wrong"))
		_cd = 0.0                                        # (and he strikes back at once)
		_next = 0

	## the third light: he turns to light. His smoke goes gold and rises away; the wall in front of the cage is gone.
	func _free() -> void:
		freed = true
		level.l1["keeper_freed"] = true
		_wall.queue_free()
		_bar.visible = false
		beast.mood = "idle"
		level.call("_banner", Strings.t("b_line_keeper_free"))
		Snd.play("dew", -1.0, 1.2)
		var gl := Sprite2D.new()
		gl.texture = BowShot._soft_dot()
		gl.material = BowShot._add()
		gl.modulate = Color(1.0, 0.85, 0.45, 0.0)
		gl.scale = Vector2(5.0, 6.5)
		gl.position = CHEST
		add_child(gl)
		var pt := CPUParticles2D.new()
		pt.texture = BowShot._soft_dot()
		pt.material = BowShot._add()
		pt.amount = 40
		pt.lifetime = 1.6
		pt.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		pt.emission_rect_extents = Vector2(90, 160)
		pt.position = CHEST
		pt.direction = Vector2(0, -1)
		pt.spread = 25.0
		pt.initial_velocity_min = 60.0
		pt.initial_velocity_max = 160.0
		pt.gravity = Vector2(0, -60)
		pt.scale_amount_min = 0.08
		pt.scale_amount_max = 0.2
		pt.color = Color(1.0, 0.88, 0.5, 0.8)
		add_child(pt)
		var tw := create_tween()
		tw.tween_property(gl, "modulate:a", 0.9, 0.6)
		tw.parallel().tween_property(beast, "modulate", Color(2.2, 1.9, 1.2, 1.0), 0.6)
		tw.tween_property(beast, "modulate:a", 0.0, 1.2)
		tw.parallel().tween_property(beast, "position:y", -120.0, 1.2)
		tw.parallel().tween_property(gl, "modulate:a", 0.0, 1.4)
		tw.tween_callback(func() -> void: pt.emitting = false)
		level.call("on_puzzle_step", "keeper")


## the ring of smoke the keeper's roar sends rolling along the ledge: jump it, or it takes half a heart
class Wave extends Node2D:
	var level: Node
	var hero: HeroBody
	var dir := -1.0
	var _t := 0.0
	var _puffs: Array = []
	var _done := false

	func _ready() -> void:
		z_index = 8
		for i in 3:
			var p := Sprite2D.new()
			p.texture = L1.tex("fogv5_puff_%d" % i)
			if p.texture != null:
				p.scale = Vector2.ONE * 110.0 / float(p.texture.get_width())
				p.offset = Vector2(0, -p.texture.get_height() * 0.4)
			p.position = Vector2(float(i - 1) * 40.0, 0)
			p.modulate = Color(0.75, 0.55, 0.95, 0.9)
			add_child(p)
			_puffs.append(p)

	func _process(delta: float) -> void:
		_t += delta
		position.x += dir * 560.0 * delta
		var y: float = level.call("floor_below", global_position.x, global_position.y - 80.0)
		if y != INF:
			position.y = y
		for i in _puffs.size():
			var p: Sprite2D = _puffs[i]
			p.rotation = _t * 4.0 * dir + float(i)
			p.scale.y = absf(p.scale.x) * (1.0 + 0.2 * sin(_t * 12.0 + float(i)))
		var fade := clampf(1.0 - (_t - 1.2) / 0.4, 0.0, 1.0)
		modulate.a = fade
		if not _done and hero != null and absf(hero.global_position.x - global_position.x) < 55.0 and hero.is_on_floor() and absf(hero.global_position.y - global_position.y) < 40.0:
			_done = true
			level.call("hurt", global_position.x - dir * 10.0, "keeper", 1)
		if _t > 1.6 or y == INF:
			queue_free()


## ------------------------------------------------------------------------------------------------ a mirror
class Mirror extends L1B.Target:
	var sym := 0
	var tilt := 0                       ## 0..2: the three tilts it can take
	var right := 1                      ## the tilt that sends the light onto the keeper's chest
	var locked := false
	var _face: Sprite2D
	var _rim: Sprite2D
	var _shaft: Beam
	var _ray: Beam
	var _ang := 0.0                     ## shown angle (turns toward the tilt's)
	var _back_t := 0.0                  ## a wrong mirror creaks back after this
	var _settle := 0.0
	var _keeper: Node2D
	var _glow: Sprite2D
	var _hint_t := 0.0
	const H := 118.0                    ## the porthole's height
	const TOP := -210.0                 ## the middle of the porthole above the ground

	func _ready() -> void:
		z_index = 4
		hit_y = TOP
		add_to_group("l1_mirror")
		sym = int(d.get("sym", 0))
		L1.post(self, level, Vector2(0, TOP + 8.0), 34.0)       # (the post runs up behind the porthole: it holds it, rule 17)
		var carve := Sprite2D.new()                    # its symbol, carved on the post and lit gold
		carve.texture = L1K.sym_tex(sym)
		if carve.texture != null:
			carve.scale = Vector2.ONE * 46.0 / float(carve.texture.get_height())
		carve.position = Vector2(0, TOP + H * 0.42 + 70.0)
		carve.modulate = Color(1.0, 0.86, 0.55, 0.95)
		carve.z_index = 2
		add_child(carve)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.85, 0.45, 0.0)
		_glow.scale = Vector2(2.0, 2.0)
		_glow.position = Vector2(0, TOP)
		add_child(_glow)
		_rim = Sprite2D.new()                          # the brass frame (the porthole of the V5 kit) with a silver glass
		_rim.texture = L1K.ui("air_empty")
		var k := H / float(_rim.texture.get_height())
		_rim.scale = Vector2(k * 0.62, k)               # (seen a little from the side)
		_rim.position = Vector2(0, TOP)
		_rim.z_index = 3
		_rim.material = V4.shader(GLASS)
		add_child(_rim)
		_shaft = Beam.new()
		add_child(_shaft)
		_ray = Beam.new()
		add_child(_ray)
		_ray.power = 0.0
		var src: Array = d.get("src", [-160.0, -700.0])
		_shaft.a = Vector2(float(src[0]), float(src[1]))
		_shaft.b = Vector2(0, TOP)
		var crack := Sprite2D.new()                    # where the light comes in: a bright crack in the cave roof
		crack.texture = BowShot._soft_dot()
		crack.material = BowShot._add()
		crack.modulate = Color(1.0, 0.9, 0.6, 0.8)
		crack.scale = Vector2(1.4, 0.7)
		crack.position = _shaft.a
		add_child(crack)
		var rng := RandomNumberGenerator.new()          # which of its tilts is the right one (seed)
		var s := OS.get_environment("KEY_SEED")
		if s != "":
			rng.seed = int(s) * 31 + sym * 101
		else:
			rng.randomize()
		right = rng.randi() % 3
		tilt = (right + 1 + rng.randi() % 2) % 3       # (never right at the start)
		_ang = _tilt_angle(tilt)

	const GLASS := """
shader_type canvas_item;
uniform float t = 0.0;
uniform float lit = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 q = (UV - vec2(0.47, 0.52)) / vec2(0.36, 0.34);
	float r = length(q);
	float glass = 1.0 - smoothstep(0.86, 0.96, r);
	float sheen = 0.5 + 0.5 * sin((UV.x - UV.y) * 7.0 + t * 0.6);
	vec3 silver = mix(vec3(0.62, 0.7, 0.74), vec3(0.93, 0.96, 0.95), sheen * (1.0 - r * 0.5));
	silver = mix(silver, vec3(1.0, 0.9, 0.6), lit * (1.0 - r));
	COLOR = vec4(mix(c.rgb, silver, glass * 0.85), c.a);
}
"""

	func _keeper_node() -> Node2D:
		if _keeper == null or not is_instance_valid(_keeper):
			_keeper = get_tree().get_first_node_in_group("l1_keeper") as Node2D
		return _keeper

	## where the reflected light goes in a tilt: the right one onto the keeper's chest, the others 0.5 rad above / below it
	func _out_dir(tl: int) -> Vector2:
		var kp := _keeper_node()
		var aim := (kp.call("chest") as Vector2) - (global_position + Vector2(0, TOP)) if kp != null else Vector2(1, -0.4)
		var base := aim.normalized()
		var off := 0.0
		if tl != right:
			off = -0.5 if (tl - right + 3) % 3 == 1 else 0.5
		return base.rotated(off)

	func _tilt_angle(tl: int) -> float:
		var din := (Vector2(0, TOP) - _shaft.a).normalized()
		var n := (_out_dir(tl) - din).normalized()      # the mirror's face looks along the bisector
		return n.angle()

	func by_hand() -> bool:
		return true

	func hit(_by: Node = null) -> void:
		if locked:
			return
		tilt = (tilt + 1) % 3
		_settle = 0.45
		_back_t = 0.0
		Snd.play("hit", -10.0, 0.7)                     # (the brass creaks on its pin)
		Snd.play("dew", -12.0, 0.6)

	func _process(delta: float) -> void:
		var kp := _keeper_node()
		var want := _tilt_angle(tilt)
		_ang = lerp_angle(_ang, want, 1.0 - exp(-delta * 9.0))
		_rim.rotation = _ang + PI                       # (the porthole's glass faces where the light goes)
		var sm := _rim.material as ShaderMaterial
		sm.set_shader_parameter("t", Time.get_ticks_msec() * 0.001)
		var on := 1.0 if kp == null or not bool(kp.get("freed")) else 0.0
		_shaft.power = move_toward(_shaft.power, 0.85 * on + 0.15, delta)
		var din := (Vector2(0, TOP) - _shaft.a).normalized()
		var n := Vector2.from_angle(_ang)
		var rdir := (din - 2.0 * din.dot(n) * n).normalized()
		_ray.a = Vector2(0, TOP)
		var reach := 1600.0
		if kp != null and tilt == right and absf(_ang - want) < 0.05:
			reach = ((kp.call("chest") as Vector2) - (global_position + Vector2(0, TOP))).length()
		_ray.b = _ray.a + rdir * reach
		_ray.power = move_toward(_ray.power, (1.0 if locked else 0.75) * on, delta * 2.0)
		(sm).set_shader_parameter("lit", 1.0 if locked else 0.35)
		_glow.modulate.a = move_toward(_glow.modulate.a, (0.6 if locked else 0.25) * on, delta)
		if _settle > 0.0:
			_settle -= delta
			if _settle <= 0.0 and tilt == right and kp != null:
				if bool(kp.call("beam_hit", sym)):
					locked = true
					done = true
					remove_from_group("strikeable")
					Snd.play("dew", -3.0, 1.4)
				else:
					_back_t = 1.3
		if _back_t > 0.0:
			_back_t -= delta
			if _back_t <= 0.0 and not locked:
				tilt = (tilt + 1) % 3                    # (it creaks back off the keeper)


## ------------------------------------------------------------------------------------------------ the carved tablet
class Tablet extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _marks: Array = []

	func _ready() -> void:
		z_index = -1
		var st := L1.sprite(self, "stone_b", 200.0)
		st.modulate = Color(0.5, 0.52, 0.72)              # (the cave's cool stone)
		var ord: Array = L1K.order(level)
		for i in 3:
			var c := Sprite2D.new()
			c.texture = L1K.sym_tex(int(ord[i]))
			if c.texture != null:
				c.scale = Vector2.ONE * 50.0 / float(c.texture.get_height())
			c.position = Vector2(-72.0 + 72.0 * float(i), -120.0)       # (left to right: 1, 2, 3 - and the dots say it in any direction)
			c.modulate = Color(1.0, 0.86, 0.5)
			c.z_index = 1
			add_child(c)
			for k in i + 1:
				var dt := Sprite2D.new()
				dt.texture = BowShot._soft_dot()
				dt.material = BowShot._add()
				dt.scale = Vector2.ONE * 0.09
				dt.modulate = Color(1.0, 0.8, 0.4, 0.9)
				dt.position = c.position + Vector2(-10.0 * float(i) + 20.0 * float(k), 38.0)
				add_child(dt)
			_marks.append(c)

	func _process(delta: float) -> void:
		_t += delta
		var nxt := int(level.l1.get("mirror_next", 0))
		for i in _marks.size():
			var c: Sprite2D = _marks[i]
			var lit := 1.0 if i < nxt else (0.75 + 0.25 * sin(_t * 3.0) if i == nxt else 0.55)
			c.modulate = Color(1.0, 0.86, 0.5, lit)


## ------------------------------------------------------------------------------------------------ a key of the cage
class CKey extends Area2D:
	var d: Dictionary
	var level: Node
	var slot := 1
	var _t := randf() * 5.0
	var _sp: Sprite2D
	var _gl: Sprite2D
	var _taken := false

	func _ready() -> void:
		slot = int(d.get("slot", 1))
		add_to_group("l1_ckey")
		z_index = 6
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 64.0
		sh.shape = c
		sh.position = Vector2(0, -60)
		add_child(sh)
		_gl = Sprite2D.new()
		_gl.texture = BowShot._soft_dot()
		_gl.material = BowShot._add()
		_gl.modulate = Color(1.0, 0.78, 0.35, 0.55)
		_gl.scale = Vector2(1.6, 1.6)
		_gl.position = Vector2(0, -60)
		add_child(_gl)
		_sp = Sprite2D.new()
		_sp.texture = L1K.uw("key")
		if _sp.texture != null:
			_sp.scale = Vector2.ONE * 96.0 / float(_sp.texture.get_height())
		_sp.position = Vector2(0, -60)
		add_child(_sp)
		body_entered.connect(_on_body)

	## TASK_40 row 4: key 1 lies in the octopus's niche: while he lurks, winds up or holds, the key cannot be taken (reaching for it wakes him)
	func _guarded() -> bool:
		if slot != 1:
			return false
		for o in get_tree().get_nodes_in_group("l1_octo"):
			if String(o.get("state")) != "gone":
				return true
		return false

	func _on_body(b: Node) -> void:
		if b is HeroBody and not _taken and not _guarded():
			_taken = true
			level.call("on_cage_key", slot)
			var tw := create_tween()
			tw.tween_property(self, "position:y", position.y - 120.0, 0.5).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(self, "scale", Vector2(1.3, 1.3), 0.5)
			tw.parallel().tween_property(self, "modulate:a", 0.0, 0.5)
			tw.tween_callback(queue_free)

	func _process(delta: float) -> void:
		_t += delta
		if not _taken:
			for b in get_overlapping_bodies():
				if b is HeroBody:
					if _guarded():
						for o in get_tree().get_nodes_in_group("l1_octo"):
							o.call("provoke")               # (his hand on the key: the arm comes)
					else:
						_on_body(b)
		_sp.position.y = -60.0 + sin(_t * 2.2) * 6.0
		_sp.rotation = sin(_t * 1.4) * 0.12
		_gl.scale = Vector2.ONE * (1.5 + 0.15 * sin(_t * 3.0))
