class_name HammerHit
extends Node2D
## Q100 (V5-4b): the hit of the grandfather's hammer. The owner's pieces (art/fx/hammer_*.png, cut with colour to alpha) are drawn ADDITIVE:
## a star that pops and fades, a ring of golden dots that opens, and 3-4 streaks that fly out. The stone dust and the soft glow are our own
## particles (they were not in the sheet): a warm glow under the star and grey-brown dust puffs that fall back.
##   HammerHit.spawn(parent, at, power)   power 0 = small (a miss on the ground), 1 = medium, 2 = big (a creature / a lock)

const LIFE := 0.42
var power := 1
var _t := 0.0
var _star: Sprite2D
var _ring: Sprite2D
var _glow: Sprite2D
var _streaks: Array = []
static var _cache := {}


static func _tx(n: String) -> Texture2D:
	if not _cache.has(n):
		var p := "res://art/fx/%s.png" % n
		_cache[n] = load(p) if ResourceLoader.exists(p) else null
	return _cache[n]


static func spawn(parent: Node, at: Vector2, pw := 1) -> HammerHit:
	var h := HammerHit.new()
	h.power = clampi(pw, 0, 2)
	h.global_position = at
	h.z_index = 45
	parent.add_child(h)
	return h


func _ready() -> void:
	var add := BowShot._add()
	_glow = Sprite2D.new()
	_glow.texture = BowShot._soft_dot()
	_glow.material = add
	_glow.modulate = Color(1.0, 0.7, 0.3, 0.75)
	add_child(_glow)
	_star = Sprite2D.new()
	_star.texture = _tx(["hammer_spark_s", "hammer_spark_m", "hammer_spark_l"][power])
	_star.material = add
	_star.rotation = randf_range(-0.4, 0.4)
	add_child(_star)
	if power > 0:
		_ring = Sprite2D.new()
		_ring.texture = _tx("hammer_ring")
		_ring.material = add
		add_child(_ring)
		for i in 2 + power:
			var s := Sprite2D.new()
			s.texture = _tx("hammer_streak_%d" % (randi() % 6))
			s.material = add
			var ang := randf_range(-PI, 0.0) if i % 2 == 0 else randf_range(-PI * 0.9, -PI * 0.1)
			s.rotation = ang + PI * 0.2                 # (the streak pictures lean up-right by ~0.2 pi)
			s.set_meta("v", Vector2.from_angle(ang) * randf_range(420.0, 620.0))
			s.scale = Vector2.ONE * 0.55
			add_child(s)
			_streaks.append(s)
	# stone dust: our own particles (grey-brown, fall back under gravity)
	var d := CPUParticles2D.new()
	d.texture = BowShot._soft_dot()
	d.amount = 8 + power * 6
	d.one_shot = true
	d.explosiveness = 0.95
	d.lifetime = 0.7
	d.direction = Vector2(0, -1)
	d.spread = 75.0
	d.initial_velocity_min = 90.0
	d.initial_velocity_max = 220.0 + power * 60.0
	d.gravity = Vector2(0, 520)
	d.scale_amount_min = 0.12
	d.scale_amount_max = 0.28
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.55, 0.46, 0.8))
	g.set_color(1, Color(0.5, 0.45, 0.4, 0.0))
	d.color_ramp = g
	d.position = Vector2(0, 10)
	add_child(d)
	d.emitting = true
	_step(0.0)


func _process(delta: float) -> void:
	_t += delta
	_step(delta)
	if _t > 0.8:
		queue_free()


func _step(delta: float) -> void:
	var k := clampf(_t / LIFE, 0.0, 1.0)
	var big: float = [0.55, 0.42, 0.34][power]
	var pop := 1.0 - pow(1.0 - minf(_t / 0.08, 1.0), 2.0)
	_star.scale = Vector2.ONE * big * (0.6 + 0.5 * pop) * (1.0 + 0.15 * k)
	_star.modulate = Color(1, 1, 1, 1.0 - k * k)
	_glow.scale = Vector2.ONE * (0.6 + power * 0.35) * (0.7 + 0.6 * pop)
	_glow.modulate.a = 0.75 * (1.0 - k)
	if _ring != null:
		_ring.scale = Vector2.ONE * (0.25 + 0.75 * sqrt(k)) * (0.6 + power * 0.25)
		_ring.modulate = Color(1, 1, 1, 0.9 * (1.0 - k))
	for s in _streaks:
		var sp: Sprite2D = s
		sp.position += (sp.get_meta("v") as Vector2) * delta
		sp.modulate.a = 1.0 - k
