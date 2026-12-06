class_name Murkangler
extends Enemy
## EN03 Murkangler (TASK L3; INTERIM: one whole picture, no part rig - `rigless`): a murk fish living in a pond. Submerged it only shows a
## fin ripple that glides along the water (arrows glance off). When the hero is near the water it stops and a WAVE RING spreads on the
## surface under where the hero is (the warning, ~1 s); then it LEAPS out of the water in an arc there (a push, never a hurt - but the push
## can drop the hero into the pond, and the pond takes a heart), and sits tired on the surface (recover): an arrow or a jump on its back frees it.
## Ways: step away from the ring, or jump from the lily leaf / stone beside it (the leap lands in the water), or free it with the arrow
## while it is up.

const SPEED := 110.0
const LEAP_TIME := 0.95
const LEAP_H := 210.0
var water_y := 0.0
var _tx := 0.0
var _ring: Node2D
var _fin: Node2D


func _init() -> void:
	id = "murkangler"
	facing = -1.0


func _setup() -> void:
	rigless = true
	body_w = 110.0
	body_h = 90.0
	tele_time = 1.0
	recover_time = 1.4
	cooldown_time = 2.4


func _enter(s: String) -> void:
	if _interim_wrap != null:
		_interim_wrap.visible = s != "patrol" and s != "telegraph"
	if s == "telegraph":
		_aim()
	if s == "attack" or s == "patrol":
		_clear_ring()


func _ready() -> void:
	water_y = global_position.y
	super._ready()
	_fin = _Fin.new()
	_fin.z_index = 6
	add_child(_fin)
	if _interim_wrap != null:
		_interim_wrap.visible = false


func _think(delta: float) -> void:
	match state:
		"patrol":
			global_position.y = water_y
			velocity = Vector2(facing * SPEED, 0.0)
			global_position.x += velocity.x * delta
			if (facing > 0.0 and global_position.x > home_x + range_x) or (facing < 0.0 and global_position.x < home_x - range_x):
				facing = -facing
			if cooldown <= 0.0 and hero != null and absf(hero.global_position.x - global_position.x) < 560.0 and absf(hero.global_position.y - water_y) < 380.0:
				goto("telegraph")
		"telegraph":
			velocity = Vector2.ZERO
			global_position.y = water_y
			global_position.x = move_toward(global_position.x, _tx, 240.0 * delta)
			_ring_anim(state_t / tele_time)
			if state_t >= tele_time:
				goto("attack")
		"attack":
			var k := clampf(state_t / LEAP_TIME, 0.0, 1.0)
			global_position.x = _tx
			global_position.y = water_y - LEAP_H * sin(k * PI)
			velocity = Vector2.ZERO
			if k >= 1.0:
				global_position.y = water_y
				goto("recover")
		"recover":
			global_position.y = water_y + 8.0 * sin(state_t * 5.0)
			velocity = Vector2.ZERO
			if state_t >= recover_time:
				cooldown = cooldown_time
				goto("patrol")


## The leap lands under the hero's x, but always on the water (clamped to the pond's span).
func _aim() -> void:
	var hx := hero.global_position.x if hero != null else global_position.x
	_tx = clampf(hx, home_x - range_x, home_x + range_x)
	if _ring == null:
		_ring = _Ring.new()
		_ring.top_level = true
		_ring.z_index = 8
		add_child(_ring)
	_ring.global_position = Vector2(_tx, water_y)
	if hero != null:
		facing = signf(_tx - global_position.x) if absf(_tx - global_position.x) > 4.0 else facing


func _ring_anim(k: float) -> void:
	if _ring != null:
		_ring.set("k", k)
		_ring.queue_redraw()


func _clear_ring() -> void:
	if _ring != null:
		_ring.queue_free()
		_ring = null


func _can_be_freed(_by: Node) -> bool:
	return state == "attack" or state == "recover"


func _stompable() -> bool:
	return state == "recover" or state == "attack"


func _touch_hero() -> void:
	if state == "patrol" or state == "telegraph":
		return
	if state == "recover":
		# only a jump onto its back counts; resting, it does not push
		var dx := hero.global_position.x - global_position.x
		if hero.velocity.y > 120.0 and absf(dx) < body_w * 0.5 + 30.0 and hero.global_position.y > global_position.y - body_h - 30.0 and hero.global_position.y < global_position.y + 20.0:
			_on_touch(Vector2(dx, -1.0), true)
		return
	super._touch_hero()


func _animate(_delta: float) -> void:
	if _fin != null:
		_fin.visible = state == "patrol" or state == "telegraph"
		_fin.scale.x = facing
	if interim != null and state == "attack":
		var k := clampf(state_t / LEAP_TIME, 0.0, 1.0)
		interim.rotation = lerpf(-0.9, 0.9, k) * facing
	elif interim != null:
		interim.rotation = 0.0


func release() -> void:
	_clear_ring()
	super.release()


## The fin and its wake gliding along the surface (a dark fin, two spreading ripple lines).
class _Fin extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var bob := sin(_t * 4.0) * 3.0
		draw_colored_polygon(PackedVector2Array([Vector2(-22, 4 + bob), Vector2(-4, -34 + bob), Vector2(26, 4 + bob)]), Color(0.16, 0.12, 0.28, 0.95))
		for i in 3:
			var w := 40.0 + i * 26.0 + fmod(_t * 40.0, 26.0)
			draw_line(Vector2(-w, 6 + i * 3), Vector2(-w * 0.35, 6), Color(0.85, 0.97, 1.0, 0.6 - i * 0.15), 3.0)


## The warning: wave rings widening on the surface under where the leap will land.
class _Ring extends Node2D:
	var k := 0.0

	func _draw() -> void:
		for i in 3:
			var kk := fmod(k * 2.5 + i * 0.33, 1.0)
			var r := 20.0 + 110.0 * kk
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0.95, 1.0, 1.0, 0.85 * (1.0 - kk) * (0.4 + 0.6 * k)), 5.0)
		draw_set_transform(Vector2.ZERO)
