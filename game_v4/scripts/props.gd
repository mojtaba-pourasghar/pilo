class_name Props
extends RefCounted
## Painted props and route pieces of the chapter-1 levels (TASK_08 item 3), built from a level's data "props":
##   deco        {art, x, y, h, flip, z, tint}             a painted piece standing on (x, y) (bottom-centre)
##   hang_root   {x, y, h}                                  roots hanging from the cave roof down to (x, y): an anchor
##   spring      {x, y, power}                              OB02 bounce mushroom (pulsing cap, golden ring)
##   mush        {x, y, w}                                  a giant mushroom whose cap (top at y) is a platform
##   bridge      {x0, x1, y}                                the rope-and-plank bridge between two banks (deed)
##   log         {x0, x1, y}                                a fallen log over a gap (walkable)
##   walkway     {x0, x1, y}                                planks hung from the roof by two roots (upper route)
##   crumble     {x, y, w}                                  OB03 a cracked root: shakes 0.6 s after a step, falls, returns
##   root_pop    {x, y}                                     OB01 a springing root: shrinks 0.8 s, pops up 0.5 s (jump it)
##   hide_moss   {x, y, h}                                  hanging moss in front of the camera that fades near the hero
##   chest       {x, y, drops}                              a dew pouch: touch it, the drops fly to the hero
##   key         -                                          the time key, put by the level at one of its key spots
## Art: art/props/<sheet>/pNN.png (tools/cut_props.py), art/kit/<era>_NN.png (tools/build_ground.py).

const LAYER_ONEWAY := 2


static var _cache := {}


## The painted textures, loaded once (and before any drawing: in the Compatibility renderer a texture loaded for the
## first time inside _draw() comes out as a white box - see preload_all()).
static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		var path := "res://art/%s.png" % name
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


## Loads every prop and kit picture up front (the level calls it in _ready, before anything draws).
static func preload_all() -> void:
	for dir in ["props/items", "props/setpieces", "props/envA_new", "props/envA_old", "props/envB", "props/envC", "kit"]:
		var d := DirAccess.open("res://art/" + dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".png"):
				tex(dir + "/" + f.get_basename())
			elif f.ends_with(".png.import"):
				tex(dir + "/" + f.trim_suffix(".png.import"))


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"deco":
			n = Deco.new()
		"hang_root":
			n = HangRoot.new()
		"spring":
			n = Spring.new()
		"mush":
			n = MushPlatform.new()
		"bridge", "log", "walkway":
			n = Plank.new()
		"crumble":
			n = Crumble.new()
		"root_pop":
			n = RootPop.new()
		"hide_moss":
			n = HideMoss.new()
		"chest":
			n = Chest.new()
		_:
			push_warning("unknown prop " + String(d.type))
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", d.get("x0", 0.0))), float(d.get("y", 0.0)))
	return n


## Draws `t` with its bottom-centre at `at`, `h` px tall.
static func draw_at(ci: CanvasItem, t: Texture2D, at: Vector2, h: float, flip := false, mod := Color.WHITE, rot := 0.0) -> void:
	if t == null:
		return
	var s := h / float(t.get_height())
	ci.draw_set_transform(at, rot, Vector2(-s if flip else s, s))
	ci.draw_texture(t, Vector2(-t.get_width() * 0.5, -t.get_height()), mod)
	ci.draw_set_transform(Vector2.ZERO)


## A soft dark ellipse under a thing that stands on the ground (contact shadow).
static func contact(ci: CanvasItem, at: Vector2, w: float) -> void:
	for i in 4:
		var k := 1.0 - i * 0.22
		ci.draw_set_transform(at, 0.0, Vector2(1.0, 0.22))
		ci.draw_circle(Vector2.ZERO, w * 0.5 * k, Color(0.02, 0.05, 0.04, 0.12))
	ci.draw_set_transform(Vector2.ZERO)


static func one_way_body(parent: Node2D, from: Vector2, to: Vector2, thick := 18.0) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1 << (LAYER_ONEWAY - 1)
	b.collision_mask = 0
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(from.distance_to(to), thick)
	s.shape = r
	s.one_way_collision = true
	s.position = (from + to) * 0.5 + Vector2(0, thick * 0.5)
	s.rotation = (to - from).angle()
	b.add_child(s)
	parent.add_child(b)
	return b


class Deco extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		z_index = int(d.get("z", -1))
		_t = position.x * 0.01

	func _process(delta: float) -> void:
		if d.get("sway", false):
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var t := Props.tex(String(d.art))
		var h := float(d.get("h", 120.0))
		if d.get("shadow", true) and z_index <= 0:
			Props.contact(self, Vector2(0, 2), h * 0.7)
		var tint := Color(String(d.get("tint", "ffffff")))
		var rot := sin(_t * 1.3) * 0.03 if d.get("sway", false) else 0.0
		Props.draw_at(self, t, Vector2(0, float(d.get("sink", 6.0))), h, bool(d.get("flip", false)), tint, rot)


