class_name Barkshield
extends Enemy
## EN02 Barkshield: a mossy shield-turtle. It walks with its crystal shield held in front. The shield STOPS light
## arrows from the front. When it sees the hero it plants its feet and raises the shield (telegraph), then charges
## with the shield (a push, never a hurt), and is out of breath afterwards (recover: the shield is down). Ways in:
## from behind (an arrow into the gap at its back), a jump on top of its shell, or an arrow while it is tired.

const SPEED := 64.0
const CHARGE_SPEED := 400.0
const CHARGE_TIME := 0.5


func _init() -> void:
	id = "barkshield"
	facing = -1.0


func _setup() -> void:
	rig_scale = 0.4
	body_w = 120.0
	body_h = 96.0
	tele_time = 0.6
	recover_time = 1.2
	cooldown_time = 2.0


func _think(delta: float) -> void:
	match state:
		"patrol":
			velocity.x = facing * SPEED
			_gravity_step(delta)
			if is_on_wall() or (facing > 0.0 and global_position.x > home_x + range_x) or (facing < 0.0 and global_position.x < home_x - range_x):
				facing = -facing
			if cooldown <= 0.0 and sees_hero(480.0, 200.0):
				goto("telegraph")
		"telegraph":
			velocity.x = 0.0
			_gravity_step(delta)
			if state_t >= tele_time:
				goto("attack")
		"attack":
			velocity.x = facing * CHARGE_SPEED
			_gravity_step(delta)
			if state_t >= CHARGE_TIME or is_on_wall():
				goto("recover")
		"recover":
			velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
			_gravity_step(delta)
			if state_t >= recover_time:
				cooldown = cooldown_time
				goto("patrol")


func shield_up() -> bool:
	return state != "recover"


func _can_be_freed(by: Node) -> bool:
	# an arrow flying toward the shield (against the facing) is stopped unless the turtle is tired
	if by != null and by.get("velocity") != null and by is BowShot.Arrow:
		var coming_from_front := signf((by.velocity as Vector2).x) == -facing
		if coming_from_front and shield_up():
			return false
	return true


func _on_touch(delta_v: Vector2, from_above := false) -> void:
	if state == "attack" and not from_above and signf(delta_v.x) == facing:
		push_hero(facing, 720.0)               # the shield shoves him away
		return
	super._on_touch(delta_v, from_above)


func _animate(_delta: float) -> void:
	var g := tele()
	var walking := state == "patrol" or state == "attack"
	var sp := 7.0 if state == "patrol" else 15.0
	var s := sin(phase * sp) * (0.32 if walking else 0.0)
	rig.set_angle("leg_fl", s)
	rig.set_angle("leg_br", s)
	rig.set_angle("leg_fr", -s)
	rig.set_angle("leg_bl", -s)
	var b := (rig.bones["shell"] as Node2D)
	b.position.y = base_y("shell") + (absf(s) * -8.0 if walking else 0.0) + (4.0 * sin(phase * 2.0))
	(rig.bones["head"] as Node2D).position.y = base_y("head") + 6.0 * g
	rig.set_angle("head", 0.35 * g - (0.25 if state == "attack" else 0.0) + (0.2 if state == "recover" else 0.0) + 0.05 * sin(phase * 3.0))
	# the shield: carried in front, raised and tilted forward when it plants itself, dropped when tired
	var sh := rig.bones["shield"] as Node2D
	var up := 1.0 if state != "recover" else 0.0
	sh.position.y = base_y("shield") + lerpf(70.0, -10.0 * g, up)
	rig.set_angle("shield", lerpf(0.5, 0.0 - 0.18 * g, up))
	rig.position.x = sin(phase * 55.0) * 2.5 * g
	_glow.modulate = Color(0.75, 0.55, 1.0, _glow.modulate.a)


var _base := {}


func base_y(part: String) -> float:
	if not _base.has(part):
		_base[part] = (rig.base_pos[part] as Vector2).y
	return _base[part]
