class_name Stiltmurk
extends Enemy
## EN04 Stiltmurk (TASK_20; INTERIM: one whole picture, no part rig - `rigless`): a tall stilt-legged murk. It stalks slowly; when it
## sees the hero it raises its hand (telegraph) and a CRACK races across the ground to where the hero stood (the warning,
## ~0.9 s); then a ROOT SPIKE bursts out there (attack: a push if the hero is still on the spot, never a hurt), and it is tired
## (recover). Ways: run sideways out of the crack, or jump it; a light arrow (or the fox) frees it - it is too tall to stomp.

const SPEED := 46.0
const CRACK_TIME := 0.9
var _crack_x := 0.0
var _crack_y := 0.0
var _crack: Line2D
var _spike: Polygon2D


func _init() -> void:
	id = "stiltmurk"
	facing = -1.0


func _setup() -> void:
	rigless = true
	body_w = 96.0
	body_h = 200.0
	tele_time = 0.9
	recover_time = 1.3
	cooldown_time = 2.6


func _stompable() -> bool:
	return false


func _think(delta: float) -> void:
	match state:
		"patrol":
			velocity.x = facing * SPEED
			_gravity_step(delta)
			if is_on_wall() or (facing > 0.0 and global_position.x > home_x + range_x) or (facing < 0.0 and global_position.x < home_x - range_x):
				facing = -facing
			if cooldown <= 0.0 and sees_hero(640.0, 300.0):
				goto("telegraph")
		"telegraph":
			velocity.x = 0.0
			_gravity_step(delta)
			if state_t < 0.05:
				_aim()
			_crack_grow(clampf(state_t / CRACK_TIME, 0.0, 1.0))
			if state_t >= CRACK_TIME:
				goto("attack")
		"attack":
			velocity.x = 0.0
			_gravity_step(delta)
			if state_t < 0.03:
				_burst()
			_spike_anim(clampf(state_t / 0.5, 0.0, 1.0))
			if hero != null and state_t > 0.08 and state_t < 0.3 and absf(hero.global_position.x - _crack_x) < 60.0 and hero.global_position.y > _crack_y - 150.0:
				push_hero(signf(hero.global_position.x - _crack_x) if absf(hero.global_position.x - _crack_x) > 4.0 else -facing, 560.0)
			if state_t >= 0.7:
				_clear_fx()
				goto("recover")
		"recover":
			velocity.x = 0.0
			_gravity_step(delta)
			if state_t >= recover_time:
				cooldown = cooldown_time
				goto("patrol")


## Where the crack leads: the hero's x, on the ground there (a ray down).
func _aim() -> void:
	_crack_x = hero.global_position.x if hero != null else global_position.x + facing * 200.0
	_crack_y = global_position.y
	var q := PhysicsRayQueryParameters2D.create(Vector2(_crack_x, global_position.y - 400.0), Vector2(_crack_x, global_position.y + 600.0))
	q.collision_mask = ground_mask
	var h := get_world_2d().direct_space_state.intersect_ray(q)
	if not h.is_empty():
		_crack_y = h.position.y
	if _crack == null:
		_crack = Line2D.new()
		_crack.width = 7.0
		_crack.default_color = Color(0.12, 0.07, 0.1, 0.9)
		_crack.z_index = 6
		_crack.top_level = true
		add_child(_crack)


func _crack_grow(k: float) -> void:
	if _crack == null:
		return
	var a := Vector2(global_position.x + facing * 40.0, global_position.y - 4.0)
	var b := Vector2(_crack_x, _crack_y - 4.0)
	var pts := PackedVector2Array()
	for i in 9:
		var u := float(i) / 8.0 * k
		var p := a.lerp(b, u)
		p.y += sin(u * 40.0) * 5.0
		pts.append(p)
	_crack.points = pts
	_crack.default_color.a = 0.55 + 0.45 * sin(state_t * 24.0) * 0.5 + 0.25


func _burst() -> void:
	if _spike == null:
		_spike = Polygon2D.new()
		_spike.color = Color(0.36, 0.22, 0.14)
		_spike.z_index = 7
		_spike.top_level = true
		add_child(_spike)
	_spike_anim(0.0)


func _spike_anim(k: float) -> void:
	if _spike == null:
		return
	var h := 190.0 * sin(clampf(k, 0.0, 1.0) * PI * 0.5) * (1.0 if k < 0.8 else (1.0 - (k - 0.8) * 5.0))
	_spike.polygon = PackedVector2Array([Vector2(_crack_x - 34.0, _crack_y + 6.0), Vector2(_crack_x - 8.0, _crack_y - h * 0.7), Vector2(_crack_x + 4.0, _crack_y - h), Vector2(_crack_x + 14.0, _crack_y - h * 0.6), Vector2(_crack_x + 34.0, _crack_y + 6.0)])


func _clear_fx() -> void:
	if _crack != null:
		_crack.queue_free()
		_crack = null
	if _spike != null:
		_spike.queue_free()
		_spike = null


func release() -> void:
	_clear_fx()
	super.release()
