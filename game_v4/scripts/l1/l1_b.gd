class_name L1B
extends RefCounted
## TASK_24: the objects of the NEW part of level 1 (ch01_l1_b «پیلو را نجات بده»): the light trail, the smoke cage and its escape puzzle,
## the berries, Pilo (the baby fox that follows), the house, the night mushrooms, the training lamp.
##   l1_light  {x, y}                       a point of light: a light arrow to it lights the trail (A tutorial of the bow)
##   l1_trail  {pts: [[x,y],...]}           TASK_33 row 5: the visible trail of light on the ground and in the air from scene to scene, to the cage
##   l1_rope   {x, y}                       the rope of the pulley: an arrow lowers... raises the plank (a step up to the cage)
##   l1_log    {x, y, x1, y1}               the log: an arrow sets it rolling into a ramp (x,y) -> (x1,y1)
##   l1_lamp   {x, y}                       a lamp mushroom: an arrow lights it, its light thins the smoke gate
##   l1_gate   {x, y, h}                    the smoke in front of the cage: lamp light (or three arrows) clears it
##   l1_cage   {x, y}                       the hanging smoke cage with Pilo (frightened) inside
##   l1_berry  {x, y, kind, hang}           a glowing berry (hang: it hangs on a branch until an arrow brings it down)
##   l1_house  {x, y}                       Pilo's house: four pieces (stage 1 at the start with deed nest_built)
##   l1_mush   {x, y, color}                a mushroom that glows when Pilo is near at night
##   l1_night  {x}                          the night: Pilo goes to sleep, the mushrooms light
##   l1_train  {x, y}                       the training lamp: Arsam touches it, Pilo tries three times (fail, fail, success)
##   l1_ledge  {x, y, w}                    a dark ledge: Pilo's light makes it solid

static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"l1_light":
			n = LightPoint.new()
		"l1_trail":
			n = Trail.new()
		"l1_rope":
			n = Rope.new()
		"l1_log":
			n = LogRamp.new()
		"l1_lamp":
			n = Lamp.new()
		"l1_gate":
			n = SmokeGate.new()
		"l1_cage":
			n = Cage.new()
		"l1_berry":
			n = Berry.new()
		"l1_house":
			n = House.new()
		"l1_hknot":
			n = HouseKnot.new()
		"l1_mush":
			n = Mush.new()
		"l1_night":
			n = Night.new()
		"l1_sign":
			n = Sign.new()
		_:
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return n


## Something an arrow hits (group "strikeable": HeroBody and BowShot call hit(by) and hit_center()).
class Target extends Node2D:
	var d: Dictionary
	var level: Node
	var done := false
	var hit_y := -60.0

	func _enter_tree() -> void:
		add_to_group("strikeable")

	func hit_center() -> Vector2:
		return global_position + Vector2(0, hit_y)

	func hit(_by: Node = null) -> void:
		if done:
			return
		done = true
		_on_hit()

	func _on_hit() -> void:
		pass


class LightPoint extends Target:
	var _t := 0.0
	var _glow: Sprite2D
	var _core: Sprite2D

	func _ready() -> void:
		z_index = 6
		hit_y = -90.0
		add_to_group("l1_light_point")
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(0.4, 0.9, 0.7, 0.42)
		_glow.scale = Vector2(1.8, 1.8)
		_glow.position = Vector2(0, -90)
		add_child(_glow)
		_core = Sprite2D.new()
		_core.texture = L1.tex("glow_b")
		var t := _core.texture
		if t != null:
			var s := 70.0 / float(t.get_height())
			_core.scale = Vector2(s, s)
		_core.position = Vector2(0, -90)
		_core.modulate = Color(0.62, 0.95, 0.72)
		add_child(_core)
		_t = randf() * 6.0

	func _process(delta: float) -> void:
		_t += delta
		var k := 1.0 + 0.1 * sin(_t * 2.6)
		_glow.scale = Vector2.ONE * 1.8 * k
		_core.position.y = -90.0 + sin(_t * 1.7) * 8.0
		_glow.position.y = _core.position.y

	func _on_hit() -> void:
		level.l1["points"] = int(level.l1.get("points", 0)) + 1
		level.call("on_light_point", self)
		Snd.play("dew", -2.0)
		var tw := create_tween()
		tw.tween_property(_glow, "scale", Vector2(5.0, 5.0), 0.5)
		tw.parallel().tween_property(_glow, "modulate:a", 0.0, 0.5)
		tw.parallel().tween_property(_core, "modulate:a", 0.0, 0.4)
		tw.tween_callback(queue_free)
		remove_from_group("strikeable")


## TASK_33 row 5: the TRAIL of light. Soft glowing dots on the ground (and a spark above each, in the air) along the way from the first scene to
## the cage. A pulse runs along it toward the goal (the direction), every dot swells in its turn (the beat), and it flares when the hero passes
## it (a quiet chime every few dots). It is the thing «ردّ نور را دنبال کن» tells the player to follow.
class Trail extends Node2D:
	var d: Dictionary
	var level: Node
	var _ground: Array = []
	var _air: Array = []
	var _xs: Array = []
	var _flare: Array = []
	var _t := 0.0
	var _last_chime := -1

	func _ready() -> void:
		z_index = 5
		add_to_group("l1_trail")
		var pts: Array = d.get("pts", [])
		for i in pts.size():
			var q: Array = pts[i]
			var g := Sprite2D.new()
			g.texture = BowShot._soft_dot()
			g.material = BowShot._add()
			g.position = Vector2(float(q[0]), float(q[1]) - 10.0)
			g.scale = Vector2(1.05, 0.38)
			g.modulate = Color(0.25, 0.75, 0.65, 0.28)           # (rule 18: a teal glow, never white-hot)
			add_child(g)
			_ground.append(g)
			var a := Sprite2D.new()
			a.texture = BowShot._soft_dot()
			a.material = BowShot._add()
			a.position = Vector2(float(q[0]), float(q[1]) - 60.0)
			a.scale = Vector2(0.5, 0.5)                   # Q83: stronger sparks in the air
			a.modulate = Color(1.0, 0.82, 0.42, 0.0)
			add_child(a)
			_air.append(a)
			_xs.append(float(q[0]))
			_flare.append(0.0)

	func _process(delta: float) -> void:
		_t += delta
		var hx := INF
		if level != null and level.get("hero") != null:
			hx = (level.hero as Node2D).global_position.x
		for i in _ground.size():
			var wave := 0.5 + 0.5 * sin(_t * 3.2 - float(i) * 0.55)         # the pulse runs toward +x (toward the cage)
			_flare[i] = maxf(0.0, float(_flare[i]) - delta * 1.6)
			if absf(hx - float(_xs[i])) < 70.0 and float(_flare[i]) <= 0.0:
				_flare[i] = 1.0
				if i % 4 == 0 and i != _last_chime:
					_last_chime = i
					Snd.play("dew", -13.0)
			var k: float = 0.45 + 0.55 * wave + 0.5 * float(_flare[i])
			(_ground[i] as Sprite2D).modulate.a = clampf(k * 0.7, 0.0, 0.7)
			(_ground[i] as Sprite2D).scale = Vector2(1.05, 0.38) * (0.85 + 0.35 * wave + 0.5 * float(_flare[i]))
			var air: Sprite2D = _air[i]
			var rise := fposmod(_t * 0.5 + float(i) * 0.37, 1.0)
			air.position.y = (_ground[i] as Sprite2D).position.y - 30.0 - rise * 70.0
			air.modulate.a = minf(0.4, (1.0 - rise) * 0.8 * (0.65 + 0.6 * wave) + 0.15 * float(_flare[i]))      # (rule 18: a spark never adds up to white)
			air.scale = Vector2.ONE * (0.34 + 0.12 * wave + 0.2 * float(_flare[i]))