## Roots hanging from the dark roof down to an anchor point (the top is far above the screen: it reads as a roof).
class HangRoot extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var t := Props.tex("props/envB/p%02d" % [12 + int(absf(position.x)) % 3])
		if t == null:
			return
		var h := float(d.get("h", 900.0))
		var w := h * 0.28
		draw_set_transform(Vector2(0, 0), sin(_t * 0.9 + position.x) * 0.012, Vector2.ONE)
		# the picture's mossy cap is the roof end (top); the roots end at the anchor
		draw_texture_rect(t, Rect2(-w * 0.5, -h, w, h), false, Color(0.85, 0.9, 0.88))
		draw_set_transform(Vector2.ZERO)


## OB02 bounce mushroom: the cap pulses and shows a golden ring; landing on it throws the hero high.
class Spring extends Area2D:
	var d: Dictionary
	var level: Node
	var _squash := 0.0
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(150, 34)
		s.shape = r
		s.position = Vector2(0, -150)
		add_child(s)
		body_entered.connect(func(b):
			if b is HeroBody and b.velocity.y > -100.0:
				b.bounce(float(d.get("power", 1650.0)))
				_squash = 1.0)

	func _process(delta: float) -> void:
		_t += delta
		_squash = maxf(0.0, _squash - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		Props.contact(self, Vector2(0, 2), 170.0)
		var pulse := 1.0 + sin(_t * 4.0) * 0.03
		draw_arc(Vector2(0, -150), 92.0 + sin(_t * 4.0) * 6.0, PI * 1.05, TAU - PI * 0.05, 28, Color(0.96, 0.78, 0.36, 0.55), 5.0)
		var sq := sin(_squash * PI) * 0.3
		var t := Props.tex("props/items/p15")
		if t:
			var s := 200.0 / t.get_height()
			draw_set_transform(Vector2(0, 8), 0.0, Vector2(s * (1.0 + sq) * pulse, s * (1.0 - sq)))
			draw_texture(t, Vector2(-t.get_width() * 0.5, -t.get_height()))
			draw_set_transform(Vector2.ZERO)


## A giant mushroom of the root hall: its cap is a platform (one-way), its stem stands on the cave floor below.
class MushPlatform extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		var w := float(d.get("w", 260.0))
		Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))
		z_index = -1

	func _draw() -> void:
		var t := Props.tex("props/envB/p15")
		if t == null:
			return
		var w := float(d.get("w", 260.0))
		# the picture is a cluster: the tallest cap's top sits on the platform line; stem and small caps below
		var s := w * 1.35 / t.get_width()
		var h := t.get_height() * s
		var stem := float(d.get("stem", 520.0))
		draw_rect(Rect2(-w * 0.09, h * 0.55, w * 0.18, stem), Color(0.55, 0.52, 0.56))
		draw_rect(Rect2(-w * 0.05, h * 0.55, w * 0.05, stem), Color(0.7, 0.68, 0.72))
		draw_texture_rect(t, Rect2(-t.get_width() * s * 0.5, -h * 0.06, t.get_width() * s, h), false)


## A walkable plank between two points: the rope bridge (deed), a fallen log, or planks hung from the roof.
class Plank extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		var x1 := float(d.x1) - float(d.x0)
		var y1 := float(d.get("y1", d.y)) - float(d.y)
		Props.one_way_body(self, Vector2(0, 0), Vector2(x1, y1))
		z_index = -1 if String(d.type) != "log" else 1
		if String(d.type) == "walkway":
			for x in [x1 * 0.08, x1 * 0.92]:
				var r := HangRoot.new()
				r.d = {"h": 1100.0}
				r.position = Vector2(x, y1 * x / maxf(x1, 1.0) + 4.0)
				r.z_index = -2
				add_child(r)

	func _draw() -> void:
		var x1 := float(d.x1) - float(d.x0)
		var y1 := float(d.get("y1", d.y)) - float(d.y)
		var name: String = {"bridge": "props/items/p20", "log": "props/items/p19", "walkway": "kit/new_05"}[String(d.type)]
		var t := Props.tex(name)
		if t == null:
			return
		var plen := Vector2(x1, y1).length()
		var thick: float = {"bridge": 150.0, "log": 96.0, "walkway": 88.0}[String(d.type)]
		var top: float = {"bridge": 0.55, "log": 0.3, "walkway": 0.35}[String(d.type)]
		draw_set_transform(Vector2.ZERO, atan2(y1, x1), Vector2.ONE)
		if String(d.type) == "walkway":
			# planks in their own proportion, repeated along the walk (not one stretched picture)
			var seg: float = thick * t.get_width() / t.get_height()
			var x := -20.0
			while x < plen + 20.0:
				draw_texture_rect(t, Rect2(x, -thick * top, seg, thick), false)
				x += seg * 0.86
		else:
			draw_texture_rect(t, Rect2(-24, -thick * top, plen + 48, thick), false)
		draw_set_transform(Vector2.ZERO)