## TASK_31 row 4: the LIFT. A pulley hangs under the branch; a hanging plank (two ropes, a wheel, a stone counterweight) stands at the foot.
## Stand on the plank (or shoot the wheel) and it carries you up to the ledge; left empty it comes back down. The way round is the spring and the branch.
class Rope extends Target:
	const PLANK_W := 200.0
	var _wheel: Sprite2D
	var _plank: Sprite2D
	var _plank2: Sprite2D             ## the mirrored left half of the plank
	var _body: AnimatableBody2D
	var _rope: Line2D
	var _rope_l: Line2D
	var _rope_r: Line2D
	var _weight: Sprite2D
	var _wrope: Line2D
	var _t := 0.0
	var _k := 0.0                     ## 0 = at the foot, 1 = at the top
	var _going := 0                   ## -1 down, 0 still, 1 up
	var _stand := 0.0
	var _idle := 0.0
	var _hero: HeroBody
	var _top := -380.0                ## the plank's top, relative to the foot
	var _wy := -470.0                 ## the wheel's height above the foot (under the branch)

	func _ready() -> void:
		z_index = 3
		set_deferred("position", Vector2(position.x, float(d.y)))       # (the level seats props 22 px lower: the plank lies on the ground line itself)
		_top = float(d.get("top", 560.0)) - float(d.y)
		_wy = _top - 70.0
		hit_y = _wy
		_wheel = _piece("pulley_wheel", Rect2(0, 0, 76, 100), Vector2(0, _wy), Vector2(27.5, 45.0))      # (TASK_41: the wheel alone, soft-cut; not a box with post wood)
		for ln in ["_rope", "_rope_l", "_rope_r", "_wrope"]:
			var l := Line2D.new()
			l.width = 11.0
			# the painted rope (the straight part of rope_end), tiled along the line - not a flat brown bar
			var img := L1.tex("rope_end").get_image()
			if img.is_compressed():
				img.decompress()
			l.texture = ImageTexture.create_from_image(img.get_region(Rect2i(int(img.get_width() * 0.28), 0, int(img.get_width() * 0.5), int(img.get_height() * 0.6))))
			l.texture_mode = Line2D.LINE_TEXTURE_TILE
			l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			l.z_index = -1
			add_child(l)
			set(ln, l)
		_plank = _piece("pulley_up", Rect2(168, 165, 100, 100), Vector2.ZERO, Vector2(0.0, 69.0))
		_plank2 = _piece("pulley_up", Rect2(168, 165, 100, 100), Vector2.ZERO, Vector2(0.0, 69.0))
		_plank2.scale.x = -1.0
		_plank.z_index = 1
		_plank2.z_index = 1
		_weight = L1.sprite(self, "rock_s", 64.0)
		_body = AnimatableBody2D.new()
		_body.sync_to_physics = true
		_body.collision_layer = 1 << (Props.LAYER_ONEWAY - 1)
		_body.collision_mask = 0
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(PLANK_W - 20.0, 18.0)
		cs.shape = r
		cs.one_way_collision = true
		cs.position = Vector2(0, 9)
		_body.add_child(cs)
		add_child(_body)
		_place()

	## a region of a picture as a sprite whose `anchor` (in the region) sits on the node's origin
	func _piece(name: String, region: Rect2, at: Vector2, anchor: Vector2) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.texture = L1.tex(name)
		sp.region_enabled = true
		sp.region_rect = region
		sp.centered = false
		sp.offset = -anchor
		sp.position = at
		add_child(sp)
		return sp

	func _place() -> void:
		var py := lerpf(0.0, _top, _k)                         # the plank's top
		_plank.position = Vector2(0, py)
		_plank2.position = Vector2(0, py)
		_body.position = Vector2(0, py)
		var wy := _wy + 40.0
		_rope.points = PackedVector2Array([Vector2(0, _wy + 30.0), Vector2(0, py - 30.0)])
		_rope_l.points = PackedVector2Array([Vector2(0, py - 30.0), Vector2(-PLANK_W * 0.44, py + 4.0)])
		_rope_r.points = PackedVector2Array([Vector2(0, py - 30.0), Vector2(PLANK_W * 0.44, py + 4.0)])
		# the counterweight goes down as the plank goes up, on the far side of the wheel
		var wx := 54.0
		var wh := lerpf(_wy + 160.0, 0.0 - 10.0, _k)
		_weight.position = Vector2(wx, wh)
		_wrope.points = PackedVector2Array([Vector2(wx, _wy + 30.0), Vector2(wx, wh - 56.0)])
		_wheel.rotation = _k * -7.0

	func hit(_by: Node = null) -> void:                     # an arrow at the wheel: it goes (the other way if it is already up)
		_going = -1 if _k > 0.5 else 1
		_idle = 0.0
		Snd.play("arrow", -6.0)

	func _physics_process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		var py := global_position.y + lerpf(0.0, _top, _k)
		var on_plank: bool = _hero.is_on_floor() and absf(_hero.global_position.x - global_position.x) < PLANK_W * 0.5 - 20.0 and absf(_hero.global_position.y - py) < 16.0
		if on_plank:
			_stand += delta
			_idle = 0.0
			if _stand > 0.4 and _going == 0 and _k < 0.5:
				_going = 1
		else:
			_stand = 0.0
			_idle += delta
		if _going == 0 and _k > 0.99 and _idle > 4.0 and absf(_hero.global_position.x - global_position.x) > 260.0:
			_going = -1                                         # nobody on it: it comes back down by itself
		if _going != 0:
			var sp := 0.0
			var target := 1.0 if _going > 0 else 0.0
			var dist := absf(target - _k)
			sp = clampf(dist * 4.0, 0.12, 0.42) * absf(_top) / 380.0          # eases in and out, up to about 160 px/s
			_k = move_toward(_k, target, sp * delta)
			if int(_t * 5.0) != int((_t - delta) * 5.0):
				Snd.play("land", -22.0, 0.6)                     # the creak of the rope
			if _k == target:
				if _going > 0 and not bool(level.l1.get("cage_rope", false)):
					level.l1["cage_rope"] = true
					level.call("on_puzzle_step", "rope")
				_going = 0
		_place()


class LogRamp extends Target:
	var _sp: Sprite2D
	var _rolled := 0.0

	func _ready() -> void:
		z_index = 3
		hit_y = -60.0
		_sp = L1.sprite(self, "log_side", 130.0)

	func _on_hit() -> void:
		level.l1["cage_log"] = true
		Snd.play("land", -2.0)
		# the log turns into a ramp from (0,0) to (x1-x, y1-y) (TASK_31 row 3): the long mossy log (929x142) laid along the slope, its cut end
		# at the low end, its TOP edge on the line the hero runs on (so the collision is the visible surface), drawn at <= 1x (no blow-up)
		var dx := float(d.x1) - float(d.x)
		var dy := float(d.y1) - float(d.y)
		var t := L1.tex("log_moss")
		var len2 := Vector2(dx, dy).length()
		_sp.texture = t
		_sp.centered = false
		var s := len2 / (float(t.get_width()) - 14.0)
		_sp.scale = Vector2(s, s)
		_sp.rotation = atan2(dy, dx)
		_sp.offset = Vector2(-4.0, -14.0)                  # the top moss edge of the picture sits on the walking line
		_sp.position = Vector2(0, 0)
		Props.one_way_body(self, Vector2(0, -8), Vector2(dx, dy - 8))
		level.call("on_puzzle_step", "log")
		remove_from_group("strikeable")


class Lamp extends Target:
	var _sp: Sprite2D
	var _glow: Sprite2D
	var _t := 0.0

	func _ready() -> void:
		z_index = 3
		hit_y = -120.0
		_sp = L1.sprite(self, "lamp_off", 250.0)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.85, 0.45, 0.0)
		_glow.scale = Vector2(6.0, 5.0)
		_glow.position = Vector2(0, -150)
		add_child(_glow)

	func _process(delta: float) -> void:
		_t += delta
		if done:
			_glow.modulate.a = 0.4 + 0.06 * sin(_t * 2.0)

	func _on_hit() -> void:
		_sp.texture = L1.tex("lamp_on")
		var t := _sp.texture
		var s := 250.0 / float(t.get_height())
		_sp.scale = Vector2(s, s)
		_sp.offset = Vector2(-t.get_width() * 0.5, -t.get_height() + float(Props.bottom_pad(t)))
		level.l1["cage_lamp"] = true
		Snd.play("dew", -2.0)
		level.call("on_puzzle_step", "lamp")
		remove_from_group("strikeable")


class SmokeGate extends Target:
	var _t := 0.0
	var _hp := 3
	var _alpha := 1.0
	var _wall: StaticBody2D
	var _sp: Array = []

	func _ready() -> void:
		z_index = 5
		hit_y = -float(d.get("h", 300.0)) * 0.5
		add_to_group("l1_gate")
		_wall = StaticBody2D.new()
		_wall.collision_layer = 1
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(70, float(d.get("h", 300.0)))
		s.shape = r
		s.position = Vector2(0, -float(d.get("h", 300.0)) * 0.5)
		_wall.add_child(s)
		add_child(_wall)
		# TASK_37 row 6: the smoke is soft, drifting mist (a noise shader), not the blocky upscaled smoke picture
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		var tx := ImageTexture.create_from_image(img)
		var h := float(d.get("h", 300.0))
		for k in 2:
			var sp := Sprite2D.new()
			sp.texture = tx
			sp.centered = false
			var w := 300.0 if k == 0 else 220.0
			var hh := h * (1.25 if k == 0 else 1.1)
			sp.scale = Vector2(w / 2.0, hh / 2.0)
			sp.position = Vector2(-w * 0.5, -hh + 30.0)
			sp.z_index = k
			sp.material = V4.shader(GATE_SHADER)
			(sp.material as ShaderMaterial).set_shader_parameter("tint", Color(0.5, 0.3, 0.66) if k == 0 else Color(0.66, 0.42, 0.78))
			(sp.material as ShaderMaterial).set_shader_parameter("seed", float(k) * 3.7)
			add_child(sp)
			_sp.append(sp)
		_t = randf() * 6.0

	const GATE_SHADER := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.5, 0.3, 0.66, 1.0);