## OB03 a cracked root over a gap: after a step it shakes 0.6 s (cracks), falls, and grows back after 3 s.
class Crumble extends Node2D:
	var d: Dictionary
	var level: Node
	var _body: StaticBody2D
	var _state := 0
	var _t := 0.0
	var _drop := 0.0

	func _ready() -> void:
		var w := float(d.get("w", 240.0))
		_body = Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))

	func _physics_process(delta: float) -> void:
		var hero: HeroBody = level.hero
		match _state:
			0:
				if hero and hero.is_on_floor() and absf(hero.global_position.x - global_position.x) < float(d.get("w", 240.0)) * 0.5 \
						and absf(hero.global_position.y - global_position.y) < 24.0:
					_state = 1
					_t = 0.6
			1:
				_t -= delta
				if _t <= 0.0:
					_state = 2
					_t = 3.0
					_body.get_child(0).set_deferred("disabled", true)
			2:
				_t -= delta
				_drop += delta * 900.0
				if _t <= 0.0:
					_state = 0
					_drop = 0.0
					_body.get_child(0).set_deferred("disabled", false)
		queue_redraw()

	func _draw() -> void:
		var t := Props.tex("props/setpieces/p51")
		var w := float(d.get("w", 240.0))
		var shake := Vector2(sin(Time.get_ticks_msec() * 0.09) * 3.0, 0) if _state == 1 else Vector2.ZERO
		if _state == 2 and _drop > 900.0:
			return
		var a := 1.0 if _state != 2 else clampf(1.0 - _drop / 900.0, 0.0, 1.0)
		if t:
			draw_texture_rect(t, Rect2(Vector2(-w * 0.55, -14) + shake + Vector2(0, _drop), Vector2(w * 1.1, w * 0.42)), false, Color(1, 1, 1, a))
		if _state == 1:
			draw_line(Vector2(-20, -4) + shake, Vector2(8, 14) + shake, Color(0.1, 0.08, 0.06, 0.8), 3.0)


## OB01 a springing root on the path: it shrinks into the ground (0.8 s, a wrinkle and dust) and pops up (0.5 s).
## While up it is a hump: running into it pushes the hero back a little (no harm in level 1) - jump over it.
class RootPop extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var up := 1.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(150, 50)
		s.shape = r
		s.position = Vector2(0, -25)
		add_child(s)
		_t = fposmod(position.x * 0.003, 2.6)

	func _physics_process(delta: float) -> void:
		_t = fposmod(_t + delta, 2.6)
		# 0-1.3 up, 1.3-2.1 shrinking (warning), 2.1-2.6 popping
		up = 1.0 if _t < 1.3 else (1.0 - smoothstep(1.3, 2.1, _t)) if _t < 2.1 else smoothstep(2.1, 2.6, _t)
		if up > 0.5:
			for b in get_overlapping_bodies():
				if b is HeroBody and b.is_on_floor():
					b.velocity.x = -signf(b.velocity.x if absf(b.velocity.x) > 1.0 else 1.0) * 260.0
		queue_redraw()

	func _draw() -> void:
		var t := Props.tex("props/envA_new/p15")
		if t:
			var h := 70.0 * maxf(up, 0.08)
			draw_texture_rect(t, Rect2(-95, 4 - h, 190, h + 6), false)
		if _t > 1.3 and _t < 2.1:
			for i in 3:
				draw_circle(Vector2(-50 + i * 50, -4 - fposmod(_t * 60.0 + i * 13.0, 20.0)), 5.0, Color(0.8, 0.75, 0.65, 0.6))


## Hanging moss in front of the camera that hides a nook: it fades when the hero comes near.
class HideMoss extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		z_index = 20

	func _process(_delta: float) -> void:
		var hero: Node2D = level.hero
		var near: bool = hero != null and absf(hero.global_position.x - global_position.x) < 230.0 and absf(hero.global_position.y - global_position.y) < 320.0
		modulate.a = lerpf(modulate.a, 0.22 if near else 1.0, 0.1)

	func _draw() -> void:
		var t := Props.tex("props/envB/p20")
		var h := float(d.get("h", 520.0))
		for k in 3:
			Props.draw_at(self, t, Vector2((k - 1) * 150.0, 0), h * (1.0 - absf(k - 1) * 0.12), k == 1, Color(0.72, 0.8, 0.74))


## A dew pouch: touching it sends its drops flying to the hero.
class Chest extends Area2D:
	var d: Dictionary
	var level: Node
	var found := false
	var _t := 0.0

	func _ready() -> void:
		add_to_group("hidden")
		collision_layer = 0
		collision_mask = 1
		var s := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 70.0
		s.shape = c
		s.position = Vector2(0, -50)
		add_child(s)
		body_entered.connect(func(b):
			if b is HeroBody and not found:
				found = true
				level.call("burst_dew", global_position + Vector2(0, -80), int(d.get("drops", 5)), b)
				queue_redraw())

	func _process(delta: float) -> void:
		_t += delta
		if not found:
			queue_redraw()

	func _draw() -> void:
		Props.contact(self, Vector2(0, 2), 120.0)
		if not found:
			draw_circle(Vector2(0, -50), 60.0 + sin(_t * 4.0) * 5.0, Color(0.96, 0.78, 0.36, 0.22))
		Props.draw_at(self, Props.tex("props/items/p12"), Vector2(0, 8), 110.0, false, Color(1, 1, 1, 0.45) if found else Color.WHITE)