uniform float t = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * n2(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; } return s; }
void fragment() {
	vec2 uv = UV;
	float wob = 0.14 * (fbm(vec2(uv.y * 3.0 + seed, t * 0.35)) - 0.5);
	float side = smoothstep(0.0, 0.38, uv.x + wob) * (1.0 - smoothstep(0.62, 1.0, uv.x + wob));
	float vert = smoothstep(0.0, 0.32, uv.y + 0.1 * (fbm(vec2(uv.x * 4.0, t * 0.2 + seed)) - 0.5)) * (1.0 - smoothstep(0.86, 1.0, uv.y));
	float n = fbm(uv * vec2(3.0, 3.6) + vec2(seed, -t * 0.25));
	float m = fbm(uv * vec2(6.0, 7.0) + vec2(t * 0.12, -t * 0.4) + n);
	float a = side * vert * smoothstep(0.2, 0.8, n * 0.7 + m * 0.5 + 0.15);
	vec3 col = tint.rgb * (0.6 + 0.8 * m);
	COLOR = vec4(col, a * 0.9 * fade);
}
"""

	func _process(delta: float) -> void:
		_t += delta
		for i in _sp.size():
			var sm: ShaderMaterial = (_sp[i] as Sprite2D).material
			sm.set_shader_parameter("t", _t)
			sm.set_shader_parameter("fade", _alpha * (0.9 + 0.08 * sin(_t * 1.1 + i)))
		if not done and bool(level.l1.get("cage_lamp", false)):
			_clear()
		if done:
			_alpha = maxf(0.0, _alpha - delta * 0.8)
			if _alpha <= 0.0:
				queue_free()

	func hit(_by: Node = null) -> void:
		if done:
			return
		_hp -= 1
		_alpha = 0.4 + 0.2 * _hp
		Snd.play("hit", -8.0)
		if _hp <= 0:
			_clear()

	func _clear() -> void:
		done = true
		if _wall != null:
			_wall.queue_free()
			_wall = null
		remove_from_group("strikeable")
		level.call("on_puzzle_step", "gate")


class Cage extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D                 ## the bars, rope and leaves (in front of Pilo)
	var _back: Sprite2D               ## the purple smoke (behind Pilo)
	var _pilo: PiloRig                ## Pilo INSIDE the cage, between the smoke and the bars (TASK_30 row 9)
	var _t := 0.0
	var opened := false
	var _hero: HeroBody
	var _half: Sprite2D               ## the door ajar
	var _wide: Sprite2D               ## the door swung wide open
	var _pivot := Vector2.INF         ## TASK_37 row 6: the knot on the hoist beam the cage hangs from (it swings about it as a pendulum)
	var _swing := 0.0                 ## extra swing: the weight of the hero on it, the jolt of the light
	var _plate: Sprite2D              ## TASK_40 row 6: the two-key lock plate on the door (closed)
	var _plate_lit: Sprite2D          ## ... and its lit picture, shown hole by hole as the keys go in
	var _lit_holes := 0
	var _need_t := 0.0
	const PLATE_W := 150.0
	const PLATE_Y := 0.66
	const ROPE := 34.0               ## the rope between the beam and the ring on the cage roof
	const WOOD := Color(0.62, 0.4, 0.2)
	const WOOD_HI := Color(0.84, 0.6, 0.33)

	func _layer(name: String, z: int) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.texture = L1.tex(name)
		sp.centered = false
		var s := float(d.get("h", 330.0)) / float(sp.texture.get_height())
		sp.scale = Vector2(s, s)
		sp.offset = Vector2(-sp.texture.get_width() * (0.445 if name.begins_with("cagev5") else 0.5), 0)       # the rope end at the top is the origin: the cage hangs
		sp.z_index = z
		add_child(sp)
		return sp

	func _ready() -> void:
		z_index = 4
		add_to_group("l1_cage_b")
		# TASK_39 row 1 (V5-1 v2): the painted cage in three states (closed with smoke, door ajar, door wide open) on one anchor
		_back = Sprite2D.new()                                     # (the smoke is painted into the cage now; kept only so the old calls stay valid)
		_back.visible = false
		add_child(_back)
		_pilo = PiloRig.make()
		_pilo.mode = "scared"
		_pilo.scale = Vector2(0.14, 0.14)
		add_child(_pilo)
		_pilo.position = Vector2(0, float(d.get("h", 330.0)) * 0.72)
		_pilo.z_index = 1
		_sp = _layer("cagev5_closed", 3)
		_half = _layer("cagev5_half", 3)
		_half.modulate.a = 0.0
		_wide = _layer("cagev5_open", 3)
		_wide.modulate.a = 0.0
		# TASK_40 row 6: the cage door has TWO locks (the V5-15 plate): key 1 and key 2, each lights its own keyhole
		_plate = Sprite2D.new()
		_plate.texture = L1K.uw("lock_closed")
		_plate_lit = Sprite2D.new()
		_plate_lit.texture = L1K.uw("lock_lit")
		for i in 2:
			var pl: Sprite2D = _plate if i == 0 else _plate_lit
			if pl.texture != null:
				var ks := PLATE_W / float(pl.texture.get_width())
				pl.scale = Vector2(ks, ks)
			pl.position = Vector2(0, float(d.get("h", 330.0)) * PLATE_Y)
			pl.z_index = 4 + i
			add_child(pl)
		_plate_lit.region_enabled = true
		_plate_lit.region_rect = Rect2(0, 0, 0, 0)
		_t = randf() * 6.0
		_pivot = global_position - Vector2(0, ROPE)
		var ho := CageHoist.new()                  # TASK_37 row 6: what the cage hangs from, all of it in the frame (rule 17)
		ho.cage = self
		ho.level = level
		ho.knot = _pivot
		ho.position = _pivot + Vector2(CageHoist.POST_DX, 0)
		level.add_child.call_deferred(ho)
		var g := CageGuide.new()                   # TASK_34 row 8: how to open it, shown in the world
		g.cage = self
		g.level = level
		level.add_child.call_deferred(g)

	## the knot is undone: the cage jolts, the painted door swings from tied -> ajar -> wide open (three pictures of the same cage), the smoke thins out
	func _swing_open() -> void:
		_swing = 0.05                                             # the shock of the light: the whole cage jolts on its rope
		var dt := create_tween()
		dt.tween_interval(0.2)
		dt.tween_property(_half, "modulate:a", 1.0, 0.25)
		dt.tween_callback(func() -> void: _sp.modulate.a = 0.0)       # (only once the next picture is fully there: never see-through)
		dt.tween_interval(0.2)
		dt.tween_property(_wide, "modulate:a", 1.0, 0.3)
		dt.tween_callback(func() -> void: _half.modulate.a = 0.0)

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		var cm: Variant = level.get("cam")
		if cm != null and cm.get("focus_y") != null:
			var near := absf(_hero.global_position.x - global_position.x) < 900.0 and _hero.global_position.y < global_position.y + float(d.get("h", 330.0)) - 120.0
			cm.focus_y = global_position.y + float(d.get("h", 330.0)) + 60.0 if near else INF
			if cm.get("ceil_y") != null:
				cm.ceil_y = _pivot.y if absf(_hero.global_position.x - global_position.x) < 760.0 and not opened else INF
		_swing = maxf(0.0, _swing - delta * 0.35)
		var near_hero := absf(_hero.global_position.x - global_position.x) < 160.0 and _hero.global_position.y < global_position.y + float(d.get("h", 330.0))
		if near_hero and not _hero.is_on_floor():
			_swing = minf(_swing + delta * 0.6, 0.05)          # he hangs or climbs beside it: it swings more under the weight
		if _pivot != Vector2.INF:
			var th := sin(_t * 1.25) * (0.022 + _swing) if not opened else sin(_t * 1.25) * (0.008 + _swing * 0.5)
			global_position = _pivot + Vector2(sin(th), cos(th)) * ROPE      # a pendulum about the knot on the beam
			rotation = -th
		if not opened:
			_pilo.tick(delta)                       # trembling, ears flat, looking out between the bars
			var gate_open: bool = reachable()
			var c := global_position + Vector2(0, float(d.get("h", 330.0)) * 0.8)
			_need_t = maxf(0.0, _need_t - delta)
			if gate_open and absf(_hero.global_position.x - c.x) < 150.0 and absf(_hero.global_position.y - (global_position.y + float(d.get("h", 330.0)))) < 170.0:
				if open_ok():
					_rescue()                            # he touches the cage with both keys
				elif _need_t <= 0.0:
					_need_t = 4.0                        # (one key short: the plate's empty hole flashes and a line says so)
					level.call("_banner", Strings.t("b_line_need_keys").replace("{n}", UI.fa(int(level.l1.get("keys", 0)))))
					Snd.play("hit", -8.0, 0.6)
					var fl := create_tween()
					_plate.modulate = Color(1.6, 1.2, 0.8)
					fl.tween_property(_plate, "modulate", Color.WHITE, 0.6)

	## the lock on the door: where the hand puts the keys (TASK_40 row 6; it was the knot on the roof)
	func knot_pos() -> Vector2:
		return global_position + Vector2(0, float(d.get("h", 330.0)) * PLATE_Y).rotated(rotation)

	## the way to the cage is open (the smoke gate cleared and the keeper turned to light)
	func reachable() -> bool:
		var kp := get_tree().get_first_node_in_group("l1_keeper")
		return bool(level.l1.get("cage_gate", false)) and (kp == null or bool(level.l1.get("keeper_freed", false)))

	## and both keys are in his pouch: it can open
	func open_ok() -> bool:
		return reachable() and int(level.l1.get("keys", 0)) >= 2

	## light keyhole n (1 = left, 2 = right) of the plate
	func light_hole(n: int) -> void:
		_lit_holes = maxi(_lit_holes, n)
		var t := _plate_lit.texture
		if t == null:
			return
		var w := float(t.get_width()) * (0.5 if n == 1 else 1.0)
		_plate_lit.region_rect = Rect2(0, 0, w, t.get_height())
		_plate_lit.offset = Vector2(-(float(t.get_width()) - w) * 0.5, 0)

	func open_by_arrow() -> void:
		if not opened and _hero != null and open_ok():
			_rescue()

	## TASK_31 row 5: Arsam climbs the bars to the top of the cage, crouches at the lock, a beam of light opens it, the cage opens, Pilo
	## jumps out onto the ledge, looks at him and joins. Nothing teleports: every move is a visible tween.
	func _rescue() -> void:
		opened = true
		var h := float(d.get("h", 330.0))
		var hero := _hero
		var ground := hero.global_position
		hero.frozen = true
		hero.facing = 1.0
		_swing = 0.0
		var tw := create_tween()
		tw.tween_property(hero, "global_position", Vector2(global_position.x - 118.0, ground.y), 0.5)          # to the door of the cage
		await tw.finished
		hero.facing = 1.0
		# TASK_40 row 6: the two keys go into the two keyholes, one after the other (each hole lights)
		for n in [1, 2]:
			hero.pose = "ar_offer"
			var ks := L1.sprite(level, "key", 10.0)
			ks.texture = L1K.uw("key")
			if ks.texture != null:
				var kk := 54.0 / float(ks.texture.get_height())
				ks.scale = Vector2(kk, kk)
				ks.offset = Vector2(-ks.texture.get_width() * 0.5, -ks.texture.get_height() * 0.5)
			ks.z_index = 12
			ks.global_position = hero.global_position + Vector2(30.0, -96.0)
			var hole := knot_pos() + Vector2((-0.2 if n == 1 else 0.2) * PLATE_W, 0.0)
			var kt := create_tween()
			kt.tween_property(ks, "global_position", hole, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			kt.tween_property(ks, "rotation", PI * 0.5, 0.25)                                            # (the key turns)
			kt.tween_callback(func() -> void:
				light_hole(n)
				Snd.play("key", -4.0, 0.9 + 0.15 * float(n)))
			kt.tween_property(ks, "modulate:a", 0.0, 0.3)
			kt.tween_callback(ks.queue_free)
			await kt.finished
			hero.pose = "ar_tap"
			await get_tree().create_timer(0.25).timeout
		var flash := Sprite2D.new()
		flash.texture = BowShot._soft_dot()
		flash.material = BowShot._add()
		flash.modulate = Color(1.0, 0.9, 0.5, 0.0)
		flash.scale = Vector2(2.2, 2.2)
		flash.position = Vector2(0, float(d.get("h", 330.0)) * PLATE_Y)
		flash.z_index = 6
		add_child(flash)
		Snd.play("dew", -4.0, 1.3)
		var ft := create_tween()
		ft.tween_property(flash, "modulate:a", 0.95, 0.6)
		await get_tree().create_timer(0.7).timeout
		Snd.play("dew", -2.0)
		_back.visible = false
		_swing_open()                                                                                    # the knot is undone: the rope drops, the cage jolts, the door swings on its hinge
		ft = create_tween()
		ft.tween_property(flash, "modulate:a", 0.0, 0.5)
		await get_tree().create_timer(0.55).timeout
		_pilo.visible = false
		level.call("on_pilo_freed", global_position + Vector2(0, h * 0.8))
		var pilo: Node2D = level.get("pilo")
		pilo.call("set_mode", "still")
		var p0 := pilo.global_position
		var p1 := Vector2(global_position.x - 40.0, ground.y)
		var jt := create_tween()
		jt.tween_method(func(k: float) -> void:                                                          # the jump out: an arc to the ledge
			if is_instance_valid(pilo):
				pilo.global_position = p0.lerp(p1, k) + Vector2(0, -170.0 * sin(k * PI)), 0.0, 1.0, 0.8)
		await jt.finished
		pilo.call("set_mode", "happy")
		if int(level.l1.get("berries_held", 0)) > 0:                                                    # TASK_37 row 3: what the berries were for
			hero.facing = signf(pilo.global_position.x - hero.global_position.x)
			hero.pose = "ar_offer"
			var bs := L1.sprite(level, "berry_blue", 40.0)
			var b0 := hero.global_position + Vector2(-hero.facing * 16.0, -74.0)
			bs.global_position = b0
			bs.z_index = 9
			var bt := create_tween()
			bt.tween_property(bs, "global_position", level.call("l1_hand_pos") + Vector2(0, 10), 0.35)
			bt.tween_interval(0.25)
			bt.tween_property(bs, "global_position", pilo.global_position + Vector2(0, -60), 0.45).set_ease(Tween.EASE_IN_OUT)
			bt.parallel().tween_property(bs, "scale", bs.scale * 0.4, 0.45)
			bt.tween_callback(bs.queue_free)
			await bt.finished
			level.l1["berries_held"] = int(level.l1.berries_held) - 1
			level.call("_place_light_chip")
			level.call_deferred("_place_light_chip")
			Snd.play("dew", -3.0, 1.2)
			level.call("_banner", Strings.t("b_line_feed"))
		hero.pose = "pet"                                                                                   # he crouches and strokes the little fox
		await get_tree().create_timer(1.1).timeout
		hero.pose = ""
		tw = create_tween()
		tw.tween_property(hero, "global_position", Vector2(global_position.x - 150.0, ground.y), 0.7)    # down again
		await tw.finished
		hero.pose = "ar_cheer"
		await get_tree().create_timer(1.6).timeout
		hero.pose = ""
		hero.frozen = false
		pilo.call("set_mode", "follow")
		level.call("l1_finale")                                                                          # TASK_32: the two walk off together, fade, the result


## TASK_37 row 6 (rule 17): what the cage hangs from. A hoist the smoke creatures put up: a mossy log post planted in the cave floor (a moss pile and
## stones at its foot), a log beam laid over its top, a forked branch as a brace, and the cage rope knotted round the beam. All of it is in the
## frame; the rope is drawn every frame from the knot to the ring on the cage roof, so it follows the swing.
class CageHoist extends Node2D:
	const POST_DX := 330.0            ## the post stands this far right of the cage (the hero comes from the left)
	var cage: Node2D
	var level: Node
	var knot := Vector2.ZERO          ## global: where the rope is tied
	var _rope: Line2D
	var _hi: Line2D

	func _ready() -> void:
		z_index = 3
		var post := L1.post(self, level, Vector2(0, -16), 72.0)
		if post != null:
			post.modulate = Color(0.78, 0.72, 0.7)
		var beam_t := L1.tex("log_moss")
		if beam_t != null:                                   # the beam: from past the post to past the knot, a little crooked
			var beam := Sprite2D.new()
			beam.texture = beam_t
			beam.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			var bh := 66.0
			var bw := POST_DX + 170.0
			beam.scale = Vector2(bw / float(beam_t.get_width()), bh / float(beam_t.get_height()))
			beam.position = Vector2(-POST_DX * 0.5 + 15.0, -4.0)
			beam.rotation = 0.025
			beam.modulate = Color(0.8, 0.74, 0.72)
			beam.z_index = 1
			add_child(beam)
		var br := L1.tex("branch_a")
		if br != null:                                       # the brace between the post and the beam
			var b := Sprite2D.new()
			b.texture = br
			b.flip_h = true
			var k := 230.0 / float(br.get_width())
			b.scale = Vector2(k, k)
			b.position = Vector2(-62.0, 70.0)
			b.rotation = -0.75
			b.modulate = Color(0.75, 0.72, 0.72)
			b.z_index = 0
			add_child(b)
		for st in [["stone_a", Vector2(-48, 0), 44.0], ["stone_b", Vector2(52, 0), 36.0]]:
			var fl: float = level.floor_below(global_position.x + st[1].x, global_position.y) if level.has_method("floor_below") else INF
			if fl != INF and L1.tex(st[0]) != null:
				var sp := L1.sprite(self, st[0], st[2])
				sp.position = Vector2(st[1].x, fl - global_position.y + 6.0)
				sp.z_index = 1
		_rope = Line2D.new()
		_rope.width = 7.0
		_rope.default_color = Color(0.62, 0.44, 0.26)
		_rope.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_rope.end_cap_mode = Line2D.LINE_CAP_ROUND
		_rope.z_index = 2
		add_child(_rope)
		_hi = Line2D.new()
		_hi.width = 2.0
		_hi.default_color = Color(0.86, 0.66, 0.4)
		_hi.z_index = 2
		add_child(_hi)
		var kt := L1.tex("rope_end")
		if kt != null:                                       # the knot: the rope's wrapped end, round the beam
			var ks := Sprite2D.new()
			ks.texture = kt
			ks.flip_v = true
			var kk := 86.0 / float(kt.get_height())
			ks.scale = Vector2(kk * 1.25, kk)
			ks.position = to_local(knot) + Vector2(0, 14.0)
			ks.z_index = 3
			add_child(ks)

	func _process(_delta: float) -> void:
		if cage == null or not is_instance_valid(cage):
			return
		var a := to_local(knot) + Vector2(0, 40.0)
		var b := to_local(cage.global_position) + Vector2(0, 6.0)
		var pts := PackedVector2Array()
		var pts2 := PackedVector2Array()
		for i in 7:                                          # a rope with weight: a faint sag toward the swing
			var u := float(i) / 6.0
			var p := a.lerp(b, u) + Vector2((b.x - a.x) * 0.15 * sin(u * PI), 0)
			pts.append(p)
			pts2.append(p + Vector2(-1.8, 0))
		_rope.points = pts
		_hi.points = pts2


## TASK_34 row 8 "how do I open the cage?": the way is shown in the world, never only in words.
##   - the KNOT on the cage glows: dim and purple while the smoke still seals it, warm gold and pulsing once the way is free;
##     an arrow on it or a touch of the cage opens it (`CageKnot`)
##   - a bobbing rope-arrow marks the NEXT thing to do: the log (shoot it), the lamp (shoot it), the lift (pointing UP: climb), the knot
##   - when he stands still for 8 s in the cave: a dotted line of light runs from him (or from the lit lamp) to that next thing
class CageGuide extends Node2D:
	var cage: Node2D
	var level: Node
	var _hero: HeroBody
	var _t := 0.0
	var _glow: Sprite2D
	var _ring: Sprite2D
	var _arrow: Sprite2D
	var _knot: Node2D
	var _still := 0.0
	var _last := Vector2.ZERO
	var _dots: Array = []
	var _hint := 0.0                ## > 0 while the dotted line shows
	var _hinted_for := ""

	func _ready() -> void:
		z_index = 9
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		add_child(_glow)
		_ring = Sprite2D.new()
		_ring.texture = BowShot._soft_dot()
		_ring.material = BowShot._add()
		add_child(_ring)
		_arrow = Sprite2D.new()
		_arrow.texture = L1.tex("cage_arrow")
		if _arrow.texture != null:
			var k := 120.0 / float(_arrow.texture.get_height())
			_arrow.scale = Vector2(k, k)
		add_child(_arrow)
		for i in 14:
			var dt := Sprite2D.new()
			dt.texture = BowShot._soft_dot()
			dt.material = BowShot._add()
			dt.modulate = Color(1.0, 0.9, 0.55, 0.0)
			dt.scale = Vector2(0.32, 0.32)
			add_child(dt)
			_dots.append(dt)
		var ctl: Variant = level.get("control")
		if ctl != null:
			ctl.tapped.connect(_on_tap)
		_knot = CageKnot.new()
		_knot.set("cage", cage)
		_knot.set("level", level)
		level.add_child.call_deferred(_knot)

	## a tap on the lock while the smoke still seals it must DO something: the knot flashes purple, the smoke pushes back and a line says why (TASK_36 row 1)
	var _sealed_t := 0.0
	func _on_tap(world: Vector2) -> void:
		if bool(cage.get("opened")) or bool(cage.call("open_ok")):
			return
		var kp: Vector2 = cage.call("knot_pos")
		if world.distance_to(kp) < 170.0 and _sealed_t <= 0.0:
			_sealed_t = 1.0
			Snd.play("hit", -8.0, 0.7)
			level.call("_banner", Strings.t("b_line_sealed"))

	func _prop(type: String) -> Node2D:
		for c in level.get_children():
			var d: Variant = c.get("d")
			if d is Dictionary and String(d.get("type", "")) == type:
				return c
		return null

	## [what, world point the arrow marks, the arrow points up?]
	func next_step() -> Array:
		if not bool(level.l1.get("cage_log", false)):
			var lg := _prop("l1_log")
			if lg != null:
				return ["log", lg.global_position + Vector2(0, -150), false]
		if not bool(level.l1.get("cage_lamp", false)):
			var lp := _prop("l1_lamp")
			if lp != null:
				return ["lamp", lp.global_position + Vector2(0, -290), false]
		# TASK_38 row 9: the keeper in front of the cage: the next mirror in the tablet's order
		var keeper := level.get_tree().get_first_node_in_group("l1_keeper")
		if keeper != null and not bool(level.l1.get("keeper_freed", false)):
			var ord: Array = L1K.order(level)
			var want := int(ord[mini(int(level.l1.get("mirror_next", 0)), 2)])
			for m in level.get_tree().get_nodes_in_group("l1_mirror"):
				if int(m.get("sym")) == want:
					return ["mirror", (m as Node2D).global_position + Vector2(0, -330), false]
		# TASK_40 row 6: a key still missing: the nearest one left in the world
		if int(level.l1.get("keys", 0)) < 2:
			var best: Node2D = null
			for k in level.get_tree().get_nodes_in_group("l1_ckey"):
				if best == null or (k as Node2D).global_position.distance_to(_hero.global_position) < best.global_position.distance_to(_hero.global_position):
					best = k
			if best != null:
				return ["key", best.global_position + Vector2(0, -190), false]
		var kp: Vector2 = cage.call("knot_pos")
		if _hero.global_position.y > kp.y + 340.0:            # still on the cave floor: up the lift first (the lock is ~120 px over the ledge)
			var rp := _prop("l1_rope")
			if rp != null:
				return ["climb", rp.global_position + Vector2(0, -260), true]
		return ["knot", kp + Vector2(0, -110), false]

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if bool(cage.get("opened")):
			modulate.a = maxf(0.0, modulate.a - delta * 2.0)
			if modulate.a <= 0.0:
				queue_free()
			return
		var near := _hero.global_position.x > float(cage.global_position.x) - 3200.0
		var free := bool(cage.call("open_ok"))
		var kp: Vector2 = cage.call("knot_pos")
		_glow.global_position = kp
		_ring.global_position = kp
		var pulse := 0.5 + 0.5 * sin(_t * (3.2 if free else 1.4))
		if free:
			_glow.modulate = Color(1.0, 0.82, 0.4, 0.75 + 0.2 * pulse)
			_glow.scale = Vector2.ONE * (0.9 + 0.25 * pulse)
			var rk := fmod(_t * 0.8, 1.0)                     # a ring of light grows out of the knot
			_ring.scale = Vector2.ONE * (0.8 + 2.2 * rk)
			_ring.modulate = Color(1.0, 0.9, 0.55, 0.5 * (1.0 - rk))
		else:
			_glow.modulate = Color(0.7, 0.5, 1.0, 0.25 + 0.12 * pulse + 0.5 * _sealed_t)     # sealed by the smoke (a tap on it makes it flare)
			_glow.scale = Vector2.ONE * (0.7 + 0.8 * _sealed_t)
			_sealed_t = maxf(0.0, _sealed_t - delta * 1.4)
			_ring.modulate.a = 0.0
		var st := next_step()
		_arrow.visible = near
		var tp: Vector2 = st[1]
		var head := _hero.global_position + Vector2(0, -150)
		var far := absf(tp.x - head.x) > 460.0 or absf(tp.y - head.y) > 300.0
		if far:                                            # off the screen: the arrow waits beside him and points the way
			var v := (tp - head).normalized()
			_arrow.flip_v = false
			_arrow.rotation = atan2(v.y, v.x) - PI * 0.5
			_arrow.global_position = head + v * (230.0 + sin(_t * 4.0) * 14.0)
		else:                                              # on it: bobbing over the thing (pointing UP over the lift: climb)
			_arrow.rotation = 0.0
			_arrow.flip_v = bool(st[2])
			_arrow.global_position = tp + Vector2(0, sin(_t * 4.0) * 12.0 * (-1.0 if st[2] else 1.0))
		_arrow.modulate = Color(1, 1, 1, 0.92)
		# standing still: the dotted line of light to the next thing
		if _hero.velocity.length() > 90.0:              # (a slow drift on a slope, or a nudge, is still "standing")
			_last = _hero.global_position
			_still = 0.0
		elif near:
			_still += delta
		if _still > 8.0 and _hint <= 0.0:
			_hint = 3.5
			_still = 0.0
			_hinted_for = String(st[0])
			Snd.play("dew", -12.0, 1.5)
		var from := _hero.global_position + Vector2(0, -120)
		var to: Vector2 = st[1] if String(st[0]) != "knot" else kp
		if String(st[0]) == "knot" and bool(level.l1.get("cage_lamp", false)):
			var lp := _prop("l1_lamp")                    # the lit lamp freed the knot: the line passes by it when it is on the way
			if lp != null and absf(lp.global_position.x - from.x) < 420.0:
				from = lp.global_position + Vector2(0, -160)
		if from.distance_to(to) > 700.0:                   # a line he can see: the first 700 px of the way
			to = from + (to - from).normalized() * 700.0
		_hint = maxf(0.0, _hint - delta)
		for i in _dots.size():
			var dt: Sprite2D = _dots[i]
			var k := (float(i) + fmod(_t * 2.0, 1.0)) / float(_dots.size())
			dt.global_position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * 120.0)
			var a := clampf(_hint, 0.0, 1.0) * (0.35 + 0.55 * k)
			dt.modulate.a = a if _hint > 0.0 else 0.0


## the knot on the cage as an arrow target (only once the smoke no longer seals it)
class CageKnot extends Target:
	var cage: Node2D

	func _enter_tree() -> void:
		pass                                          # not a target while the cave is sealed

	func _ready() -> void:
		hit_y = 0.0

	func _process(_delta: float) -> void:
		if cage == null or not is_instance_valid(cage):
			queue_free()
			return
		global_position = cage.call("knot_pos")
		var free := bool(cage.call("open_ok")) and not bool(cage.get("opened"))
		if free and not is_in_group("strikeable"):
			add_to_group("strikeable")
		elif not free and is_in_group("strikeable"):
			remove_from_group("strikeable")

	func _on_hit() -> void:
		remove_from_group("strikeable")
		cage.call("open_by_arrow")


## A sign of Pilo before the end (TASK_30 row 9): a faint high cry + a trail of light motes. (TASK_35 row 4: the dark "shadow" fox and its smoke are GONE;
## Pilo is felt before the cage only by the light and a far sound.)
class Sign extends Node2D:
	var d: Dictionary
	var level: Node
	var _hero: HeroBody
	var _t := 0.0
	var _done := false
	var _motes: Array = []

	func _ready() -> void:
		z_index = 3
		for i in 7:
			var m := Sprite2D.new()
			m.texture = BowShot._soft_dot()
			m.material = BowShot._add()
			m.modulate = Color(1.0, 0.85, 0.5, 0.0)
			m.scale = Vector2(0.45, 0.45)
			add_child(m)
			_motes.append(m)

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		var dist := absf(_hero.global_position.x - global_position.x)
		var want := 1.0 if dist < 900.0 else 0.0
		if want > 0.5 and not _done:
			_done = true
			Snd.play("dew", -6.0, 1.9)                                         # a faint cry (a real fox whimper is requested: ART_REQUESTS)
		for i in _motes.size():
			var m: Sprite2D = _motes[i]
			var ph := _t * 0.7 + float(i) * 0.9
			m.position = Vector2(float(i) * 130.0 - 380.0 + sin(ph) * 20.0, -90.0 - 40.0 * sin(ph * 1.3) - float(i) * 6.0)
			m.modulate.a = lerpf(m.modulate.a, want * (0.45 + 0.3 * sin(ph * 2.0)), 0.06)


class Berry extends Target:
	var _sp: Sprite2D
	var _glow: Sprite2D
	var _t := 0.0
	var _hero: HeroBody
	var _fall := false
	var _vy := 0.0
	var _ground_y := 0.0
	var collected := false

	func _ready() -> void:
		z_index = 4
		add_to_group("l1_berry")
		var kind := String(d.get("kind", "blue"))
		_sp = L1.sprite(self, "berry_" + kind, float(d.get("h", 64.0)))
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.9, 0.5, 0.35)
		_glow.scale = Vector2(1.1, 1.1)
		_glow.position = Vector2(0, -32)
		add_child(_glow)
		hit_y = -30.0
		_ground_y = float(d.get("ground_y", d.y))
		if not bool(d.get("hang", false)):
			remove_from_group("strikeable")
			done = true
		_t = randf() * 6.0

	func _snatch(h: HeroBody) -> void:
		var tw := create_tween()
		var from := global_position
		var start_scale := scale
		tw.tween_method(func(t0: float) -> void:
			if not is_instance_valid(h):
				return
			var hand: Vector2 = level.call("l1_hand_pos")
			if t0 < 0.3:
				global_position = from.lerp(hand, t0 / 0.3)
				scale = start_scale * lerpf(1.0, 0.8, t0 / 0.3)
			else:
				var k := (t0 - 0.3) / 0.2
				global_position = hand.lerp(h.global_position + Vector2(-h.facing * 16.0, -74.0), k)
				scale = start_scale * lerpf(0.8, 0.35, k), 0.0, 0.5, 0.5)
		await tw.finished
		level.call("on_berry", String(d.get("kind", "blue")), global_position)
		queue_free()

	func _on_hit() -> void:
		_fall = true
		remove_from_group("strikeable")
		# TASK_37 row 3: the berry painted on its branch is the one that falls: the branch is left without it
		for n in level.get_children():
			if n.get("d") is Dictionary and String(n.d.get("art", "")) == "berry_branch" and absf(n.position.x - position.x) < 320.0:
				var sp: Sprite2D = n.get("_sp")
				if sp != null and L1.tex("berry_branch_empty") != null:
					sp.texture = L1.tex("berry_branch_empty")

	func _process(delta: float) -> void:
		_t += delta
		_glow.modulate.a = 0.3 + 0.12 * sin(_t * 3.0)
		if _fall:
			_vy += 2400.0 * delta
			position.y += _vy * delta
			if position.y >= _ground_y:
				position.y = _ground_y
				_fall = false
		elif done and not _fall:
			_sp.position.y = sin(_t * 2.2) * 3.0
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if collected or _fall or not done:
			return
		if _hero.global_position.distance_to(global_position + Vector2(0, -50)) < 95.0 and _hero.is_on_floor() and _hero.pose == "":
			_pick()

	## TASK_37 row 3: the hero really takes it - his own puppet reaches (ActPose "take"), the berry leaves the branch into his hand, is held
	## there a moment (it moves with the hand), then goes into the pouch at his belt. Only then the counter and the line.
	func _pick() -> void:
		collected = true
		var h := _hero
		h.facing = signf(global_position.x - h.global_position.x) if absf(global_position.x - h.global_position.x) > 6.0 else h.facing
		if absf(h.velocity.x) > 150.0:                  # running (a chase): he snatches it on the way - the hand still takes it, he does not stop
			_snatch(h)
			return
		var low := global_position.y > h.global_position.y - 45.0       # on the ground: he bends down for it
		h.pose = "take_low" if low else "take"
		var from := global_position
		var start_scale := scale
		Snd.play("leaf", -10.0)
		var tw := create_tween()
		tw.tween_method(func(t0: float) -> void:
			if not is_instance_valid(h):
				return
			var hand: Vector2 = level.call("l1_hand_pos")
			if t0 < 0.42:                                   # the hand reaches it: it is still on the branch, it trembles
				global_position = from + Vector2(sin(t0 * 60.0) * 2.0, 0)
			elif t0 < 1.0:                                  # plucked: in the fist, moving with the hand (seen a moment)
				global_position = global_position.lerp(hand + Vector2(0, 8), minf(1.0, (t0 - 0.42) * 14.0))
				scale = start_scale * 0.8
			else:                                           # into the pouch at his belt
				var pouch := h.global_position + Vector2(-h.facing * 16.0, -74.0)
				var k := clampf((t0 - 1.0) / 0.2, 0.0, 1.0)
				global_position = hand.lerp(pouch, k)
				scale = start_scale * lerpf(0.8, 0.35, k), 0.0, 1.25, 1.25)
		await tw.finished
		if is_instance_valid(h) and h.pose in ["take", "take_low"]:
			h.pose = ""
		level.call("on_berry", String(d.get("kind", "blue")), global_position)
		queue_free()


class House extends Node2D:
	var d: Dictionary
	var level: Node
	var stage := 0
	var _sp: Sprite2D
	var _extra: Sprite2D
	var _hero: HeroBody
	var _busy := false
	var _wanted: Array = ["sticks", "roof", "moss", "leaves"]
	var _glow: Sprite2D

	func _ready() -> void:
		z_index = 2
		add_to_group("l1_house")
		_sp = L1.sprite(self, "house_0", 250.0)
		_extra = L1.sprite(self, "moss_pile", 70.0)
		_extra.visible = false
		_extra.position = Vector2(70, 0)
		_extra.z_index = 1
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.8, 0.4, 0.0)
		_glow.scale = Vector2(5.0, 4.0)
		_glow.position = Vector2(0, -120)
		add_child(_glow)
		stage = int(d.get("stage", 0))
		if Deeds.has("nest_built"):
			stage = maxi(stage, 2)                    # TASK_32: the old part's nest deed: the roof is already up (one step ahead)
		level.l1["house"] = stage
		_show()

	func _show() -> void:
		var names := ["house_0", "house_1", "house_2", "house_2", "house_3"]
		var hs := [200.0, 270.0, 280.0, 280.0, 290.0]
		_sp.texture = L1.tex(names[stage])
		var t := _sp.texture
		var s: float = hs[stage] / float(t.get_height())
		_sp.scale = Vector2(s, s)
		_sp.offset = Vector2(-t.get_width() * 0.5, -t.get_height() + float(Props.bottom_pad(t)))
		_extra.visible = stage == 3

	func wants() -> String:
		return String(_wanted[stage]) if stage < 4 else ""

	func _process(delta: float) -> void:
		_glow.modulate.a = lerpf(_glow.modulate.a, 0.35 if stage >= 4 else 0.0, 0.05)
		if _hero == null:
			_hero = L1.hero_of(self)
			level.l1["house"] = stage                 # (the level resets its state after the props are made: the deed's head start is told now)
			return
		if _busy or stage >= 4:
			return
		var carry := String(level.l1.get("carry", ""))
		if carry != "" and carry == wants() and absf(_hero.global_position.x - global_position.x) < 160.0 and _hero.is_on_floor():
			_deliver()

	## TASK_32: a rope is cut by an arrow (HouseKnot): the roof beam / the leaf curtain falls into place. Two actions in all.
	func act(kind: String, from: Vector2) -> void:
		if _busy or stage >= 4:
			return
		_busy = true
		var to_stage := 2 if kind == "roof" else 4
		await level.call("l1_fly_piece", "roof" if kind == "roof" else "leaves", from, global_position + Vector2(0, -150.0), 0.8, 130.0)
		stage = to_stage
		level.l1["house"] = stage
		_show()
		_sp.scale *= Vector2(1.0, 0.85)
		var gt := create_tween()
		gt.tween_property(_sp, "scale", _sp.scale / Vector2(1.0, 0.85), 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Snd.play("dew", -2.0)
		level.get("cam").call("shake", 2.5)
		if stage >= 4:
			Snd.play("win", -4.0)
			level.call("add_pickup_fx", global_position + Vector2(0, -150))
		level.call("on_house_stage", stage)
		_busy = false

	func _deliver() -> void:
		_busy = true
		_hero.pose = "ar_moss"                                                                              # he bends and sets it down
		_hero.facing = signf(global_position.x - _hero.global_position.x) if absf(global_position.x - _hero.global_position.x) > 8.0 else _hero.facing
		var kind := String(level.l1.get("carry", ""))
		await get_tree().create_timer(0.5).timeout
		level.l1["carry"] = ""
		await level.call("l1_fly_piece", kind, level.call("l1_hand_pos"), global_position + Vector2(0, -40.0 - 40.0 * float(stage)), 0.5)
		stage += 1
		level.l1["house"] = stage
		_show()
		_sp.scale *= Vector2(1.0, 0.8)                                                                       # the house grows: a small spring
		var gt := create_tween()
		gt.tween_property(_sp, "scale", _sp.scale / Vector2(1.0, 0.8), 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.3).timeout
		_hero.pose = ""
		Snd.play("dew", -2.0)
		level.call("on_house_stage", stage)
		_busy = false


## TASK_32: a knot of rope high up (an arrow cuts it): "roof" lets the roof beam down onto the frame of the house, "curtain" (only after the roof)
## the leaf curtain of the door. The piece hangs in the picture from the knot until then.
class HouseKnot extends Target:
	var _piece: Sprite2D
	var _rope: Line2D
	var _knot: Sprite2D
	var _t := 0.0
	var _px := 0.0
	var _py := 0.0
	var _leaves: Array = []           ## Q79: a gust of whirling leaves between the hero and the knot (timing): calm, a warning lift, a blow
	var _gust_x := 0.0
	var _hero: HeroBody

	## the gust blows (and blocks the arrow) in the last part of a 3.8 s cycle; the leaves lift 0.5 s before (the sign)
	func _gust_phase() -> float:
		return fposmod(_t, 3.8)

	func _blowing() -> bool:
		return _gust_phase() >= 2.4

	func _ready() -> void:
		z_index = 5
		hit_y = 0.0
		var kind := String(d.get("kind", "roof"))
		if d.has("gust"):
			_gust_x = float(d.gust)
			for i in 9:
				var lf := Sprite2D.new()
				lf.texture = L1.tex("leaves")
				if lf.texture != null:
					var k := 34.0 / float(lf.texture.get_height())
					lf.scale = Vector2(k, k)
				lf.z_index = 6
				add_child(lf)
				_leaves.append(lf)
		if kind == "roof" and Deeds.has("nest_built"):
			remove_from_group("strikeable")
			set_process(false)
			queue_free()                                       # the old part's deed: the roof is already up
			return
		_px = float(d.get("px", 0.0))
		_py = float(d.get("py", 140.0))
		# TASK_33 row 2: nothing hangs from the air. A real branch holds it: the roof beam on a rope tied to the branch, the leaf curtain as a
		# hanging leafy vine that grows from the branch itself (a vine, not a loose heap of leaves).
		var br := Sprite2D.new()
		br.texture = L1.tex("branch_leaf")
		if br.texture != null:
			var bk := 52.0 / float(br.texture.get_height())
			br.scale = Vector2(bk, bk)
		br.position = Vector2(_px * 0.5, -14.0)
		br.z_index = -1
		add_child(br)
		L1.post(self, level, Vector2(_px * 0.5 - 92.0, -6.0), 30.0)      # TASK_34 row 2: the branch is the arm of a hoist post, not a stick in the sky
		_rope = Line2D.new()
		_rope.width = 4.0
		_rope.default_color = Color(0.5, 0.36, 0.2)
		_piece = Sprite2D.new()
		if kind == "roof":
			_piece.texture = L1.tex("roof")
			_rope.points = PackedVector2Array([Vector2(0, -4), Vector2(_px, _py - 62.0)])
			add_child(_rope)
		else:
			_piece.texture = L1.tex("vine_a")
		var h := 130.0 if kind == "roof" else 230.0
		if _piece.texture != null:
			var k := h / float(_piece.texture.get_height())
			_piece.scale = Vector2(k, k)
		_piece.position = Vector2(_px, _py) if kind == "roof" else Vector2(_px, h * 0.5 - 6.0)
		add_child(_piece)
		_knot = Sprite2D.new()
		_knot.texture = BowShot._soft_dot()
		_knot.material = BowShot._add()
		_knot.modulate = Color(1.0, 0.85, 0.45, 0.7)
		_knot.scale = Vector2(0.7, 0.7)
		add_child(_knot)

	func _process(delta: float) -> void:
		_t += delta
		if not _leaves.is_empty():
			var ph := _gust_phase()
			var blow := ph >= 2.4
			var warn := ph >= 1.9 and not blow
			for i in _leaves.size():
				var lf: Sprite2D = _leaves[i]
				var a := _t * (7.0 if blow else (3.0 if warn else 0.8)) + float(i) * 0.7
				var rad := (110.0 if blow else (70.0 if warn else 30.0)) * (0.6 + 0.4 * sin(float(i) * 1.7))
				var lift := (-190.0 if blow else (-90.0 if warn else 0.0))
				lf.position = Vector2(_gust_x + cos(a) * rad, 150.0 + lift * (0.4 + 0.6 * float(i) / 9.0) + sin(a) * rad * 0.5)
				lf.rotation = a * 1.5
				lf.modulate.a = 0.9 if blow else (0.7 if warn else 0.3)
		if _knot != null and not done:
			_knot.modulate.a = 0.55 + 0.2 * sin(_t * 3.0)
		if _piece != null and not done:
			_piece.rotation = sin(_t * 1.3) * 0.04

	func hit(_by: Node = null) -> void:
		if done:
			return
		var house: Node = null
		for h in get_tree().get_nodes_in_group("l1_house"):
			house = h
		if house == null:
			return
		var kind := String(d.get("kind", "roof"))
		if kind == "curtain" and int(house.get("stage")) < 2:
			level.call("_banner", Strings.t("b_line_roof_first"))
			return
		if not _leaves.is_empty():
			if _hero == null:
				_hero = L1.hero_of(self)
			var near: bool = _hero != null and absf(_hero.global_position.x - global_position.x) < 330.0
			if _blowing() and not near:
				Snd.play("dew", -4.0, 0.7)                       # the gust throws the arrow off: wait for the calm, or step closer
				level.call("_banner", Strings.t("b_line_gust"))
				return
		done = true
		remove_from_group("strikeable")
		Snd.play("arrow", -6.0)
		var from := _piece.global_position
		_piece.visible = false
		if _rope != null and is_instance_valid(_rope):
			_rope.visible = false
		_knot.visible = false
		house.call("act", kind, from)


class Mush extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _on_sp: Sprite2D
	var _glow: Sprite2D
	var _t := 0.0
	var _k := 0.0

	func _ready() -> void:
		z_index = 2
		var c := String(d.get("color", "blue"))
		_sp = L1.sprite(self, "mush_%s_off" % c, float(d.get("h", 170.0)))
		_on_sp = L1.sprite(self, "mush_%s_on" % c, float(d.get("h", 170.0)))
		_on_sp.modulate.a = 0.0
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(0.7, 0.8, 1.0, 0.0)
		_glow.scale = Vector2(3.2, 2.6)
		_glow.position = Vector2(0, -90)
		add_child(_glow)
		_t = randf() * 6.0

	func _process(delta: float) -> void:
		_t += delta
		var want := 0.0
		var hero: Node2D = L1.hero_of(self)
		if hero != null and bool(level.l1.get("night", false)) and absf(hero.global_position.x - global_position.x) < 650.0:
			want = 1.0
		_k = lerpf(_k, want, 0.03)
		_on_sp.modulate.a = _k
		_glow.modulate.a = _k * (0.5 + 0.1 * sin(_t * 2.0))


class Night extends Node2D:
	var d: Dictionary
	var level: Node
	var _hero: HeroBody
	var _done := false

	func _process(_delta: float) -> void:
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if not _done and _hero.global_position.x > position.x and bool(level.l1.get("house_done", false)):
			_done = true
			level.call("on_night")


class Ledge extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _body: StaticBody2D
	var _lit := 0.0
	var _dark: Sprite2D
	var _on: Sprite2D

	func _ready() -> void:
		z_index = 2
		var w := float(d.w)
		_dark = Sprite2D.new()
		_on = Sprite2D.new()
		for sp in [_dark, _on]:
			sp.centered = false
			var t := L1.tex("ledge_dark" if sp == _dark else "ledge_lit")
			sp.texture = t
			var s := w / float(t.get_width())
			sp.scale = Vector2(s, s)
			sp.offset = Vector2(-t.get_width() * 0.5, -t.get_height() * 0.12)
			add_child(sp)
		_on.modulate.a = 0.0
		add_to_group("l1_ledge")

	func light() -> void:
		var tw := create_tween()
		tw.tween_property(_on, "modulate:a", 1.0, 1.2)
		Props.one_way_body(self, Vector2(-float(d.w) * 0.5, 0), Vector2(float(d.w) * 0.5, 0))
		# the dark one stays until the lit picture is opaque
		tw.tween_property(_dark, "modulate:a", 0.0, 0.3)


class Train extends Target:
	var _sp: Sprite2D
	var _glow: Sprite2D
	var _t := 0.0
	var _hero: HeroBody
	var _started := false
	var _near := false

	func _ready() -> void:
		z_index = 3
		hit_y = -120.0
		_sp = L1.sprite(self, "lamp_off", 250.0)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.85, 0.45, 0.0)
		_glow.scale = Vector2(6.0, 5.0)
		_glow.position = Vector2(0, -150)
		add_child(_glow)
		remove_from_group("strikeable")

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if not _started and absf(_hero.global_position.x - global_position.x) < 700.0 and bool(level.l1.get("night_done", false)):
			_started = true
			add_to_group("strikeable")
			level.call("on_train_ready")
		if done:
			_glow.modulate.a = 0.5 + 0.08 * sin(_t * 2.0)

	func set_lit(on: bool) -> void:
		_sp.texture = L1.tex("lamp_on" if on else "lamp_off")
		var t := _sp.texture
		var s := 250.0 / float(t.get_height())
		_sp.scale = Vector2(s, s)
		_sp.offset = Vector2(-t.get_width() * 0.5, -t.get_height() + float(Props.bottom_pad(t)))
		var tw := create_tween()
		tw.tween_property(_glow, "modulate:a", 0.6 if on else 0.0, 0.4)

	func _on_hit() -> void:
		remove_from_group("strikeable")
		level.call("on_train_touch", self)


## Pilo, the baby fox: it follows the hero along his own trail (a little behind him, on the ground), and plays eat / sleep / try / success.
class Pilo extends Node2D:
	var level: Node
	var hero: HeroBody
	var _rig: PiloRig
	const SIZE := 0.18                 ## rig px -> world px (about 90 px tall)
	var _trail: Array = []             ## [[time, x, ground y]]
	var _t := 0.0
	var _last_gy := 0.0
	var mode := "follow"               ## follow, scared, eat, sleep, try, fail, ok, happy, still
	var _mode_t := 0.0
	var _face := 1.0
	var _vx := 0.0
	var _prev_x := 0.0
	var _glow: Sprite2D

	func _ready() -> void:
		z_index = 4
		add_to_group("l1_pilo")
		_rig = PiloRig.make()
		_rig.scale = Vector2(SIZE, SIZE)
		add_child(_rig)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.85, 0.4, 0.0)
		_glow.scale = Vector2(3.0, 3.0)
		_glow.position = Vector2(0, -60)
		add_child(_glow)
		_last_gy = hero.global_position.y
		_prev_x = global_position.x

	func set_mode(m: String) -> void:
		mode = m
		_mode_t = 0.0

	var _task_at := Vector2.ZERO
	var _task_done := Callable()

	## Pilo goes by himself (under a gate), does the thing there, and comes back.
	func send_to(x: float, y: float, done: Callable) -> void:
		_task_at = Vector2(x, y)
		_task_done = done
		set_mode("task")

	func _process(delta: float) -> void:
		_t += delta
		_mode_t += delta
		if hero == null:
			return
		if hero.is_on_floor():
			_last_gy = hero.global_position.y
		_trail.append([_t, hero.global_position.x, _last_gy])
		while _trail.size() > 2 and float(_trail[1][0]) < _t - 0.9:
			_trail.pop_front()
		_glow.modulate.a = lerpf(_glow.modulate.a, 0.45 + 0.1 * sin(_t * 2.5) if mode == "ok" else 0.0, 0.1)
		var pose := mode
		_vx = 0.0
		match mode:
			"follow", "scared":
				var tr: Array = _trail[0]
				var tx := float(tr[1]) - hero.facing * 40.0
				var ty := float(tr[2])
				if absf(tx - global_position.x) > 900.0:
					global_position = Vector2(tx, ty)
				var nx := move_toward(global_position.x, tx, 640.0 * delta)
				_vx = (nx - global_position.x) / maxf(delta, 0.001)
				global_position.x = nx
				global_position.y = move_toward(global_position.y, level.call("snap_y", nx, ty), 900.0 * delta)
				if absf(_vx) > 25.0:
					_face = signf(_vx)
					pose = "run"
				else:
					pose = "scared" if mode == "scared" else "idle"
					# Pilo imitates the hero: a happy hop while the hero is in the air
					if mode == "follow" and not hero.is_on_floor():
						pose = "happy"
			"task":
				var gx := move_toward(global_position.x, _task_at.x, 260.0 * delta)
				_vx = (gx - global_position.x) / maxf(delta, 0.001)
				global_position = Vector2(gx, move_toward(global_position.y, _task_at.y, 600.0 * delta))
				if absf(_vx) > 25.0:
					_face = signf(_vx)
					pose = "run"
					_mode_t = 0.0
				else:
					pose = "happy"
					if _task_done.is_valid():
						_task_done.call()
						_task_done = Callable()
					elif _mode_t > 0.8:
						set_mode("follow")
			"eat":
				if _mode_t > 1.8:
					set_mode("follow")
			"still":
				pose = "scared"
		_rig.mode = pose
		_rig.speed = _vx
		_rig.scale = Vector2(SIZE * _face, SIZE)
		_rig.tick(delta)
